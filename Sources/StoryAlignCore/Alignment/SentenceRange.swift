//
//  SentenceRange.swift
//
// SPDX-License-Identifier: MIT
//
// Original source Copyright (c) 2023 Shane Friedman
// Translated and modified Copyright (c) 2025 Rich Waters
//

import Foundation

enum SentenceMatchType : Int, Codable {
    case exact
    case trimmedLeading
    case ignoringEndsPunctuation
    case ignoringAllPunctuation
    case nearest
    case interpolated
    case recoverable
    case lemma

}

public struct AlignedSentence : Codable,Sendable {
    let xhtmlSentence:String
    let sentenceId:Int
    let sentenceRange:SentenceRange
    let matchText:String?
    let matchOffset:Int?
    let matchType:SentenceMatchType?
    var sharedTimeStamp = false

    func with(
        xhtmlSentence: String? = nil,
        sentenceId: Int? = nil,
        sentenceRange: SentenceRange? = nil,
        matchText: String? = nil,
        matchOffset: Int? = nil,
        matchType: SentenceMatchType? = nil,
        sharedTimeStamp: Bool? = nil
    ) -> Self {
        return AlignedSentence(
            xhtmlSentence: xhtmlSentence ?? self.xhtmlSentence,
            sentenceId: sentenceId ?? self.sentenceId,
            sentenceRange: sentenceRange ?? self.sentenceRange,
            matchText: matchText ?? self.matchText,
            matchOffset: matchOffset ?? self.matchOffset,
            matchType: matchType ?? self.matchType,
            sharedTimeStamp: sharedTimeStamp ?? self.sharedTimeStamp
        )
    }
    
    var xhtmlSentenceWords:[String] {
        Tokenizer().tokenizeWords(text: xhtmlSentence)
        //chapterSentence.components(separatedBy: " ")
    }
    
    var normalizedSentence:String {
        WordNormalizer.shared.normalizeWordsInSentence(xhtmlSentence)
    }
    
    var secondsPerWord:Double {
        if xhtmlSentenceWords.isEmpty {
            return 0.0
        }
        let secondsPerWord = sentenceRange.duration / Double(xhtmlSentenceWords.count)
        return secondsPerWord
    }
    var secondsPerChar:Double {
        if xhtmlSentence.isEmpty {
            return 0.0
        }
        let secondsPerChar = sentenceRange.duration / Double(xhtmlSentence.count)
        return secondsPerChar
    }
    
    var secondsPerVlen:Double {
        if xhtmlSentence.isEmpty {
            return 0.0
        }
        let secondsPerChar = sentenceRange.duration / xhtmlSentence.voiceLength
        return secondsPerChar
    }
}

extension AlignedSentence : CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        "\(sentenceId): \(xhtmlSentence) -- Transcription sentenceRange \(sentenceRange)"
    }
    
    public var debugDescription: String {
        description
    }
}


struct SkippedSentence : Codable, Sendable {
    let chapterSentence:String
    let chapterSentenceId:Int
}




class SentenceRange: Codable, @unchecked Sendable {
    let id: Int
    var start: TimeInterval
    var end: TimeInterval
    var audioFile: AudioFile
    var timeStamps:[WordTimeStamp]
    
    func with(
        id: Int? = nil,
        start: TimeInterval? = nil,
        end: TimeInterval? = nil,
        audioFile: AudioFile? = nil,
        timeStamps: [WordTimeStamp]? = nil
    ) -> SentenceRange {
        .init(
            id: id ?? self.id,
            start: start ?? self.start,
            end: end ?? self.end,
            audioFile: audioFile ?? self.audioFile,
            timeStamps: timeStamps ?? self.timeStamps
        )
    }
    
    var duration:TimeInterval {
        end - start
    }
    
    var timeStampDuration:TimeInterval {
        (timeStamps.last?.end ?? end) - (timeStamps.first?.start ?? start)
    }
    
    var absoluteStart:TimeInterval {
        return audioFile.startTmeInterval + start
    }
    var absoluteEnd:TimeInterval {
        return audioFile.startTmeInterval + end
    }
    
    var sentenceText:String {
        timeStamps.map { $0.token }.joined(separator: " ").collapseWhiteSpace()
    }
    
    var segmentIndexes: [Int] {
        Array( Set( self.timeStamps.compactMap { $0.segmentIndex >= 0 ? $0.segmentIndex : nil } ) ).sorted()
    }
    
