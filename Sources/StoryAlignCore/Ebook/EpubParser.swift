//
// EpubParser.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import ZIPFoundation
import NaturalLanguage



public struct EpubParser : SessionConfigurable {
    public var sessionConfig: SessionConfig

    public init(sessionConfig:SessionConfig) {
        self.sessionConfig = sessionConfig
    }
    
    public func parse(url epubURL: URL ) async throws -> EpubDocument {
        let fileManager = FileManager.default
        let tempDir = sessionConfig.sessionDir.appendingPathComponent(UUID().uuidString)
        try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)
        try fileManager.unzipItem(at: epubURL, to: tempDir)
        
        let containerPath = tempDir.appendingPathComponent("META-INF/container.xml")
        let containerData = try Data(contentsOf: containerPath)
        let container = try parseContainer(from: containerData)
        
        let opfFullURL = tempDir.appendingPathComponent(container.opfPath)
        let opfData = try Data(contentsOf: opfFullURL)
        let metadata = try parseMetaInfo(from: opfData)
        let spine = try parseSpine(from: opfData)
        
        let opfManifestItems = try parseManifest(from: opfData)
        
        var docResources:Set<URL> = []
        
        let nav:EpubNav? = try? {
            let navHref = opfManifestItems.filter { $0.properties?.contains("nav") == true }.first?.href
            guard let navHref else {
                return nil
            }
            let baseUrl = opfFullURL.deletingLastPathComponent()
            let navUrl = baseUrl.appendingPathComponent(navHref)
            var nav = try parseNav( from:navUrl )
            nav?.href = navHref
            return nav

        }() ?? nil
        
        let ncx:Epub2Ncx? = metadata.isEpub2 ? try? parseNcx( from:opfFullURL, parsedManifestItems: opfManifestItems, spine: spine ) : nil
        
        let tocDict = nav?.tocDict ?? ncx?.tocDict ?? [:]
        
        let spineItemsByIdRef = spine.items.reduce(into: [String:EpubSpineItem]()) { result, item in
            result[item.idref] = item
        }
        
        let manifest = try opfManifestItems.enumerated().compactMap { (index,opfManifestItem) -> EpubManifestItem? in
            let navDir = URL(filePath: nav?.href ?? "").deletingLastPathComponent().path()

            let itemName = {
                if let name = tocDict[opfManifestItem.href] {
                    return name
                }
                let hrefUrl = URL(filePath: opfManifestItem.href)
                if hrefUrl.deletingLastPathComponent().path() == navDir {
                    if let name = tocDict[hrefUrl.lastPathComponent] {
                        return name
                    }
                }
                return opfManifestItem.id
            }()

            guard let url = URL( string:opfManifestItem.href, relativeTo: opfFullURL.deletingLastPathComponent() ) else {
                throw StoryAlignError("Cannot find manifest item content" )
            }
            defer {
                let progressName = String(itemName.prefix(32))
                sessionConfig.progressUpdater?.updateProgress(for: .epub, msgPrefix: "Processing '\(progressName)'", increment: 1, total: opfManifestItems.count, unit:.none)
            }
            //item.filePath = url
            if opfManifestItem.mediaType != EpubMediaTypes.xhtmlXml {
                //if !spine.contains(manifestItemId: opfManifestItem.id) {
                logger.log( .info, "Ignoring nonXhtmlItem in manifest: \(opfManifestItem.id)")
                return nil
            }

            logger.log(.info, "Parsing manifest item \(opfManifestItem.id)")
            let xmlData = try Data(contentsOf: url)
            let xmlText = String(data: xmlData, encoding: .utf8) ?? ""
            //item.xmlData = xmlData
            let (itemText, itemHasScript, itemResources) = try parseText(from:xmlData )
            
            let itemResourceUrls = itemResources.map {
                url.deletingLastPathComponent().appendingPathComponent($0)
            }
            docResources.formUnion(itemResourceUrls)
            
            let xhtmlSentences = try XHTMLTagger(sessionConfig: sessionConfig).getXHtmlSentences(from: xmlText)

            let spineItemIndex = spineItemsByIdRef[opfManifestItem.id]?.index  ?? -1
            //guard let spineItem = spindItemsByIdRef[opfManifestItem.id] else {
            //throw StoryAlignError("Cannot find spine item for \(opfManifestItem.id)")
            //}
            //item.spineItemIndex = spineItem.index

            let manifestItem = EpubManifestItem(
                id: opfManifestItem.id,
                href: opfManifestItem.href,
                mediaType: opfManifestItem.mediaType,
                properties: opfManifestItem.properties,
                spineItemIndex: spineItemIndex,
                text: itemText,
                xmlData: xmlData,
                hasScript: itemHasScript,
                xhtmlSentences: xhtmlSentences,
                name: itemName,
                filePath: url)

            return manifestItem
        }

        
        let guide = try parseGuide(from: opfData)
        
