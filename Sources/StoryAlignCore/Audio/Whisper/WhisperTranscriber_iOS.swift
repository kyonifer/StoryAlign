//
//
//  WhisperContext.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//
import Foundation
import Synchronization
import os

#if OS_HAS_HARD_MEMORY_LIMIT

fileprivate struct TranscriptionMemoryState : Sendable {
    var activeTranscriptionCount = 0
    var reservedInFlight = 0
}

@available(iOS 18.0, *)
fileprivate let s_activeTranscriptionsStateMutex = Mutex(TranscriptionMemoryState())
fileprivate let s_activeTranscriptionsStateMutex_iOS17 = OSAllocatedUnfairLock(initialState: (TranscriptionMemoryState()))

extension WhisperTranscriber {
    static var availableMemory:Int {
#if targetEnvironment(simulator)
        return Int.max
#endif
        return os_proc_available_memory()
    }

    func warmupModel( epub:EpubDocument, audioBook:AudioBook ) async throws {
        session.progressTracker.updateProgress(for: .model, event: .start, item:whisperConfig.modelName)
        let mlModelSize = try Self.ensureEnoughMemoryForModelLoad(whisperConfig: whisperConfig,logger: session.logger)
        whisperLogger.collectInfo = true
        let before = Self.availableMemory
        let context = try WhisperContextPool.acquire( session: session, config: whisperConfig)
        let after = Self.availableMemory
        whisperLogger.collectInfo = false
        self.modelFootprint = whisperLogger.memUsage + mlModelSize

        session.logger.log(.info, "Whisper model loaded: \(whisperLogger.fingerprint), logged memory usage: \(self.modelFootprint) bytes, " +
                           "avail-before-and-after footprint: \(before - after) bytes")
        WhisperContextPool.release(whisperContext: context)
        progressTracker.updateProgress(for: .model, event: .end, item:whisperConfig.modelName)
    }


    func transcribe( epub:EpubDocument, audioBook:AudioBook ) async throws -> [RawTranscription] {
        let longestChapterDuration = audioBook.longestChapterDuration
        let estimatedMemUsage = estimateMemUsage(duration: longestChapterDuration)
        if estimatedMemUsage >= Self.availableMemory {
            throw StoryAlignError( "Not enough memory for whisper transcriber. Try a smaller model or SpeechAnalyzer framework." )
        }
        return try await doTranscribe( epub: epub, audioBook: audioBook )
    }

    func transcribe(epub:EpubDocument, audioFile: AudioFile) async throws -> RawTranscription {
        let estimatedMemUsage = try await acquireMemoryBudget(audioFile: audioFile)
        defer {
            releaseMemoryBudget(estimatedMemUsage: estimatedMemUsage, audioFile:audioFile)
        }

        let audioLoader = AudioLoaderFactory.audioLoader(for: session )
        logger.log(.debug, "\nBeginning decode of \(audioFile.filePath.lastPathComponent)" )
        let pcmSamples = try await audioLoader.decode(from: audioFile.filePath)
        logger.log( .debug, "Decode completed -- \(pcmSamples.count) samples, sha256: \(pcmSamples.sha256)")

        if let transcriptionStore = session.transcriptionStore {
            let transcriptionContext = TranscriptionStoreContext(audioFileName: audioFile.filePath.lastPathComponent, audioFileIndex: audioFile.index, pcmSamplesHash: pcmSamples.sha256, transcriberId: identifier, transcriberConfigHash: config.sha256)
            do {
                if let rawTranscription = try await transcriptionStore.fetch(using: transcriptionContext) {
                    progressTracker.updateProgress(for: .transcribe, event: .update, increment: audioFile.duration)
                    return rawTranscription
                }
            }
            catch let err {
                logger.log(.error, "Error while fetching stored transcription data: \(err)")
            }
            let rawTranscription = try await transcribe(epub: epub, audioFile: audioFile, pcmSamples: pcmSamples)
            if !rawTranscription.segments.isEmpty {
                do {
                    try await transcriptionStore.store(rawTranscription: rawTranscription, using: transcriptionContext)
                }
                catch let err {
                    logger.log(.error, "Error while persisting transcription: \(err)")
                }
            }
            return rawTranscription
        }

        return try await transcribe(epub: epub, audioFile: audioFile, pcmSamples: pcmSamples)
    }
    static func ensureEnoughMemoryForModelLoad(whisperConfig:WhisperConfig, logger:Logger) throws -> Int {
        let (modelFileSize, mlEncoderSize) = try Self.modelFileSizes(forModelPath: whisperConfig.modelFile)
        let minMem = modelFileSize + mlEncoderSize + 128_000_000
        let availMem = Self.availableMemory
        if availMem < minMem {
            if mlEncoderSize > 0 {
                throw StoryAlignError("Not enough memory to load model -- try removing mlmodelc folder")
            }
            throw StoryAlignError("Not enough memory to load model. Try using a smaller model")
        }
        let extraMem:Int = 512_000_000
        if availMem < (minMem + extraMem) {
            if mlEncoderSize > 0 {
                logger.log(.warn, "Model load might run out of memory and crash. If it does, try removing mlmodelc folder")
                return mlEncoderSize
            }
            logger.log( .warn, "Model load might run out of memory and crash. Try using a smaller model" )
        }
        return mlEncoderSize
    }


