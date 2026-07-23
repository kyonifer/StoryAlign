//
// WhisperTranscriber.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation
import whisper
import Synchronization


///////////////

public struct WhisperTranscriberFactory : TranscriberFactory {
    public let whisperConfig:WhisperConfig
    public init(whisperConfig: WhisperConfig) {
        self.whisperConfig = whisperConfig
    }
    public func transcriber( session:AlignmentSession )  -> Transcriber {
        return WhisperTranscriber(session: session, whisperConfig: whisperConfig)
    }
}


class WhisperTranscriber : Transcriber, AlignmentSessionProviding, @unchecked Sendable {
    let session:AlignmentSession
    let identifier = TranscriberType.whisper.rawValue
    let whisperConfig:WhisperConfig
    let whisperLogger:WhisperLogger
    var config:TranscriberConfig { whisperConfig }

    init(session: AlignmentSession, whisperConfig: WhisperConfig) {
        self.session = session
        self.whisperConfig = whisperConfig
        self.whisperLogger = WhisperLogger.setupWhisperLogging(session: session)
    }

#if OS_HAS_HARD_MEMORY_LIMIT
    var modelFootprint:Int = 0
#else
    func warmupModel( epub:EpubDocument, audioBook:AudioBook ) async throws {
        session.progressTracker.updateProgress(for: .model, event: .start, item:whisperConfig.modelName)
        let context = try WhisperContextPool.acquire( session: session, config: whisperConfig)
        WhisperContextPool.release(whisperContext: context)
        progressTracker.updateProgress(for: .model, event: .end, item:whisperConfig.modelName)
    }
#endif

    func transcribe(epub: EpubDocument, audioFile: AudioFile, pcmSamples: [Float32]) async throws -> RawTranscription {
        let context = try WhisperContextPool.acquire( session: session,config: whisperConfig )
        defer {
            WhisperContextPool.release(whisperContext: context)
        }

        let progressUpdater = WhisperProgressUpdater(session: session, audioFile: audioFile)
        progressUpdater.updateProgress(percent: 0, event:.start)

        let cancelFlag = WhisperCancelFlag()

        let initialPrompt = ""
        let fullParams = WhisperFullParams( withInitialPrompt:initialPrompt, whisperProgressUpdater: progressUpdater, cancelFlag: cancelFlag, config: whisperConfig)

        let transcription = try await withTaskCancellationHandler {
            do {
                let transcription = try doTranscription(context: context, params: fullParams, pcmSamples: pcmSamples, audioFile:audioFile, progressUpdater:progressUpdater )
                progressUpdater.updateProgress(percent: 100, event:.update) // In case whisper didn't call for 100%
                return transcription
            }
            catch let err {
                if Task.isCancelled || cancelFlag.isCancelled() {
                    throw CancellationError()
                }
                throw err
            }
        } onCancel: {
            cancelFlag.requestCancel()
        }

        return transcription
    }
}

extension WhisperTranscriber {

    func doTranscription(context:WhisperContext, params:WhisperFullParams, pcmSamples:[Float], audioFile:AudioFile/*, ebook:EpubDocument?*/, progressUpdater:WhisperProgressUpdater ) throws -> RawTranscription {
        let ctx = context.ctx

        let nSamples = Int32(pcmSamples.count)
        let ret = whisper_full(ctx, params.params, pcmSamples, nSamples)
        guard ret == 0 else {
            throw StoryAlignError( "Whisper transcription failed with error code \(ret)" )
        }
        
        let bareSegments = segments(from: context, audioFile:audioFile)
        let segStr = bareSegments.map { "\($0.start) to \($0.end): \($0.text)" }.joined(separator: "\n")
        logger.log(.debug, "Segments: \(segStr)" )
        
        
        let hydratedSegments = bareSegments.enumerated().map { (segIndex, seg) in
            let whisperTokens = tokens(from:context, seg: seg, segIndex:  segIndex)
            let nuSeg = seg.with( tokens:whisperTokens )
            return nuSeg
        }
        
        return RawTranscription( segments: hydratedSegments )
    }

    func segments( from whisperCtx:WhisperContext, audioFile:AudioFile ) -> [TranscriptionSegment] {
        let ctx = whisperCtx.ctx
        let nSegments = whisper_full_n_segments(ctx)
        let segments:[TranscriptionSegment] = (0 ..< nSegments).compactMap  { (i)->TranscriptionSegment? in
            guard let segTextC = whisper_full_get_segment_text(ctx, i) else {
                return nil
            }
            let segText = String(cString: segTextC)
            let segStart = whisper_full_get_segment_t0(ctx, i)
            let segEnd = whisper_full_get_segment_t1(ctx, i)
            
            let segStartTmeInterval = TimeInterval(segStart)/100.0
            let segEndTmeInterval = TimeInterval(segEnd)/100.0
            
            let segment = TranscriptionSegment( text: segText, start: segStartTmeInterval, end: segEndTmeInterval,audioFile:audioFile, tokens:[] )
            return segment
        }
        return segments
    }
    
    func tokens( from whisperCtx:WhisperContext, seg:TranscriptionSegment, segIndex:Int ) -> [TranscriptionToken] {
        let ctx = whisperCtx.ctx
        let segIndex = Int32( segIndex )
        let nTokens = whisper_full_n_tokens(ctx, segIndex)
        
        let whisperTokens = (0 ..< nTokens ).compactMap { (tokenIndex)->TranscriptionToken? in
            guard let tokenC = whisper_full_get_token_text(ctx, segIndex, tokenIndex) else {
                return nil
            }
            let tokenData = whisper_full_get_token_data(ctx, segIndex, tokenIndex)
            let tokenStr = String(cString: tokenC)
            
            if tokenStr == "[_BEG_]" {
                if seg.start != Double(tokenData.t0)/100.0 {
                    logger.log( .debug, "[_BEG_] mismatch")
                }
                if tokenIndex == 0 {
                    if tokenData.t0 == 0 {
                        // I don't this this ever does anything,as seg.start is always gonna be 0 here, but we'll see
                        //correctionTimeOffset = seg.start
                        if seg.start != 0 {
                            logger.log( .debug, "seg.start != 0")
                        }
                    }
                }
                return nil
            }
            
            if tokenStr == "[BLANK_AUDIO]" {
                logger.log( .debug, "[BLANK_AUDIO]")
            }
            
            if ignoreSpecialToken(tokenStr) {
                return nil
            }
            
            let dtw = TimeInterval( tokenData.t_dtw)/100.0
            if dtw < 0 {
                if whisperConfig.dtw {
                    logger.log(.debug, "Shouldn't happen: dtw < 0")
                    return nil
                }
            }
            
            return TranscriptionToken(text:tokenStr, start:Double(tokenData.t0)/100.0, end:Double(tokenData.t1)/100.0, voiceLen: Double(tokenData.vlen), dtw:dtw, timeConfidence: Double(tokenData.pt), textConfidence: Double(tokenData.p))
        }
        
        return whisperTokens
    }
}


