//
//  TestEpub2.swift
//  StoryAlign
//
//  Created by Rich Waters on 1/13/26.
//




import XCTest
@testable import StoryAlignCore
import Foundation


func buildTestSession(cfg:AlignmentConfig? = nil) throws -> AlignmentSession {
    let epubUrl = URL(filePath: "")
    let audioUrl = URL(filePath: "")
    let request = try AlignmentRequest(epubURL: epubUrl, audioBookURLs: [audioUrl])
    let cfg = cfg ?? AlignmentConfig(audioLoaderType: .avfoundation,  reportType: .full)
    let transcriberFactory = WhisperTranscriberFactory(whisperConfig:.init(modelFile: ""))
    return AlignmentSession(request: request, config: cfg,logger: TestsLogger(), transcriberFactory: transcriberFactory)
}


fileprivate let session = try! buildTestSession()
nonisolated(unsafe) fileprivate let epubParser = EpubParser(session: session)
fileprivate let xmlUpdater = EpubXmlUpdater(session: session)

class TestEpubParser: XCTestCase {
    let opfManifestItem = OpfManifestItem(id: "testId", href: "testHref", mediaType: nil, properties: nil)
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
        let parsedNav = try! EpubNcxParser().parseNcx(from: ncxData!, ncxManifestItem:opfManifestItem)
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
        let parsedGuide = try! Epub2GuideParser().parseGuide(from: guideData)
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


extension TestEpubParser {
    func testChapterEntries() throws {
        let url = Bundle.module.url(forResource: "Search_the_Sky.epub.bare", withExtension: "")!
        let result = try EpubParser.chapterEntries(from: url, logger: TestsLogger())
        let expected:[EpubChapterEntry] = [
            .init(manifestId: "titlepage.xhtml", navLabel: "Titlepage", spineItemIndex: 0, role: nil),
            .init(manifestId: "imprint.xhtml", navLabel: "Imprint", spineItemIndex: 1, role: nil),
            .init(manifestId: "chapter-1.xhtml", navLabel: "I", spineItemIndex: 2, role: .bodymatter),
            .init(manifestId: "chapter-2.xhtml", navLabel: "II", spineItemIndex: 3, role: nil),
            .init(manifestId: "chapter-3.xhtml", navLabel: "III", spineItemIndex: 4, role: nil),
            .init(manifestId: "chapter-4.xhtml", navLabel: "IV", spineItemIndex: 5, role: nil),
            .init(manifestId: "chapter-5.xhtml", navLabel: "V", spineItemIndex: 6, role: nil),
            .init(manifestId: "chapter-6.xhtml", navLabel: "VI", spineItemIndex: 7, role: nil),
            .init(manifestId: "chapter-7.xhtml", navLabel: "VII", spineItemIndex: 8, role: nil),
            .init(manifestId: "chapter-8.xhtml", navLabel: "VIII", spineItemIndex: 9, role: nil),
            .init(manifestId: "chapter-9.xhtml", navLabel: "IX", spineItemIndex: 10, role: nil),
            .init(manifestId: "chapter-10.xhtml", navLabel: "X", spineItemIndex: 11, role: nil),
            .init(manifestId: "chapter-11.xhtml", navLabel: "XI", spineItemIndex: 12, role: nil),
            .init(manifestId: "chapter-12.xhtml", navLabel: "XII", spineItemIndex: 13, role: nil),
            .init(manifestId: "chapter-13.xhtml", navLabel: "XIII", spineItemIndex: 14, role: nil),
            .init(manifestId: "chapter-14.xhtml", navLabel: "XIV", spineItemIndex: 15, role: nil),
            .init(manifestId: "colophon.xhtml", navLabel: "Colophon", spineItemIndex: 16, role: nil),
            .init(manifestId: "uncopyright.xhtml", navLabel: "Uncopyright", spineItemIndex: 17, role: nil),
        ]

        XCTAssertEqual(result, expected)
    }
    
