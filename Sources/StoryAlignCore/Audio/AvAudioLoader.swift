//
// AvAudioLoader.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters


import Foundation
import AVFoundation


struct AvAudioLoader : AudioLoader {
    let session: AlignmentSession

    func getChapters(from url: URL) async throws -> [ChapterInfo] {
        let asset = AVURLAsset(url: url)

        let title = await getTitleStringFrom(url: url) ?? url.lastPathComponent
        let duration = try await asset.load(.duration)
        let seconds = duration.seconds

        guard seconds.isFinite && seconds > 0 else {
            logger.log( .warn, "Cannot process \(title): No duration.")
            return []
        }

        if url.pathExtension == "mp3" {
            return [ ChapterInfo(start: 0, end: seconds, title: title) ]
        }

        let locales = try await asset.load(.availableChapterLocales)
        guard let locale = locales.first else {
            let langGroups = try await asset.loadChapterMetadataGroups(
                bestMatchingPreferredLanguages: Locale.preferredLanguages
            )
            if !langGroups.isEmpty {
                return try await chaptersFromGroups(langGroups)
            }
            let neroChapters = {
                do {
                    return try chaptersFromNeroChpl(url: url, assetDurationSeconds: seconds) ?? []
                }
                catch let err {
                    logger.log( .warn, err.localizedDescription)
                    return []
                }
            }()
            if !neroChapters.isEmpty {
                return neroChapters
            }

            return [ ChapterInfo(start: 0, end: seconds, title: title) ]
        }
        let groups = try await asset.loadChapterMetadataGroups(
            withTitleLocale: locale,
            containingItemsWithCommonKeys: []
        )
        let chapters = try await chaptersFromGroups(groups)
        guard !chapters.isEmpty else {
            return [ ChapterInfo(start: 0, end: seconds, title: title) ]
        }
        return chapters
    }

    private func chaptersFromGroups(_ groups: [AVTimedMetadataGroup]) async throws -> [ChapterInfo] {
        var chapters:[ChapterInfo] = []
        for group in groups {
            let start = group.timeRange.start.seconds
            let duration = group.timeRange.duration.seconds
            let end = start + duration
            let title:String? = try await {
                guard let item = group.items.first(where: { $0.commonKey == .commonKeyTitle }) else { return nil }
                return try await item.load(.stringValue)
            }()
            chapters.append( ChapterInfo( start: start, end: end, title:title ) )
        }
        return chapters
    }

    func extractAudio(from url: URL, using audioFileInfo: AudioFile) async throws  {
        if url.pathExtension == "mp3" {
            try FileManager.default.copyItem(at: url, to: audioFileInfo.filePath)
            return
        }
        
        let asset = AVURLAsset(url: url)
        
        let start = CMTime(seconds: audioFileInfo.startTmeInterval, preferredTimescale: 600)
        let end = CMTime(seconds: audioFileInfo.endTmeInterval, preferredTimescale: 600)
        let timeRange = CMTimeRange(start: start, end: end)
        
        if audioFileInfo.index > 0 {
            let composition = AVMutableComposition()
            
            if let srcAudioTrack = try await asset.loadTracks(withMediaType: .audio).first,
               let dstAudioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
                
                try dstAudioTrack.insertTimeRange(timeRange, of: srcAudioTrack, at: .zero)
                
                if let exportSession = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetAppleM4A) {
                    exportSession.timeRange = CMTimeRange(start: .zero, duration: timeRange.duration)
                    try await exportSession.export( to: audioFileInfo.filePath,  as: .m4a )
                    return
                }
            }
        }
        
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw StoryAlignError( "Error extracting audio -- could not create export session" )
        }
        
        exportSession.timeRange = timeRange
        try await exportSession.export( to: audioFileInfo.filePath,  as: .m4a )
    }
     
    func decode( from fileURL: URL ) async throws -> [Float] {
        return try load16kMonoPCM_viaAVAudioFile(fileURL)
    }
    
    func outputPathExtension(from url: URL) async throws -> String {
        if url.pathExtension == "mp3" {
            return url.pathExtension
        }
        return "m4a"
    }
}

extension AvAudioLoader {
    func load16kMonoPCM_viaAVAudioFile(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)

