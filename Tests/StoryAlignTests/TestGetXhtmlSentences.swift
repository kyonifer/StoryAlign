//
//  TestGetXhtmlSentences.swift
//  StoryAlign
//
//  Created by Rich Waters on 5/6/25.
//



import XCTest
@testable import StoryAlignCore
import Foundation


fileprivate let session = try! buildTestSession()
fileprivate let xmlTagger = XHTMLTagger(session: session)

extension XCTestCase {
    func getXHtmlSentences(from htmlString: String, granularity:Granularity = .sentence) throws -> [String] {
        return try EpubXhtmlTextParser.getXHtmlSentences(from: htmlString, granularity: granularity )
    }
}


class TestGetXhtmlSentences: XCTestCase {
    func testGetSentencesFromTextNode() throws {
        let htmlString = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
            <head>
            </head>
                <body>
                   <p>
                    This is a text node. It has multiple sentences. Well, three, at least.
                    </p>
                </body>
            </html>
            """
        
        let expected = [
            " This is a text node. ",
            "It has multiple sentences. ",
            "Well, three, at least. ",
        ]
        
        let sentences = try getXHtmlSentences(from: htmlString)
        
        XCTAssertEqual(sentences, expected)
    }
    
    func testGetSentencesFromSingleElement() throws {
        let htmlString = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
            <head>
            </head>
                <body>
                    <p xmlns="http://www.w3.org/1999/xhtml">
                        This is a text node. It has multiple sentences. Well, three, at least.
                        <span>Maybe, even, four?</span>
                        In fact, five!
                   </p>
                </body>
            </html>
            """
        
        let expected = [
            " This is a text node. ",
            "It has multiple sentences. ",
            "Well, three, at least. ",
            "Maybe, even, four? ",
            "In fact, five! ",
        ]
        
        let sentences = try getXHtmlSentences(from: htmlString)
        
        XCTAssertEqual(sentences, expected)
    }
    
    
    func testGetSentencesFromNestedElement() throws {
        let htmlString = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
            <head>
            </head>
                <body>
                    <p xmlns="http://www.w3.org/1999/xhtml">
                      This is a text node. It has multiple sentences. Well, three, at least.
                      <span>Maybe, even, four?</span>
                      This sentence... 
                    </p>
                    <p xmlns="http://www.w3.org/1999/xhtml">
                      will be broken up, since it crosses multiple blocks.
                    </p>
                </body>
            </html>
            """
        
        let expected = [
            " This is a text node. ",
            "It has multiple sentences. ",
            "Well, three, at least. ",
            "Maybe, even, four? ",
            "This sentence... ",
            " will be broken up, since it crosses multiple blocks. "
        ]
        
        let sentences = try getXHtmlSentences(from: htmlString)
        
        XCTAssertEqual(sentences, expected)
    }
    
    
}