        let epub = try EpubDocument(opfPath: container.opfPath, opfXmlData: opfData, metaInfo: metadata, unzippedURL: tempDir, guide: guide, manifest: manifest, spine: spine, nav:nav, ncx:ncx, resources: Array(docResources))
        if !epub.isEpub2 && ((epub.nav?.bodymatterHrefs.isEmpty) ?? true) {
            if sessionConfig.startChapter == nil {
                logger.log(.warn, "EPUB is missing a 'bodymatter' marker (commonly recommended in EPUB3). If early alignment looks wrong, try configuring a start chapter.")
            }
        }
        return epub
    }
}


////////////////////////////////////////
// MARK: Container Parser
//
fileprivate extension EpubParser {
    func parseContainer( from containerData: Data ) throws -> EpubContainer {
        let parser = XMLParser(data: containerData)
        let containerDelegate = ContainerXMLParserDelegate()
        parser.delegate = containerDelegate
        guard parser.parse() else {
            throw StoryAlignError( "Failed to parse container" )
        }
        if containerDelegate.container.opfPath.isEmpty {
            throw StoryAlignError( "Missing opfPath in container" )
        }
        return containerDelegate.container
    }
    
    
    class ContainerXMLParserDelegate: NSObject, XMLParserDelegate {
        var container:EpubContainer = EpubContainer()
        
        func parser(_ parser: XMLParser, didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String : String] = [:]) {
            if elementName == "rootfile", let fullPath = attributeDict["full-path"] {
                container.opfPath = fullPath
            }
        }
    }
}


////////////////////////////////////////
// MARK: Meta Info Parser
//
fileprivate extension EpubParser {
    func parseMetaInfo(from opfData:Data) throws -> EpubMetaInfo {
        let parser = XMLParser(data: opfData)
        let delegate = OPFMetaInfoParserDelegate()
            parser.delegate = delegate
        guard parser.parse() else {
            if let err = delegate.error {
                throw err
            }
            throw NSError(domain: "MetaInfoParsing", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse meta info."])
        }
        return delegate.metaInfo
    }
        
    class OPFMetaInfoParserDelegate: NSObject, XMLParserDelegate {
        var metaInfo:EpubMetaInfo = EpubMetaInfo()
        var error: Error? = nil
        
        private var currentElement = ""
        private var foundCharacters = ""
        
        func parser(_ parser: XMLParser, didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String : String] = [:]) {
            currentElement = elementName
            foundCharacters = ""
            
            if elementName.lowercased() == "package" {
                metaInfo.version = attributeDict["version"]
            }
            if elementName == "dc:contributor" {
                if let id = attributeDict["id"] {
                    if id.starts(with: "storyalign-contributor") {
                        error = StoryAlignError( "It looks as those this epub has already been aligned by storyalign. Please use a different epub file." )
                        parser.abortParsing()
                        return
                    }
                }
            }
            if elementName == "meta" {
                if let property = attributeDict["property"] {
                    if property.starts(with: "storyteller") {
                        error = StoryAlignError( "It looks as those this epub has already been aligned by storyteller-platform. Please use a different epub file." )
                        parser.abortParsing()
                    }
                }
            }
        }
        
        func parser(_ parser: XMLParser, foundCharacters string: String) {
            foundCharacters += string
        }
        
        func parser(_ parser: XMLParser, didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            let trimmed = foundCharacters.trimmed()
            switch elementName {
                case "dc:identifier":
                    metaInfo.identifier = trimmed
                case "dc:title":
                    metaInfo.title = trimmed
                case "dc:creator":
                    metaInfo.creator = trimmed
                case "dc:language":
                    metaInfo.language = trimmed
                case "dc:publisher":
                    metaInfo.publisher = trimmed
                case "dc:date":
                    metaInfo.date = trimmed
                case "dc:subject":
                    metaInfo.subject = trimmed
                default:
                    break
            }
        }
    }
}