        let inFmt  = file.processingFormat
        let outFmt = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: AudioLoaderPCM.sampleRate,
            //channels: inFmt.channelCount,
            channels:  AVAudioChannelCount( AudioLoaderPCM.channels ),
            interleaved: false
        )!
        let converter = AVAudioConverter(from: inFmt, to: outFmt)!
        converter.sampleRateConverterQuality = .max
        converter.sampleRateConverterAlgorithm = AVSampleRateConverterAlgorithm_Mastering
        _ = converter.sampleRateConverterQuality
        _ = converter.sampleRateConverterAlgorithm

        let chunkFrames: AVAudioFrameCount = 8192
        var out: [Float] = []

        /*
        let inBuf = AVAudioPCMBuffer(
            pcmFormat: inFmt,
            frameCapacity: AVAudioFrameCount(file.length)
        )!
        try file.read(into: inBuf)
        
        
        final class InputState: @unchecked Sendable {
            let fmt: AVAudioFormat
            let channels: [UnsafePointer<Float>]
            let buf: AVAudioPCMBuffer
            var pos: AVAudioFramePosition = 0

            init(fmt: AVAudioFormat, buf: AVAudioPCMBuffer) {
                self.fmt = fmt
                self.buf = buf
                let fcd = self.buf.floatChannelData!
                let n = Int(fmt.channelCount)
                self.channels = (0..<n).map { UnsafePointer(fcd[$0]) }
            }
        }

        let state = InputState(fmt: inFmt, buf: inBuf)
        let totalInputFrames = AVAudioFramePosition(inBuf.frameLength)

        let inputBlock:AVAudioConverterInputBlock = { inNumPackets, outStatus in
            let framesLeft = totalInputFrames - state.pos
            guard framesLeft > 0 else { outStatus.pointee = .endOfStream; return nil }
            let n = min(AVAudioFrameCount(framesLeft), inNumPackets)
            let chunk = AVAudioPCMBuffer(pcmFormat: state.fmt, frameCapacity: n)!
            chunk.frameLength = n
            for ch in 0..<state.channels.count {
                let src = state.channels[ch].advanced(by: Int(state.pos))
                let dst = chunk.floatChannelData![ch]
                dst.update(from: src, count: Int(n))
            }
            state.pos &+= AVAudioFramePosition(n)
            outStatus.pointee = .haveData
            return chunk
        }
         */
        
        final class InputBlockState: @unchecked Sendable {
            let file: AVAudioFile
            let inBuf: AVAudioPCMBuffer
            var hitEOF = false
            
            init(file: AVAudioFile, inFmt: AVAudioFormat, chunkFrames: AVAudioFrameCount) {
                self.file = file
                self.inBuf = AVAudioPCMBuffer(pcmFormat: inFmt, frameCapacity: chunkFrames)!
            }
        }
        
        let state = InputBlockState(file: file, inFmt: inFmt, chunkFrames: chunkFrames)
        
        let inputBlock: AVAudioConverterInputBlock = { requestedFrames, outStatus in
            if state.hitEOF {
                outStatus.pointee = .endOfStream
                return nil
            }
            
            let toRead = min(chunkFrames, requestedFrames)
            state.inBuf.frameLength = 0
            try? file.read(into: state.inBuf, frameCount: toRead)

            if state.inBuf.frameLength == 0 {
                state.hitEOF = true
                outStatus.pointee = .endOfStream
                return nil
            }
            
            outStatus.pointee = .haveData
            return state.inBuf
        }
        

        var error: NSError?
        converter.reset()

        while true {
            let outBuf = AVAudioPCMBuffer(pcmFormat: outFmt, frameCapacity: chunkFrames)!
            outBuf.frameLength = chunkFrames
            if let p = outBuf.floatChannelData?[0] {
                p.initialize(repeating: 0, count: Int(chunkFrames))
            }
            outBuf.frameLength = 0
            
            let status = converter.convert(to: outBuf, error: &error, withInputFrom: inputBlock)
            
            let n = Int(outBuf.frameLength)
            if n > 0 {
                let ptr = outBuf.floatChannelData![0]
                out.append(contentsOf: UnsafeBufferPointer(start: ptr, count: n))
            }

            if status == .haveData { continue }
            if status == .inputRanDry { continue }
            if status == .endOfStream { break }
            throw error ?? StoryAlignError( "AudioConversion error")
        }
        
        return out
    }
    
    func getTitleStringFrom(url: URL) async -> String? {
        let audioAsset = AVURLAsset(url: url)
        do {
            let commonMetadataItems = try await audioAsset.load(.commonMetadata)

            let titleMetadataItem = AVMetadataItem.metadataItems(
                from: commonMetadataItems,
                filteredByIdentifier: .commonIdentifierTitle
            ).first
            ?? AVMetadataItem.metadataItems(
                from: commonMetadataItems,
                filteredByIdentifier: .commonIdentifierAlbumName
            ).first

            if let titleString = try await titleMetadataItem?.load(.stringValue),
               !titleString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return titleString
            }

            return nil
        } catch {
            return nil
        }
    }
}

