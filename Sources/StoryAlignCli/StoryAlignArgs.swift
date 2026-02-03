//
// StoryAlignArgs.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import StoryAlignCore

struct StoryAlignArgs: CliArgs {
    var outfile: String?
    var logLevel: LogLevel?
    var noProgress: Bool?
    var whisperModel: String?
    var whisperBeamSize: Int?
    var whisperDtw: Bool?
    var audioLoader: AudioLoaderType?
    var sessionDir: String?
    var runStage: ProcessingStage?
    var throttle:Bool?
    var reportType:ReportType?
    var startChapter:String?
    var endChapter:String?
    var granularity:Granularity?
    var listChapters:Bool?
    var progressKind:ProgressKind?
    var positionals: [String]?
    
    var ebook: String {
        positionals?.first ?? ""
    }
    var audioBook: String {
        positionals?.last ?? ""
    }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case outfile
        case logLevel = "log-level"
        case noProgress = "no-progress"
        case whisperModel = "whisper-model"
        case whisperBeamSize = "whisper-beam-size"
        case whisperDtw = "whisper-dtw"
        case audioLoader = "audio-loader"
        case sessionDir = "session-dir"
        case runStage = "stage"
        case reportType = "report"
        case startChapter = "start-chapter"
        case endChapter = "end-chapter"
        case granularity
        case throttle
        case listChapters = "list-chapters"
        case progressKind = "progress"
        
        //'positionals' left out of CodingKeys so it will never be filled in by JSON decoder
    }

    var outputURL: URL {
        if let outfile {
            return URL(fileURLWithPath: outfile)
        }
        let inputURL = URL(fileURLWithPath: positionals?.first ?? "" )
        let basefile = inputURL.deletingPathExtension().lastPathComponent
        let nuFile = "\(basefile)_narrated.epub"
        if ProcessInfo.isXcodeEnv {
            return inputURL.deletingLastPathComponent().appendingPathComponent(nuFile)
        }
        let url = URL(filePath:FileManager.default.currentDirectoryPath ).appendingPathComponent(nuFile)
        return url
    }
    
    var epubURL : URL {
        URL(fileURLWithPath: ebook)
    }
    var audioBookURL : URL {
        URL(fileURLWithPath: audioBook)
    }
}

public extension ProcessInfo {
    static var isXcodeEnv:Bool {ProcessInfo.processInfo.environment.keys.contains { $0.contains("XCODE") } }
}