////////////////////////////////////////
// MARK: Manifest Parser
//
struct OpfManifestItem {
    let id:String
    let href: String
    let mediaType: String?
    let properties: [String]?
}


fileprivate extension EpubParser {
    func parseManifest(from opfData: Data) throws -> [OpfManifestItem] {
        let parser = XMLParser(data: opfData)
        let delegate = ManifestParserDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw NSError(domain: "ManifestParsing", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse manifest."])
        }
        return delegate.manifestItems
    }
    
    
    class ManifestParserDelegate: NSObject, XMLParserDelegate {
        var manifestItems = [OpfManifestItem]()
        private var inManifest = false
        
        func parser(_ parser: XMLParser,
                    didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String : String] = [:]) {
            
            if elementName == "manifest" {
                inManifest = true
                return
            }
            
            if inManifest && elementName == "item" {
                if let id = attributeDict["id"], let href = attributeDict["href"] {
                    let mediaType = attributeDict["media-type"]
                    let props = attributeDict["properties"]?.split(separator: " ").map { String($0) }
                    manifestItems.append(OpfManifestItem(id: id, href: href, mediaType: mediaType, properties: props))
                }
            }
        }
        
        func parser(_ parser: XMLParser,
                    didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            if elementName == "manifest" {
                inManifest = false
            }
        }
    }
}

////////////////////////////////////////
// MARK: Guide Parser
//
extension EpubParser {
    func parseGuide(from opfData: Data) throws -> [EpubGuideItem] {
        let parser = XMLParser(data: opfData)
        let delegate = GuideParserDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw NSError(domain: "GuideParsing", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse guide."])
        }
        return delegate.guideItems
    }
    
    class GuideParserDelegate: NSObject, XMLParserDelegate {
        var guideItems = [EpubGuideItem]()
        private var inGuide = false
        
        func parser(_ parser: XMLParser,
                    didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String : String] = [:]) {

            if elementName == "guide" {
                inGuide = true
                return
            }
            if inGuide && elementName == "reference" {
                if let type = attributeDict["type"], let href = attributeDict["href"] {
                    let title = attributeDict["title"]
                    guideItems.append(EpubGuideItem(type: type, title: title, href: href))
                }
            }
        }
        
        func parser(_ parser: XMLParser,
                    didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            if elementName == "guide" {
                inGuide = false
            }
        }
    }
}



////////////////////////////////////////
// MARK: Spine Parser
//
fileprivate extension EpubParser {
    func parseSpine(from opfData: Data) throws -> EpubSpine {
        let parser = XMLParser(data: opfData)
        let delegate = SpineParserDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw NSError(domain: "Spine Parsing", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse spine."])
        }
        let spine = EpubSpine(toc: delegate.toc, items: delegate.spineItems )
        return spine
    }
    
    
    class SpineParserDelegate: NSObject, XMLParserDelegate {
        var toc:String = ""
        var spineItems:[EpubSpineItem] = []
        var index:Int = 0
        private var inSpine = false
        
        func parser(_ parser: XMLParser,
                    didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String : String] = [:]) {
            
            if elementName == "spine" {
                if let tocID = attributeDict["toc"] {
                    toc = tocID
                }
                inSpine = true
                return
            }
            
            if inSpine && elementName == "itemref" {
                let id = attributeDict["id"]
                guard let idref = attributeDict["idref"] else {
                    return
                }
                let spineItem = EpubSpineItem(idref: idref, id: id, index: index)
                index += 1
                spineItems.append(spineItem)
            }
        }
        
        func parser(_ parser: XMLParser,
                    didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            if elementName == "spine" {
                inSpine = false
            }
        }
    }
}





