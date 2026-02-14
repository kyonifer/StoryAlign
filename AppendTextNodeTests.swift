//
//  AppendTextNodeTests.swift
//  StoryAlign
//
//  Created by Rich Waters on 2/2/26.
//


class AppendTextNodeTests: XCTestCase {
    func testCanAppendTextNodesToEmptyParents() throws {
        let container = Element(Tag(""), "")
        var sentences = Set<Int>()
        try xmlTagger.appendTextNode(chapterId: "chapter_one", xml: container, text: "test", marks: [], taggedSentences: &sentences, sentenceId: nil)
        XCTAssertEqual(container.getChildNodes().count, 1)
        try XCTAssertEqual(container.getChildNodes().first?.outerHtml().trim(), "test")
    }
    func testCanAppendTextNodesWithMarks() throws {
        let container = Element(Tag(""), "")
        var sentences = Set<Int>()
        let attrs = Attributes()
        try attrs.put(attribute: Attribute(key: "href", value: "#"))
        let marks: [Mark] = [
            Mark(elementName: "a", attributes: attrs )
        ]
        try xmlTagger.appendTextNode(
            chapterId: "chapter_one",
            xml: container,
            text: "test",
            marks: marks,
            taggedSentences: &sentences,
            sentenceId: nil
        )
        
        let firstChild = container.getChildNodes().first!
        XCTAssertEqual(container.getChildNodes().count, 1)
        XCTAssertEqual(
            try normalize(xml:firstChild.outerHtml()),
            try normalize( xml:"<a href=\"#\">test</a>")
        )
    }
    
    func testCanWrapTextNodesWithSentenceSpans() throws {
        let container = Element(Tag(""), "")
        var sentences = Set<Int>()
        try xmlTagger.appendTextNode(
            chapterId: "chapter_one",
            xml: container,
            text: "test",
            marks: [],
            taggedSentences: &sentences,
            sentenceId: 0
        )
        XCTAssertEqual(container.getChildNodes().count, 1)
        let firstChild = container.getChildNodes().first!
        
        XCTAssertEqual(
            try normalize(xml:firstChild.outerHtml()),
            try normalize( xml:"<span id=\"chapter_one-sentence0\">test</span>")
        )
    }
    
    func testCanJoinTextNodesWithSameSentenceIds() throws {
        let container = Element(Tag(""), "")
        let span = Element(Tag("span"), "")
        try span.attr("id", "chapter_one-sentence0")
        try span.appendText("test")
        try container.appendChild(span)
        
        var sentences = Set<Int>()
        try xmlTagger.appendTextNode(
            chapterId: "chapter_one",
            xml: container,
            text: "test",
            marks: [],
            taggedSentences: &sentences,
            sentenceId: 0
        )
        
        XCTAssertEqual(container.getChildNodes().count, 1)
        let firstChild = container.getChildNodes().first!
        XCTAssertEqual(
            try normalize(xml:firstChild.outerHtml()),
            try normalize(xml:"<span id=\"chapter_one-sentence0\">testtest</span>")
        )
    }
}