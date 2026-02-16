//
//  WordTagsTests.swift
//  StoryAlign
//
//  Created by Rich Waters on 2/15/26.
//
import Foundation
import XCTest
@testable import StoryAlignCore
import SwiftSoup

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
    
    func testTagWordsInIdAnchor() throws  {
        let xml = """
             <header>
               <h1 class="FMH1"><span role="doc-pagebreak" id="pg_7" aria-label="7"/><a id="dra" href="contents.xhtml#c_dra">DRAMATIS PERSONAE</a></h1>
             </header>
            """
        
        let expected = """
            <?xml version="1.0" encoding="utf-8"?>
            <html>
              <head/>
              <body>
                <header>
                  <h1 class="FMH1">
                    <span role="doc-pagebreak" id="pg_7" aria-label="7"/>
                    <a id="dra" href="contents.xhtml#c_dra"><span id="chapter_one-sentence0">DRAMATIS </span><span id="chapter_one-sentence1">PERSONAE</span></a>
                  </h1>
                </header>
              </body>
            </html>
            """
        
        try assertWordTags(xml: xml, expected: expected)
    }
    
    func assertWordTags( xml:String, expected:String ) throws {
        let doc: Document = try SwiftSoup.parse(xml)
        let sentences = try getXHtmlSentences(from: xml)
        let words = sentences.flatMap { Tokenizer().tokenizeWords(text: $0) }
        try tagger.tag(sentences: words, in: doc, chapterId: "chapter_one-sentence")
        let result = try tagger.prepareXhtmlOutput(from: doc)

        XCTAssert(result == expected)
    }
}
