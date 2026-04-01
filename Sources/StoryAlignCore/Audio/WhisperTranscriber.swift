//
// WhisperTranscriber.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import whisper
import Synchronization

typealias WhisperCtx = OpaquePointer


/*
func tokenizeTranscript(_   ctx: OpaquePointer?, transcript: String,) -> Set<Int32> {
    let maxTokens = transcript.count
    let buffer = UnsafeMutablePointer<whisper_token>.allocate(capacity: Int(maxTokens) )
    defer {
        buffer.deallocate()
    }
    
    let nTokens = whisper_tokenize(ctx, transcript, buffer, Int32(maxTokens))
    var ids = Set<Int32>()
    for i in 0..<Int(nTokens) {
        ids.insert(buffer[i])
    }
    return ids
}*/


/*
private let whisperLogitsFilterCallBack:whisper_logits_filter_callback = { (_ ctx: OpaquePointer?,_ state: OpaquePointer?, _ tokens: UnsafePointer<whisper_token_data>?,_ n_tokens: Int32, _ logits:UnsafeMutablePointer<Float>?,  _ userData: UnsafeMutableRawPointer?) in
    
    let BIAS: Float    = 5.0
    let NEG_INF: Float = -1e20
    
    let ids = tokenizeTranscript(ctx, transcript:"Proem - The Immerser" )
    let nVocab = whisper_n_vocab(ctx)
    for id in ids {
        logits![Int(id)] += BIAS
    }
}
*/


private let logCallback:ggml_log_callback = { (log_level:ggml_log_level, text:UnsafePointer<Int8>?, userData:UnsafeMutableRawPointer?) in
    guard let userData else {
        return
    }
    guard let text else {
        return
    }
    
    let session = Unmanaged<AlignmentSession>
        .fromOpaque(userData).takeUnretainedValue()
    
    let str = String(cString:text)


    let logLevel:LogLevel =  {
        switch log_level {
            case GGML_LOG_LEVEL_NONE:
                return .error
            case  GGML_LOG_LEVEL_DEBUG:
                return .debug
            case GGML_LOG_LEVEL_INFO:
                return .info
            case GGML_LOG_LEVEL_WARN:
                if str.starts(with:"ggml_metal_device_init: tensor API disabled for pre-M5") {
                    return .info
                }
                return .warn
            case GGML_LOG_LEVEL_ERROR:
                return .error
            case GGML_LOG_LEVEL_CONT:
                return .error
            default:
                return .warn
        }
    }()
    
    session.logger.log( logLevel, str )
}

/////////////


final class WhisperCancelFlag: Sendable {
    private let cancelled = Atomic(false)

    func requestCancel() {
        cancelled.store(true, ordering: .relaxed)
    }

    func isCancelled() -> Bool {
        cancelled.load(ordering: .relaxed)
    }
}

private func whisperCppAbortCallBack(_ userData: UnsafeMutableRawPointer? ) -> Bool {
    guard let userData else {
        return false
    }
    let whisperCancelFlag = Unmanaged<WhisperCancelFlag>
        .fromOpaque(userData).takeUnretainedValue()
    return whisperCancelFlag.isCancelled()
}


////////////////////
private func whisperCppProgressCallBack(_ ctx: OpaquePointer?,_ state: OpaquePointer?, _ progress: Int32, _ userData: UnsafeMutableRawPointer?) {
    guard let userData else {
        return
    }
    let whisperProgressUpdater = Unmanaged<WhisperProgressUpdater>
        .fromOpaque(userData).takeUnretainedValue()
    whisperProgressUpdater.updateProgress(percent: Int(progress))
}

class WhisperProgressUpdater : AlignmentSessionProviding {
    let session:AlignmentSession
    let audioFile:AudioFile
    var lastReportedProgress:TimeInterval = 0
    
    init(session: AlignmentSession, audioFile: AudioFile) {
        self.session = session
        self.audioFile = audioFile
    }
    
