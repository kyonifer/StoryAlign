//
// WhisperTranscriber.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import AVFoundation
import NaturalLanguage
import whisper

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

import os.lock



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
final class WhisperCancelFlag: @unchecked Sendable {
    private var lock = os_unfair_lock_s()
    private var cancelled = false

    func requestCancel() {
        os_unfair_lock_lock(&lock)
        cancelled = true
        os_unfair_lock_unlock(&lock)
    }

    func isCancelled() -> Bool {
        os_unfair_lock_lock(&lock)
        let v = cancelled
        os_unfair_lock_unlock(&lock)
        return v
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
    
    init(session: AlignmentSession, audioFile: AudioFile, fullAudioDuration: TimeInterval,) {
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

struct WhisperTranscriber : Transcriber, AlignmentSessionProviding {
    func buildTranscription(from rawTranscription: RawTranscription) throws -> Transcription {
        let hydratedSegments = rawTranscription.segments
        let segments = mergeZeroDurationSegments(hydratedSegments)
        
        var rebuiltSegmentsCount = 0

        let wordTimeStamps = segments.enumerated().flatMap { (segIndex,seg) in
            let timeStamps = wordTimeStampsFrom(segment:seg, segmentIndex:segIndex, audioFile: seg.audioFile)
            let wordTimeStamps = tokenTimelineToWordTimeline(timeStamps)
            let spreadTimeStamps = spreadCollapsedRuns(wordTimeStamps: wordTimeStamps, segmentStart: seg.start, segmentEnd: seg.end)
            let adjustedTimeStamps = redistributeZeroDurations(wordTimeStamps: spreadTimeStamps, segmentStartTime: seg.start, segmentEndTime: seg.end)
            let (repairedTimeStamps,didRebuild) = fixOutOfWhackDurations(adjustedTimeStamps, segmentStart: seg.start, segmentEnd: seg.end, force: seg.needsRepair)

            rebuiltSegmentsCount += didRebuild ? 1 : 0
            if didRebuild {
                logger.log(.debug, "Rebuilt segement \(segIndex): \(seg.text)")
            }
            
            if repairedTimeStamps.hasDuplicateConsecutiveSpans()  {
                logger.log( .debug, "Transcription has duplicate consecutive spans in word timestamps" )
            }
            if repairedTimeStamps.hasOverlaps  {
                logger.log( .debug, "Transcription has overlaps word timestamps" )
            }

            return repairedTimeStamps
        }
            
        if wordTimeStamps.hasOverlaps {
            logger.log( .warn, "Transcription has overlaps in word timestamps" )
        }
        
        if wordTimeStamps.hasDuplicateConsecutiveSpans()  {
            logger.log( .warn, "Transcription has duplicate consecutive spans in word timestamps" )
        }
            
        let normalizedResults = normalizeToSpelledWords(wordTimeLine:wordTimeStamps)
        let transcriptionTxt = normalizedResults.map { $0.token }.joined()
        
        let indexedTimeStamps = normalizedResults.enumerated().map { ( index, timeStamp ) in
            var nuTimeStamp = timeStamp
            nuTimeStamp.index = index
            return nuTimeStamp
        }
        
        logger.log( .info, "Rebuilt \(rebuiltSegmentsCount) of \(segments.count) segments")
        
        let transcription = Transcription(transcription: transcriptionTxt, segments: segments, wordTimeline: indexedTimeStamps)
        return transcription
    }
    
    let session:AlignmentSession
    
    func warmupModel() async throws {
        setupWhisperLogging( session: session )
        let context = try WhisperContextPool.acquire( session: session )
        WhisperContextPool.release(whisperContext: context)
    }


    func transcribe(audioFile: AudioFile , fullAudioDuration: TimeInterval) async throws -> RawTranscription {
        let audioLoader = AudioLoaderFactory.audioLoader(for: session )

        logger.log(.debug, "\nBeginning decode of \(audioFile.filePath.lastPathComponent)" )
        let pcmSamples = try await audioLoader.decode(from: audioFile.filePath)
        logger.log( .debug, "Decode completed -- \(pcmSamples.count) samples")

        setupWhisperLogging( session: session )

        let context = try WhisperContextPool.acquire( session: session )

        let progressUpdater = WhisperProgressUpdater(session: session, audioFile: audioFile, fullAudioDuration: fullAudioDuration)
        progressUpdater.updateProgress(percent: 0, event:.start)
        
        let cancelFlag = WhisperCancelFlag()

        let initialPrompt = ""
        let fullParams = WhisperFullParams( withInitialPrompt:initialPrompt, whisperProgressUpdater: progressUpdater, cancelFlag: cancelFlag, session:session)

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
    
    func mergeZeroDurationSegments(_ segments: [TranscriptionSegment]) -> [TranscriptionSegment] {
        var result: [TranscriptionSegment] = []
        
        var i = 0
        while i < segments.count {
            let seg = segments[i]
            
            if !seg.isFastPaced && seg.start != seg.end {
                result.append(seg)
                i += 1
                continue
            }
            
            let next = (i < segments.count-1) ? segments[i+1] : nil
            if !result.isEmpty {
                let prev = result.removeLast()
                
                let nuText = prev.text + seg.text + (next?.text ?? "")
                let nuTokens = prev.tokens + seg.tokens + (next?.tokens ?? [])
                let nuEnd = (next?.end ?? seg.end)
                let nuSeg = TranscriptionSegment(text: nuText, start: prev.start, end: nuEnd, audioFile: seg.audioFile, tokens: nuTokens, needsRepair: true)
                result.append(nuSeg)
                i += next != nil ? 2 : 1
                continue
            }
            guard let next else {
                result.append(seg)
                i+=1
                continue
            }
            let nuText = seg.text + next.text
            let nuTokens = seg.tokens + next.tokens
            let nuEnd = next.end
            let nuSeg = TranscriptionSegment(text: nuText, start: seg.start, end: nuEnd, audioFile: seg.audioFile,tokens: nuTokens, needsRepair: true)
            result.append(nuSeg)
            i += 2
            continue
        }
        return result
    }
    
    func wordTimeStampsFrom( segment:TranscriptionSegment, segmentIndex:Int, audioFile:AudioFile ) -> [WordTimeStamp] {
        
        let whisperTokens = segment.tokens
        let timeStamps:[WordTimeStamp]  = whisperTokens.enumerated().map { (i,whisperToken:TranscriptionToken) -> WordTimeStamp in
            let tokenStr = whisperToken.text
            let dtw = whisperToken.dtw
            let a = whisperToken.start
            let b = whisperToken.end
            let rawStart = min(a, b)
            let rawEnd   = max(a, b)
            
            let (start,end ) = {
                if !sessionConfig.whisperDtw || dtw < 0 {
                    return (rawStart, rawEnd)
                }
                
                let prevInfo = i > 0 ? whisperTokens[i - 1] : nil
                let nextInfo = i < whisperTokens.count - 1 ? whisperTokens[i + 1] : nil
                
                let prevAnchor = prevInfo?.dtw ?? rawStart
                let nextAnchor = nextInfo?.dtw ?? dtw
                
                if rawEnd == rawStart && dtw != prevAnchor && dtw != nextAnchor {
                    let start = (prevAnchor + dtw) / 2
                    let end   = (dtw + nextAnchor) / 2
                    return( start, end )
                }
                
                let start = max(rawStart, min((prevAnchor + dtw)/2, rawEnd))
                let end   = min(rawEnd,   max((dtw + nextAnchor)/2, rawStart))
                return (start,end)
            }()
            
            let timeStamp = WordTimeStamp( token: tokenStr, start: start, end: end,  audioFile: audioFile, transcriptionTokens:[whisperToken], segmentIndex: segmentIndex, tokenTypeGuess: .other , index:-1 )

            return timeStamp
        }
        return timeStamps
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
                if sessionConfig.whisperDtw {
                    logger.log(.debug, "Shouldn't happen: dtw < 0")
                    return nil
                }
            }
            
            return TranscriptionToken(text:tokenStr, start:Double(tokenData.t0)/100.0, end:Double(tokenData.t1)/100.0, voiceLen: Double(tokenData.vlen), dtw:dtw, timeConfidence: Double(tokenData.pt), textConfidence: Double(tokenData.p))
        }
        
        return whisperTokens
    }
    
    func redistributeZeroDurations(
        wordTimeStamps: [WordTimeStamp],
        segmentStartTime: Double,
        segmentEndTime: Double,
        minimumEpsilon: Double = 1e-9
    ) -> [WordTimeStamp] {

        var adjustedWordTimeStamps = wordTimeStamps
        let totalCount = adjustedWordTimeStamps.count
        var index = 0
        
        let hasZeroDur = wordTimeStamps.contains(where: { $0.end <= $0.start })
        if !hasZeroDur {
            return wordTimeStamps
        }

        while index < totalCount {
            let currentStartTime = adjustedWordTimeStamps[index].start
            let currentEndTime = adjustedWordTimeStamps[index].end
            if currentEndTime > currentStartTime + minimumEpsilon {
                index += 1
                continue
            }

            var leftIndex = max(0, index - 1)
            var rightIndex = min(totalCount - 1, index + 1)

            if totalCount == 1 {
                let newStartTime = segmentStartTime.roundToMs()
                let newEndTime = segmentEndTime.roundToMs()
                let adjustedTs = adjustedWordTimeStamps[0].with( start:newStartTime, end:newEndTime, isRebuilt:true)
                adjustedWordTimeStamps[0] = adjustedTs
                break
            }

            var leftBoundaryTime = (leftIndex > 0) ? adjustedWordTimeStamps[leftIndex - 1].end : segmentStartTime
            var rightBoundaryTime = (rightIndex + 1 < totalCount) ? adjustedWordTimeStamps[rightIndex + 1].start : segmentEndTime

            while rightBoundaryTime <= leftBoundaryTime + minimumEpsilon && (leftIndex > 0 || rightIndex + 1 < totalCount) {
                if leftIndex > 0 {
                    leftIndex -= 1
                    leftBoundaryTime = (leftIndex > 0) ? adjustedWordTimeStamps[leftIndex - 1].end : segmentStartTime
                }
                if rightBoundaryTime <= leftBoundaryTime + minimumEpsilon, rightIndex + 1 < totalCount {
                    rightIndex += 1
                    rightBoundaryTime = (rightIndex + 1 < totalCount) ? adjustedWordTimeStamps[rightIndex + 1].start : segmentEndTime
                }
                if leftIndex == 0 && rightIndex == totalCount - 1 { break }
            }

            if rightBoundaryTime <= leftBoundaryTime + minimumEpsilon {
                index += 1
                continue
            }

            let windowStartTime = leftBoundaryTime
            let windowEndTime = rightBoundaryTime
            let windowDuration = windowEndTime - windowStartTime

            let weightSum = adjustedWordTimeStamps[leftIndex...rightIndex].reduce(0.0) { $0 + Double($1.voiceLen) }
            let useEqualWeights = weightSum <= 0.0
            let windowTokenCount = rightIndex - leftIndex + 1


            var cumulativeTime = 0.0
            for k in leftIndex...rightIndex {
                let weight = useEqualWeights ? (1.0 / Double(windowTokenCount)): Double(adjustedWordTimeStamps[k].voiceLen) / weightSum
                let targetDuration = (k == rightIndex) ? (windowDuration - cumulativeTime) : windowDuration * weight
                
                let newStartTime = (windowStartTime + cumulativeTime).roundToMs()
                cumulativeTime += targetDuration
                let newEndTime = min(windowEndTime, windowStartTime + cumulativeTime).roundToMs()
                
                adjustedWordTimeStamps[k] = adjustedWordTimeStamps[k].with(start:newStartTime, end:newEndTime, isRebuilt: true/*, timeConfidence: 0.0*/ )
            }

            index = rightIndex + 1
        }

        return adjustedWordTimeStamps
    }
    
    func fixOutOfWhackDurations(
        _ stamps: [WordTimeStamp],
        segmentStart: Double,
        segmentEnd: Double,
        force:Bool ,
        tolerance: Double = 0.1
    ) -> ( [WordTimeStamp], Bool ) {
        
        let segmentDuration = segmentEnd - segmentStart
        let totalVlens = stamps.reduce(0) { $0 + $1.voiceLen }
        
        if segmentDuration <= 0 {
            return (stamps, false)
        }
        if totalVlens <= 0 {
            return (stamps, false)
        }
        if stamps.count < 2 {
            return (stamps, false)
        }
        if !force && stamps.count < 5 {
            return (stamps, false)
        }
        
        let badStamps = stamps.filter {
            //if session.granularity == .group && $0.timeConfidence > 0.04 {
                //return false
            //}
            let expectedDur = Double($0.voiceLen) / Double(totalVlens) * segmentDuration
            return abs( $0.duration - expectedDur) > tolerance
        }
        let badCount = badStamps.count        
        let badLimit = Int(Double(stamps.count) * 0.8)
        if force || badCount >= badLimit {
            var out = [WordTimeStamp]()
            var cum = 0.0
            for ts in stamps {
                let dur   = Double(ts.voiceLen) / Double(totalVlens) * segmentDuration
                let start = segmentStart + cum
                cum += dur
                let end   = segmentStart + cum
                
                let roundedStart = start.roundToMs()
                let roundedEnd = end.roundToMs()

                let newTimeStamp = ts.with(start: roundedStart, end: roundedEnd, isRebuilt: true /*, timeConfidence: 0.0*/)
                out.append( newTimeStamp )
            }
            return ( out, true )
        }

        return (stamps, false)
    }
    
    func spreadCollapsedRuns(
        wordTimeStamps: [WordTimeStamp],
        segmentStart:   Double,
        segmentEnd:     Double
    ) -> [WordTimeStamp] {
        var out = [WordTimeStamp]()
        let count = wordTimeStamps.count
        let segmentFrames = wordTimeStamps.reduce(0) { $0 + $1.voiceLen }
 
        let frameDuration = segmentFrames > 0
            ? (segmentEnd - segmentStart) / Double(segmentFrames)
            : 0

        var i = 0
        while i < count {
            let s0 = wordTimeStamps[i].start
            let e0 = wordTimeStamps[i].end

            var j = i + 1
            while j < count
               && wordTimeStamps[j].start == s0
               && wordTimeStamps[j].end   == e0 {
                j += 1
            }

            let prevEnd = out.last?.end ?? segmentStart

            if j - i > 1 {
                let rawNextStart: Double = j < count ? wordTimeStamps[j].start : segmentEnd
                //let bound = rawNextStart > prevEnd ? rawNextStart : segmentEnd
                let bound = (j < count) ? max(prevEnd, rawNextStart) : segmentEnd

                let gap = max(0, bound - prevEnd)
                let run = wordTimeStamps[i..<j]
                let totalF = run.reduce(0) { $0 + $1.voiceLen }

                if totalF > 0 && gap > 0 {
                    var cum = 0.0
                    for ts in run {
                        let w     = ts.voiceLen / totalF
                        let start = prevEnd + cum * gap
                        cum += Double(w)
                        let end   = prevEnd + cum * gap
                        let clampedEnd = min( segmentEnd, end )
                        let roundedStart = start.roundToMs()
                        let roundedEnd = clampedEnd.roundToMs()
                        
                        out.append( ts.with( start:roundedStart, end:roundedEnd, isRebuilt: true ) )
                    }
                }
                else if totalF > 0 && gap == 0 && j == count {
                    var cumDur = 0.0
                    for ts in run {
                        let dur   = Double( ts.voiceLen ) * frameDuration
                        let start = prevEnd + cumDur
                        cumDur   += dur
                        let end   = prevEnd + cumDur
                        let clampedEnd = min( segmentEnd, end )
                        let roundedStart = start.roundToMs()
                        let roundedEnd = clampedEnd.roundToMs()
                        
                        out.append( ts.with( start:roundedStart, end:roundedEnd, isRebuilt: true ) )
                    }
                }
                else {
                    // There's no time to alot to these so just need to leave them alone. The confidences are already 0 anyway.
                    out.append(contentsOf: run)
                }
            }
            else {
                let ts = wordTimeStamps[i]
                let s = max(ts.start, prevEnd).roundToMs()
                let e = min(ts.end, segmentEnd).roundToMs()
                out.append( ts.with( start:s, end:e ))
            }

            i = j
        }

        return out
    }

    func tokenTimelineToWordTimeline(_ tokenTimelineInput: [WordTimeStamp] ) -> [WordTimeStamp] {
        let tokens = tokenTimelineInput
        var groups: [[WordTimeStamp]] = []
        for (idx, entry) in tokens.enumerated() {
            let text = entry.token
            let prevText = idx > 0 ? tokens[idx - 1].token : nil
            if groups.isEmpty || text.isEmpty || startsWithSeparatorCharacter(text) || (prevText.map(endsWithSeparatorCharacter) ?? false) {
                let concatSeparatedNumber:Bool = {
                    let numberSeparator = ","
                    guard let prevText else {
                        return false
                    }
                    if !prevText.hasSuffix(numberSeparator) && !text.hasPrefix(numberSeparator) {
                        return false
                    }
                    if prevText.hasSuffix(numberSeparator) && text.hasPrefix(numberSeparator) {
                        return false
                    }
                    if prevText.endsWithWhiteSpace {
                        return false
                    }
                    if text.startsWithWhiteSpace {
                        return false
                    }
                    if text.hasPrefix(numberSeparator) {
                        if prevText.trimmed().allSatisfy( { String($0) == numberSeparator || $0.isDigit } ) {
                            return true
                        }
                        return false
                    }
                    
                    if prevText.hasSuffix(numberSeparator) {
                        if text.trimmed().allSatisfy( { String($0) == numberSeparator || $0.isDigit } ) {
                            return true
                        }
                        return false
                    }
                    
                    return false
                }()
                
                if !concatSeparatedNumber {
                    groups.append([entry])
                    continue
                }
            }
            groups[groups.count - 1].append(entry)
        }
        
        var result: [WordTimeStamp] = []
        for group in groups {
            guard let first = group.first else { continue }
            
            let mergedBase = group.dropFirst().reduce(first) { acc, ts in
                acc.merged(with: ts)
            }
            
            if mergedBase.token.isEmpty { continue }
            
            let tokenTypeGuess: TokenTypeGuess = {
                if mergedBase.token.isAllWhiteSpaceOrPunct {
                    return .whiteSpaceAndPunct
                }
                let trimmedGrp = mergedBase.token.trimmed()
                if trimmedGrp.last! == "." {
                    return .sentenceEnd
                }
                if trimmedGrp.first!.isUppercase {
                    return .sentenceBegin
                }
                return .other
            }()
            
            let entry = mergedBase.with(
                tokenTypeGuess: tokenTypeGuess
            )
            result.append(entry)
        }
        return result
    }

    func isSeparatorCharacter(_ char: Character) -> Bool {
        let nonSeparatingPunctuation: Set<Character> = ["'", "-", ".","%", "·", "•"]
        //let nonSeparatingPunctuation: Set<Character> = ["'", "-", ".", "·", "•","\""]
        if nonSeparatingPunctuation.contains(char) { return false }
        return char.isWhitespace || char.isPunctuation
    }
    func startsWithSeparatorCharacter(_ text: String) -> Bool {
        if text.prefix(2) == "--" {
            return true
        }
        guard let first = text.first else { return false }
        return isSeparatorCharacter(first)
    }
    func endsWithSeparatorCharacter(_ text: String) -> Bool {
        if text.suffix(2) == "--" {
            return true
        }
        guard let last = text.last else { return false }
        return isSeparatorCharacter(last)
    }
    
    func ignoreSpecialToken(_ token:String ) -> Bool {
        let fullTokensToIgnore = ["<unk>", "[_EOS_]", "[_SOS_]", "[_EOT_]", "[_SOT_]", "[_TRANSLATE_]", "[_TRANSCRIBE_]",  "[_SOLM_]", "[_PREV_]" , "[_NOSP_]", "[_NOT_]" ]
        
        if fullTokensToIgnore.contains(token) {
            return true
        }
        
        let tokenPrefixesToIgnore: [String] = [ "[_TT_", "[_LANG_", "[_extra_token_" ]
        for pfx in tokenPrefixesToIgnore {
            if token.starts(with: pfx) {
                return true
            }
        }
        
        if token.starts(with: "[_") {
            logger.log(.debug, "Unkown special token \(token)" )
            return true
        }
        
        return false
    }
}

extension WhisperTranscriber {
    
    func normalizeToSpelledWords( wordTimeLine: [WordTimeStamp]) -> [WordTimeStamp] {
        let normalizer = WordNormalizer()
        var offsetDelta = 0
        return wordTimeLine.map { wordTimeStamp in
            if wordTimeStamp.tokenTypeGuess == .whiteSpaceAndPunct {
                return wordTimeStamp
            }
            let startOffset = wordTimeStamp.startOffset >= 0 ? wordTimeStamp.startOffset + offsetDelta : -1
            let endOffset = wordTimeStamp.endOffset >= 0 ? wordTimeStamp.endOffset + offsetDelta : -1
            let (normalizedWord, delta) = normalizer.normalizedWord(wordTimeStamp.token)
            offsetDelta += delta
            
            return wordTimeStamp.with(token: normalizedWord, startOffset: startOffset, endOffset: endOffset, )
        }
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
    
    init( withInitialPrompt:String, whisperProgressUpdater progressUpdater:WhisperProgressUpdater, cancelFlag:WhisperCancelFlag, session:AlignmentSession ) {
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
        paramsPtr.pointee.beam_search.beam_size = Int32(session.config.whisperBeamSize)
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
    
    init( session:AlignmentSession) {
        paramsPtr = whisper_context_default_params_by_ref()!
        //var params = paramsPtr.pointee
        
#if targetEnvironment(simulator)
        paparamsPtr.pointee.use_gpu = false
        print("Running on the simulator, using CPU")
#else
        paramsPtr.pointee.flash_attn = true
#endif

        paramsPtr.pointee.use_gpu    = true;
        paramsPtr.pointee.flash_attn = true;

        if session.config.whisperDtw {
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
   
    static func acquire( session:AlignmentSession ) throws -> WhisperContext {
        let whisperContext = try Self.serialQueue.sync { () -> WhisperContext in
            //if !Self.pool.isEmpty {
            //return Self.pool.removeFirst()
            //}
            let modelPath = session.config.modelFile
            let contextParams = WhisperContextParams( session: session)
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