////////////////////////////////////////
// MARK: Nero chpl parsing
//
extension AvAudioLoader {
    func chaptersFromNeroChpl(url: URL, assetDurationSeconds: Double) throws -> [ChapterInfo]? {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let chplData = try findAtom(handle: handle, path: ["moov", "udta", "chpl"]) else { return nil }
        return parseChpl(chplData, assetDurationSeconds: assetDurationSeconds)
    }

    private func findAtom(handle: FileHandle, path: [String], region: (start: UInt64, end: UInt64)? = nil) throws -> Data? {
        let region = try region ?? (0, handle.seekToEnd())
        guard let want = path.first else { return nil }
        var from = region.start
        while let (pStart, pEnd) = try locateChild(handle: handle, in: region, type: want, from: from) {
            if path.count == 1 {
                try handle.seek(toOffset: pStart)
                let n = Int(pEnd - pStart)
                if let d = try handle.read(upToCount: n), d.count == n { return d }
            } else if let found = try findAtom(handle: handle, path: Array(path.dropFirst()), region: (pStart, pEnd)) {
                return found
            }
            guard pEnd > from else { break }   // no forward progress; bail
            from = pEnd
        }
        return nil
    }

    private func locateChild(handle: FileHandle, in region: (start: UInt64, end: UInt64), type: String, from searchStart: UInt64? = nil) throws -> (UInt64, UInt64)? {
        var offset = searchStart ?? region.start
        while region.end >= 8 && offset <= region.end - 8 {
            try handle.seek(toOffset: offset)
            guard let header = try handle.read(upToCount: 8), header.count == 8 else { return nil }
            var size = UInt64(be32(header, 0))
            let fourcc = String(bytes: header[header.startIndex + 4 ..< header.startIndex + 8], encoding: .ascii) ?? ""
            var headerSize: UInt64 = 8
            if size == 1 {
                guard let ext = try handle.read(upToCount: 8), ext.count == 8 else { return nil }
                size = be64(ext, 0)
                headerSize = 16
            } else if size == 0 {
                size = region.end - offset
            }
            if size < headerSize { return nil }
            let avail = region.end - offset
            if size > avail { size = avail }
            if fourcc == type { return (offset + headerSize, offset + size) }
            offset += size
        }
        return nil
    }

    private func parseChpl(_ data: Data, assetDurationSeconds: Double) -> [ChapterInfo]? {
        var p = data.startIndex
        let end = data.endIndex
        func need(_ n: Int) -> Bool { end - p >= n }

        guard need(4) else { return nil }
        let version = data[p]
        p += 4                              // version(1) + flags(3)
        if version != 0 {
            guard need(4) else { return nil }
            p += 4                          // reserved (version != 0 only)
        }
        guard need(1) else { return nil }
        let count = Int(data[p]); p += 1

        var starts: [(Double, String)] = []
        for _ in 0..<count {
            guard need(9) else { break }
            var units: UInt64 = 0
            for _ in 0..<8 { units = (units << 8) | UInt64(data[p]); p += 1 }   // start, 100ns units
            let len = Int(data[p]); p += 1
            guard need(len) else { break }
            let title = String(data: data[p ..< p + len], encoding: .utf8) ?? ""
            p += len
            starts.append((Double(units) / 10_000_000.0, title))
        }
        guard !starts.isEmpty else { return nil }

        starts.sort { $0.0 < $1.0 }
        return starts.enumerated().map { i, s in
            let chapEnd = (i + 1 < starts.count) ? starts[i + 1].0 : max(assetDurationSeconds, s.0)
            return ChapterInfo(start: s.0, end: chapEnd, title: s.1)
        }
    }

    private func be32(_ d: Data, _ off: Int) -> UInt32 {
        (0..<4).reduce(0) { ($0 << 8) | UInt32(d[d.startIndex + off + $1]) }
    }
    private func be64(_ d: Data, _ off: Int) -> UInt64 {
        (0..<8).reduce(0) { ($0 << 8) | UInt64(d[d.startIndex + off + $1]) }
    }
}