    func updateProgress(percent:Int, event:ProgressStageEvent = .update) {
        let progress = (audioFile.duration * Double(percent) / 100) ///60.0
        let incr = progress - lastReportedProgress
        if incr <= 0 {
            return
        }
        progressTracker.updateProgress(for: .transcribe, event:event, increment: incr)
        lastReportedProgress = progress
    }
}



func setupWhisperLogging( session:AlignmentSession ) {
    let ptr = Unmanaged.passUnretained(session).toOpaque()
    whisper_log_set(logCallback, ptr ) ;
}

///////////////

public struct WhisperTranscriberFactory : TranscriberFactory {
    public let whisperConfig:WhisperConfig
    public init(whisperConfig: WhisperConfig) {
        self.whisperConfig = whisperConfig
    }
    public func transcriber( session:AlignmentSession ) -> Transcriber {
        return WhisperTranscriber(session: session, whisperConfig: whisperConfig)
    }
}


public struct WhisperConfig : TranscriberConfig {
    ///   - modelFile: Whisper model `.bin` file.
    ///   - whisperBeamSize: Beam size override. If nil, a default is chosen based on the model name.
    ///   - whisperDtw: Enable DTW (experimental, defaults to false).
    public let modelFile:String
    public let beamSize:Int
    public let dtw:Bool
    public var formattedConfig: String {
           return "{ modelFile:\(modelName), beamSize:\(beamSize), dtw:\(dtw)}"
       }
    
    public init(modelFile: String, beamSize: Int? = nil,  dtw: Bool? = nil) {
        self.modelFile = modelFile
        self.dtw = dtw ?? false
        
        self.beamSize = {
            if let beamSize = beamSize {
                return beamSize
            }
            if modelFile.contains("tiny") {
                return 7
            }
            if modelFile.contains("large") || modelFile.contains("medium") {
                return 2
            }
            return 5  // whisper.cpp default
        }()
    }
        
    public var modelName: String {
        URL(fileURLWithPath: modelFile).deletingPathExtension().lastPathComponent
    }
    
    public var sha256:String {
        [
            "whisperModel" : modelName,
            "beamSize": "\(beamSize)",
            "dtw" : "\(dtw)"
        ].sha256
    }
}


struct WhisperTranscriber : Transcriber, AlignmentSessionProviding {
    let session:AlignmentSession
    let identifier = TranscriberType.whisper.rawValue
    let whisperConfig:WhisperConfig
    var config:TranscriberConfig { whisperConfig }
    
    func warmupModel( epub:EpubDocument, audioBook:AudioBook ) async throws {
        progressTracker.updateProgress(for: .model, event: .start, item:whisperConfig.modelName)
        
        setupWhisperLogging( session: session )
        let context = try WhisperContextPool.acquire( session: session, config: whisperConfig)
        WhisperContextPool.release(whisperContext: context)
        
        progressTracker.updateProgress(for: .model, event: .end, item:whisperConfig.modelName)
    }
    
