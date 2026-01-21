//
//  Test.swift
//  StoryAlign
//
//  Created by Rich Waters on 1/15/26.
//



import XCTest
@testable import StoryAlignCore
import Foundation


class TestURLExtension: XCTestCase {
    
    func testSimpleRelativeTo() throws {
        
        let base = URL(string:"/epub/opf.opf")!
        let url1 = URL(string:"/epub/css/local.css")!
        
        let result1 = url1.relative(to: base)
        
        let expected = "css/local.css"
        XCTAssertEqual(result1, expected)
        
    }
    
    func testRelativeUrlInput() throws {
        let base = URL.ReferenceType(fileURLWithPath: "/tmp/storyalign/Flatland2/3BCC8D0B-4373-4B98-A81D-1C126682C532/epub/content.opf")
        let url = URL(string: "text/../css/core.css", relativeTo: base as URL)!

        let result = url.relative(to: base as URL)
        
        let expected = "css/core.css"
        XCTAssertEqual(result, expected)
    }
}
