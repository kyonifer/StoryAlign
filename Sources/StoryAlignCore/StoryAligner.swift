//
//  StoryAligner.swift
//  StoryAlign
//
//  Created by Rich Waters on 1/25/26.
//

import Foundation

public struct StoryAligner {
    public init() {}
    public func alignStory( session:AlignmentSession) async throws -> AlignmentResult {
        let epubURL = session.request.epubURL
        let audioURL = session.request.audioBookURLs.first!

        let epub = try await EpubParser(session: session).parse(url:epubURL)
        let audioBook = try await M4BParser(session: session).parse(url: audioURL, extractingInto: epub.opfURL.deletingLastPathComponent())
        let transcriber = TranscriberFactory.transcriber(session: session)
        let transcriptions = try await transcriber.transcribe(audioBook: audioBook, for: epub)
        let alignedChapters = try await Aligner(session: session).align(ebook: epub, audioBook: audioBook, rawTranscriptions: transcriptions)
        try await EpubXmlUpdater(session: session).update(epub: epub, audioBook: audioBook, alignedChapters: alignedChapters )

        let narratedFileName = epubURL.deletingPathExtension().lastPathComponent+"_narrated.epub"
        let outputURL = session.request.sessionDir.appendingPathComponent(narratedFileName)
        try EpubExporter(session: session).export(eBook: epub, to: outputURL )

        if session.config.reportType == .none {
            return AlignmentResult(alignedEpubURL:outputURL, report:nil)
        }

        let reportBuilder = AlignmentReportBuilder(session: session, alignedChapters: alignedChapters, rawTranscriptions: transcriptions)
        let rpt = try reportBuilder.buildReport( epubPath: epubURL, audioPath: audioURL, outPath: outputURL)
        
        return AlignmentResult(alignedEpubURL: outputURL, report: rpt)
    }
}

public struct AlignmentResult {
    public let alignedEpubURL:URL
    public let report:AlignmentReport?
}
