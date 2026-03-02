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
    var audioLoader: AudioLoaderType?
    var sessionDir: String?
    var runStage: ProcessingStage?
    var reportType:ReportType?
    var startChapter:String?
    var endChapter:String?
    var granularity:String?
    var listChapters:Bool?
    var progressKind:ProgressKind?
    var transcriber:TranscriberType?
    var transcriptionCacheDir: String?
    var concurrency:Int?
    
    /// Whisper options
    var whisperModel: String?
    var whisperBeamSize: Int?
    var whisperDtw: Bool?
    
    /// SpeechAnalyzer Options
    var speechAnalyzerBias:SpeechAnalyzerBias?
    var speechAnalyzerLocaleId:String?

    /// Deprecated Options
    var noProgress: Bool?
    var throttle:Bool?
    //////
    
    
    var positionals: [String]?
    
    var ebook: String {
        positionals?.first ?? ""
    }
    var audioBooks: [String] {
        Array( positionals?.dropFirst() ?? [] )
    }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case outfile
        case logLevel = "log-level"
        case audioLoader = "audio-loader"
        case sessionDir = "session-dir"
        case runStage = "stage"
        case reportType = "report"
        case startChapter = "start-chapter"
        case endChapter = "end-chapter"
        case granularity
        case listChapters = "list-chapters"
        case progressKind = "progress"
        case transcriber
        case transcriptionCacheDir = "transcription-cache"
        case concurrency
        
        /// Whisper options
        case whisperModel = "whisper-model"
        case whisperBeamSize = "whisper-beam-size"
        case whisperDtw = "whisper-dtw"
        
        /// Speech Analyzer options
        case speechAnalyzerBias = "speechanalyzer-bias"
        case speechAnalyzerLocaleId = "speechanalyzer-locale"


        /// Deprecated options
        case throttle
        case noProgress = "no-progress"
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
    var audioBookURLs : [URL] {
        audioBooks.map { URL(fileURLWithPath: $0) }
    }
}

extension StoryAlignArgs {
    static func parseGranularity(_ granularityStr:String? ) throws -> (Granularity, GranularityExpansion? )? {
        guard let granularity = granularityStr else {
            return nil
        }
        let parts = granularity.split(separator: ":", omittingEmptySubsequences: true)
        if parts.isEmpty {
            throw( CliError( "Missing granularity value" ) )
        }
        let granStr = String(parts[0])
        guard let granularityEnum = Granularity( rawValue: granStr) else {
            throw( CliError( "Invalid value for granularity: \(granStr)" ) )
        }
        
        guard parts.count > 1 else {
            if granularity.last == ":" {
                return (granularityEnum, GranularityExpansion.scope(.sentence))
            }
            return (granularityEnum, nil)
        }
        if let count = Int(parts[1]) {
            return ( granularityEnum, GranularityExpansion.units(count) )
        }
        
        let expansionStr = String(parts[1])
        guard let expansionEnum = Granularity( rawValue:expansionStr ) else {
            throw( CliError( "Bad granularity expansion:\(expansionStr)" ) )
        }
        
        if expansionEnum <= granularityEnum {
            throw( CliError( "Granularity expansion:\(expansionStr) must be larger than granularity:\(granularityEnum)" ) )
            
        }
        
        return (granularityEnum, GranularityExpansion.scope(expansionEnum))
    }
}


public extension ProcessInfo {
    static var isXcodeEnv:Bool {ProcessInfo.processInfo.environment.keys.contains { $0.contains("XCODE") } }
}

