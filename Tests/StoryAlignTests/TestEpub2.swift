//
//  TestEpub2.swift
//  StoryAlign
//
//  Created by Rich Waters on 1/13/26.
//




import XCTest
@testable import StoryAlignCore
import Foundation

fileprivate let sessionConfig = try! SessionConfig(sessionDir: nil, modelFile: "",  runStage: .transcribe, logger: TestsLogger(), audioLoaderType:.avfoundation,  reportType: .full)
nonisolated(unsafe) fileprivate let epubParser = EpubParser(sessionConfig: sessionConfig)
fileprivate let xmlUpdater = EpubXmlUpdater(sessionConfig: sessionConfig)

class TestEpub2: XCTestCase {
    
    func testNcxToNavLines() throws {
        let ncxStr = """
            <?xml version="1.0" encoding="UTF-8"?>
            <ncx xmlns:ncx="http://www.daisy.org/z3986/2005/ncx/"
                xmlns="http://www.daisy.org/z3986/2005/ncx/"
                version="2005-1"
                xml:lang="en">
                <head>
                    <meta name="dtb:uid" content="urn:uuid:550e8400-e29b-41d4-a716-4466674412314"/>
                    <meta name="dtb:depth" content="1"/>
                    <meta name="dtb:totalPageCount" content="0"/>
                    <meta name="dtb:maxPageNumber" content="0"/>
                </head>
                <docTitle>
                    <text>Lorem Ipsum</text>
                </docTitle>
                <navMap>
                    <navPoint id="ch1" playOrder="1">
                        <navLabel>
                            <text>Chapter 1</text>
                        </navLabel>
                        <content src="lorem.xhtml#ch1"/>
                    </navPoint>
                    <navPoint id="ch2" playOrder="2">
                        <navLabel>
                            <text>Chapter 2</text>
                        </navLabel>
                        <content src="lorem.xhtml#ch2"/>
                    </navPoint>
                </navMap>
            </ncx>
            """
        
        let ncxData = ncxStr.data(using: .utf8)
        let parsedNav = try! epubParser.parseNcx(from: ncxData!)
        let navURL = URL(string:"/")!
        let ncxURL = navURL
        let navLines = Epub2Converter().navTocLines(from: parsedNav.navPoints, ncxURL: ncxURL, navURL: navURL)
        let result = navLines.joined(separator: "\n")

        let expectedNav = """
        <ol>
          <li>
            <a href="lorem.xhtml#ch1">Chapter 1</a>
          </li>
          <li>
            <a href="lorem.xhtml#ch2">Chapter 2</a>
          </li>
        </ol>
        """
        
        XCTAssert(result == expectedNav)
    }
    
    func testGuideToLandmarks() throws {
        let guideStr = """
             <guide>
                <reference type="toc" title="CONTENTS" href="8595198514725312775_72890-h-0.htm.html#pgepubid00001"/>
                <reference type="cover" title="Cover" href="wrap0000.html"/>
              </guide>
            """
        let guideData = guideStr.data(using: .utf8)!
        let parsedGuide = try epubParser.parseGuide(from: guideData)
        let navURL = URL(string:"/")!
        let opfURL = navURL
        let landmarkLines = Epub2Converter().navLandmarkLines(from: parsedGuide, opfURL: opfURL, navURL: navURL)
        
        let expected = """
            <nav epub:type="landmarks" id="landmarks">
              <h2>Landmarks</h2>
              <ol>
                <li><a epub:type="toc" href="8595198514725312775_72890-h-0.htm.html#pgepubid00001">CONTENTS</a></li>
                <li><a epub:type="cover" href="wrap0000.html">Cover</a></li>
              </ol>
            </nav>
            """
        let result = landmarkLines.joined(separator: "\n")
        XCTAssert(result == expected)
        
    }
    
}

