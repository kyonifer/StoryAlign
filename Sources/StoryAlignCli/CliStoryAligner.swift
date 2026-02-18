//
// CliStoryAligner.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import ZIPFoundation
import StoryAlignCore



struct CliStoryAligner {
    let session:AlignmentSession
    var logger:Logger { session.logger }
    var sessionConfig:AlignmentConfig { session.config }

    func alignStory( alignmentSession:AlignmentSession, outputURL:URL, runStage:ProcessingStage ) async throws -> AlignmentReport? {
        let persistedState = try PersistedStoryAlignState(with:session, runStage: runStage)
        
        let epubURL = alignmentSession.request.epubURL
        let audioURLs = alignmentSession.request.audioBookURLs
        
        let (eBook,didRunEpub) = try await  loadOrParseEBook(from: epubURL, persistedState: persistedState , runStage: runStage)
        if didRunEpub {
            try persistIfApplicable( eBook: eBook )
        }
        
        if runStage < .audio {
            return nil
        }
        let (audioBook,didRunAudio) = try await loadOrParseAudioBook(from: audioURLs, epub:eBook, extractingInto: eBook.opfURL.deletingLastPathComponent(), persistedState: persistedState, runStage: runStage)
        if didRunAudio {
            try persistIfApplicable(eBook: eBook, audioBook: audioBook )
        }

        if runStage < .transcribe {
            return nil
        }
        let (transcriptions,didRunTranscribe) = try await loadOrTranscribe(audioBook:audioBook, eBook: eBook, persistedState: persistedState, runStage: runStage )
        if didRunTranscribe {
            try persistIfApplicable( eBook: eBook, audioBook: audioBook , transcriptions: transcriptions)
        }
        
        if runStage < .align {
            return nil
        }
        let (alignedChapters,didRunAlign) = try await loadOrAlign(ebook: eBook, audioBook: audioBook, transcriptions: transcriptions, persistedState: persistedState, runStage: runStage )
        if didRunAlign {
            try persistIfApplicable( eBook: eBook, audioBook: audioBook , transcriptions: transcriptions, alignedChapters: alignedChapters)
        }
        
        if runStage < .xml {
            return nil
        }
        if runStage == .xml || !(persistedState?.xmlFileUpdateCompleted ?? false) {
            logger.log(.timestamp, "Updating XML ... ")
            try await EpubXmlUpdater(session: session).update(epub: eBook, audioBook: audioBook, alignedChapters: alignedChapters )
            logger.log(.timestamp, "XML update complete.")
            try persistIfApplicable( eBook: eBook, audioBook: audioBook , transcriptions: transcriptions, alignedChapters: alignedChapters, xmlFileUpdateCompleted: true)
        }
        
        if runStage < .export {
            return nil
        }
        
        if runStage == .export || !(persistedState?.exportCompleted ?? false) {
            logger.log(.timestamp, "Exporting epub ... ")
            try EpubExporter(session: session).export(eBook: eBook, to: outputURL )
            logger.log(.timestamp, "Epub export complete")
            try persistIfApplicable( eBook: eBook, audioBook: audioBook , transcriptions: transcriptions, alignedChapters: alignedChapters, xmlFileUpdateCompleted: true, exportCompleted:true)
        }
        
        if runStage < .report {
            return nil
        }
        
        if sessionConfig.reportType == .none {
            return nil
        }

        let reportBuilder = AlignmentReportBuilder(session: session, alignedChapters: alignedChapters, rawTranscriptions: transcriptions)
        let rpt = try reportBuilder.buildReport( epubPath: epubURL, audioPath: session.request.audioBookURLs[0], outPath: outputURL)

        return rpt
    }
}


private extension CliStoryAligner {
    
    private func loadOrParseEBook( from url:URL, persistedState: PersistedStoryAlignState?, runStage:ProcessingStage) async throws -> (epub:EpubDocument, didRun:Bool) {
        if runStage != .epub {
            if let ebook = persistedState?.epubDocument {
                return (ebook,false)
            }
        }
        logger.log(.timestamp, "Parsing ebook ... ")
        let epub = try await EpubParser(session: session).parse(url:url)
        logger.log(.timestamp, "Epub parsing complete")
        return (epub,true)
    }
    
    private func loadOrParseAudioBook( from urls:[URL], epub:EpubDocument,  extractingInto:URL, persistedState: PersistedStoryAlignState?, runStage:ProcessingStage) async throws -> (audioBook:AudioBook,didRun:Bool) {
        if runStage != .audio {
            if let audiobook = persistedState?.audioBook {
                return (audiobook, false)
            }
        }
        logger.log(.timestamp, "Parsing audio ... ")
        let audioBook = try await AudioFileProcessor(session: self.session).process(audioURLs: urls, epub: epub)
        logger.log(.timestamp, "Audio extraction complete")
        return (audioBook, true)
    }
    
    private func loadOrTranscribe( audioBook: AudioBook, eBook: EpubDocument, persistedState: PersistedStoryAlignState?, runStage:ProcessingStage ) async throws -> (rawTranscription:[RawTranscription], didRun:Bool) {
        
        if runStage != .transcribe {
            if let transcriptions = persistedState?.transcriptions {
                return (transcriptions,false)
            }
        }
        
        logger.log(.timestamp, "Starting transcription")
        let transcriber = TranscriberFactory.transcriber(session: session)
        let transcriptions = try await transcriber.transcribe(audioBook: audioBook, for: eBook)
        logger.log(.timestamp, "Completed transcription")
        
        return (transcriptions,true)
    }
    
    private func loadOrAlign( ebook:EpubDocument, audioBook: AudioBook, transcriptions:[RawTranscription], persistedState: PersistedStoryAlignState?, runStage:ProcessingStage )  async throws -> (alignedChapters:[AlignedChapter], didRun:Bool) {
        if runStage != .align {
            if let alignedChapters = persistedState?.alignedChapters {
                return (alignedChapters,false)
            }
        }
        logger.log(.timestamp, "Starting alignment")
        let alignedChapters = try await Aligner(session: session).align(ebook: ebook, audioBook: audioBook, rawTranscriptions: transcriptions)
        logger.log(.timestamp, "Completed alignment")

        return (alignedChapters,true)
    }

}


private extension CliStoryAligner {
    func persistIfApplicable( eBook:EpubDocument?, audioBook:AudioBook? = nil , transcriptions:[RawTranscription]? = nil, alignedChapters:[AlignedChapter]? = nil, xmlFileUpdateCompleted:Bool? = nil, exportCompleted:Bool? = nil ) throws {

        let persistedState = PersistedStoryAlignState( epubDocument: eBook, audioBook: audioBook, transcriptions: transcriptions, alignedChapters: alignedChapters, xmlFileUpdateCompleted: xmlFileUpdateCompleted, exportCompleted: exportCompleted)
        try persistedState.save(with: session)
    }
}