extension EpubParser {
    func parseText(from xmlData:Data) throws -> (String,Bool,Set<String>) {
        return try Self.parseText(from: xmlData)
    }

    
    static func parseText(from xmlData:Data) throws -> (String,Bool,Set<String>) {
        let parser = XMLParser(data: xmlData)
        let delegate = XmlTextParserDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw StoryAlignError( "Parsing text from xml failed" )
        }
        return (delegate.extractedText, delegate.hasScript, delegate.resources)
    }
    
    
    class XmlTextParserDelegate: NSObject, XMLParserDelegate {
        var text = String()
        var hasScript:Bool = false
        private var inBody = false
        var resources:Set<String> = []
        
        var extractedText = ""
          
        let blockElements: Set<String> = ["p", "br", "div", "li", "tr", "h1", "h2", "h3", "h4", "h5", "h6", "ul", "ol"]
          
        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if inBody {
                extractedText += string
            }
        }
        
        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
            if elementName == "script" {
                if let src = attributeDict["src"] {
                    resources.insert(src)
                }
                hasScript = true
            }
            if elementName == "link" {
                if let href = attributeDict["href"] {
                    resources.insert(href)
                }
                inBody = true
            }
            if elementName == "body" {
                inBody = true
            }
        }
          
        func parser(_ parser: XMLParser,
                    didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            if blockElements.contains(elementName.lowercased()),
               !extractedText.hasSuffix("\n") {
                extractedText.append("\n")
            }
            if elementName == "body" {
                inBody = false
            }
        }
    }
}


////////////////////////////////////////
// MARK: Nav Parser
//
fileprivate extension EpubParser {
    func parseNav(from navUrl:URL) throws -> EpubNav? {
        let navData = try Data(contentsOf: navUrl)
        let parser = XMLParser(data: navData)
        let delegate = NavParserDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw StoryAlignError( "Failed to parse nav." )
        }
        return delegate.nav
    }
    
    class NavParserDelegate: NSObject, XMLParserDelegate {
        var nav = EpubNav()
        private var inLandmarks = false
        private var inToc = false
        private var tocEntries: [EpubTocEntry] = []
        private var foundCharacters = ""
        private var curHref = ""
        
        func parser(_ parser: XMLParser,
                    didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String : String] = [:]) {


            if elementName == "nav" && !inLandmarks && !inToc {
                guard let epubtype = attributeDict["epub:type"] else {
                    return
                }
                if epubtype == "landmarks" {
                    inLandmarks = true
                    return
                }
                if epubtype == "toc" {
                    inToc = true
                    return
                }
            }
            if elementName == "a" {
                foundCharacters = ""
                curHref = ""
                
                guard let href = attributeDict["href"] else {
                    return
                }
                
                if inLandmarks {
                    guard let epubtype = attributeDict["epub:type"] else {
                        return
                    }

                    let epubtypeWords = epubtype.split(separator: " ").filter { !$0.isEmpty }
                    if epubtypeWords.first == "bodymatter" {
                        nav.bodymatterHrefs.append( href )
                    }
                    if epubtypeWords.first == "backmatter"  {
                        nav.backmatterHrefs.append(href)
                    }
                    return
                }
                if inToc {
                    curHref = href
                }
            }
            if elementName == "script" {
                nav.hasScript = true
            }
        }
        
        func parser(_ parser: XMLParser,
                    didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            if elementName == "nav" {
                inLandmarks = false
                inToc = false
            }
            if elementName == "a" {
                if curHref.isEmpty {
                    return
                }
                if foundCharacters.trimmed().isEmpty {
                    return
                }
                let tocEntry = EpubTocEntry(href: curHref, title: foundCharacters)
                tocEntries.append(tocEntry)
            }
        }
        
        func parser(_ parser: XMLParser, foundCharacters string: String) {
            foundCharacters += string
        }
        
        func parserDidEndDocument(_ parser: XMLParser) {
            nav.toc.append(contentsOf: tocEntries)
        }
    }
}


public struct Epub2Ncx : Codable, Sendable {
    let docTitle: String
    let navPoints: [NcxNavPoint]
    let ncxHref: String
    let ncxId: String
    
