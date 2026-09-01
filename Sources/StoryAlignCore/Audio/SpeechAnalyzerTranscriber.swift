//
// SpeechAnalyzerTranscriber
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//
//  Created by Rich Waters on 2/18/26.
//

import Foundation
import Speech
import Synchronization

@available(macOS 26.0, iOS 26.0, *)
fileprivate let activeRequestsCountMutex = Mutex(0)

public enum SpeechAnalyzerBias: String, Codable, OrderedCaseIterable,Sendable {
    case fast
    case standard
    
    public static let orderedCases: [SpeechAnalyzerBias] = [.fast, .standard ]
}

///   - bias: bias transcription towards speed vs. accuracy
///   - localeId: language tag or locale identifier for transcription
///   
public struct SpeechAnalyzerConfig :  TranscriberConfig {
    public let bias:SpeechAnalyzerBias
    public let localeId:String?
    
    public init(bias: SpeechAnalyzerBias = .fast, localeId: String? = nil ) {
        self.bias = bias
        self.localeId = localeId
    }
    
    public var sha256:String {
        [
            "bias" : bias.rawValue,
            "localeId" : localeId ?? ""
        ].sha256
    }
    
    public var formattedConfig: String {
        return "{ bias: \(bias), localeId: \(localeId ?? "") ) }"
    }
}


public struct SpeechAnalyzerTranscriberFactory : TranscriberFactory {
    public let speechAnalyzerConfig:SpeechAnalyzerConfig
    public init(speechAnalyzerConfig: SpeechAnalyzerConfig) {
        self.speechAnalyzerConfig = speechAnalyzerConfig
    }
    
    public func transcriber( session:AlignmentSession ) throws -> Transcriber {
        if #available(macOS 26.0, iOS 26.0, *) {
            return SpeechAnalyzerTranscriber(session: session, speechAnalyzerConfig: speechAnalyzerConfig)
        }
        throw StoryAlignError("Speech Analyzer not available on this version of macOS")
    }
}



/// transcriber that uses Apple's SpeechAnalyzer framework
///
@available(macOS 26.0, iOS 26.0, *)
public struct SpeechAnalyzerTranscriber : AlignmentSessionProviding, Transcriber {
    public let session:AlignmentSession
    public let identifier = TranscriberType.speechanalyzer.rawValue
    public var config:TranscriberConfig { speechAnalyzerConfig }
    public let speechAnalyzerConfig:SpeechAnalyzerConfig
    
    public static func normalizedLocaleId(_ localeId:String) -> String {
        localeId.replacing("-", with: "_" )
    }

    public func transcribe( epub:EpubDocument, audioFile:AudioFile, pcmSamples:[Float32] ) async throws -> RawTranscription {
        while true {
            do {
                return try await transcribeOnce(epub: epub, audioFile: audioFile, pcmSamples: pcmSamples)
            }
            catch let err {
                let nsError = err as NSError
                if nsError.domain != "SFSpeechErrorDomain" || nsError.code != 16 {
                    throw err
                }
                logger.log(.info, "SpeechAnalyzer limit reached; waiting to retry")
                try await Task.sleep(for: .seconds(60))
            }
        }
    }


    public func transcribeOnce( epub:EpubDocument, audioFile:AudioFile, pcmSamples:[Float32] ) async throws -> RawTranscription {
        let sha256 = pcmSamples.sha256.prefix(8)
        let transcriber = try await buildTranscriber(for:epub)

        let analyzer = SpeechAnalyzer(modules: [transcriber])

        let analyzerFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber])?.commonFormat ?? .pcmFormatInt16
        let (stream, cont) = AsyncStream<AnalyzerInput>.makeStream()
        try await analyzer.start(inputSequence: stream)

        let activeRequestsCount = activeRequestsCountMutex.withLock { count in
            count += 1
            return count
        }
        logger.log(.info, "SpeechAnalyzer active requests: \(activeRequestsCount) + \(sha256)")
        defer {
            let activeRequestsCount = activeRequestsCountMutex.withLock { count in
                count -= 1
                return count
            }
            logger.log(.info, "SpeechAnalyzer active requests: \(activeRequestsCount) - \(sha256)")
        }

        let resultsTask = Task<[TranscriptionSegment], Error> {
            var rawSegments: [TranscriptionSegment] = []

            for try await result in transcriber.results {
                try Task.checkCancellation()

                guard result.isFinal else {
                    continue
                }

                let tokens = transcriptionTokens(from: result.text)
                let start = result.range.start.seconds
                let end = start + result.range.duration.seconds
                let text = String(result.text.characters)
                let segment = TranscriptionSegment(text: text, start: start, end: end, audioFile: audioFile, tokens: tokens)

                progressTracker.updateProgress(for: .transcribe, event:.update, increment: segment.duration)

                rawSegments.append(segment)
            }
            return rawSegments
        }

        do {
            try await withTaskCancellationHandler {

                let frameSize = 8192 * AudioLoaderPCM.channels
                var i = 0

                while i < pcmSamples.count {
                    try Task.checkCancellation()

                    let end = min(i + frameSize, pcmSamples.count)
                    let frame = Array(pcmSamples[i..<end])
                    let buf = try pcmBufferFromMonoFloat32(frame, commonFormat: analyzerFormat)
                    cont.yield(AnalyzerInput(buffer: buf))

                    i = end
                }
                cont.finish()
                try await analyzer.finalizeAndFinishThroughEndOfInput()
            }
            onCancel: {
                cont.finish()
                resultsTask.cancel()
                Task {
                    await analyzer.cancelAndFinishNow()
                }
            }
        } catch is CancellationError {
            cont.finish()
            resultsTask.cancel()
            throw CancellationError()
        } catch {
            cont.finish()
            resultsTask.cancel()
            throw error
        }

        try Task.checkCancellation()

        let rawSegments = try await resultsTask.value

        let segStr = rawSegments.map { "\($0.start) to \($0.end): \($0.text)" }.joined(separator: "\n")
        logger.log(.debug, "Segments: \(segStr)" )

        let rawTranscription = RawTranscription(segments: rawSegments)

        return rawTranscription
    }

    public func warmupModel( epub:EpubDocument, audioBook:AudioBook ) async throws {
        let locale = try await locale(for: epub)
        progressTracker.updateProgress(for: .model, event: .start, item:locale.identifier)
        
        _ = try await buildTranscriber(for:epub, ensureAssets: true)
        if let lang = epub.metaInfo.language {
            let normalizedLocaleId = Self.normalizedLocaleId(locale.identifier)
            let normalizedLang = Self.normalizedLocaleId(lang)
            if normalizedLocaleId.lowercased().starts(with: normalizedLang.lowercased()) == false {
                logger.log( .warn, "Possible mismatch between epub language:\(lang) and speechanalyzer locale: \(locale.identifier).")
            }
        }
        
        progressTracker.updateProgress(for: .model, event: .end, item:locale.identifier )
    }
}


