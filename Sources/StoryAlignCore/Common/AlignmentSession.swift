//
// session.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation


public extension ProcessInfo {
    static var isXcodeEnv:Bool {ProcessInfo.processInfo.environment.keys.contains { $0.contains("XCODE") } }
}

public protocol AlignmentSessionProviding   {
    var session:AlignmentSession { get }
}
extension AlignmentSessionProviding {
    var logger:Logger { session.logger }
    var progressTracker:ProgressTracker { session.progressTracker }
    var sessionConfig:AlignmentConfig { session.config }
}


public final class AlignmentSession : Sendable {
    public let request: AlignmentRequest
    public let config: AlignmentConfig
    public let logger: Logger
    
    public init(request: AlignmentRequest, config: AlignmentConfig, logger: Logger ) {
        self.request = request
        self.config = config
        self.logger = logger
        self.progressTracker = Self.buildProgressTracker(config: config, logger: logger)
    }

    let progressTracker: ProgressTracker
    
    public func cleanup() {
        progressTracker.finish()
        if !request.shouldRemoveSessionDir {
            return
        }
        try? FileManager.default.removeItem(at: request.sessionDir)
    }
    
    private static func buildProgressTracker(config:AlignmentConfig, logger:Logger) -> ProgressTracker {
        let alignmentStageUnit:ProgressUnit = config.granularity == .phrase ? .phrases : .sentences
        let plannedProgressStages = ProgressStage.orderedCases.filter { stage in
            if stage == .alignWords {
                return config.granularity.useWordTokenizer
            }
            if stage == .report {
                return config.reportType != .none
            }
            return true
        }
        return ProgressTracker(plannedStages: plannedProgressStages, alignmentStageUnit: alignmentStageUnit, logger: logger)
    }
}

public extension AlignmentSession {
    @discardableResult func addProgressListener( _ listener:ProgressListener ) -> Int {
        return progressTracker.addListener(listener)
    }

    func removeProgressListener( handle:Int ) {
        progressTracker.removeListener(handle: handle)
    }
}


public struct AlignmentRequest : Sendable {
    public let epubURL:URL
    public let audioBookURLs:[URL]
    public let sessionDir: URL
    let shouldRemoveSessionDir: Bool

    public init(epubURL:URL, audioBookURLs:[URL], sessionDir: String? = nil) throws {
        self.epubURL = epubURL
        self.audioBookURLs = audioBookURLs
        
        self.sessionDir = try {
            if let sessionDir {
                return URL(fileURLWithPath: sessionDir)
            }
            let tempDir = FileManager.default.temporaryDirectory
            let sessionDir = tempDir.appendingPathComponent("story_align_\(UUID().uuidString.prefix(12))", isDirectory: true)
            try FileManager.default.createDirectory(at: sessionDir, withIntermediateDirectories: true)
            return sessionDir
        }()
        self.shouldRemoveSessionDir = (sessionDir == nil)
    }
}


public struct AlignmentConfig : Sendable {
    public let modelFile:String
    public let audioLoaderType:AudioLoaderType
    public let throttle:Bool
    public let contributors:[String]
    public let whisperBeamSize:Int
    public let whisperDtw:Bool
    public let reportType:ReportType
    public let startManifestItemId:String?
    public let endManifestItemId:String?
    public let granularity:Granularity