    init(id: Int, start: TimeInterval, end: TimeInterval, audioFile: AudioFile, timeStamps:[WordTimeStamp]) {
        self.id = id
        self.start = start
        self.end = end
        self.audioFile = audioFile
        self.timeStamps = timeStamps
    }
}


extension SentenceRange : CustomStringConvertible, CustomDebugStringConvertible {
    var description: String {
        "SentenceRange(id: \(id), start: \(start), end: \(end), audioFile: \"\(audioFile.filePath.lastPathComponent)\") timeStampSentence: \(sentenceText)"
    }
    
    var debugDescription:String {
        description
    }
}


extension [SentenceRange] {
    var duration:TimeInterval {
        var duration:TimeInterval = 0
        var audioFile: AudioFile? = nil
        var start:TimeInterval = 0
        var end:TimeInterval = 0
        
         for sentenceRange in self {
            if sentenceRange.audioFile.filePath != audioFile?.filePath {
                duration += end - start
                start = sentenceRange.start
                audioFile = sentenceRange.audioFile
            }
            end = sentenceRange.end
        }
        duration += end - start
        return duration
    }
}


/// These are some helper functions to keep time stamps constrained to their owning sentences.
/// For now, this is just for tidiness right as the word aligner reverts to the the original
/// token timestamps for aligning and does it's own re-clamping back to the sentence range,
extension SentenceRange {

    func contractTrailingTimeStampsToMatchEnd() {
        guard !timeStamps.isEmpty else {
            return
        }
        // Walk back over the stamps that start past the new end; each gets a sliver carved out of the
        // range end, laid backwards. Then pull the last in-range stamp back to make room if it collides.
        var index = timeStamps.count - 1
        var sliverEnd = end
        while index >= 0, timeStamps[index].start > end {
            timeStamps[index] = timeStamps[index].with( start: sliverEnd - 0.001, end: sliverEnd )
            sliverEnd -= 0.001
            index -= 1
        }
        // Everything remaining must now fit before sliverEnd, not just before end.
        while index >= 0, timeStamps[index].end > sliverEnd {
            let nuEnd = sliverEnd
            let nuStart = min( timeStamps[index].start, nuEnd - 0.001 )
            timeStamps[index] = timeStamps[index].with( start: nuStart, end: nuEnd )
            sliverEnd = nuStart
            index -= 1
        }
    }

    func expandLeadingTimeStampToMatchStart() {
        guard let first = timeStamps.first else {
            return
        }
        timeStamps[0] = first.with( start: min( first.start, start ) )
    }

    func expandTrailingTimeStampToMatchEnd() {
        guard let last = timeStamps.last else {
            return
        }
        timeStamps[timeStamps.count - 1] = last.with( end: max( last.end, end ) )
    }

    func expandOrContractTrailingTimeStampsToMatchEnd() {
        guard let last = timeStamps.last else {
            return
        }
        guard last.end != self.end else {
            return
        }
        if last.end < self.end {
            expandTrailingTimeStampToMatchEnd()
            return
        }
        contractTrailingTimeStampsToMatchEnd()
    }

    func contractLeadingTimeStampsToMatchStart() {
        guard !timeStamps.isEmpty else { return }
        var index = 0
        while index < timeStamps.count, timeStamps[index].end < start {
            timeStamps[index] = timeStamps[index].with( start: start, end: start + 0.001 )
            index += 1
        }
        if index < timeStamps.count, timeStamps[index].start < start {
            timeStamps[index] = timeStamps[index].with( start: min( timeStamps[index].end, start ) )
        }
    }
    /// Spreads the timestamps evenly across the range by token voice length. Used when the range has been
    /// reassigned rather than nudged, where clamping to the edges would pile them onto one boundary.
    func redistributeTimeStampsByVoiceLength() {
        guard timeStamps.isEmpty == false else {
            return
        }
        let vlens = timeStamps.map { max( ($0.token + " ").voiceLength, 0.001 ) }
        let totalVlen = vlens.reduce(0, +)
        guard totalVlen > 0 else {
            return
        }
        let secondsPerVlen = (end - start) / totalVlen
        var lastEnd = start
        for index in timeStamps.indices {
            let nuStart = lastEnd
            let nuEnd = index == timeStamps.count - 1 ? end : nuStart + (vlens[index] * secondsPerVlen)
            timeStamps[index] = timeStamps[index].with( start: nuStart.roundToMs(), end: max( nuStart + 0.001, nuEnd ).roundToMs() )
            lastEnd = nuEnd
        }
    }
}
