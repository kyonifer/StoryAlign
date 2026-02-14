//
//  DupSpanMerger.swift
//  StoryAlign
//
//  Created by Rich Waters on 2/11/26.
//

import Foundation
import SwiftSoup


struct DupSpanMerger {
    /*
     * Fixes duplicate span ids by collapsing repeated <span id="..."> wrappers into a single canonical wrapper per id. These dups can be created by the tagging when wrapping sentences containing or within othe spans. For each duplicated id, it unwraps all inner occurrences inside sentence spans, then moves the affected sentence spans (plus any immediate same-id sibling spans like <span id="..."><br/></span>) under the canonical wrapper to preserve reading order while eliminating duplicate ids.
     */
    func mergeDupSpans(in doc: Document, anchorSpanPfx:String) throws {
        
        // Collect all spans-with-id once, grouped by id, and keep ids in first-seen document order.
        let allWithId = try doc.select("span[id]").array()
        var idCache: [ObjectIdentifier: String] = [:]
        
        func cachedId(_ e: Element ) throws -> String {
            let oid = ObjectIdentifier(e)
            if let v = idCache[oid] { return v }
            let v = try e.attr("id")
            idCache[oid] = v
            return v
        }
        func hasAttrId(_ e:Element ) -> Bool {
            let oid = ObjectIdentifier(e)
            if idCache[oid] != nil {
                return true
            }
            return e.hasAttr("id")
        }
        func removeCachedId(_ e:Element ) {
            let oid = ObjectIdentifier(e)
            idCache.removeValue(forKey: oid)
        }
        
        
        var anchorSpansInDocOrder: [Element] = []
        var byId = [String: [Element]]()
        for s in allWithId {
            let sid = try cachedId(s)
            byId[sid, default: []].append(s)
            if sid.hasPrefix(anchorSpanPfx) {
                anchorSpansInDocOrder.append(s)
            }
        }
        
        var orderedIds: [String] = []
        var seen = Set<String>()
        for s in allWithId {
            let id = try cachedId(s)
            if (byId[id]?.count ?? 0) > 1 && !seen.contains(id) {
                orderedIds.append(id)
                seen.insert(id)
            }
        }
                
        let dupIdSet = Set(orderedIds)
        var byIdByAnchorSpan: [String: [String: [Element]]] = [:]
        var anchorSpansByInnerId: [String: [Element]] = [:]
        
        for inner in allWithId {
            let innerId = try cachedId(inner)
            if !dupIdSet.contains(innerId) { continue }
            if XHTMLTagger.isWordId(innerId) { continue }
            
            var p = inner.parent()
            while let pe = p {
                if pe.tagName() == "span", hasAttrId(pe) {
                    let pid = try cachedId(pe)
                    if pid.hasPrefix(anchorSpanPfx) {
                        if byIdByAnchorSpan[innerId]?[pid] == nil {
                            anchorSpansByInnerId[innerId, default: []].append(pe)
                        }
                        byIdByAnchorSpan[innerId, default: [:]][pid, default: []].append(inner)
                        break
                    }
                }
                p = pe.parent()
            }
        }
        
        // Track which ids we've already merged so nested/overlapping merges place wrappers consistently.
        var processedIds = Set<String>()
        
        for id in orderedIds {
            // For each duplicated id: gather the sentence spans that contain it (in order) and create the merged wrapper.
            
            guard let group = byId[id], !group.isEmpty else { continue }
            guard group.count > 1 else { continue }
            let isAnchorId = id.hasPrefix(anchorSpanPfx)
            let bySentence = byIdByAnchorSpan[id] ?? [:]
            if !isAnchorId && bySentence.isEmpty { continue }
            
            // Duplicate word ids must be merged in-place (never hoist out of the sentence).
            if XHTMLTagger.isWordId(id) {
                let elems = group.filter { $0.parent() != nil }
                if elems.count > 1 {
                    let first = elems[0]
                    for e in elems.dropFirst() {
                        let eHadSpaceAfter = e.hasAttr(XHTMLTagger.dataSpaceAfterAttrName)
                        
                        while e.childNodeSize() > 0 {
                            let n = e.childNode(0)
                            try first.appendChild(n)
                        }
                        if eHadSpaceAfter && !first.hasAttr(XHTMLTagger.dataSpaceAfterAttrName) {
                            try first.attr(XHTMLTagger.dataSpaceAfterAttrName, "1")
                        }
                        
                        let parent = e.parent()
                        try e.remove()
                        if let p = parent, p.tagName() == "span", p.childNodeSize() == 0 {
                            try p.remove()
                        }
                        //try clearupDupAttrs(e)
                    }
                }
                continue
            }
            
            if isAnchorId {
                let owners = group.compactMap { e -> String? in
                    if e.parent() == nil { return nil }
                    return blockOwnerTag(e)
                }
                if Set(owners).count > 1 {
                    var keep: Element? = nil
                    var keepIdx = Int.max
                    var keepRank = Int.max
                    
                    for (idx, e) in group.enumerated() {
                        if e.parent() == nil { continue }
                        let r = keeperRank(e)
                        if r < keepRank || (r == keepRank && idx < keepIdx) {
                            keep = e
                            keepIdx = idx
                            keepRank = r
                        }
                    }
                    
                    if let keep {
                        for e in group {
                            if e.parent() == nil { continue }
                            if e === keep { continue }
                            try clearupDupAttrs(e)
                        }
                        processedIds.insert(id)
                    }
                    continue
                }
            }
            
            
            var anchorSpans:[Element] = []
            if isAnchorId {
                // When the duplicate id is itself an anchor span id, merge the duplicate anchor spans.
                // If any are nested inside another same-id span, strip their attrs and don't treat them as movers.
                for e in group {
                    if e.parent() == nil { continue }
                    if let pe = e.parent() , pe.tagName() == "span", hasAttrId(pe) {
                        let pid = try cachedId(pe)
                        if pid == id {
                            try clearupDupAttrs(e)
                            continue
                        }
                    }
                    anchorSpans.append(e)
                }
            } else {
                anchorSpans = anchorSpansByInnerId[id] ?? []
            }
            if anchorSpans.isEmpty { continue }

            let merged = Element(Tag("span"), "")
            for a in (group[0].getAttributes() ?? Attributes()).asList() {
                try merged.attr(a.getKey(), a.getValue())
            }
            
            // Insert the merged wrapper before/after the first relevant anchor span, respecting earlier processed wrappers.
            let firstAnchorSpan = anchorSpans[0]
            var anchor: Element = firstAnchorSpan
            
            var placeAfter = false
            var p = firstAnchorSpan.parent()
            while let parent = p {
                if parent.tagName() == "span", hasAttrId(parent) {
                    let pid = try cachedId(parent)
                    if processedIds.contains(pid), pid != id {
                        anchor = parent
                        placeAfter = true
                        break
                    }
                }
                p = parent.parent()
            }
            if placeAfter {
                try _ = anchor.after(merged)
            } else {
                try anchor.before(merged)
            }
            
            for anchorSpan in anchorSpans {
                // Within each anchor span: unwrap all inner spans with this id, then (if not nested) move the anchor span into merged and absorb trailing same-id siblings.
                if anchorSpan.parent() == nil { continue }
                
                if !isAnchorId {
                    let sid = try cachedId(anchorSpan)
                    let inners = bySentence[sid] ?? []
                    for inner in inners {
                        if inner.parent() == nil { continue }
                        try clearupDupAttrs(inner)
                    }
                } else {
                    // The moved anchor spans must lose the duplicate id; merged keeps it.
                    try clearupDupAttrs(anchorSpan)
                }
                
                var trailingNodes: [Node] = []
                var sib = anchorSpan.nextSibling()
                while let n = sib {
                    if let e = n as? Element {
                        if e.tagName() == "span", hasAttrId(e) {
                            if (try cachedId(e)) == id {
                                trailingNodes.append(e)
                                sib = e.nextSibling()
                                continue
                            }
                        }
                        if e.tagName() == "br" {
                            trailingNodes.append(e)
                            sib = e.nextSibling()
                            continue
                        }
                    }
                    if isWhitespaceTextNode(n) {
                        trailingNodes.append(n)
                        sib = n.nextSibling()
                        continue
                    }
                    break
                }
                
                try merged.appendChild(anchorSpan)
                for n in trailingNodes {
                    if let e = n as? Element, e.tagName() == "span", hasAttrId(e) {
                        if (try cachedId(e)) == id {
                            try clearupDupAttrs(e)
                        }
                    }
                    try merged.appendChild(n)
                }
            }
            
            processedIds.insert(id)
        }
        
        func clearupDupAttrs(_ e:Element ) throws {
            let keepKey = XHTMLTagger.dataSpaceAfterAttrName

            let keys = (e.getAttributes() ?? Attributes()).asList().map { $0.getKey() }
            for k in keys where k != keepKey {
                if k == "id" {
                    removeCachedId( e )
                }
                try e.removeAttr(k)
            }
            try e.attr( XHTMLTagger.dataDicardableWrapper, "1" )
        }
        
        func isWhitespaceTextNode(_ n: Node) -> Bool {
            guard let t = n as? TextNode else { return false }
            return t.getWholeText().trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        
        func blockOwnerTag(_ e: Element) -> String? {
            var p = e.parent()
            while let pe = p {
                let t = pe.tagName()
                if t == "p" || t == "figure" {
                    return t
                }
                p = pe.parent()
            }
            return nil
        }
        
        func keeperRank(_ e: Element) -> Int {
            switch blockOwnerTag(e) {
                case "p": return 0
                case "figure": return 1
                default: return 2
            }
        }

    }
}
 
/*

fileprivate let blockBoundarySentinel = "\u{0000}BLOCK_BOUNDARY\u{0000}"

extension XHTMLTagger {
    /*
     * Fixes duplicate span ids by collapsing repeated <span id="..."> wrappers into a single canonical wrapper per id. These dups can be created by the tagging when wrapping sentences containing or within othe spans. For each duplicated id, it unwraps all inner occurrences inside sentence spans, then moves the affected sentence spans (plus any immediate same-id sibling spans like <span id="..."><br/></span>) under the canonical wrapper to preserve reading order while eliminating duplicate ids.
     */
    func mergeDupSpans(in doc: Document, chapterId:String) throws {
        let anchorSpanPfx = chapterId
        
        // Collect all spans-with-id once, grouped by id, and keep ids in first-seen document order.
        let allWithId = try doc.select("span[id]").array()
        var byId = [String: [Element]]()
        for s in allWithId {
            byId[try s.attr("id"), default: []].append(s)
        }
        
        var orderedIds: [String] = []
        var seen = Set<String>()
        for s in allWithId {
            let id = try s.attr("id")
            if (byId[id]?.count ?? 0) > 1 && !seen.contains(id) {
                orderedIds.append(id)
                seen.insert(id)
            }
        }
        // Find sentence spans in document order, then index inner spans by (innerId -> sentenceSpanId -> [Element]).
        //let sentenceSpansInDocOrder = try doc.select("span[id*=sentence]").array()
        let sentenceSpansInDocOrder = try doc.select("span[id*=\(chapterId)]").array()
        let byIdBySentenceSpan: [String: [String: [Element]]] = try sentenceSpansInDocOrder.reduce(into: [:]) { acc, sentenceSpan in
            let sentenceSpanId = try sentenceSpan.attr("id")
            for inner in try sentenceSpan.select("span[id]").array() {
                let innerId = try inner.attr("id")
                acc[innerId, default: [:]][sentenceSpanId, default: []].append(inner)
            }
        }
        
        // Track which ids we've already merged so nested/overlapping merges place wrappers consistently.
        var processedIds = Set<String>()
        
        for id in orderedIds {
            // For each duplicated id: gather the sentence spans that contain it (in order) and create the merged wrapper.
            
            guard let group = byId[id], !group.isEmpty else { continue }
            //let group = try doc.select("span[id=\"\(id)\"]").array().filter { $0.parent() != nil }
            guard group.count > 1 else { continue }
            
            
            func blockOwnerTag(_ e: Element) -> String? {
                var p = e.parent()
                while let pe = p  {
                    let t = pe.tagName()
                    if t == "p" || t == "figure" { return t }
                    p = pe.parent()
                }
                return nil
            }
            
            func keeperRank(_ e: Element) -> Int {
                switch blockOwnerTag(e) {
                    case "p": return 0
                    case "figure": return 1
                    default: return 2
                }
            }
            let isAnchorId = id.hasPrefix(anchorSpanPfx)
            
                        // If the duplicated id is itself a sentence span id (e.g. appears once on an <img> wrapper in <figure>
                        // and once on the real poem sentence span in <p>), do NOT merge across block containers.
                        // Keep the <p> occurrence and strip the id off the others.
            if isAnchorId {
                let live = group.filter { $0.parent() != nil }
                if live.count > 1 {
                    var keep: Element? = nil
                    var keepIdx = Int.max
                    var keepRank = Int.max
                    for (idx, e) in live.enumerated() {
                        let r = keeperRank(e)
                        if r < keepRank || (r == keepRank && idx < keepIdx) {
                            keep = e
                            keepIdx = idx
                            keepRank = r
                        }
                    }
                    if let keep {
                        for e in live where e !== keep {
                            try clearupDupAttrs(e)
                        }
                        processedIds.insert(id)
                    }
                }
                continue
            }
                        guard let bySentence = byIdBySentenceSpan[id] else { continue }
            
                    // Duplicate word ids must be merged in-place (never hoist out of the sentence).
            if id.contains("-word") {
                let elems = group.filter { $0.parent() != nil }
                if elems.count > 1 {
                    let first = elems[0]
                    for e in elems.dropFirst() {
                        let eHadSpaceAfter = e.hasAttr(XHTMLTagger.dataSpaceAfterAttrName)
                        
                        while e.childNodeSize() > 0 {
                            let n = e.childNode(0)
                            try first.appendChild(n)
                        }
                        if eHadSpaceAfter && !first.hasAttr(XHTMLTagger.dataSpaceAfterAttrName) {
                            try first.attr(XHTMLTagger.dataSpaceAfterAttrName, "1")
                        }
                        
                        let parent = e.parent()
                        try e.remove()
                        if let p = parent, p.tagName() == "span", p.childNodeSize() == 0 {
                            try p.remove()
                        }
                        //try clearupDupAttrs(e)
                    }
                }
                continue
            }
            
            /*
            // 1) First try: merge duplicates that are siblings under the same parent (in-place).
            // This fixes runs like kobo.2.4/kobo.3.1 inside a sentence without hoisting.
            do {
                let live = group.filter { $0.parent() != nil }
                var byParent: [ObjectIdentifier: [Element]] = [:]

                for e in live {
                    guard let p = e.parent() else { continue }
                    byParent[ObjectIdentifier(p), default: []].append(e)
                }

                var mergedAny = false

                for (_, elems) in byParent {
                    guard elems.count > 1 else { continue }
                    
                    // Only merge in-place if the dup spans form a contiguous sibling run (ignoring whitespace text).
                    // If sentence spans / other elements sit between them, merging here will pull <br/> etc leftward.
                    let shouldSkipInPlaceMerge: Bool = {
                        guard let parent = elems[0].parent() else { return true }
                        let siblings = parent.getChildNodes()
                        
                        func indexOf(_ target: Element) -> Int? {
                            for (i, n) in siblings.enumerated() {
                                if let e = n as? Element, e === target { return i }
                            }
                            return nil
                        }
                        
                        let idxs = elems.compactMap(indexOf).sorted()
                        guard idxs.count == elems.count, let lo = idxs.first, let hi = idxs.last else { return true }
                        
                        for i in (lo + 1)..<hi {
                            let n = siblings[i]
                            if let tn = n as? TextNode {
                                if !tn.getWholeText().trimmed().isEmpty { return true }
                                continue
                            }
                            guard let e = n as? Element else { return true }
                            if e.hasAttr(XHTMLTagger.dataSpaceAfterAttrName) {
                                return true
                            }
                            if e.tagName() == "span", e.hasAttr("id"), ((try? e.attr("id")) == id) { continue }
                            return true
                        }
                        return false
                    }()
                    if shouldSkipInPlaceMerge { continue }
                    continue
                    let first = elems[0]
                    for e in elems.dropFirst() {
                        while e.childNodeSize() > 0 {
                            try first.appendChild(e.childNode(0))
                        }
                        let parent = e.parent()
                        try e.remove()
                        if let p = parent, p.tagName() == "span", p.childNodeSize() == 0 {
                            try p.remove()
                        }
                    }
                    mergedAny = true
                }

                if mergedAny {
                    // If we fully resolved the dup id, we're done.
                    let remaining = try doc.select("span[id=\"\(id)\"]").array().filter { $0.parent() != nil }
                    if remaining.count <= 1 { continue }
                }
            }*/
            

            let sentenceSpans:[Element] = try sentenceSpansInDocOrder.compactMap { sentenceSpan in
                let sid = try sentenceSpan.attr("id")
                guard bySentence[sid] != nil else {
                    return nil
                }
                return sentenceSpan
            }
            
            
            if sentenceSpans.isEmpty { continue }
            
            let merged = Element(Tag("span"), "")
            for a in (group[0].getAttributes() ?? Attributes()).asList() {
                try merged.attr(a.getKey(), a.getValue())
            }
            
            // Insert the merged wrapper before/after the first relevant sentence span, respecting earlier processed wrappers.
            let firstSentenceSpan = sentenceSpans[0]
            var anchor: Element = firstSentenceSpan
            
            var placeAfter = false
            var p = firstSentenceSpan.parent()
            while let parent = p {
                if parent.tagName() == "span", parent.hasAttr("id") {
                    let pid = try parent.attr("id")
                    if processedIds.contains(pid), pid != id {
                        anchor = parent
                        placeAfter = true
                        break
                    }
                }
                p = parent.parent()
            }
            if placeAfter {
                try _ = anchor.after(merged)
            } else {
                try anchor.before(merged)
            }
            
            for sentenceSpan in sentenceSpans {
                // Within each sentence span: unwrap all inner spans with this id, then (if not nested) move the sentence span into merged and absorb trailing same-id siblings.
                
                /*
                var q = sentenceSpan.parent()
                while let parent = q {
                    if parent.tagName() == "span", parent.hasAttr("id") {
                        let pid = try parent.attr("id")
                        if processedIds.contains(pid), pid != id { insidePrev = true; break }
                    }
                    q = parent.parent()
                }*/
                
                let sid = try sentenceSpan.attr("id")
                let inners = bySentence[sid] ?? []
                for inner in inners {
                    if inner.parent() == nil { continue }
                    
                    /*
                    let innerHadSpaceAfter = inner.hasAttr(XHTMLTagger.dataSpaceAfterAttrName)

                    while inner.childNodeSize() > 0 {
                        let n = inner.childNode(0)
                        /*
                        if insidePrev {
                            try merged.appendChild(n)
                        } else {
                            try inner.before(n)
                        }*/
                        try inner.before(n)
                    }
                    try inner.remove()
                     
                     if innerHadSpaceAfter && !sentenceSpan.hasAttr(XHTMLTagger.dataSpaceAfterAttrName) {
                         try sentenceSpan.attr(XHTMLTagger.dataSpaceAfterAttrName, "1")
                     }
                     */
                    //try inner.removeAttr("id")
                    try clearupDupAttrs(inner)
                }
                
                var trailingSameIdSiblings: [Element] = []
                
                var sib = sentenceSpan.nextSibling()
                while let e = sib as? Element {
                    if e.tagName() == "span" && e.hasAttr("id") {
                        if (try e.attr("id")) == id {
                            trailingSameIdSiblings.append(e)
                            sib = e.nextSibling()
                            continue
                        }
                    }
                    break
                }
                try merged.appendChild(sentenceSpan)
                for e in trailingSameIdSiblings {
                    /*
                     let eHadSpaceAfter = e.hasAttr(XHTMLTagger.dataSpaceAfterAttrName)
                     
                     while e.childNodeSize() > 0 {
                     let n = e.childNode(0)
                     try merged.appendChild(n)
                     }
                     try e.remove()
                     if eHadSpaceAfter && !merged.hasAttr(XHTMLTagger.dataSpaceAfterAttrName) {
                     try merged.attr(XHTMLTagger.dataSpaceAfterAttrName, "1")
                     }*/
                    //try e.removeAttr("id")
                    try clearupDupAttrs(e)
                    try merged.appendChild(e)
                }
            }
            
            processedIds.insert(id)
        }
    }
    
    func clearupDupAttrs(_ e:Element ) throws {
        let keepKey = XHTMLTagger.dataSpaceAfterAttrName

        let keys = (e.getAttributes() ?? Attributes()).asList().map { $0.getKey() }
        for k in keys where k != keepKey {
            try e.removeAttr(k)
        }
        try e.attr( XHTMLTagger.dataDicardableWrapper, "1" )
    }
}
*/