    public init(
        modelFile:String,
        audioLoaderType:AudioLoaderType = .avfoundation,
        throttle:Bool=false,
        whisperBeamSize:Int? = nil,
        whisperDtw:Bool? = false,
        reportType:ReportType = .none,
        startChapter:String? = nil,
        endChapter:String? = nil,
        granularity:Granularity = .sentence,
        extraContributors:[String] = []
    ) {
        self.modelFile = modelFile
        self.audioLoaderType = audioLoaderType
        self.throttle = throttle
        self.whisperDtw = whisperDtw ?? false
        self.reportType = reportType
        self.startManifestItemId = startChapter
        self.endManifestItemId = endChapter
        self.granularity = granularity
        
        self.contributors = {
            let coreVersion = StoryAlignVersion()
            let coreContributor = "\(coreVersion.toolName) v\(coreVersion.shortVersionStr)"
            if extraContributors.isEmpty {
                return [coreContributor]
            }
            let storyalignCli = "storyalign"
            if extraContributors.first!.hasPrefix(storyalignCli) == true {
                return extraContributors
            }
            
            return [coreContributor] + extraContributors
        }()

        self.whisperBeamSize = {
            if let beamSize = whisperBeamSize {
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
}

/*
 public protocol sessionurable  {
     var session:AlignmentSession { get }
 }
 extension sessionurable {
     var logger:Logger { session.logger }
     var progressTracker:ProgressTracker { session.progressTracker }

 }
 
 public final class session : Sendable {
    public let sessionDir:URL
    public let modelFile:String
    public let runStage: ProcessingStage
    public let logger:Logger
    public let audioLoaderType:AudioLoaderType
    public let throttle:Bool
    let progressTracker:ProgressTracker
    private let shouldRemoveSessionDir: Bool
    public let toolName:String?
    public let version:String?
    public let whisperBeamSize:Int
    public let whisperDtw:Bool
    public let reportType:ReportType
    public let startManifestItemId:String?
    public let endManifestItemId:String?
    public let granularity:Granularity

    var modelName:String {
        URL(fileURLWithPath: modelFile).deletingPathExtension().lastPathComponent
    }
    
    
    public init(sessionDir: String?,
                modelFile:String,
                runStage:ProcessingStage?,
                logger:Logger,
                audioLoaderType:AudioLoaderType = .avfoundation,
                throttle:Bool=false,
                //progressUpdater:ProgressUpdater? = nil,
                toolName:String? = nil,
                version:String? = nil,
                whisperBeamSize:Int? = nil,
                whisperDtw:Bool? = false,
                reportType:ReportType = .none,
                startChapter:String? = nil,
                endChapter:String? = nil,
                granularity:Granularity = .sentence
    ) throws {
        self.runStage = runStage ?? .all
        self.modelFile = modelFile
        self.logger = logger
        self.audioLoaderType = audioLoaderType
        self.throttle = throttle
        //self.progressUpdater = progressUpdater
        self.toolName = toolName
        self.version = version
        self.whisperDtw = whisperDtw ?? false
        self.reportType = reportType
        self.startManifestItemId = startChapter
        self.endManifestItemId = endChapter
        self.granularity = granularity
                
        let alignmentStageUnit:ProgressUnit = granularity == .phrase ? .phrases : .sentences
        let plannedProgressStages = ProgressStage.orderedCases.filter { stage in
            if stage == .alignWords {
                return !granularity.useWordTokenizer
            }
            if stage == .report {
                return reportType != .none
            }
            return true
        }
        self.progressTracker = ProgressTracker(plannedStages: plannedProgressStages, alignmentStageUnit: alignmentStageUnit, logger: logger)

        self.whisperBeamSize = {
            if let beamSize = whisperBeamSize {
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
        

        self.sessionDir = try {
            if let sessionDir {
                return URL(fileURLWithPath: sessionDir)
            }
            
            let tempDir = FileManager.default.temporaryDirectory
            let sessionDir = tempDir.appendingPathComponent("story_align_\(UUID().uuidString.prefix(12))", isDirectory: true)
            try FileManager.default.createDirectory(at: sessionDir, withIntermediateDirectories: true)
            return sessionDir
        }()
        self.shouldRemoveSessionDir = (sessionDir == nil)
    }
    
    public func cleanup() {
        self.progressTracker.finish()
        if !shouldRemoveSessionDir {
            return
        }
        try? FileManager.default.removeItem(at: sessionDir)
    }
}

*/