    func testEpub2ChapterEntries() throws {
        let url = Bundle.module.url(forResource: "Romeo_and_Juliet.epub.bare", withExtension: "")!
        let result = try EpubParser.chapterEntries(from: url, logger: TestsLogger())
        let expected: [EpubChapterEntry] = [
            .init(manifestId: "coverpage-wrapper", navLabel: "coverpage-wrapper", spineItemIndex: 0, role: .unlisted),
            .init(manifestId: "pg-header", navLabel: "THE TRAGEDY OF ROMEO AND JULIET", spineItemIndex: 1, role: nil),
            .init(manifestId: "item3", navLabel: "Contents", spineItemIndex: 2, role: nil),
            .init(manifestId: "item4", navLabel: "THE PROLOGUE", spineItemIndex: 3, role: nil),
            .init(manifestId: "item5", navLabel: "ACT I", spineItemIndex: 4, role: nil),
            .init(manifestId: "item6", navLabel: "ACT II", spineItemIndex: 5, role: nil),
            .init(manifestId: "item7", navLabel: "ACT III", spineItemIndex: 6, role: nil),
            .init(manifestId: "item8", navLabel: "ACT IV", spineItemIndex: 7, role: nil),
            .init(manifestId: "item9", navLabel: "ACT V", spineItemIndex: 8, role: nil),
            .init(manifestId: "pg-footer", navLabel: "THE FULL PROJECT GUTENBERG LICENSE", spineItemIndex: 9, role: nil),
        ]

        XCTAssertEqual(result, expected)
    }
}

extension TestEpubParser {
    func testExcessiveLandmarks() throws {
        let url = Bundle.module.url(forResource: "Isles_of_the_Emberdark.epub.bare", withExtension: "")!
        let result = try EpubParser.chapterEntries(from: url, logger: TestsLogger())
        let expected: [EpubChapterEntry] = [
            .init(manifestId: "cover", navLabel: "cover", spineItemIndex: 0, role: .cover),
            .init(manifestId: "end1", navLabel: "Front Endpapers", spineItemIndex: 1, role: nil),
            .init(manifestId: "emberdark", navLabel: "Title Page", spineItemIndex: 2, role: .titlepage),
            .init(manifestId: "emberdark-1", navLabel: "Contents", spineItemIndex: 3, role: nil),
            .init(manifestId: "illustrations", navLabel: "List of Illustrations", spineItemIndex: 4, role: nil),
            .init(manifestId: "emberdark-2", navLabel: "Dedication", spineItemIndex: 5, role: nil),
            .init(manifestId: "emberdark-3", navLabel: "Preface", spineItemIndex: 6, role: nil),
            .init(manifestId: "emberdark-4", navLabel: "Prologue", spineItemIndex: 7, role: .bodymatter),
            .init(manifestId: "emberdark-5", navLabel: "Part One", spineItemIndex: 8, role: .bodymatter),
            .init(manifestId: "emberdark-6", navLabel: "Chapter One", spineItemIndex: 9, role: .bodymatter),
            .init(manifestId: "emberdark-7", navLabel: "Chapter Two", spineItemIndex: 10, role: .bodymatter),
            .init(manifestId: "emberdark-8", navLabel: "Chapter Three", spineItemIndex: 11, role: .bodymatter),
            .init(manifestId: "emberdark-9", navLabel: "Chapter Four", spineItemIndex: 12, role: .bodymatter),
            .init(manifestId: "emberdark-10", navLabel: "Chapter Five", spineItemIndex: 13, role: .bodymatter),
            .init(manifestId: "emberdark-11", navLabel: "Chapter Six", spineItemIndex: 14, role: .bodymatter),
            .init(manifestId: "emberdark-12", navLabel: "Chapter Seven", spineItemIndex: 15, role: .bodymatter),
            .init(manifestId: "emberdark-13", navLabel: "Chapter Eight", spineItemIndex: 16, role: .bodymatter),
            .init(manifestId: "emberdark-14", navLabel: "Chapter Nine", spineItemIndex: 17, role: .bodymatter),
            .init(manifestId: "emberdark-15", navLabel: "Chapter Ten", spineItemIndex: 18, role: .bodymatter),
            .init(manifestId: "emberdark-16", navLabel: "Chapter Eleven", spineItemIndex: 19, role: .bodymatter),
            .init(manifestId: "emberdark-17", navLabel: "Chapter Twelve", spineItemIndex: 20, role: .bodymatter),
            .init(manifestId: "emberdark-18", navLabel: "Chapter Thirteen", spineItemIndex: 21, role: .bodymatter),
            .init(manifestId: "emberdark-19", navLabel: "Chapter Fourteen", spineItemIndex: 22, role: .bodymatter),
            .init(manifestId: "emberdark-20", navLabel: "Chapter Fifteen", spineItemIndex: 23, role: .bodymatter),
            .init(manifestId: "emberdark-21", navLabel: "Chapter Sixteen", spineItemIndex: 24, role: .bodymatter),
            .init(manifestId: "emberdark-22", navLabel: "Chapter Seventeen", spineItemIndex: 25, role: .bodymatter),
            .init(manifestId: "emberdark-23", navLabel: "Chapter Eighteen", spineItemIndex: 26, role: .bodymatter),
            .init(manifestId: "emberdark-24", navLabel: "Chapter Nineteen", spineItemIndex: 27, role: .bodymatter),
            .init(manifestId: "emberdark-25", navLabel: "Chapter Twenty", spineItemIndex: 28, role: .bodymatter),
            .init(manifestId: "emberdark-26", navLabel: "Chapter Twenty-One", spineItemIndex: 29, role: .bodymatter),
            .init(manifestId: "emberdark-27", navLabel: "Part Two", spineItemIndex: 30, role: .bodymatter),
            .init(manifestId: "emberdark-28", navLabel: "Chapter Twenty-Two", spineItemIndex: 31, role: .bodymatter),
            .init(manifestId: "emberdark-29", navLabel: "Chapter Twenty-Three", spineItemIndex: 32, role: .bodymatter),
            .init(manifestId: "emberdark-30", navLabel: "Chapter Twenty-Four", spineItemIndex: 33, role: .bodymatter),
            .init(manifestId: "emberdark-31", navLabel: "Chapter Twenty-Five", spineItemIndex: 34, role: .bodymatter),
            .init(manifestId: "emberdark-32", navLabel: "Chapter Twenty-Six", spineItemIndex: 35, role: .bodymatter),
            .init(manifestId: "emberdark-33", navLabel: "Chapter Twenty-Seven", spineItemIndex: 36, role: .bodymatter),
            .init(manifestId: "emberdark-34", navLabel: "Chapter Twenty-Eight", spineItemIndex: 37, role: .bodymatter),
            .init(manifestId: "emberdark-35", navLabel: "Chapter Twenty-Nine", spineItemIndex: 38, role: .bodymatter),
            .init(manifestId: "emberdark-36", navLabel: "Chapter Thirty", spineItemIndex: 39, role: .bodymatter),
            .init(manifestId: "emberdark-37", navLabel: "Chapter Thirty-One", spineItemIndex: 40, role: .bodymatter),
            .init(manifestId: "emberdark-38", navLabel: "Chapter Thirty-Two", spineItemIndex: 41, role: .bodymatter),
            .init(manifestId: "emberdark-39", navLabel: "Chapter Thirty-Three", spineItemIndex: 42, role: .bodymatter),
            .init(manifestId: "emberdark-40", navLabel: "Part Three", spineItemIndex: 43, role: .bodymatter),
            .init(manifestId: "emberdark-41", navLabel: "Chapter Thirty-Four", spineItemIndex: 44, role: .bodymatter),
            .init(manifestId: "emberdark-42", navLabel: "Chapter Thirty-Five", spineItemIndex: 45, role: .bodymatter),
            .init(manifestId: "emberdark-43", navLabel: "Chapter Thirty-Six", spineItemIndex: 46, role: .bodymatter),
            .init(manifestId: "emberdark-44", navLabel: "Chapter Thirty-Seven", spineItemIndex: 47, role: .bodymatter),
            .init(manifestId: "emberdark-45", navLabel: "Chapter Thirty-Eight", spineItemIndex: 48, role: .bodymatter),
            .init(manifestId: "emberdark-46", navLabel: "Chapter Thirty-Nine", spineItemIndex: 49, role: .bodymatter),
            .init(manifestId: "emberdark-47", navLabel: "Chapter Forty", spineItemIndex: 50, role: .bodymatter),
            .init(manifestId: "emberdark-48", navLabel: "Chapter Forty-One", spineItemIndex: 51, role: .bodymatter),
            .init(manifestId: "emberdark-49", navLabel: "Chapter Forty-Two", spineItemIndex: 52, role: .bodymatter),
            .init(manifestId: "emberdark-50", navLabel: "Chapter Forty-Three", spineItemIndex: 53, role: .bodymatter),
            .init(manifestId: "emberdark-51", navLabel: "Chapter Forty-Four", spineItemIndex: 54, role: .bodymatter),
            .init(manifestId: "emberdark-52", navLabel: "Chapter Forty-Five", spineItemIndex: 55, role: .bodymatter),
            .init(manifestId: "emberdark-53", navLabel: "Chapter Forty-Six", spineItemIndex: 56, role: .bodymatter),
            .init(manifestId: "emberdark-54", navLabel: "Chapter Forty-Seven", spineItemIndex: 57, role: .bodymatter),
            .init(manifestId: "emberdark-55", navLabel: "Chapter Forty-Eight", spineItemIndex: 58, role: .bodymatter),
            .init(manifestId: "emberdark-56", navLabel: "Chapter Forty-Nine", spineItemIndex: 59, role: .bodymatter),
            .init(manifestId: "emberdark-57", navLabel: "Chapter Fifty", spineItemIndex: 60, role: .bodymatter),
            .init(manifestId: "emberdark-58", navLabel: "Chapter Fifty-One", spineItemIndex: 61, role: .bodymatter),
            .init(manifestId: "emberdark-59", navLabel: "Chapter Fifty-Two", spineItemIndex: 62, role: .bodymatter),
            .init(manifestId: "emberdark-60", navLabel: "Chapter Fifty-Three", spineItemIndex: 63, role: .bodymatter),
            .init(manifestId: "emberdark-61", navLabel: "Part Four", spineItemIndex: 64, role: .bodymatter),
            .init(manifestId: "emberdark-62", navLabel: "Chapter Fifty-Four", spineItemIndex: 65, role: .bodymatter),
            .init(manifestId: "emberdark-63", navLabel: "Chapter Fifty-Five", spineItemIndex: 66, role: .bodymatter),
            .init(manifestId: "emberdark-64", navLabel: "Chapter Fifty-Six", spineItemIndex: 67, role: .bodymatter),
            .init(manifestId: "emberdark-65", navLabel: "Chapter Fifty-Seven", spineItemIndex: 68, role: .bodymatter),
            .init(manifestId: "emberdark-66", navLabel: "Chapter Fifty-Eight", spineItemIndex: 69, role: .bodymatter),
            .init(manifestId: "emberdark-67", navLabel: "Chapter Fifty-Nine", spineItemIndex: 70, role: .bodymatter),
            .init(manifestId: "emberdark-68", navLabel: "Chapter Sixty", spineItemIndex: 71, role: .bodymatter),
            .init(manifestId: "emberdark-69", navLabel: "Chapter Sixty-One", spineItemIndex: 72, role: .bodymatter),
            .init(manifestId: "emberdark-70", navLabel: "Epilogue", spineItemIndex: 73, role: nil),
            .init(manifestId: "emberdark-71", navLabel: "Acknowledgments", spineItemIndex: 74, role: nil),
            .init(manifestId: "emberdark-72", navLabel: "About the Author", spineItemIndex: 75, role: nil),
            .init(manifestId: "adcard", navLabel: "Also by the Author", spineItemIndex: 76, role: .backmatter),
            .init(manifestId: "emberdark-73", navLabel: "Copyright Information", spineItemIndex: 77, role: .copyrightpage),
            .init(manifestId: "end2", navLabel: "Rear Endpapers", spineItemIndex: 78, role: .backmatter),
            .init(manifestId: "backcover", navLabel: "Back Cover", spineItemIndex: 79, role: .backmatter),
        ]
        XCTAssertEqual(result, expected)
    }
}
