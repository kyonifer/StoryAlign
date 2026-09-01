//
//  WhisperContext.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation
import whisper

typealias WhisperCtx = OpaquePointer?

class WhisperContext : AlignmentSessionProviding {
    let session: AlignmentSession
    var ctx:WhisperCtx

    init( withModelFile:String, params:WhisperContextParams, session: AlignmentSession ) throws {
        self.session = session
        guard let ctx = whisper_init_from_file_with_params(withModelFile, params.params ) else {
            throw StoryAlignError("Unable to load whisper model")
        }
        self.ctx = ctx
    }

    func free() {
        if ctx != nil {
            whisper_free(ctx)
            ctx = nil
        }
    }

    deinit {
        free()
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
    
    init( withInitialPrompt:String, whisperProgressUpdater progressUpdater:WhisperProgressUpdater, cancelFlag:WhisperCancelFlagProtocol, config:WhisperConfig ) {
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
        
        paramsPtr.pointee.progress_callback = WhisperProgressUpdater.whisperCppProgressCallBack
        let progressUpdaterPtr = Unmanaged.passUnretained(progressUpdater).toOpaque()
        paramsPtr.pointee.progress_callback_user_data = progressUpdaterPtr
        
        paramsPtr.pointee.abort_callback = type(of: cancelFlag).whisperCppAbortCallBack
        let cancelFlagPtr = Unmanaged.passUnretained(cancelFlag as AnyObject).toOpaque()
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
    
    init( config:WhisperConfig ) {
        paramsPtr = whisper_context_default_params_by_ref()!
        paramsPtr.pointee.flash_attn = true
        paramsPtr.pointee.use_gpu    = true;

#if targetEnvironment(simulator)
        paramsPtr.pointee.use_gpu = false
#endif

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
        whisperContext.free()
        //Self.serialQueue.sync { () in
        //Self.pool.append(whisperContext)
        //}
     }
    
}

/////////////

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