    var tocDict:[String:String] {
        let toc:[EpubTocEntry] = navPoints.compactMap { navPoint in
            guard let src = navPoint.src else { return nil }
            return EpubTocEntry(href: src , title: navPoint.label)
        }
        return toc.reduce(into: [:]) { result, entry in
            result[entry.href.removingFragment()] = entry.title
        }
    }
}

public struct NcxNavPoint : Codable, Sendable {
    public var label: String
    public var src: String?
    public var children: [NcxNavPoint]
    public init(label: String = "", src: String? = nil, children: [NcxNavPoint] = []) {
        self.label = label
        self.src = src
        self.children = children
    }
}

extension EpubParser {
    func parseNcx(from opfURL:URL, parsedManifestItems: [OpfManifestItem], spine:EpubSpine) throws -> Epub2Ncx? {
        let ncxItem:OpfManifestItem? = {
            if !spine.toc.isEmpty {
                if let item = parsedManifestItems.first(where:({ $0.id == spine.toc })) {
                    return item
                }
            }
            return parsedManifestItems.first(where: ({ $0.mediaType == "application/x-dtbncx+xml" }))
        }()

        guard let ncxItem else {
            return nil
        }

        let ncx = try parseNcx( from:opfURL, ncxManifestItem: ncxItem )
        return ncx
    }

    
    func parseNcx(from opfURL:URL, ncxManifestItem ncx:OpfManifestItem) throws -> Epub2Ncx {
        let baseUrl = opfURL.deletingLastPathComponent()
        let ncxUrl = baseUrl.appendingPathComponent(ncx.href)
        let navData = try Data(contentsOf: ncxUrl)
        let (docTitle, navPoints ) = try parseNcx(from: navData)
        return Epub2Ncx( docTitle: docTitle, navPoints: navPoints, ncxHref: ncx.href, ncxId: ncx.id )
    }
    
    func parseNcx(from navData:Data) throws -> (docTitle:String, navPoints:[NcxNavPoint]) {
        let parser = XMLParser(data: navData)
        let delegate = NcxParseDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw StoryAlignError( "Failed to parse ncx." )
        }
        return (delegate.docTitle, delegate.navPoints)
    }

    
    class NcxParseDelegate: NSObject, XMLParserDelegate {
        var navPoints: [NcxNavPoint] = []
        var docTitle:String = ""

        private var textBuf = ""
        private var inDocTitle = false
        private var inNavLabel = false
        private var inText = false
        private var stack: [NcxNavPoint] = []

        
        
        private func localName(_ raw: String) -> String {
            if let i = raw.lastIndex(of: ":") { return String(raw[raw.index(after: i)...]) }
            return raw
        }
        
        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
            let n = localName(qName ?? elementName)
            textBuf = ""
            
            if n == "navPoint" {
                stack.append(NcxNavPoint())
                return
            }
            
            if n == "docTitle" {
                inDocTitle = true
                return
            }
            
            if n == "navLabel" {
                inNavLabel = true
                return
            }
            
            if n == "text" {
                inText = true
                return
            }
            
            if n == "content" {
                guard var cur = stack.popLast() else { return }
                cur.src = attributeDict["src"]
                stack.append(cur)
                return
            }
        }
        
        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if inText { textBuf += string }
        }
        
        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
            let n = localName(qName ?? elementName)
            
            if n == "text" {
                let t = textBuf.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty {
                    if inDocTitle {
                        if docTitle.isEmpty { docTitle = t }
                    } else if inNavLabel {
                        if var cur = stack.popLast() {
                            if cur.label.isEmpty { cur.label = t }
                            stack.append(cur)
                        }
                    }
                }
                inText = false
                textBuf = ""
                return
            }
            
            if n == "navLabel" {
                inNavLabel = false
                return
            }
            
            if n == "docTitle" {
                inDocTitle = false
                return
            }
            
            if n == "navPoint" {
                guard let finished = stack.popLast() else { return }
                if stack.isEmpty {
                    navPoints.append(finished)
                    return
                }
                var parent = stack.removeLast()
                parent.children.append(finished)
                stack.append(parent)
                return
            }
        }
    }
}
