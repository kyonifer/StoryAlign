//
//  TestTagSentences.swift
//  StoryAlign
//
//  Created by Rich Waters on 5/4/25.
//


import XCTest
import SwiftSoup
@testable import StoryAlignCore
import Foundation

fileprivate let session = try! buildTestSession()
fileprivate let xmlTagger = XHTMLTagger(session: session)

struct TestInputStrings {
    static let simpleNoMarksParagraph = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html>
          <head>
            <meta charset="utf-8" />
            <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
          </head>
          <body>
            <p>
                Call me Ishmael. Some years ago—never mind how long precisely—having
                little or no money in my purse, and nothing particular to interest me on
                shore, I thought I would sail about a little and see the watery part of
                the world.
            </p>
          </body>
        </html>
    """
    
    static let pageBreaks = """
        <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" lang="en-US" xml:lang="en-US">
          <head>
            <title>Chapter 1, Black Powder War</title>
            <meta charset="utf-8"/>
            <link href="../css/prh_resets.css" rel="stylesheet" type="text/css"/>
            <link href="../css/rh_static.css" rel="stylesheet" type="text/css"/>
            <link href="../css/9780345493439_style.css" rel="stylesheet" type="text/css"/>
          <meta content="urn:uuid:52698e83-e600-48be-b763-c64bde1e3e0c" name="Adept.expected.resource"/>
          </head>
          <body>
            <a id="d1-d2s6d3s2"/>
            <div class="page_top_padding">
              <span epub:type="pagebreak" id="page_9" role="doc-pagebreak" title="9"/>
              <h1 class="para-cn-chap-pg trajan-pro-3">CHAPTER 1</h1>
              <div class="para-orn">
                <span class="figure figure_dingbat">
                <img alt="" class="height_1em" role="presentation" src="../images/Novi_9780345493439_epub3_001_r1.jpg"/></span></div>
              <p class="para-pf dropcaps3line char-dropcap-DC trajan-pro-3-dc" style="text-indent:0;">The hot wind blowing into Macao was sluggish and unrefreshing, only stirring up the rotting salt smell of the harbor, the fish-corpses and great knots of black-red seaweed, the effluvia of human and dragon wastes. Even so the sailors were sitting crowded along the rails of the <i class="char-i">Allegiance</i> for a breath of the moving air, leaning against one another to get a little room. A little scuffling broke out amongst them from time to time, a dull exchange of shoving back and forth, but these quarrels died almost at once in the punishing heat.</p>
              <p class="para-p">Temeraire lay disconsolately upon the dragondeck, gazing towards the white haze of the open ocean, the aviators on duty lying half-asleep in his great shadow. Laurence himself had sacrificed dignity so far as to take off his coat, as he was sitting in the crook of Temeraire’s foreleg and so concealed from view.</p>
              <p class="para-p">“I am sure I could pull the ship out of the harbor,” Temeraire said, not for the first time in the past week; and sighed when this amiable plan was again refused: in a calm he might indeed have been able to tow even the enormous dragon transport, but against a direct headwind he could only exhaust himself to no purpose.</p>
              <span epub:type="pagebreak" id="page_10" role="doc-pagebreak" title="10"/>
              <p class="para-p">“Even in a calm you could scarcely pull her any great distance,” Laurence added consolingly. “A few miles may be of some use out in the open ocean, but at present we may as well stay in harbor, and be a little more comfortable; we would make very little speed even if we could get her out.”</p>
              <p class="para-p">“It seems a great pity to me that we must always be waiting on the wind, when everything else is ready and we are also,” Temeraire said. “I would so like to be home <i class="char-i">soon:</i> there is so very much to be done.” His tail thumped hollowly upon the boards, for emphasis.</p>
              <p class="para-p">“I beg you will not raise your hopes too high,” Laurence said, himself a little hopelessly: urging Temeraire to restraint had so far not produced any effect, and he did not expect a different event now. “You must be prepared to endure some delays; at home as much as here.”</p>
            </div>
          </body>
        </html>
        """
    
    static let indentExtractedToEmpty = """
        <p class="indent"><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.25.1">Friends</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.26.1">, they shouted, </span><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.27.1">tell us what we can do, why are you here</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.1">? </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.2">They retreated at the head of the Ariekene crowd, ignored. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.3">Someone had turned on the light of a church, as if it were Utuday, and its beam rotated overhead. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.4">The Hosts began to speak, to shout, each in their two voices. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.5">A cacophony at first, a mix of speech and sounds I think weren’t speech, and out of that came a chant. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.6">Several words I didn’t know, and one I did.</span></p>
        <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.29.1">“</span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.30.1"><img src="../images/Miev_9780345524515_epub_L06_r1.jpg" alt=""/></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.31.1"> … </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.32.1"><img src="../images/Miev_9780345524515_epub_L06_r1.jpg" alt=""/></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.33.1"> … </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.34.1"><img src="../images/Miev_9780345524515_epub_L06_r1.jpg" alt=""/></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.35.1"> …”</span></p>
        """
    
    static let whiteSpace4 = """
                    <p><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.4">They were paying him a peppercorn retainer and keeping his access accounts live, with a view to ultimately publishing </span><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1">Forked Tongues: The SocioPsychoLinguistics of the Ariekei</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.1">.</span></p>
                    """
    static let dup2 = """
        <div class="fmtx"><span id="kobo.85.1" class="calibre3">An unpleasantness was a cart rumbling through the street below one’s bedroom too early in the morning.</span><span id="kobo.85.2" class="calibre3"> It was water in one’s boots on winter roads, a chest cough on a cold day, a bitter wind finding a chink in walls; it was sour wine, stringy meat, a tedious sermon in chapel, a ceremony running long in summer heat.</span></div>
        <div class="fmtx"><span id="kobo.86.1" class="calibre3">Unpleasantness was not the plague and burying children, it was not Sarantine Fire, not the Day of the Dead, or the <i class="calibre7">zubir</i> of the Aldwood appearing out of fog with blood dripping from its horns, it was not .</span><span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span><span id="kobo.86.4" class="calibre3"> this.</span><span id="kobo.86.5" class="calibre3"> It was not this.</span></div>
        """
        
}

func normalize( xml:String ) throws -> String {
    //let doc = try XMLDocument(xmlString: xml, options:.documentTidyXML)
    let doc = try XMLDocument(xmlString: xml, options:.documentTidyXML)
    return doc.xmlString()
    //return doc.rootElement()?.canonicalXMLStringPreservingComments(true) ?? ""
    
    /*
    let doc = try XMLDocument(xmlString: xml, options: [.nodePreserveWhitespace])
    let data = doc.xmlData(options: [.nodeCompactEmptyElement])
    let out  = String(data: data, encoding: .utf8)!
    return out
     */
}





class TagSentencesTests: XCTestCase {
    func testCanTagSentences() throws {
        let xml = TestInputStrings.simpleNoMarksParagraph
        
        let expected = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html>
          <head>
            <meta charset="utf-8"/>
            <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
          </head>
          <body>
            <p>
                <span id="chapter_one-sentence0">Call me Ishmael.</span> <span id="chapter_one-sentence1">Some years ago—never mind how long precisely—having
                little or no money in my purse, and nothing particular to interest me on shore, I thought I would sail about a little and see the watery part of
                the world.</span>
            </p>
          </body>
        </html>
        """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        try XCTAssertEqual( normalize(xml: result), normalize(xml:expected) )
    }
    
    func testCanTagSentencesWithFormattingMarks() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html>
          <body>
            <p>Call me <strong>Ishmael</strong>. Some years ago.</p>
          </body>
        </html>
        """
        
        let expected = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html>
          <head></head>
          <body>
            <p><span id="chapter_one-sentence0">Call me <strong>Ishmael</strong>.</span> <span id="chapter_one-sentence1">Some years ago.</span></p>
          </body>
        </html>
        """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        try XCTAssertEqual( normalize(xml: result), normalize(xml:expected) )
    }
    
    func testCanTagMultipleParagraphs() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
              <head>
                <meta charset="utf-8" />
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    Call me Ishmael. Some years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world. It is a way I have of driving off the spleen and regulating the
                    circulation. Whenever I find myself growing grim about the mouth; whenever
                    it is a damp, drizzly November in my soul; whenever I find myself
                    involuntarily pausing before coffin warehouses, and bringing up the rear
                    of every funeral I meet; and especially whenever my hypos get such an
                    upper hand of me, that it requires a strong moral principle to prevent me
                    from deliberately stepping into the street, and methodically knocking
                    people’s hats off—then, I account it high time to get to sea as soon
                    as I can.
                </p>
                <p>
                    This is my substitute for pistol and ball. With a philosophical
                    flourish Cato throws himself upon his sword; I quietly take to the ship.
                    There is nothing surprising in this. If they but knew it, almost all men
                    in their degree, some time or other, cherish very nearly the same feelings
                    towards the ocean with me.
                </p>
              </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8"?><html>
              <head>
                <meta charset="utf-8"/>
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    <span id="chapter_one-sentence0">Call me Ishmael.</span> <span id="chapter_one-sentence1">Some years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world.</span> <span id="chapter_one-sentence2">It is a way I have of driving off the spleen and regulating the
                    circulation.</span> <span id="chapter_one-sentence3">Whenever I find myself growing grim about the mouth; whenever
                    it is a damp, drizzly November in my soul; whenever I find myself
                    involuntarily pausing before coffin warehouses, and bringing up the rear
                    of every funeral I meet; and especially whenever my hypos get such an
                    upper hand of me, that it requires a strong moral principle to prevent me
                    from deliberately stepping into the street, and methodically knocking
                    people’s hats off—then, I account it high time to get to sea as soon
                    as I can.</span>
                </p>
                <p>
                    <span id="chapter_one-sentence4">This is my substitute for pistol and ball.</span> <span id="chapter_one-sentence5">With a philosophical
                    flourish Cato throws himself upon his sword; I quietly take to the ship.</span>
                    <span id="chapter_one-sentence6">There is nothing surprising in this.</span> <span id="chapter_one-sentence7">If they but knew it, almost all men
                    in their degree, some time or other, cherish very nearly the same feelings
                    towards the ocean with me.</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanTagSentencesWithOverlappingFormattingMarks() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
              <head>
                <meta charset="utf-8" />
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    Call me <strong>Ishmael. Some years ago</strong>—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world.
                </p>
              </body>
            </html>
            """
        
        /*
         let expected = """
         <?xml version="1.0" encoding="UTF-8"?><html>
         <head>
         <meta charset="utf-8"/>
         <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
         </head>
         <body>
         <p>
         <span id="chapter_one-sentence0">Call me <strong>Ishmael.</strong></span><strong> </strong><span id="chapter_one-sentence1"><strong>Some years ago</strong>—never mind how long precisely—having
         little or no money in my purse, and nothing particular to interest me on
         shore, I thought I would sail about a little and see the watery part of
         the world.</span>
         </p>
         </body>
         </html>
         """
         */
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8"?><html>
              <head>
                <meta charset="utf-8"/>
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    <span id="chapter_one-sentence0">Call me <strong>Ishmael.</strong></span><span id="chapter_one-sentence1"><strong>Some years ago</strong>—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world.</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanTagSentencesWithNestedFormattingMarks() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
              <head>
                <meta charset="utf-8" />
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    <em>Call me <strong>Ishmael</strong>.</em> Some years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world.
                </p>
              </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head>
                <meta charset="utf-8"/>
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><em>Call me <strong>Ishmael</strong>.</em></span>
                  <span id="chapter_one-sentence1">Some years ago—never mind how long precisely—having little or no money in my purse, and nothing particular to interest me on shore, I thought I would sail about a little and see the watery part of the world.</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual( result, expected)
    }
    
    func testCanTagSentencesWithAtoms() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
              <head>
                <meta charset="utf-8" />
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    Call me Ishmael. Some<img src="#"/> years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world.
                </p>
              </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8"?><html>
              <head>
                <meta charset="utf-8"/>
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    <span id="chapter_one-sentence0">Call me Ishmael.</span> <span id="chapter_one-sentence1">Some<img src="#"></img> years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore, I thought I would sail about a little and see the watery part of
                    the world.</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanTagSentencesInNestedTextBlocks() throws {
        let xml = """
            <?xml version='1.0' encoding='utf-8'?>
            <!DOCTYPE html>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"
                  epub:prefix="z3998: http://www.daisy.org/z3998/2012/vocab/structure/#" lang="en" xml:lang="en">
              <head>
                <link href="../styles/9781534431010.css" rel="stylesheet" type="text/css" />
                <link href="../styles/SS_global.css" rel="stylesheet" type="text/css" />
                <link rel="stylesheet" href="../../\(AssetPaths.styles)/storyalign.css" type="text/css" />
              </head>
              <body>
                <blockquote class="blockquotelet">
                  <p class="blockno"><span aria-label="page 7" id="page_7" role="doc-pagebreak" /></p>
                  <p class="blockno">Look on my works, ye mighty, and despair!</p>
                  <p class="blockno1">A little joke.</p>
                  <p class="blockno1"> </p>
                  <p class="blockno1">Trust that I have accounted for all variables of irony.</p>
                  <p class="blockno1"> </p>
                  <p class="blockno1">Though I suppose if you’re unfamiliar with overanthologized works of the early Strand 6
                    nineteenth century, the joke’s on me.</p>
                  <p class="blockin">I hoped you’d come.</p>
                </blockquote>
              </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?><!DOCTYPE html><html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" epub:prefix="z3998: http://www.daisy.org/z3998/2012/vocab/structure/#" lang="en" xml:lang="en">
              <head>
                <link href="../styles/9781534431010.css" rel="stylesheet" type="text/css"/>
                <link href="../styles/SS_global.css" rel="stylesheet" type="text/css"/>
                <link rel="stylesheet" href="../../\(AssetPaths.styles)/storyalign.css" type="text/css" />
              </head>
              <body>
                <blockquote class="blockquotelet">
                  <p class="blockno"><span aria-label="page 7" id="page_7" role="doc-pagebreak"/></p>
                  <p class="blockno"><span id="chapter_one-sentence0">Look on my works, ye mighty, and despair!</span></p>
                  <p class="blockno1"><span id="chapter_one-sentence1">A little joke.</span></p>
                  <p class="blockno1"> </p>
                  <p class="blockno1"><span id="chapter_one-sentence2">Trust that I have accounted for all variables of irony.</span></p>
                  <p class="blockno1"> </p>
                  <p class="blockno1"><span id="chapter_one-sentence3">Though I suppose if you’re unfamiliar with overanthologized works of the early Strand 6
                    nineteenth century, the joke’s on me.</span></p>
                  <p class="blockin"><span id="chapter_one-sentence4">I hoped you’d come.</span></p>
                </blockquote>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanTagSentencesAcrossTextBlockBoundaries() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <html>
              <head>
                <meta charset="utf-8"/>
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    Call me Ishmael. Some years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore,
                </p>
                <p>
                    I thought I would sail about a little and see the watery part of
                    the world.
                </p>
              </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8"?><html>
              <head>
                <meta charset="utf-8"/>
                <title>The Project Gutenberg eBook of Moby Dick; Or the Whale, by Herman Melville</title>
              </head>
              <body>
                <p>
                    <span id="chapter_one-sentence0">Call me Ishmael.</span> <span id="chapter_one-sentence1">Some years ago—never mind how long precisely—having
                    little or no money in my purse, and nothing particular to interest me on
                    shore,</span>
                </p>
                <p>
                    <span id="chapter_one-sentence2">I thought I would sail about a little and see the watery part of
                    the world.</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanHandleSoftPageBreaks() throws {
        let xml = TestInputStrings.pageBreaks
        
        let expected = """
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" lang="en-US" xml:lang="en-US">
              <head>
                <title>Chapter 1, Black Powder War</title>
                <meta charset="utf-8"/>
                <link href="../css/prh_resets.css" rel="stylesheet" type="text/css"/>
                <link href="../css/rh_static.css" rel="stylesheet" type="text/css"/>
                <link href="../css/9780345493439_style.css" rel="stylesheet" type="text/css"/>
              <meta content="urn:uuid:52698e83-e600-48be-b763-c64bde1e3e0c" name="Adept.expected.resource"/>
              </head>
              <body>
                <a id="d1-d2s6d3s2"/>
                <div class="page_top_padding">
                  <span epub:type="pagebreak" id="page_9" role="doc-pagebreak" title="9"/>
                  <h1 class="para-cn-chap-pg trajan-pro-3"><span id="chapter_one-sentence0">CHAPTER 1</span></h1>
                  <div class="para-orn">
                   <span class="figure figure_dingbat"><img alt="" class="height_1em" role="presentation" src="../images/Novi_9780345493439_epub3_001_r1.jpg"/></span></div>
                  <p class="para-pf dropcaps3line char-dropcap-DC trajan-pro-3-dc" style="text-indent:0;"><span id="chapter_one-sentence1">The hot wind blowing into Macao was sluggish and unrefreshing, only stirring up the rotting salt smell of the harbor, the fish-corpses and great knots of black-red seaweed, the effluvia of human and dragon wastes.</span> <span id="chapter_one-sentence2">Even so the sailors were sitting crowded along the rails of the <i class="char-i">Allegiance</i> for a breath of the moving air, leaning against one another to get a little room.</span> <span id="chapter_one-sentence3">A little scuffling broke out amongst them from time to time, a dull exchange of shoving back and forth, but these quarrels died almost at once in the punishing heat.</span></p>
                  <p class="para-p"><span id="chapter_one-sentence4">Temeraire lay disconsolately upon the dragondeck, gazing towards the white haze of the open ocean, the aviators on duty lying half-asleep in his great shadow.</span> <span id="chapter_one-sentence5">Laurence himself had sacrificed dignity so far as to take off his coat, as he was sitting in the crook of Temeraire’s foreleg and so concealed from view.</span></p>
                  <p class="para-p"><span id="chapter_one-sentence6">“I am sure I could pull the ship out of the harbor,” Temeraire said, not for the first time in the past week; and sighed when this amiable plan was again refused: in a calm he might indeed have been able to tow even the enormous dragon transport, but against a direct headwind he could only exhaust himself to no purpose.</span></p>
                  <span epub:type="pagebreak" id="page_10" role="doc-pagebreak" title="10"/>
                  <p class="para-p"><span id="chapter_one-sentence7">“Even in a calm you could scarcely pull her any great distance,” Laurence added consolingly.</span> <span id="chapter_one-sentence8">“A few miles may be of some use out in the open ocean, but at present we may as well stay in harbor, and be a little more comfortable; we would make very little speed even if we could get her out.”</span></p>
                  <p class="para-p"><span id="chapter_one-sentence9">“It seems a great pity to me that we must always be waiting on the wind, when everything else is ready and we are also,” Temeraire said.</span> <span id="chapter_one-sentence10">“I would so like to be home <i class="char-i">soon:</i> there is so very much to be done.”</span> <span id="chapter_one-sentence11">His tail thumped hollowly upon the boards, for emphasis.</span></p>
                  <p class="para-p"><span id="chapter_one-sentence12">“I beg you will not raise your hopes too high,” Laurence said, himself a little hopelessly: urging Temeraire to restraint had so far not produced any effect, and he did not expect a different event now.</span> <span id="chapter_one-sentence13">“You must be prepared to endure some delays; at home as much as here.”</span></p>
                </div>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanHandleBooleanLikeTextValues() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
            <p>true</p>
            </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
            <p><span id="chapter_one-sentence0">true</span></p>
            </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanHandleNumberLikeTextValues() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
            <p>5.000</p>
            </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
            <p><span id="chapter_one-sentence0">5.000</span></p>
            </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testCanHandleNullLikeTextValues() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
            <p>null</p>
            </body>
            </html>
            """
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
            <p><span id="chapter_one-sentence0">null</span></p>
            </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testNoDupIdsCreated() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
               <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1">Bren escorted me, with no one else, no shiftparents, though he had no official role in Embassytown. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2">(I didn’t know that then.) That was a time, though, before he withdrew from the last of such informal Staff-like roles. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3">He tried to be kind to me. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4">I remember we skirted Embassytown’s edges and I saw for the first time the scale of the enormous throats that delivered biorigging and supplies to us. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5">They flexed, wet and warm ends of siphons extending kilometres beyond our boundaries. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6">I saw other craft over the city: some biorigged, some old Terretech, some chimerical.</span>
               </p>
            </body>
            </html>
"""
        let expected = """
          <?xml version="1.0" encoding="UTF-8" standalone="no"?>
          <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
           <head></head>
           <body>
            <p class="indent">
              <span id="chapter_one-sentence0">
                 <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1">
                     Bren escorted me, with no one else, no shiftparents, though he had no official role in Embassytown.
                 </span>
             </span>
             <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2">
              <span id="chapter_one-sentence1">(I didn’t know that then.)</span>
              <span id="chapter_one-sentence2">That was a time, though, before he withdrew from the last of such informal Staff-like roles.</span>
             </span>
             <span id="chapter_one-sentence3">
                 <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3">
                      He tried to be kind to me.</span>
                 </span>
             </span>
             <span id="chapter_one-sentence4">
                 <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4">
                     I remember we skirted Embassytown’s edges and I saw for the first time the scale of the enormous throats that delivered biorigging and supplies to us.
                 </span>
             </span>
              <span id="chapter_one-sentence5">
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5">
                      They flexed, wet and warm ends of siphons extending kilometres beyond our boundaries.
                  </span>
             </span>
             <span id="chapter_one-sentence6">
                 <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6">
                     I saw other craft over the city: some biorigged, some old Terretech, some chimerical.</span>
                 </span>
             </span> 
            </p>  
           </body>
          </html>
"""
        
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
        
        
    }
    
    func testLastWithNewlineBeforeP() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
               <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1">Bren escorted me, with no one else, no shiftparents, though he had no official role in Embassytown. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6">I saw other craft over the city: some biorigged, some old Terretech, some chimerical.</span>
                </p>
            </body>
            </html>
"""
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
               <p class="indent">
                    <span id="chapter_one-sentence0">
                        <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1">Bren escorted me, with no one else, no shiftparents, though he had no official role in Embassytown. </span>
                    </span>
                    <span id="chapter_one-sentence1">
                        <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6">I saw other craft over the city: some biorigged, some old Terretech, some chimerical.</span>
                    </span>
                </p>
            </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testComplexNoDupIdsCreated() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
                <p class="indent">
                    <span class="koboSpan" id="kobo.70.2" xmlns="http://www.w3.org/1999/xhtml">(I didn’t know that then.) That was a time, though, before he withdrew from the last of such informal <i>Staff like</i> roles.</span></p>
            </body>
            </html>
        """
        
        let expected = """
              <?xml version="1.0" encoding="UTF-8" standalone="no"?>
              <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
               <head></head>
                <body>
                 <p class="indent">
                  <span class="koboSpan" id="kobo.70.2" xmlns="http://www.w3.org/1999/xhtml">
                   <span id="chapter_one-sentence0">(I didn’t know that then.)</span>
                   <span id="chapter_one-sentence1">That was a time, though, before he withdrew from the last of such informal 
                    <i>
                     Staff like
                    </i> roles.</span>
                  </span>
                 </p>
                </body>
              </html>
        """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
        
    }
    
    
    func testItalicsInMiddleOfSentence() throws {
        //<p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.1">“You think they knew?” </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.2">I said. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.3">“And who went </span><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.87.1">what</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.88.1">?”</span></p>
        
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>

                 <p class="indent">
                     <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.1">
                             “You think they knew?” 
                    </span>
                    <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.2">
                        I said. 
                    </span>
                    <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.3">
                          “And who went 
                    </span>
                         <i>
                            <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.87.1">what</span>
                        </i>
                    <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.88.1">?”</span></p>
            </body>
            </html>
"""
        
        let expected = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head></head>
             <body>
              <p class="indent">
               <span id="chapter_one-sentence0">
                   <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.1">
                       “You think they knew?”</span>
                   </span>
               </span>
               <span id="chapter_one-sentence1">
                   <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.2">
                      I said.
                   </span>
               </span>
               <span id="chapter_one-sentence2">
                   <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.86.3">
                        “And who went
                   </span>
                       <i> 
                           <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.87.1">
                              what
                           </span>
                       </i>
                   <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.88.1">
                     ?”
                   </span>
                </span>
              </span>
              </p>  
             </body>
             </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    
    
    func testPunctuationIsolated() throws {
        //
        
        /*
         let xml = """
         <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
         <head>
         </head>
         <body>
         
         <p class="indent">
         <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.4">They think I can do anything now. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.5">Except they don’t, really: they just want the opportunity to say ‘floak.’
                 ”</span>
         </p>
         </body>
         </html>
         """
         */
        
        let xml = """
        <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
        <head>
        </head>
        <body>
            <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.1">“Did they tell you I can floak?” </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.2">I said. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.3">“I wish I’d never told them that fucking word. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.4">They think I can do anything now. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.5">Except they don’t, really: they just want the opportunity to say ‘floak.’”</span></p>
                <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.1">“They’re talking to the exots.” </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.2">Ra said. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.3">“The Ambassadors have to let the Kedis and the others know something’s happening. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.4">They were obviously hoping they’d have things under control, but …” My doorbell sounded again. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.5">“Wait,” he said, but I was already up and out of the room.</span>
        </p>
        </body>
        </html>
        """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
              <head/>
              <body>
                <p class="indent">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.1">“Did they tell you I can floak?” </span></span>
                  <span id="chapter_one-sentence1"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.2">I said. </span></span>
                  <span id="chapter_one-sentence2"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.3">“I wish I’d never told them that fucking word. </span></span>
                  <span id="chapter_one-sentence3"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.4">They think I can do anything now. </span></span>
                  <span id="chapter_one-sentence4"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.71.5">Except they don’t, really: they just want the opportunity to say ‘floak.’”</span></span>
                </p>
                <p class="indent">
                  <span id="chapter_one-sentence5"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.1">“They’re talking to the exots.” </span></span>
                  <span id="chapter_one-sentence6"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.2">Ra said. </span></span>
                  <span id="chapter_one-sentence7"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.3">“The Ambassadors have to let the Kedis and the others know something’s happening. </span></span>
                  <span id="chapter_one-sentence8"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.4">They were obviously hoping they’d have things under control, but …” My doorbell sounded again. </span></span>
                  <span id="chapter_one-sentence9"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.72.5">“Wait,” he said, but I was already up and out of the room.</span></span>
                </p>
              </body>
            </html>
            """
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    
    func testTagDots() throws {
        let xml = """
                <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
                <head>
                </head>
                <body>
                <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.15.1">“What do you mean ‘it goes by Theuth,’ ” he said. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.15.2">“It doesn’t go by anything.…”</span></p>
                <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1">“</span><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">We</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1"> call it Theuth,” I said. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.2">“So that’s what it goes by. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.3">I’ll show you how to write that down. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.4">Or better, Theuth will.”</span></p>
                </body>
                </html>
        """
        let expected = """
             <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
             <head>
             </head>
             <body>
              <p class="indent">
               <span id="chapter_one-sentence0">
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.15.1">
                 “What do you mean ‘it goes by Theuth,’ ” he said.
                </span>
               </span>
               <span id="chapter_one-sentence1">
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.15.2">
                 “It doesn’t go by anything.…”
                </span>
               </span>
              </p>
              <p class="indent">
               <span id="chapter_one-sentence2">
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1">
                 “
                </span>
                <i>
                 <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">
                  We
                 </span>
                </i>
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1">
                  call it Theuth,” I said.
                </span>
               </span>
               <span id="chapter_one-sentence3">
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.2">
                 “So that’s what it goes by.
                </span>
               </span>
               <span id="chapter_one-sentence4">
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.3">
                 I’ll show you how to write that down.
                </span>
               </span>
               <span id="chapter_one-sentence5">
                <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.4">
                 Or better, Theuth will.”
                </span>
               </span>
              </p>
             </body>
            </html>
            """
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    
    func testTagPunct() throws {
        
        let xml = """
         <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
         <head>
         </head>
         <body>
          <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.93.1">“There’s no other language that works like this,” Scile said. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.93.2">“ ‘The human voice can apprehend itself as the sounding of the soul itself.’ ”</span></p>
         </body>
         </html>
        """
        
        let expected = """
         <?xml version="1.0" encoding="UTF-8" standalone="no"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
         <head>
         </head>
         <body>
         <p class="indent">
            <span id="chapter_one-sentence0">
              <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.93.1">
               “There’s no other language that works like this,” Scile said. 
              </span>
            </span>
            <span id="chapter_one-sentence1">
             <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.93.2">
                    “ ‘The human voice can apprehend itself as the sounding of the soul itself.’ ”
              </span>
            </span>
            </p>
        </body>
       </html> 
       """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssertEqual(try normalize(xml: result), try normalize(xml: expected))
    }
    
    func testRetainStyleAndComments() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?><!DOCTYPE html><html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" lang="en-US" xml:lang="en-US">
                    <head>
                            <title>Latterday, 1, Embassytown</title>
                            <link href="../css/9780345524515_style.css" rel="stylesheet" type="text/css"/>
            
            <!-- kobo-style -->
            <script xmlns="http://www.w3.org/1999/xhtml" type="text/javascript" src="../../js/kobo.js"/>
            <style xmlns="http://www.w3.org/1999/xhtml" type="text/css" id="koboSpanStyle">.koboSpan { -webkit-text-combine: inherit; }</style>
            
            </head>
            <body lang="en-US" xml:lang="en-US">
                <h1 id="c01" class="chapter"><span id="page42"/><span id="page43"/><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.1.1">Latterday, 1</span></h1>
            </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        if !result.contains("<!-- kobo-style -->") {
            XCTFail()
        }
        if !result.contains(".koboSpan { -webkit-text-combine: inherit; }") {
            XCTFail()
        }
    }
    
    func testTagEm() throws {
        
        let xml = """
         <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
         <head>
         </head>
         <body>
           <p>Recall what I told you above. All beings in Flatland, animate or inanimate, no matter what their form, present <em>to our view</em> the same, or nearly the same, appearance, <abbr>viz.</abbr> that of a straight Line. How then can one be distinguished from another, where all appear the same?</p>
         </body>
         </html>
        """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0">Recall what I told you above.</span>
                  <span id="chapter_one-sentence1">All beings in Flatland, animate or inanimate, no matter what their form, present <em>to our view</em> the same, or nearly the same, appearance, <abbr>viz.</abbr> that of a straight Line.</span>
                  <span id="chapter_one-sentence2">How then can one be distinguished from another, where all appear the same?</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testTagVarEm() throws {
        
        let xml = """
            <p>Now in the case of (<var>1</var>) the Merchant, what shall I see? I shall see a straight line <var>DAE</var>, in which the middle point (<var>A</var>) will be very bright because it is nearest to me; but on either side the line will shade away <em>rapidly into dimness</em>, because the sides <var>AC</var> and <var>AB</var> <em>recede rapidly into the fog</em> and what appear to me as the Merchant’s <b>ext</b>remities, <abbr>viz.</abbr> <var>D</var> and <var>E</var>, will be <em>very dim indeed</em>.</p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0">Now in the case of (<var>1</var>) the Merchant, what shall I see?</span>
                  <span id="chapter_one-sentence1">I shall see a straight line <var>DAE</var>, in which the middle point (<var>A</var>) will be very bright because it is nearest to me; but on either side the line will shade away <em>rapidly into dimness</em>, because the sides <var>AC</var> and <var>AB</var> <em>recede rapidly into the fog</em> and what appear to me as the Merchant’s <b>ext</b>remities, <abbr>viz.</abbr></span>
                  <span id="chapter_one-sentence2"><var>D</var> and <var>E</var>, will be <em>very dim indeed</em>.</span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testTagInWordSpanBold() throws {
        let xml = """
            <div class="tx1"><b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.1">K</span></b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1">asia took the pitcher of beer, only slightly watered because the four merchants at the large table were regular patrons, and headed back from the kitchen toward the common room.</span></div>
            """
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <div class="tx1">
                  <span id="chapter_one-sentence0"><b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.1">K</span></b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1">asia took the pitcher of beer, only slightly watered because the four merchants at the large table were regular patrons, and headed back from the kitchen toward the common room.</span></span>
                </div>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testSpaceBetween3() throws {
        let xml = """
            <hgroup>
              <h2>
                <span epub:type="label">Part</span> 
                <span epub:type="ordinal z3998:roman">II</span>
              </h2>
              <p epub:type="title">Other Worlds</p>
            </hgroup>
        """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <hgroup>
                  <h2>
                    <span id="chapter_one-sentence0"><span epub:type="label">Part</span> <span epub:type="ordinal z3998:roman">II</span></span>
                  </h2>
                  <p epub:type="title">
                    <span id="chapter_one-sentence1">Other Worlds</span>
                  </p>
                </hgroup>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testWhitespace4() throws {
        let xml = TestInputStrings.whiteSpace4
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.4">They were paying him a peppercorn retainer and keeping his access accounts live, with a view to ultimately publishing </span><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1">Forked Tongues: The SocioPsychoLinguistics of the Ariekei</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.1">.</span></span>
                </p>
              </body>
            </html>
            """
        
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testWhitespace5() throws {
        let xml = """
            <div class="tx1"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.1">“</span><b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1">J</span></b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.1">ad boil the bastard in his own fish sauce!” </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.2">Rasic snarled under his breath as he scrubbed at a stained pot. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.3">“We might as well have joined the Sleepless Ones and gotten some holy credit for being up all fucking night!”</span></div>
            """
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <div class="tx1">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.1">“</span><b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1">J</span></b><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.1">ad boil the bastard in his own fish sauce!” </span></span>
                  <span id="chapter_one-sentence1"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.2">Rasic snarled under his breath as he scrubbed at a stained pot. </span></span>
                  <span id="chapter_one-sentence2"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.3">“We might as well have joined the Sleepless Ones and gotten some holy credit for being up all fucking night!”</span></span>
                </div>
              </body>
            </html>
            """
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    
    func testMergeDup2() throws {
        let xml = TestInputStrings.dup2
        /*
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <div class="fmtx">
                  <span id="chapter_one-sentence0"><span id="kobo.85.1" class="calibre3">An unpleasantness was a cart rumbling through the street below one’s bedroom too early in the morning.</span></span>
                  <span id="chapter_one-sentence1"><span id="kobo.85.2" class="calibre3">It was water in one’s boots on winter roads, a chest cough on a cold day, a bitter wind finding a chink in walls; it was sour wine, stringy meat, a tedious sermon in chapel, a ceremony running long in summer heat.</span></span>
                </div>
                <div class="fmtx">
                  <span id="kobo.86.1" class="calibre3"><span id="chapter_one-sentence2">Unpleasantness was not the plague and burying children, it was not Sarantine Fire, not the Day of the Dead, or the <i class="calibre7">zubir</i> of the Aldwood appearing out of fog with blood dripping from its horns, it was not .<span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span><span id="kobo.86.4" class="calibre3"> this.</span></span></span>
                  <span id="chapter_one-sentence3"><span id="kobo.86.5" class="calibre3">It was not this.</span></span>
                </div>
              </body>
            </html>
            """
        */

        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html>
          <head/>
          <body>
            <div class="fmtx">
              <span id="chapter_one-sentence0"><span id="kobo.85.1" class="calibre3">An unpleasantness was a cart rumbling through the street below one’s bedroom too early in the morning.</span></span>
              <span id="chapter_one-sentence1"><span id="kobo.85.2" class="calibre3">It was water in one’s boots on winter roads, a chest cough on a cold day, a bitter wind finding a chink in walls; it was sour wine, stringy meat, a tedious sermon in chapel, a ceremony running long in summer heat.</span></span>
            </div>
            <div class="fmtx">
              <span id="chapter_one-sentence2"><span id="kobo.86.1" class="calibre3">Unpleasantness was not the plague and burying children, it was not Sarantine Fire, not the Day of the Dead, or the <i class="calibre7">zubir</i> of the Aldwood appearing out of fog with blood dripping from its horns, it was not .</span><span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span><span id="kobo.86.4" class="calibre3"> this.</span></span>
              <span id="chapter_one-sentence3"><span id="kobo.86.5" class="calibre3">It was not this.</span></span>
            </div>
          </body>
        </html>
        """

        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    
    func testEmptySpan() throws {
        let xml = """
                <p class="TX">He spread his hands. &#x201C;I told you, Marty. The status quo is rot<span role="doc-pagebreak" epub:type="pagebreak" id="pg_139" aria-label=" Page 139. "/>ten, but it&#x2019;s our kind of rotten. We don&#x2019;t want you to die&#x2014;our job is to protect you. But we&#x2019;re also protecting all the other people who will be collateral damage if you <i>don&#x2019;t</i> die. We have substantial resources&#x2014;the civil asset forfeiture program means that any time we run short on funds, we just seize one of the many bank accounts we&#x2019;re keeping tabs on. We can afford this, and it solves everyone&#x2019;s problems.&#x201D;</p>
            """
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p class="TX">
                  <span id="chapter_one-sentence0">He spread his hands.</span>
                  <span id="chapter_one-sentence1">“I told you, Marty.</span>
                  <span id="chapter_one-sentence2">The status quo is rot<span role="doc-pagebreak" epub:type="pagebreak" id="pg_139" aria-label=" Page 139. "/>ten, but it’s our kind of rotten.</span>
                  <span id="chapter_one-sentence3">We don’t want you to die—our job is to protect you.</span>
                  <span id="chapter_one-sentence4">But we’re also protecting all the other people who will be collateral damage if you <i>don’t</i> die.</span>
                  <span id="chapter_one-sentence5">We have substantial resources—the civil asset forfeiture program means that any time we run short on funds, we just seize one of the many bank accounts we’re keeping tabs on.</span>
                  <span id="chapter_one-sentence6">We can afford this, and it solves everyone’s problems.”</span>
                </p>
              </body>
            </html>
            """
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testEmptySpan2() throws {
        let xml = """
                 <p class="dl" id="ji256"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.15.1">S</span><span class="small-caps"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1">ATURDAY</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">, F</span><span class="small-caps"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1">EBRUARY</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.19.1"> 1, 2025</span></p>
            """
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p class="dl" id="ji256">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.15.1">S</span><span class="small-caps"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1">ATURDAY</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">, F</span><span class="small-caps"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1">EBRUARY</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.19.1"> 1, 2025</span></span>
                </p>
              </body>
            </html>
            """
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testFirstSentenceBlank() throws {
        let xml = """
            <body epub:type="bodymatter">
              <section epub:type="chapter" role="doc-chapter" aria-labelledby="ch1">
                <span role="doc-pagebreak" epub:type="pagebreak" id="pg_1" aria-label="1"/>
                <hgroup>
                  <h1 class="CHAPTER" id="ch1">
                    <span class="CN"><a href="contents.xhtml#c_ch1"><b>1</b></a></span>
                    <span class="CT"><a href="contents.xhtml#c_ch1"><b>PANIC! AT THE SPONSORAMA</b></a></span>
                  </h1>
                </hgroup>
              </section>
            </body>
            """
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body epub:type="bodymatter">
                <section epub:type="chapter" role="doc-chapter" aria-labelledby="ch1">
                  <span role="doc-pagebreak" epub:type="pagebreak" id="pg_1" aria-label="1"/>
                  <hgroup>
                    <h1 class="CHAPTER" id="ch1">
                      <span id="chapter_one-sentence0"><span class="CN"><a href="contents.xhtml#c_ch1"><b>1</b></a></span> <span class="CT"><a href="contents.xhtml#c_ch1"><b>PANIC! </b></a></span></span>
                      <span id="chapter_one-sentence1"><span class="CT"><a href="contents.xhtml#c_ch1"><b>AT THE SPONSORAMA</b></a></span></span>
                    </h1>
                  </hgroup>
                </section>
              </body>
            </html>
            """
        let sentences = try getXHtmlSentences(from: xml)
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
    
    func testTagWordsWithItalic() throws {
        let xml = """
        <div class="fmtx"><span id="kobo.110.1" class="calibre3">A woman <i class="calibre7">could</i> change the world.</span></div>
        """
        let words = ["A woman ","could ", "change ", "the ", "world."]
        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html>
          <head/>
          <body>
            <div class="fmtx">
              <span id="kobo.110.1" class="calibre3"><span id="chapter_one-sentence0">A woman </span><span id="chapter_one-sentence1"><i class="calibre7">could</i></span> <span id="chapter_one-sentence2">change </span><span id="chapter_one-sentence3">the </span><span id="chapter_one-sentence4">world.</span></span>
            </div>
          </body>
        </html>
        """
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: words, in: doc, chapterId: "chapter_one")
        
        XCTAssert(result == expected)
    }
    

    
    func testTagWordGroupsWithItalic() throws {
        let xml = """
            <p><i>One of the doctors</i> <span role="doc-pagebreak" epub:type="pagebreak" id="pg_231" aria-label=" Page 231. "/><i>that works here is known for being generous with prescriptions.</i></p>
        """
        let words = [
            "One of the doctors that works here ",
            "is known for ",
            "being ",
            "generous with prescriptions."
        ]
        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html>
          <head/>
          <body>
            <p>
              <span id="chapter_one-sentence0"><i>One of the doctors</i> <span role="doc-pagebreak" epub:type="pagebreak" id="pg_231" aria-label=" Page 231. "/><i>that works here </i></span>
              <span id="chapter_one-sentence1"><i>is known for </i></span>
              <span id="chapter_one-sentence2"><i>being </i></span>
              <span id="chapter_one-sentence3"><i>generous with prescriptions.</i></span>
            </p>
          </body>
        </html>
        """
        let doc: Document = try SwiftSoup.parse(xml)
        let result = try xmlTagger.tagAndFormat(sentences: words, in: doc, chapterId: "chapter_one")
        
        XCTAssert(result == expected)
    }
    
    /*
     * This doesn't work quite right. It adds the space before the <br/>
     func testTagWordGroupsWithBr() throws {
     let xml = """
     <blockquote>
     <p class="EXF1"><span class="eSANS_Caflisch_Script_Pro_Light_11">I have made a mistake, one I hope I will be able to correct.</span>
     <br/>&#x2005;&#x2005;&#x2005;&#x2005;&#x2005;<span class="eSANS_Caflisch_Script_Pro_Light_11">If I can&#x2019;t have Red, then I will have to kill him.</span></p>
     </blockquote>
     """
     
     let doc: Document = try SwiftSoup.parse(xml)
     let words = [
     "I have ",
     "made a mistake, ",
     "one I hope I will be able to ",
     "correct. &#x2005;&#x2005;&#x2005;&#x2005;&#x2005;",
     "If I can’t ",
     "have Red, ",
     "then I will ",
     "have to kill ",
     "him."
     ]
     
     let expected = """
     
     """
     let result = try xmlTagger.tagAndFormat(sentences: words, in: doc, chapterId: "chapter_one")
     
     XCTAssert(result == expected)
     }*/
    
    /*
     <i>One of the doctors</i> <span role="doc-pagebreak" epub:type="pagebreak" id="pg_231" aria-label=" Page 231. "/><i>that works here is known for being generous with prescriptions.</i></p>
     */
    
    
    func testEmptySpansCheck() throws {
        let xml = """
            <html>
             <head></head>
             <body>
              <div class="fmtx">
               <span id="chapter_one-sentence0">
                <span id="kobo.52.1" class="calibre3">
                 <i class="calibre7">
                  It 
                 </i>
                 <i class="calibre7">
                  is 
                 </i>
                 <i class="calibre7">
                  about 
                 </i>
                 <i class="calibre7">
                  your 
                 </i>
                 <i class="calibre7">
                  sister
                 </i>
                </span>
               </span>
               <span id="chapter_one-sentence1"></span>
               <span id="chapter_one-sentence2"></span>
               <span id="chapter_one-sentence3"></span>
               <span id="kobo.52.2" class="calibre3">
                <span id="chapter_one-sentence4">
                 , 
                </span>
                <span id="chapter_one-sentence5">
                 the 
                </span>
                <span id="chapter_one-sentence6">
                 poet 
                </span>
                <span id="chapter_one-sentence7">
                 had 
                </span>
                <span id="chapter_one-sentence8">
                 said.
                </span>
               </span>
              </div>
             </body>
            </html>
            """
        
        let doc: Document = try SwiftSoup.parse(xml)
        let emptySpans = try xmlTagger.findEmptySentenceSpans(in: doc)
        XCTAssertEqual(emptySpans.count, 3)
    }
    
    func testDupIds251_8() throws {
        let xml = """
        <span id="kobo.251.8" class="calibre3"> li <i class="calibre7">lorem ipsum dolor sit</i>  <br class="calibre6"/><i class="calibre7">Consectetur adipiscing elit.</i>  <br class="calibre6"/><i class="calibre7">Sed do eiusmod tempor</i>  <br class="calibre6"/><i class="calibre7">Incididunt ut labore et dolore.</i>  <br class="calibre6"/><i class="calibre7">Ut enim ad minim veniam?</i>  <br class="calibre6"/><i class="calibre7">Quis nostrud exercitation ullamco.</i></span>
        """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body><span id="kobo.251.8" class="calibre3"><span id="chapter_one-sentence0"> li <i class="calibre7">lorem ipsum dolor sit</i> <br class="calibre6"/><i class="calibre7">Consectetur adipiscing elit.</i></span> <br class="calibre6"/><span id="chapter_one-sentence1"><i class="calibre7">Sed do eiusmod tempor</i> <br class="calibre6"/><i class="calibre7">Incididunt ut labore et dolore.</i></span> <br class="calibre6"/><span id="chapter_one-sentence2"><i class="calibre7">Ut enim ad minim veniam?</i></span> <br class="calibre6"/><span id="chapter_one-sentence3"><i class="calibre7">Quis nostrud exercitation ullamco.</i></span></span></body>
            </html>
            """
        let doc: Document = try SwiftSoup.parse(xml)
        let sentences = try getXHtmlSentences(from: xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        
        XCTAssert(result == expected)
    }
    
    func testIndentExtractedToEmpty() throws {
        let xml = TestInputStrings.indentExtractedToEmpty

        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html>
          <head/>
          <body>
            <p class="indent">
              <span id="chapter_one-sentence0"><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.25.1">Friends</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.26.1">, they shouted, </span><i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.27.1">tell us what we can do, why are you here</span></i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.1">? </span></span>
              <span id="chapter_one-sentence1"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.2">They retreated at the head of the Ariekene crowd, ignored. </span></span>
              <span id="chapter_one-sentence2"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.3">Someone had turned on the light of a church, as if it were Utuday, and its beam rotated overhead. </span></span>
              <span id="chapter_one-sentence3"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.4">The Hosts began to speak, to shout, each in their two voices. </span></span>
              <span id="chapter_one-sentence4"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.5">A cacophony at first, a mix of speech and sounds I think weren’t speech, and out of that came a chant. </span></span>
              <span id="chapter_one-sentence5"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.28.6">Several words I didn’t know, and one I did.</span></span>
            </p>
            <p class="indent">
              <span id="chapter_one-sentence6"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.29.1">“</span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.30.1"><img src="../images/Miev_9780345524515_epub_L06_r1.jpg" alt=""/></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.31.1"> … </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.32.1"><img src="../images/Miev_9780345524515_epub_L06_r1.jpg" alt=""/></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.33.1"> … </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.34.1"><img src="../images/Miev_9780345524515_epub_L06_r1.jpg" alt=""/></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.35.1"> …”</span></span>
            </p>
          </body>
        </html>
        """
        
        try assertSentenceTags(xml: xml, expected: expected)
    }
    
    func testPoem() throws {
        let xml = """
                    <blockquote epub:type="z3998:poem">
                        <p>
                            <span>“You are old, Father William,” the young man said,</span>
                            <br/>
                            <span class="i1">“And your hair has become very white;</span>
                            <br/>
                            <span>And yet you incessantly stand on your head⁠—</span>
                            <br/>
                            <span class="i1">Do you think, at your age, it is right?”</span>
                        </p>
                        <p>
                            <span>“In my youth,” Father William replied to his son,</span>
                            <br/>
                            <span class="i1">“I feared it might injure the brain;</span>
                            <br/>
                            <span>But, now that I’m perfectly sure I have none,</span>
                            <br/>
                            <span class="i1">Why, I do it again and again.”</span>
                        </p>
                    </blockquote>
                    <figure id="illustration-17">
                        <img alt="A young man in rural costume backs away from a doorway as an old fat man somersaults through it." src="../images/illustration-17.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
                    </figure>
                    <blockquote epub:type="z3998:poem">
                        <p>
                            <span>“You are old,” said the youth, “as I mentioned before,</span>
                            <br/>
                            <span class="i1">and have grown most uncommonly fat;</span>
                            <br/>
                            <span>Yet you turned a back-somersault in at the door⁠—</span>
                            <br/>
                            <span class="i1">Pray, what is the reason of that?”</span>
                        </p>
                        <p>
                            <span>“In my youth,” said the sage, as he shook his grey locks,</span>
                            <br/>
                            <span class="i1">“I kept all my limbs very supple</span>
                            <br/>
                            <span>By the use of this ointment⁠—one shilling the box⁠—</span>
                            <br/>
                            <span class="i1">Allow me to sell you a couple?”</span>
                        </p>
                    </blockquote>
                    <figure id="illustration-18">
                        <img alt="A young man in rural costume lifts the covers from a empty plates and stares at a fat old man sitting by a fireplace." src="../images/illustration-18.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
                    </figure>
                    <blockquote epub:type="z3998:poem">
                        <p>
                            <span>“You are old,” said the youth, “and your jaws are too weak</span>
                            <br/>
                            <span class="i1">For anything tougher than suet;</span>
                            <br/>
                            <span>Yet you finished the goose, with the bones and the beak⁠—</span>
                            <br/>
                            <span class="i1">Pray how did you manage to do it?”</span>
                        </p>
                        <p>
                            <span>“In my youth,” said his father, “I took to the law,</span>
                            <br/>
                            <span class="i1">And argued each case with my wife;</span>
                            <br/>
                            <span>And the muscular strength, which it gave to my jaw,</span>
                            <br/>
                            <span class="i1">Has lasted the rest of my life.”</span>
                        </p>
                    </blockquote>
                    <figure id="illustration-19">
                        <img alt="A young man in rural costume stares in amazement at an old fat man who is balancing a wriggling eel on his nose." src="../images/illustration-19.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
                    </figure>
                    <blockquote epub:type="z3998:poem">
                        <p>
                            <span>“You are old,” said the youth, “one would hardly suppose</span>
                            <br/>
                            <span class="i1">That your eye was as steady as ever;</span>
                            <br/>
                            <span>Yet you balanced an eel on the end of your nose⁠—</span>
                            <br/>
                            <span class="i1">What made you so awfully clever?”</span>
                        </p>
                        <p>
                            <span>“I have answered three questions, and that is enough,”</span>
                            <br/>
                            <span class="i1">Said his father; “don’t give yourself airs!</span>
                            <br/>
                            <span>Do you think I can listen all day to such stuff?</span>
                            <br/>
                            <span class="i1">Be off, or I’ll kick you down stairs!”</span>
                        </p>
                    </blockquote>
        """
        
        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html>
          <head/>
          <body>
            <blockquote epub:type="z3998:poem">
              <p>
                <span id="chapter_one-sentence0"><span>“You are old, Father William,” the young man said,</span> <br/><span class="i1">“And your hair has become very white;</span> <br/><span>And yet you incessantly stand on your head⁠—</span> <br/><span class="i1">Do you think, at your age, it is right?”</span></span>
              </p>
              <p>
                <span id="chapter_one-sentence1"><span>“In my youth,” Father William replied to his son,</span> <br/><span class="i1">“I feared it might injure the brain;</span> <br/><span>But, now that I’m perfectly sure I have none,</span> <br/><span class="i1">Why, I do it again and again.”</span></span>
              </p>
            </blockquote>
            <figure id="illustration-17">
              <img alt="A young man in rural costume backs away from a doorway as an old fat man somersaults through it." src="../images/illustration-17.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
            </figure>
            <blockquote epub:type="z3998:poem">
              <p>
                <span id="chapter_one-sentence2"><span>“You are old,” said the youth, “as I mentioned before,</span> <br/><span class="i1">and have grown most uncommonly fat;</span> <br/><span>Yet you turned a back-somersault in at the door⁠—</span> <br/><span class="i1">Pray, what is the reason of that?”</span></span>
              </p>
              <p>
                <span id="chapter_one-sentence3"><span>“In my youth,” said the sage, as he shook his grey locks,</span> <br/><span class="i1">“I kept all my limbs very supple</span> <br/><span>By the use of this ointment⁠—one shilling the box⁠—</span> <br/><span class="i1">Allow me to sell you a couple?”</span></span>
              </p>
            </blockquote>
            <figure id="illustration-18">
              <img alt="A young man in rural costume lifts the covers from a empty plates and stares at a fat old man sitting by a fireplace." src="../images/illustration-18.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
            </figure>
            <blockquote epub:type="z3998:poem">
              <p>
                <span id="chapter_one-sentence4"><span>“You are old,” said the youth, “and your jaws are too weak</span> <br/><span class="i1">For anything tougher than suet;</span> <br/><span>Yet you finished the goose, with the bones and the beak⁠—</span> <br/><span class="i1">Pray how did you manage to do it?”</span></span>
              </p>
              <p>
                <span id="chapter_one-sentence5"><span>“In my youth,” said his father, “I took to the law,</span> <br/><span class="i1">And argued each case with my wife;</span> <br/><span>And the muscular strength, which it gave to my jaw,</span> <br/><span class="i1">Has lasted the rest of my life.”</span></span>
              </p>
            </blockquote>
            <figure id="illustration-19">
              <img alt="A young man in rural costume stares in amazement at an old fat man who is balancing a wriggling eel on his nose." src="../images/illustration-19.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
            </figure>
            <blockquote epub:type="z3998:poem">
              <p>
                <span id="chapter_one-sentence6"><span>“You are old,” said the youth, “one would hardly suppose</span> <br/><span class="i1">That your eye was as steady as ever;</span> <br/><span>Yet you balanced an eel on the end of your nose⁠—</span> <br/><span class="i1">What made you so awfully clever?”</span></span>
              </p>
              <p>
                <span id="chapter_one-sentence7"><span>“I have answered three questions, and that is enough,”</span> <br/><span class="i1">Said his father; “don’t give yourself airs!</span> <br/></span>
                <span id="chapter_one-sentence8"><span>Do you think I can listen all day to such stuff?</span> <br/></span>
                <span id="chapter_one-sentence9"><span class="i1">Be off, or I’ll kick you down stairs!”</span></span>
              </p>
            </blockquote>
          </body>
        </html>
        """
        
        try assertSentenceTags(xml: xml, expected: expected)
    }
    
    func assertSentenceTags( xml:String, expected:String ) throws {
        let doc: Document = try SwiftSoup.parse(xml)
        let sentences = try getXHtmlSentences(from: xml)
        let result = try xmlTagger.tagAndFormat(sentences: sentences, in: doc, chapterId: "chapter_one")
        XCTAssert(result == expected)
    }
}

class WordTagsTests: XCTestCase {
    let session = try! buildTestSession(cfg: .init(modelFile: "", granularity: .word ))
    var tagger:XHTMLTagger { XHTMLTagger(session: session) }
    
    func testTagWordsWithItalic2() throws {
        let xml = """
        <div class="fmtx"><i class="calibre7"><span id="kobo.52.1" class="calibre3">It is about your sister</span></i><span id="kobo.52.2" class="calibre3">, the poet had said.</span></div>
        """
        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html>
          <head/>
          <body>
            <div class="fmtx">
              <span id="kobo.52.1" class="calibre3"><span id="chapter_one-sentence0"><i class="calibre7">It </i></span><span id="chapter_one-sentence1"><i class="calibre7">is </i></span><span id="chapter_one-sentence2"><i class="calibre7">about </i></span><span id="chapter_one-sentence3"><i class="calibre7">your </i></span></span>
              <span id="kobo.52.2" class="calibre3"><span id="chapter_one-sentence4"><i class="calibre7">sister</i>, </span><span id="chapter_one-sentence5">the </span><span id="chapter_one-sentence6">poet </span><span id="chapter_one-sentence7">had </span><span id="chapter_one-sentence8">said.</span></span>
            </div>
          </body>
        </html>
        """
        try assertWordTags(xml: xml, expected: expected)
    }
    
    /*
    func testTagWordsSoftPageBreaks() throws {
        let xml = TestInputStrings.pageBreaks
        let expected = """
        """
        
        try assertWordTags(xml: xml, expected: expected)

    }*/
    
    func assertWordTags( xml:String, expected:String ) throws {
        let doc: Document = try SwiftSoup.parse(xml)
        let sentences = try getXHtmlSentences(from: xml)
        let words = sentences.flatMap { Tokenizer().tokenizeWords(text: $0) }
        try tagger.tag(sentences: words, in: doc, chapterId: "chapter_one-sentence")
        let result = try tagger.prepareXhtmlOutput(from: doc)

        XCTAssert(result == expected)
    }
}

class NestedTagsTests: XCTestCase {
    let session = try! buildTestSession(cfg: .init(modelFile: "", granularity: .word, granularityExpansion: .scope(.sentence)))
    var tagger:XHTMLTagger { XHTMLTagger(session: session) }

    func testSimpleNestedTagging() throws {
        let xml = """
            <p>This is a sentence with a few words in it.</p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">This </span>is </span>a </span>sentence </span>with </span>a </span>few </span>words </span>in </span>it.</span></span>
                </p>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    
    func testComplexNestedTagging() throws {
        let xml = """
            <?xml version="1.0" encoding="UTF-8" standalone="no"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
            <head>
            </head>
            <body>
               <p class="indent"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1">Bren escorted me, with no one else, no shiftparents, though he had no official role in Embassytown. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2">(I didn’t know that then.) That was a time, though, before he withdrew from the last of such informal Staff-like roles. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3">He tried to be kind to me. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4">I remember we skirted Embassytown’s edges and I saw for the first time the scale of the enormous throats that delivered biorigging and supplies to us. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5">They flexed, wet and warm ends of siphons extending kilometres beyond our boundaries. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6">I saw other craft over the city: some biorigged, some old Terretech, some chimerical.</span>
               </p>
            </body>
            </html>
"""
        
/*
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
              <head/>
              <body>
                <p class="indent">
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1"><span id="chapter_one-sentence0"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">Bren </span>escorted </span>me, </span>with </span>no </span>one </span>else, </span>no </span>shiftparents, </span>though </span>he </span>had </span>no </span>official </span>role </span>in </span>Embassytown. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2"><span id="chapter_one-sentence1"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17">(I </span>didn’t </span>know </span>that </span>then.) </span></span><span id="chapter_one-sentence2"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22">That </span>was </span>a </span>time, </span>though, </span>before </span>he </span>withdrew </span>from </span>the </span>last </span>of </span>such </span>informal </span>Staff-like </span>roles. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3"><span id="chapter_one-sentence3"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38">He </span>tried </span>to </span>be </span>kind </span>to </span>me. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4"><span id="chapter_one-sentence4"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45">I </span>remember </span>we </span>skirted </span>Embassytown’s </span>edges </span>and </span>I </span>saw </span>for </span>the </span>first </span>time </span>the </span>scale </span>of </span>the </span>enormous </span>throats </span>that </span>delivered </span>biorigging </span>and </span>supplies </span>to </span>us. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5"><span id="chapter_one-sentence5"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71">They </span>flexed, </span>wet </span>and </span>warm </span>ends </span>of </span>siphons </span>extending </span>kilometres </span>beyond </span>our </span>boundaries. </span></span></span>
                  <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6"><span id="chapter_one-sentence6"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84">I </span>saw </span>other </span>craft </span>over </span>the </span>city: </span>some </span>biorigged, </span>some </span>old </span>Terretech, </span>some </span>chimerical.</span></span></span>
                </p>
              </body>
            </html>
            """
*/
        
        let expected = """
        <?xml version="1.0" encoding="utf-8"?>
        <html xmlns="http://www.w3.org/1999/xhtml" xmlns:ops="http://www.idpf.org/2007/ops" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
          <head/>
          <body>
            <p class="indent">
              <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.1"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">Bren </span>escorted </span>me, </span>with </span>no </span>one </span>else, </span>no </span>shiftparents, </span>though </span>he </span>had </span>no </span>official </span>role </span>in </span>Embassytown. </span></span></span>
              <span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.2"><span id="chapter_one-sentence1"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17">(I </span>didn’t </span>know </span>that </span>then.) </span></span><span id="chapter_one-sentence2"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22">That </span>was </span>a </span>time, </span>though, </span>before </span>he </span>withdrew </span>from </span>the </span>last </span>of </span>such </span>informal </span>Staff-like </span>roles. </span></span></span>
              <span id="chapter_one-sentence3"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.3"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38">He </span>tried </span>to </span>be </span>kind </span>to </span>me. </span></span></span>
              <span id="chapter_one-sentence4"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.4"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45">I </span>remember </span>we </span>skirted </span>Embassytown’s </span>edges </span>and </span>I </span>saw </span>for </span>the </span>first </span>time </span>the </span>scale </span>of </span>the </span>enormous </span>throats </span>that </span>delivered </span>biorigging </span>and </span>supplies </span>to </span>us. </span></span></span>
              <span id="chapter_one-sentence5"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.5"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71">They </span>flexed, </span>wet </span>and </span>warm </span>ends </span>of </span>siphons </span>extending </span>kilometres </span>beyond </span>our </span>boundaries. </span></span></span>
              <span id="chapter_one-sentence6"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.70.6"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84">I </span>saw </span>other </span>craft </span>over </span>the </span>city: </span>some </span>biorigged, </span>some </span>old </span>Terretech, </span>some </span>chimerical.</span></span></span>
            </p>
          </body>
        </html>
        """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedWhitepace4() throws {
        let xml = TestInputStrings.whiteSpace4
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.3.1"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.2.4"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">They </span>were </span>paying </span>him </span>a </span>peppercorn </span>retainer </span>and </span>keeping </span>his </span>access </span>accounts </span>live, </span>with </span>a </span>view </span>to </span>ultimately </span>publishing </span></span><i>Forked </i></span><i>Tongues: </i></span><i>The </i></span><i>SocioPsychoLinguistics </i></span><i>of </i></span><i>the </i></span><i>Ariekei</i><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.4.1">.</span></span></span></span>
                </p>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedSoftPageBreaks() throws {
        let xml = TestInputStrings.pageBreaks
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" lang="en-US" xml:lang="en-US">
              <head>
                <title>Chapter 1, Black Powder War</title>
                <meta charset="utf-8"/>
                <link href="../css/prh_resets.css" rel="stylesheet" type="text/css"/>
                <link href="../css/rh_static.css" rel="stylesheet" type="text/css"/>
                <link href="../css/9780345493439_style.css" rel="stylesheet" type="text/css"/>
                <meta content="urn:uuid:52698e83-e600-48be-b763-c64bde1e3e0c" name="Adept.expected.resource"/>
              </head>
              <body>
                <a id="d1-d2s6d3s2"/>
                <div class="page_top_padding">
                  <span epub:type="pagebreak" id="page_9" role="doc-pagebreak" title="9"/>
                  <h1 class="para-cn-chap-pg trajan-pro-3">
                    <span id="chapter_one-sentence0"><span id="chapter_one-word1"><span id="chapter_one-word0">CHAPTER </span>1</span></span>
                  </h1>
                  <div class="para-orn">
                    <span class="figure figure_dingbat"><img alt="" class="height_1em" role="presentation" src="../images/Novi_9780345493439_epub3_001_r1.jpg"/></span>
                  </div>
                  <p class="para-pf dropcaps3line char-dropcap-DC trajan-pro-3-dc" style="text-indent:0;">
                    <span id="chapter_one-sentence1"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2">The </span>hot </span>wind </span>blowing </span>into </span>Macao </span>was </span>sluggish </span>and </span>unrefreshing, </span>only </span>stirring </span>up </span>the </span>rotting </span>salt </span>smell </span>of </span>the </span>harbor, </span>the </span>fish-corpses </span>and </span>great </span>knots </span>of </span>black-red </span>seaweed, </span>the </span>effluvia </span>of </span>human </span>and </span>dragon </span>wastes. </span></span>
                    <span id="chapter_one-sentence2"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37">Even </span>so </span>the </span>sailors </span>were </span>sitting </span>crowded </span>along </span>the </span>rails </span>of </span>the </span><i class="char-i">Allegiance</i></span> for </span>a </span>breath </span>of </span>the </span>moving </span>air, </span>leaning </span>against </span>one </span>another </span>to </span>get </span>a </span>little </span>room. </span></span>
                    <span id="chapter_one-sentence3"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66">A </span>little </span>scuffling </span>broke </span>out </span>amongst </span>them </span>from </span>time </span>to </span>time, </span>a </span>dull </span>exchange </span>of </span>shoving </span>back </span>and </span>forth, </span>but </span>these </span>quarrels </span>died </span>almost </span>at </span>once </span>in </span>the </span>punishing </span>heat.</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence4"><span id="chapter_one-word120"><span id="chapter_one-word119"><span id="chapter_one-word118"><span id="chapter_one-word117"><span id="chapter_one-word116"><span id="chapter_one-word115"><span id="chapter_one-word114"><span id="chapter_one-word113"><span id="chapter_one-word112"><span id="chapter_one-word111"><span id="chapter_one-word110"><span id="chapter_one-word109"><span id="chapter_one-word108"><span id="chapter_one-word107"><span id="chapter_one-word106"><span id="chapter_one-word105"><span id="chapter_one-word104"><span id="chapter_one-word103"><span id="chapter_one-word102"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98"><span id="chapter_one-word97"><span id="chapter_one-word96">Temeraire </span>lay </span>disconsolately </span>upon </span>the </span>dragondeck, </span>gazing </span>towards </span>the </span>white </span>haze </span>of </span>the </span>open </span>ocean, </span>the </span>aviators </span>on </span>duty </span>lying </span>half-asleep </span>in </span>his </span>great </span>shadow. </span></span>
                    <span id="chapter_one-sentence5"><span id="chapter_one-word148"><span id="chapter_one-word147"><span id="chapter_one-word146"><span id="chapter_one-word145"><span id="chapter_one-word144"><span id="chapter_one-word143"><span id="chapter_one-word142"><span id="chapter_one-word141"><span id="chapter_one-word140"><span id="chapter_one-word139"><span id="chapter_one-word138"><span id="chapter_one-word137"><span id="chapter_one-word136"><span id="chapter_one-word135"><span id="chapter_one-word134"><span id="chapter_one-word133"><span id="chapter_one-word132"><span id="chapter_one-word131"><span id="chapter_one-word130"><span id="chapter_one-word129"><span id="chapter_one-word128"><span id="chapter_one-word127"><span id="chapter_one-word126"><span id="chapter_one-word125"><span id="chapter_one-word124"><span id="chapter_one-word123"><span id="chapter_one-word122"><span id="chapter_one-word121">Laurence </span>himself </span>had </span>sacrificed </span>dignity </span>so </span>far </span>as </span>to </span>take </span>off </span>his </span>coat, </span>as </span>he </span>was </span>sitting </span>in </span>the </span>crook </span>of </span>Temeraire’s </span>foreleg </span>and </span>so </span>concealed </span>from </span>view.</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence6"><span id="chapter_one-word209"><span id="chapter_one-word208"><span id="chapter_one-word207"><span id="chapter_one-word206"><span id="chapter_one-word205"><span id="chapter_one-word204"><span id="chapter_one-word203"><span id="chapter_one-word202"><span id="chapter_one-word201"><span id="chapter_one-word200"><span id="chapter_one-word199"><span id="chapter_one-word198"><span id="chapter_one-word197"><span id="chapter_one-word196"><span id="chapter_one-word195"><span id="chapter_one-word194"><span id="chapter_one-word193"><span id="chapter_one-word192"><span id="chapter_one-word191"><span id="chapter_one-word190"><span id="chapter_one-word189"><span id="chapter_one-word188"><span id="chapter_one-word187"><span id="chapter_one-word186"><span id="chapter_one-word185"><span id="chapter_one-word184"><span id="chapter_one-word183"><span id="chapter_one-word182"><span id="chapter_one-word181"><span id="chapter_one-word180"><span id="chapter_one-word179"><span id="chapter_one-word178"><span id="chapter_one-word177"><span id="chapter_one-word176"><span id="chapter_one-word175"><span id="chapter_one-word174"><span id="chapter_one-word173"><span id="chapter_one-word172"><span id="chapter_one-word171"><span id="chapter_one-word170"><span id="chapter_one-word169"><span id="chapter_one-word168"><span id="chapter_one-word167"><span id="chapter_one-word166"><span id="chapter_one-word165"><span id="chapter_one-word164"><span id="chapter_one-word163"><span id="chapter_one-word162"><span id="chapter_one-word161"><span id="chapter_one-word160"><span id="chapter_one-word159"><span id="chapter_one-word158"><span id="chapter_one-word157"><span id="chapter_one-word156"><span id="chapter_one-word155"><span id="chapter_one-word154"><span id="chapter_one-word153"><span id="chapter_one-word152"><span id="chapter_one-word151"><span id="chapter_one-word150"><span id="chapter_one-word149">“I </span>am </span>sure </span>I </span>could </span>pull </span>the </span>ship </span>out </span>of </span>the </span>harbor,” </span>Temeraire </span>said, </span>not </span>for </span>the </span>first </span>time </span>in </span>the </span>past </span>week; </span>and </span>sighed </span>when </span>this </span>amiable </span>plan </span>was </span>again </span>refused: </span>in </span>a </span>calm </span>he </span>might </span>indeed </span>have </span>been </span>able </span>to </span>tow </span>even </span>the </span>enormous </span>dragon </span>transport, </span>but </span>against </span>a </span>direct </span>headwind </span>he </span>could </span>only </span>exhaust </span>himself </span>to </span>no </span>purpose.</span></span>
                  </p>
                  <span epub:type="pagebreak" id="page_10" role="doc-pagebreak" title="10"/>
                  <p class="para-p">
                    <span id="chapter_one-sentence7"><span id="chapter_one-word224"><span id="chapter_one-word223"><span id="chapter_one-word222"><span id="chapter_one-word221"><span id="chapter_one-word220"><span id="chapter_one-word219"><span id="chapter_one-word218"><span id="chapter_one-word217"><span id="chapter_one-word216"><span id="chapter_one-word215"><span id="chapter_one-word214"><span id="chapter_one-word213"><span id="chapter_one-word212"><span id="chapter_one-word211"><span id="chapter_one-word210">“Even </span>in </span>a </span>calm </span>you </span>could </span>scarcely </span>pull </span>her </span>any </span>great </span>distance,” </span>Laurence </span>added </span>consolingly. </span></span>
                    <span id="chapter_one-sentence8"><span id="chapter_one-word266"><span id="chapter_one-word265"><span id="chapter_one-word264"><span id="chapter_one-word263"><span id="chapter_one-word262"><span id="chapter_one-word261"><span id="chapter_one-word260"><span id="chapter_one-word259"><span id="chapter_one-word258"><span id="chapter_one-word257"><span id="chapter_one-word256"><span id="chapter_one-word255"><span id="chapter_one-word254"><span id="chapter_one-word253"><span id="chapter_one-word252"><span id="chapter_one-word251"><span id="chapter_one-word250"><span id="chapter_one-word249"><span id="chapter_one-word248"><span id="chapter_one-word247"><span id="chapter_one-word246"><span id="chapter_one-word245"><span id="chapter_one-word244"><span id="chapter_one-word243"><span id="chapter_one-word242"><span id="chapter_one-word241"><span id="chapter_one-word240"><span id="chapter_one-word239"><span id="chapter_one-word238"><span id="chapter_one-word237"><span id="chapter_one-word236"><span id="chapter_one-word235"><span id="chapter_one-word234"><span id="chapter_one-word233"><span id="chapter_one-word232"><span id="chapter_one-word231"><span id="chapter_one-word230"><span id="chapter_one-word229"><span id="chapter_one-word228"><span id="chapter_one-word227"><span id="chapter_one-word226"><span id="chapter_one-word225">“A </span>few </span>miles </span>may </span>be </span>of </span>some </span>use </span>out </span>in </span>the </span>open </span>ocean, </span>but </span>at </span>present </span>we </span>may </span>as </span>well </span>stay </span>in </span>harbor, </span>and </span>be </span>a </span>little </span>more </span>comfortable; </span>we </span>would </span>make </span>very </span>little </span>speed </span>even </span>if </span>we </span>could </span>get </span>her </span>out.”</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence9"><span id="chapter_one-word293"><span id="chapter_one-word292"><span id="chapter_one-word291"><span id="chapter_one-word290"><span id="chapter_one-word289"><span id="chapter_one-word288"><span id="chapter_one-word287"><span id="chapter_one-word286"><span id="chapter_one-word285"><span id="chapter_one-word284"><span id="chapter_one-word283"><span id="chapter_one-word282"><span id="chapter_one-word281"><span id="chapter_one-word280"><span id="chapter_one-word279"><span id="chapter_one-word278"><span id="chapter_one-word277"><span id="chapter_one-word276"><span id="chapter_one-word275"><span id="chapter_one-word274"><span id="chapter_one-word273"><span id="chapter_one-word272"><span id="chapter_one-word271"><span id="chapter_one-word270"><span id="chapter_one-word269"><span id="chapter_one-word268"><span id="chapter_one-word267">“It </span>seems </span>a </span>great </span>pity </span>to </span>me </span>that </span>we </span>must </span>always </span>be </span>waiting </span>on </span>the </span>wind, </span>when </span>everything </span>else </span>is </span>ready </span>and </span>we </span>are </span>also,” </span>Temeraire </span>said. </span></span>
                    <span id="chapter_one-sentence10"><span id="chapter_one-word309"><span id="chapter_one-word308"><span id="chapter_one-word307"><span id="chapter_one-word306"><span id="chapter_one-word305"><span id="chapter_one-word304"><span id="chapter_one-word303"><span id="chapter_one-word302"><span id="chapter_one-word301"><span id="chapter_one-word300"><span id="chapter_one-word299"><span id="chapter_one-word298"><span id="chapter_one-word297"><span id="chapter_one-word296"><span id="chapter_one-word295"><span id="chapter_one-word294">“I </span>would </span>so </span>like </span>to </span>be </span>home </span><i class="char-i">soon:</i></span> there </span>is </span>so </span>very </span>much </span>to </span>be </span>done.” </span></span>
                    <span id="chapter_one-sentence11"><span id="chapter_one-word318"><span id="chapter_one-word317"><span id="chapter_one-word316"><span id="chapter_one-word315"><span id="chapter_one-word314"><span id="chapter_one-word313"><span id="chapter_one-word312"><span id="chapter_one-word311"><span id="chapter_one-word310">His </span>tail </span>thumped </span>hollowly </span>upon </span>the </span>boards, </span>for </span>emphasis.</span></span>
                  </p>
                  <p class="para-p">
                    <span id="chapter_one-sentence12"><span id="chapter_one-word354"><span id="chapter_one-word353"><span id="chapter_one-word352"><span id="chapter_one-word351"><span id="chapter_one-word350"><span id="chapter_one-word349"><span id="chapter_one-word348"><span id="chapter_one-word347"><span id="chapter_one-word346"><span id="chapter_one-word345"><span id="chapter_one-word344"><span id="chapter_one-word343"><span id="chapter_one-word342"><span id="chapter_one-word341"><span id="chapter_one-word340"><span id="chapter_one-word339"><span id="chapter_one-word338"><span id="chapter_one-word337"><span id="chapter_one-word336"><span id="chapter_one-word335"><span id="chapter_one-word334"><span id="chapter_one-word333"><span id="chapter_one-word332"><span id="chapter_one-word331"><span id="chapter_one-word330"><span id="chapter_one-word329"><span id="chapter_one-word328"><span id="chapter_one-word327"><span id="chapter_one-word326"><span id="chapter_one-word325"><span id="chapter_one-word324"><span id="chapter_one-word323"><span id="chapter_one-word322"><span id="chapter_one-word321"><span id="chapter_one-word320"><span id="chapter_one-word319">“I </span>beg </span>you </span>will </span>not </span>raise </span>your </span>hopes </span>too </span>high,” </span>Laurence </span>said, </span>himself </span>a </span>little </span>hopelessly: </span>urging </span>Temeraire </span>to </span>restraint </span>had </span>so </span>far </span>not </span>produced </span>any </span>effect, </span>and </span>he </span>did </span>not </span>expect </span>a </span>different </span>event </span>now. </span></span>
                    <span id="chapter_one-sentence13"><span id="chapter_one-word368"><span id="chapter_one-word367"><span id="chapter_one-word366"><span id="chapter_one-word365"><span id="chapter_one-word364"><span id="chapter_one-word363"><span id="chapter_one-word362"><span id="chapter_one-word361"><span id="chapter_one-word360"><span id="chapter_one-word359"><span id="chapter_one-word358"><span id="chapter_one-word357"><span id="chapter_one-word356"><span id="chapter_one-word355">“You </span>must </span>be </span>prepared </span>to </span>endure </span>some </span>delays; </span>at </span>home </span>as </span>much </span>as </span>here.”</span></span>
                  </p>
                </div>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedDup2() throws {
        let xml = TestInputStrings.dup2
        /*
        let xml = """
                <div class="fmtx"><span id="kobo.85.1" class="calibre3">An unpleasantness was a cart rumbling through the street below one’s bedroom too early in the morning.</span><span id="kobo.85.2" class="calibre3"> It was water in one’s boots on winter roads, a chest cough on a cold day, a bitter wind finding a chink in walls; it was sour wine, stringy meat, a tedious sermon in chapel, a ceremony running long in summer heat.</span></div>
                <div class="fmtx"><span id="kobo.86.1" class="calibre3">Unpleasantness was not the plague and burying children, it was not Sarantine Fire, not the Day of the Dead, or the <i class="calibre7">zubir</i> of the Aldwood appearing out of fog with blood dripping from its horns, it was not .</span><span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span><span id="kobo.86.4" class="calibre3"> this.</span><span id="kobo.86.5" class="calibre3"> It was not this.</span></div>
                """
         */

        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <div class="fmtx">
                  <span id="chapter_one-sentence0"><span id="kobo.85.1" class="calibre3"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">An </span>unpleasantness </span>was </span>a </span>cart </span>rumbling </span>through </span>the </span>street </span>below </span>one’s </span>bedroom </span>too </span>early </span>in </span>the </span>morning.</span></span></span>
                  <span id="chapter_one-sentence1"><span id="kobo.85.2" class="calibre3"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17">It </span>was </span>water </span>in </span>one’s </span>boots </span>on </span>winter </span>roads, </span>a </span>chest </span>cough </span>on </span>a </span>cold </span>day, </span>a </span>bitter </span>wind </span>finding </span>a </span>chink </span>in </span>walls; </span>it </span>was </span>sour </span>wine, </span>stringy </span>meat, </span>a </span>tedious </span>sermon </span>in </span>chapel, </span>a </span>ceremony </span>running </span>long </span>in </span>summer </span>heat.</span></span></span>
                </div>
                <div class="fmtx">
                  <span id="chapter_one-sentence2"><span id="chapter_one-word97"><span id="kobo.86.1" class="calibre3"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59">Unpleasantness </span>was </span>not </span>the </span>plague </span>and </span>burying </span>children, </span>it </span>was </span>not </span>Sarantine </span>Fire, </span>not </span>the </span>Day </span>of </span>the </span>Dead, </span>or </span>the </span><i class="calibre7">zubir</i></span> of </span>the </span>Aldwood </span>appearing </span>out </span>of </span>fog </span>with </span>blood </span>dripping </span>from </span>its </span>horns, </span>it </span>was </span>not .<span id="kobo.86.2" class="calibre3"> .</span><span id="kobo.86.3" class="calibre3"> .</span></span></span> <span id="kobo.86.4" class="calibre3">this.</span></span></span>
                  <span id="chapter_one-sentence3"><span id="kobo.86.5" class="calibre3"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98">It </span>was </span>not </span>this.</span></span></span>
                </div>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testDeepNesting() throws {
        let xml = """
                    <p class="x04-Body-Text"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.235.1">The moment the man riding for Giraffe goes to change hands, when his control and attention are claimed for a heartbeat or two as he needs to glance down, take his eyes off her, Adria moves Sauradia </span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.236.1">hard</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.1"> back to the right—reins and knees and voice and leaning far over that way—and her grey does exactly what she’s trained him to do, riding for two weeks here, twice a day, every day. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.2">He switches his lead—beautifully, for her—and </span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.238.1">goes by the big man’s horse</span></span> <span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.239.1">on the inside</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.240.1">.</span></p>
                        <p class="x04-Body-Text"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.241.1">She hears a colossal roar as she passes, and because this is about joy and anger, both, because it might be the last time she is in the world like this, free to be what she wants to be, and because the Tower rider is still just behind, she swings her club hard, with her left hand, at the big man just as he is turning back towards her, too late, his own weapon in the wrong hand, and she cracks him on the near forearm, so that he cries out in pain (bones are broken, she knows it) and lets fall his reins and . . .</span></p>
                        <p class="x04-Body-Text"><span id="page_173" epub:type="pagebreak" title="173"/><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.1">It almost works. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.2">His horse skitters awkwardly as she passes him. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.3">The oncoming Tower horse could easily have bumped it, or stumbled avoiding it. </span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.4">But the rider for Tower, that hard southerner who has won here many times, really is good, and he’s been watching, has seen her cut back to the right, and so he is ready, he isn’t too close, and he takes his horse wider left, and past, as well.</span></p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p class="x04-Body-Text">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.1"><span id="chapter_one-word73"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.235.1"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">The </span>moment </span>the </span>man </span>riding </span>for </span>Giraffe </span>goes </span>to </span>change </span>hands, </span>when </span>his </span>control </span>and </span>attention </span>are </span>claimed </span>for </span>a </span>heartbeat </span>or </span>two </span>as </span>he </span>needs </span>to </span>glance </span>down, </span>take </span>his </span>eyes </span>off </span>her, </span>Adria </span>moves </span>Sauradia </span></span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.236.1">hard</span></span></span> back </span>to </span>the </span>right—</span>reins </span>and </span>knees </span>and </span>voice </span>and </span>leaning </span>far </span>over </span>that </span>way—</span>and </span>her </span>grey </span>does </span>exactly </span>what </span>she’s </span>trained </span>him </span>to </span>do, </span>riding </span>for </span>two </span>weeks </span>here, </span>twice </span>a </span>day, </span>every </span>day. </span></span></span>
                  <span id="chapter_one-sentence1"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.239.1"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.238.1"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.237.2"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74">He </span>switches </span>his </span>lead—</span>beautifully, </span>for </span>her—</span>and </span></span><span class="i">goes </span></span><span class="i">by </span></span><span class="i">the </span></span><span class="i">big </span></span><span class="i">man’s </span></span><span class="i">horse</span></span></span> <span class="i">on </span></span><span class="i">the </span></span><span class="i">inside</span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.240.1">.</span></span></span></span>
                </p>
                <p class="x04-Body-Text">
                  <span id="chapter_one-sentence2"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.241.1"><span id="chapter_one-word195"><span id="chapter_one-word194"><span id="chapter_one-word193"><span id="chapter_one-word192"><span id="chapter_one-word191"><span id="chapter_one-word190"><span id="chapter_one-word189"><span id="chapter_one-word188"><span id="chapter_one-word187"><span id="chapter_one-word186"><span id="chapter_one-word185"><span id="chapter_one-word184"><span id="chapter_one-word183"><span id="chapter_one-word182"><span id="chapter_one-word181"><span id="chapter_one-word180"><span id="chapter_one-word179"><span id="chapter_one-word178"><span id="chapter_one-word177"><span id="chapter_one-word176"><span id="chapter_one-word175"><span id="chapter_one-word174"><span id="chapter_one-word173"><span id="chapter_one-word172"><span id="chapter_one-word171"><span id="chapter_one-word170"><span id="chapter_one-word169"><span id="chapter_one-word168"><span id="chapter_one-word167"><span id="chapter_one-word166"><span id="chapter_one-word165"><span id="chapter_one-word164"><span id="chapter_one-word163"><span id="chapter_one-word162"><span id="chapter_one-word161"><span id="chapter_one-word160"><span id="chapter_one-word159"><span id="chapter_one-word158"><span id="chapter_one-word157"><span id="chapter_one-word156"><span id="chapter_one-word155"><span id="chapter_one-word154"><span id="chapter_one-word153"><span id="chapter_one-word152"><span id="chapter_one-word151"><span id="chapter_one-word150"><span id="chapter_one-word149"><span id="chapter_one-word148"><span id="chapter_one-word147"><span id="chapter_one-word146"><span id="chapter_one-word145"><span id="chapter_one-word144"><span id="chapter_one-word143"><span id="chapter_one-word142"><span id="chapter_one-word141"><span id="chapter_one-word140"><span id="chapter_one-word139"><span id="chapter_one-word138"><span id="chapter_one-word137"><span id="chapter_one-word136"><span id="chapter_one-word135"><span id="chapter_one-word134"><span id="chapter_one-word133"><span id="chapter_one-word132"><span id="chapter_one-word131"><span id="chapter_one-word130"><span id="chapter_one-word129"><span id="chapter_one-word128"><span id="chapter_one-word127"><span id="chapter_one-word126"><span id="chapter_one-word125"><span id="chapter_one-word124"><span id="chapter_one-word123"><span id="chapter_one-word122"><span id="chapter_one-word121"><span id="chapter_one-word120"><span id="chapter_one-word119"><span id="chapter_one-word118"><span id="chapter_one-word117"><span id="chapter_one-word116"><span id="chapter_one-word115"><span id="chapter_one-word114"><span id="chapter_one-word113"><span id="chapter_one-word112"><span id="chapter_one-word111"><span id="chapter_one-word110"><span id="chapter_one-word109"><span id="chapter_one-word108"><span id="chapter_one-word107"><span id="chapter_one-word106"><span id="chapter_one-word105"><span id="chapter_one-word104"><span id="chapter_one-word103"><span id="chapter_one-word102"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91">She </span>hears </span>a </span>colossal </span>roar </span>as </span>she </span>passes, </span>and </span>because </span>this </span>is </span>about </span>joy </span>and </span>anger, </span>both, </span>because </span>it </span>might </span>be </span>the </span>last </span>time </span>she </span>is </span>in </span>the </span>world </span>like </span>this, </span>free </span>to </span>be </span>what </span>she </span>wants </span>to </span>be, </span>and </span>because </span>the </span>Tower </span>rider </span>is </span>still </span>just </span>behind, </span>she </span>swings </span>her </span>club </span>hard, </span>with </span>her </span>left </span>hand, </span>at </span>the </span>big </span>man </span>just </span>as </span>he </span>is </span>turning </span>back </span>towards </span>her, </span>too </span>late, </span>his </span>own </span>weapon </span>in </span>the </span>wrong </span>hand, </span>and </span>she </span>cracks </span>him </span>on </span>the </span>near </span>forearm, </span>so </span>that </span>he </span>cries </span>out </span>in </span>pain </span>(bones </span>are </span>broken, </span>she </span>knows </span>it) </span>and </span>lets </span>fall </span>his </span>reins </span>and . . .</span></span></span>
                </p>
                <p class="x04-Body-Text">
                  <span id="page_173" epub:type="pagebreak" title="173"/>
                  <span id="chapter_one-sentence3"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.1"><span id="chapter_one-word198"><span id="chapter_one-word197"><span id="chapter_one-word196">It </span>almost </span>works. </span></span></span>
                  <span id="chapter_one-sentence4"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.2"><span id="chapter_one-word206"><span id="chapter_one-word205"><span id="chapter_one-word204"><span id="chapter_one-word203"><span id="chapter_one-word202"><span id="chapter_one-word201"><span id="chapter_one-word200"><span id="chapter_one-word199">His </span>horse </span>skitters </span>awkwardly </span>as </span>she </span>passes </span>him. </span></span></span>
                  <span id="chapter_one-sentence5"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.3"><span id="chapter_one-word219"><span id="chapter_one-word218"><span id="chapter_one-word217"><span id="chapter_one-word216"><span id="chapter_one-word215"><span id="chapter_one-word214"><span id="chapter_one-word213"><span id="chapter_one-word212"><span id="chapter_one-word211"><span id="chapter_one-word210"><span id="chapter_one-word209"><span id="chapter_one-word208"><span id="chapter_one-word207">The </span>oncoming </span>Tower </span>horse </span>could </span>easily </span>have </span>bumped </span>it, </span>or </span>stumbled </span>avoiding </span>it. </span></span></span>
                  <span id="chapter_one-sentence6"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.242.4"><span id="chapter_one-word268"><span id="chapter_one-word267"><span id="chapter_one-word266"><span id="chapter_one-word265"><span id="chapter_one-word264"><span id="chapter_one-word263"><span id="chapter_one-word262"><span id="chapter_one-word261"><span id="chapter_one-word260"><span id="chapter_one-word259"><span id="chapter_one-word258"><span id="chapter_one-word257"><span id="chapter_one-word256"><span id="chapter_one-word255"><span id="chapter_one-word254"><span id="chapter_one-word253"><span id="chapter_one-word252"><span id="chapter_one-word251"><span id="chapter_one-word250"><span id="chapter_one-word249"><span id="chapter_one-word248"><span id="chapter_one-word247"><span id="chapter_one-word246"><span id="chapter_one-word245"><span id="chapter_one-word244"><span id="chapter_one-word243"><span id="chapter_one-word242"><span id="chapter_one-word241"><span id="chapter_one-word240"><span id="chapter_one-word239"><span id="chapter_one-word238"><span id="chapter_one-word237"><span id="chapter_one-word236"><span id="chapter_one-word235"><span id="chapter_one-word234"><span id="chapter_one-word233"><span id="chapter_one-word232"><span id="chapter_one-word231"><span id="chapter_one-word230"><span id="chapter_one-word229"><span id="chapter_one-word228"><span id="chapter_one-word227"><span id="chapter_one-word226"><span id="chapter_one-word225"><span id="chapter_one-word224"><span id="chapter_one-word223"><span id="chapter_one-word222"><span id="chapter_one-word221"><span id="chapter_one-word220">But </span>the </span>rider </span>for </span>Tower, </span>that </span>hard </span>southerner </span>who </span>has </span>won </span>here </span>many </span>times, </span>really </span>is </span>good, </span>and </span>he’s </span>been </span>watching, </span>has </span>seen </span>her </span>cut </span>back </span>to </span>the </span>right, </span>and </span>so </span>he </span>is </span>ready, </span>he </span>isn’t </span>too </span>close, </span>and </span>he </span>takes </span>his </span>horse </span>wider </span>left, </span>and </span>past, </span>as </span>well.</span></span></span>
                </p>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedMovedWord() throws {
        let xml = """
             <p class="x04-Body-Text"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1">Only after he’d made his wager, three serales and twenty doppani on the Falcon district to win, did he consider that Aunt Mina hadn’t said the horse would </span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">win</span></span><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1">, only told him to bet on it.</span></p>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p class="x04-Body-Text">
                  <span id="chapter_one-sentence0"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.18.1"><span id="chapter_one-word35"><span id="chapter_one-word34"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.16.1"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">Only </span>after </span>he’d </span>made </span>his </span>wager, </span>three </span>serales </span>and </span>twenty </span>doppani </span>on </span>the </span>Falcon </span>district </span>to </span>win, </span>did </span>he </span>consider </span>that </span>Aunt </span>Mina </span>hadn’t </span>said </span>the </span>horse </span>would </span></span><span class="i"><span xmlns="http://www.w3.org/1999/xhtml" class="koboSpan" id="kobo.17.1">win</span></span>, </span>only </span>told </span>him </span>to </span>bet </span>on </span>it.</span></span></span>
                </p>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedDupIds3() throws {
        //let xml = """
          //  <p>So she sat on, with closed eyes, and half believed herself in Wonderland, though she knew she had but to open them again, and all would change to dull reality⁠—the grass would be only rustling in the wind, and the pool rippling to the waving of the reeds⁠—the rattling teacups would change to tinkling sheep-bells, and the Queen’s shrill cries to the voice of the shepherd boy⁠—and the sneeze of the baby, the shriek of the Gryphon, and all the other queer noises, would change (she knew) to the confused clamour of the busy farmyard⁠—while the lowing of the cattle in the distance would take the place of the Mock Turtle’s heavy sobs.</p>
           // """
        
        let xml = """
                    <blockquote epub:type="z3998:poem">
                        <p>
                            <span>“You are old, Father William,” the young man said,</span>
                            <br/>
                            <span class="i1">“And your hair has become very white;</span>
                            <br/>
                            <span>And yet you incessantly stand on your head⁠—</span>
                            <br/>
                            <span class="i1">Do you think, at your age, it is right?”</span>
                        </p>
                    </blockquote>
        """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <blockquote epub:type="z3998:poem">
                  <p>
                    <span id="chapter_one-sentence0"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0"><span>“You </span></span><span>are </span></span><span>old, </span></span><span>Father </span></span><span>William,” </span></span><span>the </span></span><span>young </span></span><span>man </span></span><span>said,</span> <br/></span><span class="i1">“And </span></span><span class="i1">your </span></span><span class="i1">hair </span></span><span class="i1">has </span></span><span class="i1">become </span></span><span class="i1">very </span></span><span class="i1">white;</span> <br/></span><span>And </span></span><span>yet </span></span><span>you </span></span><span>incessantly </span></span><span>stand </span></span><span>on </span></span><span>your </span></span><span>head⁠—</span> <br/></span><span class="i1">Do </span></span><span class="i1">you </span></span><span class="i1">think, </span></span><span class="i1">at </span></span><span class="i1">your </span></span><span class="i1">age, </span></span><span class="i1">it </span></span><span class="i1">is </span></span><span class="i1">right?”</span></span></span>
                  </p>
                </blockquote>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testNestedSong() throws {
        let xml = """
                        <blockquote epub:type="z3998:song">
                            <p>
                                <span>“ ‘Will you walk a little faster?’ said a whiting to a snail.</span>
                                <br/>
                                <span>‘There’s a porpoise close behind us, and he’s treading on my tail.</span>
                            </p>
                            <p>
                                <span>See how eagerly the lobsters and the turtles all advance!</span>
                                <br/>
                                <span>They are waiting on the shingle⁠—will you come and join the dance?</span>
                            </p>
                            <p>
                                <span>Will you, won’t you, will you, won’t you, will you join the dance?</span>
                                <br/>
                                <span>Will you, won’t you, will you, won’t you, won’t you join the dance?</span>
                            </p>
                            <p>
                                <span>You can really have no notion how delightful it will be,</span>
                                <br/>
                                <span>When they take us up and throw us, with the lobsters, out to sea!’</span>
                                <br/>
                                <span>But the snail replied ‘Too far, too far!’ and gave a look askance⁠—</span>
                                <br/>
                                <span>Said he thanked the whiting kindly, but he would not join the dance.</span>
                            </p>
                            <p>
                                <span>Would not, could not, would not, could not, would not join the dance.</span>
                                <br/>
                                <span>Would not, could not, would not, could not, could not join the dance.</span>
                            </p>
                            <p>
                                <span>‘What matters it how far we go?’ his scaly friend replied.</span>
                                <br/>
                                <span>‘There is another shore, you know, upon the other side.</span>
                                <br/>
                                <span>The further off from England the nearer is to France⁠—</span>
                                <br/>
                                <span>Then turn not pale, beloved snail, but come and join the dance.</span>
                            </p>
                            <p>
                                <span>Will you, won’t you, will you, won’t you, will you join the dance?</span>
                                <br/>
                                <span>Will you, won’t you, will you, won’t you, won’t you join the dance?’ ”</span>
                            </p>
                        </blockquote>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <blockquote epub:type="z3998:song">
                  <p>
                    <span id="chapter_one-sentence0"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0"><span>“ ‘Will </span></span><span>you </span></span><span>walk </span></span><span>a </span></span><span>little </span></span><span>faster?’ </span></span></span>
                    <span id="chapter_one-sentence1"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span>said </span></span><span>a </span></span><span>whiting </span></span><span>to </span></span><span>a </span></span><span>snail.</span> <br/></span></span>
                    <span id="chapter_one-sentence2"><span id="chapter_one-word23"><span id="chapter_one-word22"><span id="chapter_one-word21"><span id="chapter_one-word20"><span id="chapter_one-word19"><span id="chapter_one-word18"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span>‘There’s </span></span><span>a </span></span><span>porpoise </span></span><span>close </span></span><span>behind </span></span><span>us, </span></span><span>and </span></span><span>he’s </span></span><span>treading </span></span><span>on </span></span><span>my </span></span><span>tail.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence3"><span id="chapter_one-word33"><span id="chapter_one-word32"><span id="chapter_one-word31"><span id="chapter_one-word30"><span id="chapter_one-word29"><span id="chapter_one-word28"><span id="chapter_one-word27"><span id="chapter_one-word26"><span id="chapter_one-word25"><span id="chapter_one-word24"><span>See </span></span><span>how </span></span><span>eagerly </span></span><span>the </span></span><span>lobsters </span></span><span>and </span></span><span>the </span></span><span>turtles </span></span><span>all </span></span><span>advance!</span> <br/></span></span>
                    <span id="chapter_one-sentence4"><span id="chapter_one-word46"><span id="chapter_one-word45"><span id="chapter_one-word44"><span id="chapter_one-word43"><span id="chapter_one-word42"><span id="chapter_one-word41"><span id="chapter_one-word40"><span id="chapter_one-word39"><span id="chapter_one-word38"><span id="chapter_one-word37"><span id="chapter_one-word36"><span id="chapter_one-word35"><span id="chapter_one-word34"><span>They </span></span><span>are </span></span><span>waiting </span></span><span>on </span></span><span>the </span></span><span>shingle⁠—</span></span><span>will </span></span><span>you </span></span><span>come </span></span><span>and </span></span><span>join </span></span><span>the </span></span><span>dance?</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence5"><span id="chapter_one-word59"><span id="chapter_one-word58"><span id="chapter_one-word57"><span id="chapter_one-word56"><span id="chapter_one-word55"><span id="chapter_one-word54"><span id="chapter_one-word53"><span id="chapter_one-word52"><span id="chapter_one-word51"><span id="chapter_one-word50"><span id="chapter_one-word49"><span id="chapter_one-word48"><span id="chapter_one-word47"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?</span> <br/></span></span>
                    <span id="chapter_one-sentence6"><span id="chapter_one-word72"><span id="chapter_one-word71"><span id="chapter_one-word70"><span id="chapter_one-word69"><span id="chapter_one-word68"><span id="chapter_one-word67"><span id="chapter_one-word66"><span id="chapter_one-word65"><span id="chapter_one-word64"><span id="chapter_one-word63"><span id="chapter_one-word62"><span id="chapter_one-word61"><span id="chapter_one-word60"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>won’t </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence7"><span id="chapter_one-word97"><span id="chapter_one-word96"><span id="chapter_one-word95"><span id="chapter_one-word94"><span id="chapter_one-word93"><span id="chapter_one-word92"><span id="chapter_one-word91"><span id="chapter_one-word90"><span id="chapter_one-word89"><span id="chapter_one-word88"><span id="chapter_one-word87"><span id="chapter_one-word86"><span id="chapter_one-word85"><span id="chapter_one-word84"><span id="chapter_one-word83"><span id="chapter_one-word82"><span id="chapter_one-word81"><span id="chapter_one-word80"><span id="chapter_one-word79"><span id="chapter_one-word78"><span id="chapter_one-word77"><span id="chapter_one-word76"><span id="chapter_one-word75"><span id="chapter_one-word74"><span id="chapter_one-word73"><span>You </span></span><span>can </span></span><span>really </span></span><span>have </span></span><span>no </span></span><span>notion </span></span><span>how </span></span><span>delightful </span></span><span>it </span></span><span>will </span></span><span>be,</span> <br/></span><span>When </span></span><span>they </span></span><span>take </span></span><span>us </span></span><span>up </span></span><span>and </span></span><span>throw </span></span><span>us, </span></span><span>with </span></span><span>the </span></span><span>lobsters, </span></span><span>out </span></span><span>to </span></span><span>sea!’</span> <br/></span></span>
                    <span id="chapter_one-sentence8"><span id="chapter_one-word105"><span id="chapter_one-word104"><span id="chapter_one-word103"><span id="chapter_one-word102"><span id="chapter_one-word101"><span id="chapter_one-word100"><span id="chapter_one-word99"><span id="chapter_one-word98"><span>But </span></span><span>the </span></span><span>snail </span></span><span>replied </span></span><span>‘Too </span></span><span>far, </span></span><span>too </span></span><span>far!’ </span></span></span>
                    <span id="chapter_one-sentence9"><span id="chapter_one-word123"><span id="chapter_one-word122"><span id="chapter_one-word121"><span id="chapter_one-word120"><span id="chapter_one-word119"><span id="chapter_one-word118"><span id="chapter_one-word117"><span id="chapter_one-word116"><span id="chapter_one-word115"><span id="chapter_one-word114"><span id="chapter_one-word113"><span id="chapter_one-word112"><span id="chapter_one-word111"><span id="chapter_one-word110"><span id="chapter_one-word109"><span id="chapter_one-word108"><span id="chapter_one-word107"><span id="chapter_one-word106"><span>and </span></span><span>gave </span></span><span>a </span></span><span>look </span></span><span>askance⁠—</span> <br/></span><span>Said </span></span><span>he </span></span><span>thanked </span></span><span>the </span></span><span>whiting </span></span><span>kindly, </span></span><span>but </span></span><span>he </span></span><span>would </span></span><span>not </span></span><span>join </span></span><span>the </span></span><span>dance.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence10"><span id="chapter_one-word136"><span id="chapter_one-word135"><span id="chapter_one-word134"><span id="chapter_one-word133"><span id="chapter_one-word132"><span id="chapter_one-word131"><span id="chapter_one-word130"><span id="chapter_one-word129"><span id="chapter_one-word128"><span id="chapter_one-word127"><span id="chapter_one-word126"><span id="chapter_one-word125"><span id="chapter_one-word124"><span>Would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>would </span></span><span>not </span></span><span>join </span></span><span>the </span></span><span>dance.</span> <br/></span></span>
                    <span id="chapter_one-sentence11"><span id="chapter_one-word149"><span id="chapter_one-word148"><span id="chapter_one-word147"><span id="chapter_one-word146"><span id="chapter_one-word145"><span id="chapter_one-word144"><span id="chapter_one-word143"><span id="chapter_one-word142"><span id="chapter_one-word141"><span id="chapter_one-word140"><span id="chapter_one-word139"><span id="chapter_one-word138"><span id="chapter_one-word137"><span>Would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>would </span></span><span>not, </span></span><span>could </span></span><span>not, </span></span><span>could </span></span><span>not </span></span><span>join </span></span><span>the </span></span><span>dance.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence12"><span id="chapter_one-word156"><span id="chapter_one-word155"><span id="chapter_one-word154"><span id="chapter_one-word153"><span id="chapter_one-word152"><span id="chapter_one-word151"><span id="chapter_one-word150"><span>‘What </span></span><span>matters </span></span><span>it </span></span><span>how </span></span><span>far </span></span><span>we </span></span><span>go?’ </span></span></span>
                    <span id="chapter_one-sentence13"><span id="chapter_one-word160"><span id="chapter_one-word159"><span id="chapter_one-word158"><span id="chapter_one-word157"><span>his </span></span><span>scaly </span></span><span>friend </span></span><span>replied.</span> <br/></span></span>
                    <span id="chapter_one-sentence14"><span id="chapter_one-word170"><span id="chapter_one-word169"><span id="chapter_one-word168"><span id="chapter_one-word167"><span id="chapter_one-word166"><span id="chapter_one-word165"><span id="chapter_one-word164"><span id="chapter_one-word163"><span id="chapter_one-word162"><span id="chapter_one-word161"><span>‘There </span></span><span>is </span></span><span>another </span></span><span>shore, </span></span><span>you </span></span><span>know, </span></span><span>upon </span></span><span>the </span></span><span>other </span></span><span>side.</span> <br/></span></span>
                    <span id="chapter_one-sentence15"><span id="chapter_one-word192"><span id="chapter_one-word191"><span id="chapter_one-word190"><span id="chapter_one-word189"><span id="chapter_one-word188"><span id="chapter_one-word187"><span id="chapter_one-word186"><span id="chapter_one-word185"><span id="chapter_one-word184"><span id="chapter_one-word183"><span id="chapter_one-word182"><span id="chapter_one-word181"><span id="chapter_one-word180"><span id="chapter_one-word179"><span id="chapter_one-word178"><span id="chapter_one-word177"><span id="chapter_one-word176"><span id="chapter_one-word175"><span id="chapter_one-word174"><span id="chapter_one-word173"><span id="chapter_one-word172"><span id="chapter_one-word171"><span>The </span></span><span>further </span></span><span>off </span></span><span>from </span></span><span>England </span></span><span>the </span></span><span>nearer </span></span><span>is </span></span><span>to </span></span><span>France⁠—</span> <br/></span><span>Then </span></span><span>turn </span></span><span>not </span></span><span>pale, </span></span><span>beloved </span></span><span>snail, </span></span><span>but </span></span><span>come </span></span><span>and </span></span><span>join </span></span><span>the </span></span><span>dance.</span></span></span>
                  </p>
                  <p>
                    <span id="chapter_one-sentence16"><span id="chapter_one-word205"><span id="chapter_one-word204"><span id="chapter_one-word203"><span id="chapter_one-word202"><span id="chapter_one-word201"><span id="chapter_one-word200"><span id="chapter_one-word199"><span id="chapter_one-word198"><span id="chapter_one-word197"><span id="chapter_one-word196"><span id="chapter_one-word195"><span id="chapter_one-word194"><span id="chapter_one-word193"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?</span> <br/></span></span>
                    <span id="chapter_one-sentence17"><span id="chapter_one-word218"><span id="chapter_one-word217"><span id="chapter_one-word216"><span id="chapter_one-word215"><span id="chapter_one-word214"><span id="chapter_one-word213"><span id="chapter_one-word212"><span id="chapter_one-word211"><span id="chapter_one-word210"><span id="chapter_one-word209"><span id="chapter_one-word208"><span id="chapter_one-word207"><span id="chapter_one-word206"><span>Will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>will </span></span><span>you, </span></span><span>won’t </span></span><span>you, </span></span><span>won’t </span></span><span>you </span></span><span>join </span></span><span>the </span></span><span>dance?’ ”</span></span></span>
                  </p>
                </blockquote>
              </body>
            </html>
            """
        try assertNestedTags(xml: xml, expected: expected)
    }
    
    func testImgAlt() throws {
        let xml = """
             <p>“Repeat, <q>‘<i>you are old, Father William,</i>’</q>” said the Caterpillar.</p>
             <figure id="illustration-16">
                <img alt="A young man in rural costume stares at an old fat man who is standing on his head." src="../images/illustration-16.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
             </figure>
             <blockquote epub:type="z3998:poem">
               <p>
                 <span>“You are old, Father William,” the young man said,</span>
                 <br/>
               </p>
             </blockquote>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <p>
                  <span id="chapter_one-sentence0"><span id="chapter_one-word8"><span id="chapter_one-word7"><span id="chapter_one-word6"><span id="chapter_one-word5"><span id="chapter_one-word4"><span id="chapter_one-word3"><span id="chapter_one-word2"><span id="chapter_one-word1"><span id="chapter_one-word0">“Repeat, </span><q>‘<i>you </i></q></span><q><i>are </i></q></span><q><i>old, </i></q></span><q><i>Father </i></q></span><q><i>William,</i>’</q>” </span>said </span>the </span>Caterpillar.</span></span>
                </p>
                <figure id="illustration-16">
                  <img alt="A young man in rural costume stares at an old fat man who is standing on his head." src="../images/illustration-16.svg" epub:type="z3998:illustration se:image.color-depth.black-on-transparent se:image.style.realistic"/>
                </figure>
                <blockquote epub:type="z3998:poem">
                  <p>
                    <span id="chapter_one-sentence1"><span id="chapter_one-word17"><span id="chapter_one-word16"><span id="chapter_one-word15"><span id="chapter_one-word14"><span id="chapter_one-word13"><span id="chapter_one-word12"><span id="chapter_one-word11"><span id="chapter_one-word10"><span id="chapter_one-word9"><span>“You </span></span><span>are </span></span><span>old, </span></span><span>Father </span></span><span>William,” </span></span><span>the </span></span><span>young </span></span><span>man </span></span><span>said,</span></span></span>
                    <br/>
                  </p>
                </blockquote>
              </body>
            </html>
            """
        
        try assertNestedTags(xml: xml, expected: expected)
    }

    
    func assertNestedTags( xml:String, expected:String ) throws {
        let doc: Document = try SwiftSoup.parse(xml)
        let sentences = try getXHtmlSentences(from: xml)
        let words = sentences.flatMap { Tokenizer().tokenizeWords(text: $0) }
        let result = try tagger.tagAndNest(words: words, sentences: sentences, chapterId: "chapter_one", doc: doc)

        XCTAssert(result == expected)
    }
}