    func transcribe(epub: EpubDocument, audioFile: AudioFile, pcmSamples: [Float32]) async throws -> RawTranscription {
        setupWhisperLogging( session: session )
        
        let context = try WhisperContextPool.acquire( session: session,config: whisperConfig )
        
        let progressUpdater = WhisperProgressUpdater(session: session, audioFile: audioFile)
        progressUpdater.updateProgress(percent: 0, event:.start)
        
        let cancelFlag = WhisperCancelFlag()
        
        let initialPrompt = ""
        let fullParams = WhisperFullParams( withInitialPrompt:initialPrompt, whisperProgressUpdater: progressUpdater, cancelFlag: cancelFlag, config: whisperConfig)
        
        let transcription = try await withTaskCancellationHandler {
            do {
                let transcription = try doTranscription(context: context, params: fullParams, pcmSamples: pcmSamples, audioFile:audioFile )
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
        
        WhisperContextPool.release(whisperContext: context)
        
        return transcription
    }
}

extension WhisperTranscriber {

    func doTranscription(context:WhisperContext, params:WhisperFullParams, pcmSamples:[Float], audioFile:AudioFile/*, ebook:EpubDocument?*/ ) throws -> RawTranscription {
        let nSamples = Int32(pcmSamples.count)
        let ctx = context.ctx
        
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


class WhisperContext : AlignmentSessionProviding {
    let session: AlignmentSession
    var ctx:OpaquePointer
    
    init( withModelFile:String, params:WhisperContextParams, session: AlignmentSession ) throws {
        self.session = session
        guard let ctx = whisper_init_from_file_with_params(withModelFile, params.params ) else {
            throw StoryAlignError("Unable to load whisper model")
        }
        self.ctx = ctx
    }
    
    deinit {
        whisper_free(ctx)
    }
}


class WhisperFullParams {
    var paramsPtr:UnsafeMutablePointer<whisper_full_params>
    var params:whisper_full_params {
        paramsPtr.pointee
    }
    
    /*
    var language:String {
        didSet {
            if languageCStr != nil {
                free( languageCStr )
            }
            languageCStr = strdup(self.language)!
            self.paramsPtr.pointee.language = UnsafePointer(languageCStr)
        }
    }
    var languageCStr :UnsafeMutablePointer<CChar>?
     */
    let initialPrompt:String
    let initialPromptCstr :UnsafeMutablePointer<CChar>?
    
    init( withInitialPrompt:String, whisperProgressUpdater progressUpdater:WhisperProgressUpdater, cancelFlag:WhisperCancelFlag, config:WhisperConfig ) {
        let maxThreads = max(1, min(8, ProcessInfo.processInfo.processorCount - 2))
        
        //paramsPtr = whisper_full_default_params_by_ref(WHISPER_SAMPLING_GREEDY)!
        paramsPtr = whisper_full_default_params_by_ref(WHISPER_SAMPLING_BEAM_SEARCH)!

        paramsPtr.pointee.print_realtime   = false
        paramsPtr.pointee.print_progress   = false
        paramsPtr.pointee.print_timestamps = false
        paramsPtr.pointee.no_timestamps     = false
        paramsPtr.pointee.print_special    = false
        paramsPtr.pointee.translate        = false
        paramsPtr.pointee.n_threads        = Int32(maxThreads)

        paramsPtr.pointee.offset_ms        = 0
        paramsPtr.pointee.no_context       = true
        paramsPtr.pointee.n_max_text_ctx  = 0
        paramsPtr.pointee.single_segment   = false
        paramsPtr.pointee.token_timestamps = true
        
        paramsPtr.pointee.suppress_nst = false
        paramsPtr.pointee.suppress_blank   = false

        //paramsPtr.pointee.max_len = 1
        //paramsPtr.pointee.no_speech_thold  = 0.3
        //paramsPtr.pointee.logprob_thold   = -0.5
        //paramsPtr.pointee.entropy_thold = 2.0
        //paramsPtr.pointee.max_initial_ts   = 5.0
        
        // 9 crashes, 8 makes things worse, it it seems, 5 is the default, 6 works significantly better than 5, and 7 works a little better than 6, at least on one book I tested.
        // 8 makes things better with larger models or when dtw is enabled
        // Actually lower beam sizes work better with the larger models it seems. need 7 or 8 for tiny and maybe base
        //paramsPtr.pointee.beam_search.beam_size = 7
        paramsPtr.pointee.beam_search.beam_size = Int32(config.beamSize)
        //paramsPtr.pointee.beam_search.beam_size = 5

        //paramsPtr.pointee.beam_search.patience = 1.0
        //paramsPtr.pointee.temperature = 0.0
        
        paramsPtr.pointee.progress_callback = whisperCppProgressCallBack
        let progressUpdaterPtr = Unmanaged.passUnretained(progressUpdater).toOpaque()
        paramsPtr.pointee.progress_callback_user_data = progressUpdaterPtr
        
        paramsPtr.pointee.abort_callback = whisperCppAbortCallBack
        let cancelFlagPtr = Unmanaged.passUnretained(cancelFlag).toOpaque()
        paramsPtr.pointee.abort_callback_user_data = cancelFlagPtr
        
        
        //paramsPtr.pointee.logits_filter_callback = whisperLogitsFilterCallBack
        
        
        /*
         export const defaultWhisperOptions: WhisperOptions = {
             model: undefined,
             temperature: 0.1,
             prompt: undefined,
             topCandidateCount: 5,
             punctuationThreshold: 0.2,
             autoPromptParts: true,
             maxTokensPerPart: 250,
             suppressRepetition: true,
             repetitionThreshold: 2.4,
             decodeTimestampTokens: true,
             endTokenThreshold: 0.9,
             includeEndTokenInCandidates: true,
             timestampAccuracy: undefined,
             encoderProvider: undefined,
             decoderProvider: undefined,
             seed: undefined,
         }
         model: undefined,
         endTokenThreshold: 0.9,
         maxTokensPerPart: 250,
         timestampAccuracy: undefined,

         encoderProvider: undefined,

         */
        
        /*
        paramsPtr.pointee.strategy = WHISPER_SAMPLING_BEAM_SEARCH
        paramsPtr.pointee.beam_search.beam_size = 6
        paramsPtr.pointee.temperature = 0.0
         */
        
        // Auto-detect
        paramsPtr.pointee.language = nil
        /*
        self.language = "en"
        self.languageCStr = strdup(self.language)!
        params.language = UnsafePointer(languageCStr)
         */
        
        
        self.initialPrompt = withInitialPrompt
        self.initialPromptCstr = strdup(withInitialPrompt)!
        paramsPtr.pointee.initial_prompt = UnsafePointer(initialPromptCstr)
        
    }
    
    deinit {
        /*
        if languageCStr != nil {
            free( languageCStr )
        }
         */
        if initialPromptCstr != nil {
            free( initialPromptCstr )
        }
        whisper_free_params(paramsPtr)
    }
}



final class WhisperContextParams : @unchecked Sendable {
    var paramsPtr:UnsafeMutablePointer<whisper_context_params>
    var params:whisper_context_params {
        paramsPtr.pointee
    }
    
    init( config:WhisperConfig) {
        paramsPtr = whisper_context_default_params_by_ref()!
        //var params = paramsPtr.pointee
        
#if targetEnvironment(simulator)
        paramsPtr.pointee.use_gpu = false
        print("Running on the simulator, using CPU")
#else
        paramsPtr.pointee.flash_attn = true
#endif

        paramsPtr.pointee.use_gpu    = true;
        paramsPtr.pointee.flash_attn = true;

        if config.dtw {
            paramsPtr.pointee.flash_attn = false;
            paramsPtr.pointee.dtw_token_timestamps = true;
            paramsPtr.pointee.dtw_aheads_preset = WHISPER_AHEADS_TINY ;
        }
    }
    
    deinit {
        whisper_free_context_params(paramsPtr)
    }
}


class WhisperContextPool {
    static let serialQueue = DispatchQueue(label: "io.storyalign.WhisperContextPool")
    
    // Best not to cache these things as they act differently on subsequent uses on other threads. Still might be able to preload a pool for one-time use
    //nonisolated(unsafe) static var pool:[WhisperContext] = []
   
    static func acquire( session:AlignmentSession, config:WhisperConfig ) throws -> WhisperContext {
        let whisperContext = try Self.serialQueue.sync { () -> WhisperContext in
            //if !Self.pool.isEmpty {
            //return Self.pool.removeFirst()
            //}

            // To workaround whisper bug and M5 cpu.
            // Fixed in custom 1.8.4-1 patch
            //setenv("GGML_METAL_TENSOR_DISABLE", "1", 1)

            let modelPath = config.modelFile
            let contextParams = WhisperContextParams( config: config)
            session.logger.log( .debug, "Loading whisper model from \(modelPath)")
            let whisperContext = try  WhisperContext(withModelFile: modelPath, params: contextParams, session: session)
            session.logger.log( .debug, "Completed load from \(modelPath)\n\n")

            return whisperContext
        }
        return whisperContext
    }
     
    static func release( whisperContext:WhisperContext ) {
        //Self.serialQueue.sync { () in
        //Self.pool.append(whisperContext)
        //}
     }
    
}
