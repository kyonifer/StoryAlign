//
// EpubXhtmlTextParser.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//



import Foundation


////////////////////////////////////////
// MARK: XHTML Parser
//
struct EpubXhtmlTextParser {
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