@available(macOS 26.0, iOS 26.0, *)
extension SpeechAnalyzerTranscriber {

    func buildTranscriber( for epub:EpubDocument, ensureAssets:Bool = false ) async throws -> SpeechTranscriber {
        let locale = try await locale(for: epub)

        let reportingOptions:Set<SpeechTranscriber.ReportingOption> = speechAnalyzerConfig.bias == .fast ? [.fastResults] : []
        
        let transcriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: reportingOptions,
            attributeOptions: [.audioTimeRange, .transcriptionConfidence]
        )
        if ensureAssets {
            logger.log( .debug, "Assest installation req ")
            if let installationRequest = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
                try await installationRequest.downloadAndInstall()
            }
        }

        return transcriber
    }
    
    func locale( for epub:EpubDocument ) async throws -> Locale {
        if let localeId = speechAnalyzerConfig.localeId {
            let locale = Locale(identifier: localeId)
            if await SpeechTranscriber.supportedLocale(equivalentTo: locale) != nil {
                return locale
            }
            let normalizedLocale =  Locale(identifier:Self.normalizedLocaleId(localeId))
            if await SpeechTranscriber.supportedLocale(equivalentTo: normalizedLocale) != nil {
                return normalizedLocale
            }
            logger.log( .warn,  "Locale \(localeId) not supported. Trying current locale.")
        }
        
        if let bookLang = epub.metaInfo.language {
            for lang in Locale.preferredLanguages {
                if lang.starts(with: bookLang) {
                    if let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: lang)) {
                        return locale
                    }
                }
            }
        }
        if let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) {
            return locale
        }
        logger.log( .warn,  "No suitable locale found. Defaulting to en_US.")
        return Locale(identifier: "en_US")
    }
    
    func transcriptionTokens( from attributed: AttributedString) -> [TranscriptionToken] {
        let tokens:[TranscriptionToken] = attributed.runs.compactMap { run in
            let slice = attributed[run.range]
            let text = String(slice.characters)
            let start = run.audioTimeRange?.start.seconds ?? 0.0
            let end = run.audioTimeRange?.end.seconds ?? 0.0
            let confidence = run.transcriptionConfidence ?? 0.0
            let token = TranscriptionToken(text: text, start: start, end: end, voiceLen: -1, dtw: -1, timeConfidence:confidence, textConfidence: confidence)
            
            return token
        }

        return tokens
    }
    
    func pcmBufferFromMonoFloat32(_ samples: [Float] , commonFormat:AVAudioCommonFormat ) throws -> AVAudioPCMBuffer {
        
        let outFormat:AVAudioCommonFormat = (commonFormat == .otherFormat || commonFormat == .pcmFormatFloat64) ? .pcmFormatInt16 : commonFormat
        
        guard let fmt = AVAudioFormat(
            commonFormat:outFormat,
            sampleRate:  AudioLoaderPCM.sampleRate,
            channels: UInt32(AudioLoaderPCM.channels),
            interleaved: false) else {
            throw( StoryAlignError("Error creating input buffer for pcm samples") )
        }
        let frameCount = AVAudioFrameCount(samples.count)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frameCount)!
        buf.frameLength = frameCount
        
        if outFormat == .pcmFormatFloat32 {
            _ = samples.withUnsafeBufferPointer { src in
                memcpy(buf.floatChannelData![0], src.baseAddress!, samples.count * MemoryLayout<Float>.size)
            }
            return buf
        }
        
        if outFormat == .pcmFormatInt32 {
            let dst = buf.int32ChannelData![0]
            var i = 0
            while i < samples.count {
                var x = samples[i]
                if x > 1 { x = 1 }
                if x < -1 { x = -1 }
                dst[i] = Int32((x * Float(Int32.max)).rounded())
                i += 1
            }
            return buf
        }
        
        let dst = buf.int16ChannelData![0]
        var i = 0
        while i < samples.count {
            var x = samples[i]
            if x > 1 { x = 1 }
            if x < -1 { x = -1 }
            dst[i] = Int16((x * Float(Int16.max)).rounded())
            i += 1
        }

        return buf
    }
}
