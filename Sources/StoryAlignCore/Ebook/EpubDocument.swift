//
//  EpubTocEntry.swift
//  StoryAlign
//
//  Created by Rich Waters on 10/17/25.
//

import Foundation


struct EpubMediaTypes {
    static let xhtmlXml = "application/xhtml+xml"
    
    static let mediaTypeForExtension: [String: String] = [
        "xhtml": xhtmlXml,
        "html": xhtmlXml,
        "htm": xhtmlXml,
        
        "ncx": "application/x-dtbncx+xml",
        "opf": "application/oebps-package+xml",
        
        "css": "text/css",
        "js": "text/javascript",
        
        "svg": "image/svg+xml",
        "jpg": "image/jpeg",
        "jpeg": "image/jpeg",
        "png": "image/png",
        "gif": "image/gif",
        "webp": "image/webp",
        
        "mp3": "audio/mpeg",
        "m4a": "audio/mp4",
        "aac": "audio/aac",
        "oga": "audio/ogg",
        "ogg": "audio/ogg",
        "wav": "audio/wav",
        
        "mp4": "video/mp4",
        "m4v": "video/mp4",
        "webm": "video/webm",
        
        "smil": "application/smil+xml",
        
        "ttf": "font/ttf",
        "otf": "font/otf",
        "woff": "font/woff",
        "woff2": "font/woff2",
        
        "xml": "application/xml"
    ]
}


public struct EpubDocument : Codable, Sendable {
    let opfPath: String
    let opfXmlData: Data
    let metaInfo: EpubMetaInfo
    let unzippedURL: URL
    let guide:[EpubGuideItem]
    public let manifest: [EpubManifestItem]
    let spine:EpubSpine
    var nav:EpubNav? = nil
    var ncx:Epub2Ncx? = nil
    var resources:[URL]

    public var isEpub2:Bool { metaInfo.isEpub2 }
    
    public var opfURL: URL {
        return unzippedURL.appendingPathComponent(opfPath)
    }

    init(opfPath:String, opfXmlData: Data, metaInfo: EpubMetaInfo, unzippedURL: URL, guide: [EpubGuideItem], manifest: [EpubManifestItem], spine: EpubSpine, nav:EpubNav?, ncx:Epub2Ncx?, resources:[URL] ) throws {
        self.opfPath = opfPath
        self.opfXmlData = opfXmlData
        self.metaInfo = metaInfo
        self.unzippedURL = unzippedURL
        self.guide = guide
        self.manifest = manifest
        self.spine = spine
        self.nav = nav
        self.ncx = ncx
        self.resources = resources
    }
    
    public var ncxURL: URL? {
        guard let ncx else {
            return nil
        }
        return opfURL.deletingLastPathComponent().appendingPathComponent(ncx.ncxHref)
    }
    public var navUrl: URL {
        let href = nav?.href ?? AssetPaths.nav
        return opfURL.deletingLastPathComponent().appendingPathComponent(href)
    }
}

extension EpubDocument {
    var spineOrderedManifest:[EpubManifestItem] {
        manifest.filter { $0.spineItemIndex >= 0 }
            .sorted { $0.spineItemIndex < $1.spineItemIndex }
    }
}

public struct EpubManifestItem : Codable, Sendable {
    public let id: String
    let href: String
    let mediaType: String?
    let properties: [String]?
    public let spineItemIndex:Int
    let text:String?
    let xmlData:Data?
    let hasScript:Bool?
    var xhtmlSentences:[String]
    public let name:String?
    let filePath:URL?

    var startTxt:String {
        String(self.text?.prefix(128) ?? "")
    }
    var endTxt:String {
        String(self.text?.suffix(128) ?? "")
    }
    
    var xmlText:String {
        guard let xmlData else {
            return ""
        }
        return String(data:xmlData, encoding:.utf8) ?? ""
    }
    
    public var nameOrId : String {
        name ?? id
    }
}

struct EpubGuideItem : Codable {
    let type: String
    let title: String?
    let href: String
}

extension [EpubGuideItem] {
    var itemsByType: [String: [EpubGuideItem]] {
        Dictionary(grouping: self, by: \.type)
    }
}


struct EpubSpine : Codable {
    let toc:String
    let items:[EpubSpineItem]
    
    func contains( manifestItemId:String ) -> Bool {
        return items.first { $0.idref == manifestItemId } != nil
    }
}
struct EpubSpineItem : Codable {
    let idref:String
    let id:String?
    let index:Int
}

struct EpubTocEntry:Codable {
    var href:String
    var title:String
}

struct EpubNav : Codable {
    var href:String = ""
    var bodymatterHrefs:[String] = []
    var backmatterHrefs:[String] = []
    var hasScript = false

    var toc:[EpubTocEntry] = []
    
    var tocDict:[String:String] {
        toc.reduce(into: [:]) { result, entry in
            result[entry.href] = entry.title
        }
    }
}

struct EpubMetaInfo : Codable {
    var title: String?
    var creator: String?
    var language: String?
    var identifier: String?
    var date:String?
    var publisher:String?
    var subject:String?
    var version:String?
    
    var isEpub2:Bool {
        guard let version else { return false }
        let v = version.trimmed()
        return v.hasPrefix("2.")
    }
}

struct EpubContainer {
    var opfPath: String = ""
}