    /// strip the extension, strip a -qN_N quantization suffix, append -encoder.mlmodelc.
    public static func coreMLEncoderPath(forModelPath modelPath: String) -> String {
        return modelPath.deletingPathExtension().replacing(/-q\d+_\d+$/, with: "") + "-encoder.mlmodelc"
    }

    public static func modelFileSizes(forModelPath modelPath: String) throws -> (Int,Int) {
        let size:Int = (try FileManager.default.attributesOfItem(atPath: modelPath)[.size] as? Int) ?? 0
        let mlEncoderPath = coreMLEncoderPath(forModelPath: modelPath)
        let mlEncoderUrl = URL(filePath: mlEncoderPath)
        if !FileManager.default.fileExists(atPath: mlEncoderPath) {
            return (size,0)
        }
        let mlEncoderSize = try FileManager.default.du(mlEncoderUrl)
        return (size, Int(mlEncoderSize))
    }

    func estimateMemUsage( duration:TimeInterval) -> Int {
        let memoryFloor = 1024*1024*64
        let whisperFullFixed = 80 * 1024 * 1024
        let whisperFullBytesPerSecond = 1024.0 * 140.0
        let pcmSampleBytesPerSec = 16000 * 4.0
        let esimatedMemWhisperFull  = whisperFullFixed + Int(whisperFullBytesPerSecond * duration)
        let estimatedMemPcmSamples = Int(pcmSampleBytesPerSec * duration)
        let estimatedMemUsage:Int = self.modelFootprint + estimatedMemPcmSamples + esimatedMemWhisperFull + memoryFloor
        return estimatedMemUsage
    }

    func acquireMemoryBudget(audioFile: AudioFile) async throws -> Int {
        let estimatedMemUsage = estimateMemUsage(duration: audioFile.duration)
        var consecutiveEmptyQTries = 0
        while true {
            let (enoughMemSpace, activeTranscriptionCount) = withLock { state -> (Bool, Int) in
                let availMem = Self.availableMemory - state.reservedInFlight
                logger.log( .info, "Estimated mem usage: \(estimatedMemUsage) availMem: \(availMem) audioFile.duration: \(audioFile.duration)")

                if( availMem - estimatedMemUsage ) <= 0 {
                    return (false, state.activeTranscriptionCount)
                }
                state.reservedInFlight += estimatedMemUsage
                state.activeTranscriptionCount += 1
                return (true, state.activeTranscriptionCount)
            }
            if enoughMemSpace {
                logger.log(.info, "WhisperTranscriber: active transcriptions: \(activeTranscriptionCount) audioFile:\(audioFile.filePath.lastPathComponent)")
                return estimatedMemUsage
            }
            if activeTranscriptionCount == 0 {
                if consecutiveEmptyQTries >= 3 {
                    throw StoryAlignError("Not enough memory for whisper transcription")
                }
                consecutiveEmptyQTries += 1
                logger.log(.warn, "WhisperTranscriber: low memory but nothing in flight")
                try await Task.sleep(for: .seconds(60))
                continue
            }
            consecutiveEmptyQTries = 0
            logger.log(.info, "WhisperTranscriber: low memory: waiting to retry")
            try await Task.sleep(for: .seconds(60))
        }
    }

    func releaseMemoryBudget(estimatedMemUsage: Int, audioFile:AudioFile) {
        let inFlight = withLock { state -> Int in
            state.activeTranscriptionCount -= 1
            state.reservedInFlight -= estimatedMemUsage
            return state.activeTranscriptionCount
        }
        logger.log(.info, "WhisperTranscriber active transcriptions: \(inFlight) - \(audioFile.filePath.lastPathComponent)")
    }

    fileprivate func withLock<T:Sendable>(_ body: @Sendable (inout TranscriptionMemoryState) -> sending T) -> sending T {
        if #available(iOS 18.0, *) {
            return s_activeTranscriptionsStateMutex.withLock(body)
        }
        return s_activeTranscriptionsStateMutex_iOS17.withLock(body)
    }
}

#endif
