//
// StoryAlignMain.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters


import Foundation
import StoryAlignCore
import ZIPFoundation
import Speech


#if os(macOS) || os(Linux)

@main
struct StoryAlignMain {
    static let toolName = StoryAlignHelp.toolName
    static let buildNum = StoryAlignBuild_generated.buildNum
    static let version = StoryAlignVersion(toolName: toolName)

    static func main() async throws {
        if CommandLine.arguments.contains("--help") || CommandLine.arguments.contains("-h") {
            print(StoryAlignHelp.helpText)
            exit(0)
        }
        if CommandLine.arguments.contains("--version") {
            let fullVersionStr = version.fullVersionStr(buildStr: buildNum)
            print("\(toolName) - version \(fullVersionStr)")
            exit(0)
        }
        
        if CommandLine.arguments.contains("--help-md") {
            //print(StoryAlignHelp.helpText)
            print( CliUsageFormatter.makeMarkdown(from: StoryAlignHelp.helpText) )
            exit(0)
        }
        
        if CommandLine.arguments.contains("__TEMPLATE_ARGS__") {
            print( "It looks like you launched the Template scheme directly. Please run generate_schemes.sh first so your schemes point at real paths.\n" )
            exit(0)
        }
        
        
        do {
            try await runCli()
        }
        catch let err as CliError {
            print()
            print("Error: \(err)")
            print("====")
            print(StoryAlignHelp.usage)
            print()
            exit(1)
        }
        catch let err {
            print("Error: \(err)")
            exit(1)
        }
    }
    
    static func runCli() async throws {
        let storyAlignArgs:StoryAlignArgs = try CliArgsParser().parse()
        
        try await self.validate( storyAlignArgs )
        let logger = CliLogger(minimumLevel: storyAlignArgs.logLevel ?? .warn )

        if storyAlignArgs.listChapters ?? false {
            let txt = try StoryAlignChapterHelper.chapterListText(epubPath:storyAlignArgs.ebook, logger: logger)
            print( txt )
            return
        }
        
        let concurrency = {
            if storyAlignArgs.throttle ?? false {
                logger.log( .warn , "'--throttle' is deprecated. Please use '--concurrency=1'.")
                return 1
            }
            return storyAlignArgs.concurrency ?? 0
        }()
        
        let (granularity,expansion) = try StoryAlignArgs.parseGranularity(storyAlignArgs.granularity) ?? (nil,nil)
        
        //let whisperModel = try resolveWhisperModel(storyAlignArgs: storyAlignArgs)
        
        let (startManifestItemId, endManifestItemId) = try StoryAlignChapterHelper.resolveStartAndEndIds(storyAlignArgs: storyAlignArgs, logger: logger)
        
        let req = try AlignmentRequest(
            epubURL: storyAlignArgs.epubURL,
            audioBookURLs: storyAlignArgs.audioBookURLs,
            sessionDir: storyAlignArgs.sessionDir
        )
        let cfg = AlignmentConfig(
            audioLoaderType: storyAlignArgs.audioLoader ?? .avfoundation,
            concurrency: concurrency,
            reportType: storyAlignArgs.reportType ?? .none,
            startChapter: startManifestItemId,
            endChapter: endManifestItemId,
            granularity: granularity ?? .sentence,
            granularityExpansion: expansion,
            extraContributors: ["\(toolName) v\(version.shortVersionStr)"]
        )
        let transcriberFactory = try buildTranscriberFactory(storyAlignArgs: storyAlignArgs)
        
        let transcriptionStore:CliTranscriptionStore? = try {
            guard let storePath = storyAlignArgs.transcriptionCacheDir else {
                return nil
            }
            return try CliTranscriptionStore( rootStoragePath: storePath, epubURL: storyAlignArgs.epubURL, alignmentConfig: cfg, transcriberFactory:transcriberFactory )
        }()
        
        let session = AlignmentSession(request: req, config: cfg, logger: logger, transcriberFactory: transcriberFactory, transcriptionStore: transcriptionStore)
        defer {
            session.cleanup()
        }
        
        if storyAlignArgs.noProgress ?? false {
            logger.log( .warn , "'--no-progress' is deprecated. Please use '--progress=none'.")
        }
        else {
            let progressKind = storyAlignArgs.progressKind ?? .detailed
            session.addProgressListener(CliProgressUpdater(kind:progressKind))
        }

        
        if let runStage = storyAlignArgs.runStage, runStage != .all {
            let storyAligner = CliStoryAligner(session: session)
            guard let rpt = try await storyAligner.alignStory(alignmentSession: session ,outputURL: storyAlignArgs.outputURL, runStage: runStage ) else {
                return
            }
            guard cfg.reportType != .none && (runStage == .report) else {
                return
            }
            try writeReport(rpt, outputURL: storyAlignArgs.outputURL, session: session)
            return
        }
        
        let alignmentResult = try await StoryAligner().alignStory(session: session)
        try FileManager.default.moveItem(at: alignmentResult.alignedEpubURL, to: storyAlignArgs.outputURL)
        if let rpt = alignmentResult.report {
            try writeReport(rpt, outputURL: storyAlignArgs.outputURL, session: session)
        }
    }
    
    static func buildTranscriberFactory( storyAlignArgs:StoryAlignArgs ) throws -> TranscriberFactory {
        if storyAlignArgs.transcriber == .speechanalyzer {
            let config = SpeechAnalyzerConfig( bias:storyAlignArgs.speechAnalyzerBias ?? .fast, localeId:storyAlignArgs.speechAnalyzerLocaleId )
            return SpeechAnalyzerTranscriberFactory(speechAnalyzerConfig: config)
        }
        let whisperModel = try resolveWhisperModel(storyAlignArgs: storyAlignArgs)
        let whisperConfig = WhisperConfig(modelFile: whisperModel, beamSize: storyAlignArgs.whisperBeamSize, dtw: storyAlignArgs.whisperDtw )
        return WhisperTranscriberFactory(whisperConfig: whisperConfig)
    }

    static func writeReport( _ rpt:AlignmentReport, outputURL:URL, session:AlignmentSession ) throws {
        let sessionConfig = session.config
        let baseName = outputURL.deletingPathExtension().lastPathComponent
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        let yyyymmddhhmm = formatter.string(from: Date())
        let rptExt = sessionConfig.reportType == .json ? "json" : "txt"
        let rptFileName = outputURL.deletingLastPathComponent().appendingPathComponent("\(baseName)-\(yyyymmddhhmm).\(rptExt)")
        
        if sessionConfig.reportType == .json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let json = try! encoder.encode(rpt)
            try! json.write(to:rptFileName)
            print( "\nReport written to: \(rptFileName.lastPathComponent)")
            return
        }
        
        let formattedRpt = AlignmentReportFormatter(session: session).format( rpt )
        if ProcessInfo.isXcodeEnv {
            print( formattedRpt )
            return
        }
        try formattedRpt.write(to: rptFileName, atomically: true, encoding: .utf8)
        print( "\nReport written to: \(rptFileName.lastPathComponent)")
    }
}

extension StoryAlignMain {
    static func validate(_ cli:StoryAlignArgs ) async throws {
        let audioExtensions = AudioFileProcessor.supportedExtensions + ["zip"]
        let epubExtensions = ["epub", "epub2", "epub3"]
        let fileMgr = FileManager.default
        let listChapters = cli.listChapters ?? false

        if !listChapters && (cli.positionals ?? []).count < 2 {
            if let firstArg = cli.positionals?.first {
                if !epubExtensions.contains( firstArg.pathExtension ) {
                    throw CliError( "Missing audiobook argument" )
                }
                else if audioExtensions.contains(firstArg.pathExtension) {
                    throw CliError( "Missing ebook argument" )
                }
            }
            throw CliError( "Both ebook and audiobook must be specified on command line" )
        }
        if !epubExtensions.contains( cli.ebook.pathExtension ) {
            throw CliError( "First argument must be in epub format with .epub extension" )
        }
        if !fileMgr.fileExists(atPath: cli.ebook ) {
            throw CliError("Ebook not found at: \(cli.ebook)")
        }
        if listChapters {
            if CommandLine.arguments.count > 3 {
                throw CliError("--list-chapters should be called a single epub argument and no other flags or options")
            }
            return
        }
        
        let firstAudioBook = cli.audioBooks[0]
        let pathExtension = firstAudioBook.pathExtension
        if pathExtension == "zip" && cli.audioBooks.count > 1 {
            throw CliError("Only a single zip file is allowed. It cannot be combined with other audio files.")
        }
        
        if !audioExtensions.contains( pathExtension ) {
            throw CliError( "Only audiobooks with the following extensions are allowed: \(audioExtensions.joined(separator: ", "))")
        }
        for audioBook in cli.audioBooks {
            if audioBook.pathExtension != pathExtension {
                throw CliError( "All audio inputs must have the same file extension" )
            }
            if !fileMgr.fileExists(atPath: audioBook) {
                throw CliError("Audiobook not found at: \(audioBook)" )
            }
        }
        
        if fileMgr.fileExists(atPath: cli.outputURL.path) {
            if !getYesNoResponse(prompt: "Output file exists: \(cli.outputURL.path)\n\nOverwrite? (Y/N)") {
                throw CliError( "Refusing to overwrite existing output file \(cli.outputURL.path())." )
            }
            try? fileMgr.removeItem(at: cli.outputURL)
        }

        try "test".write(to: cli.outputURL, atomically: true, encoding: .utf8)
        try fileMgr.removeItem(at: cli.outputURL)
        
        if cli.runStage != nil {
            if cli.sessionDir == nil {
                throw CliError("--stages was set, but --session-dir was not provided. A --session-dir is required to persist intermediate data between runs of specific stages.")
            }
        }
        if let workingDir = cli.sessionDir {
            if !fileMgr.fileExists(atPath: workingDir) {
                if !getYesNoResponse(prompt: "Working directory '\(workingDir)' doesn't exist. Create it (Y/N)?") {
                    throw CliError("Working directory '\(workingDir)' doesn't exist and creation was not confirmed.")
                }
                let dirUrl = URL(fileURLWithPath: workingDir)
                try fileMgr.createDirectory(at: dirUrl, withIntermediateDirectories: true)
            }
        }
        if let transcriptionStoreDir = cli.transcriptionCacheDir {
            if !fileMgr.fileExists(atPath: transcriptionStoreDir) {
                if !getYesNoResponse(prompt: "Transcription storage directory '\(transcriptionStoreDir)' doesn't exist. Create it (Y/N)?") {
                    throw CliError("Transcription storage directory '\(transcriptionStoreDir)' doesn't exist and creation was not confirmed.")
                }
                let dirUrl = URL(fileURLWithPath: transcriptionStoreDir)
                try fileMgr.createDirectory(at: dirUrl, withIntermediateDirectories: true)
            }
        }
        
        
        if cli.transcriber == .speechanalyzer {
            if #available(macOS 26.0, *) {
                if let localeId = cli.speechAnalyzerLocaleId {
                    let supportedLocales = await SpeechTranscriber.supportedLocales.map { $0.identifier }
                    if !supportedLocales.contains(localeId) && !supportedLocales.contains(SpeechAnalyzerTranscriber.normalizedLocaleId(localeId)) {
                        throw CliError( "Locale: '\(localeId)' not supported on this device. Supported locales are: \(supportedLocales.joined(separator: ", ")).")
                    }
                }
            }
            else {
                throw CliError("--speechanalyzer transcriber is not available on older versions of Mac OS.")
            }
            
            if cli.whisperDtw != nil {
                throw CliError( "The --whisper-dtw option is incompatible with the 'speechanalyzer' transcriber" )
            }
            if cli.whisperModel != nil {
                throw CliError( "The --whisper-model option is incompatible with the 'speechanalyzer' transcriber" )
            }
            if cli.whisperBeamSize != nil {
                throw CliError( "The --whisper-beam-size option is incompatible with the 'speechanalyzer' transcriber" )
            }
        }
        else {
            if cli.speechAnalyzerBias != nil {
                throw CliError( "The --speechanalyzer-bias option is incompatible with the 'whisper' transcriber" )
            }
            if cli.speechAnalyzerLocaleId != nil {
                throw CliError( "The --speechanalyzer-locale option is incompatible with the 'whisper' transcriber" )
            }
        }
    }
    

    
    //https://huggingface.co/ggerganov/whisper.cpp/tree/main
    
    static func resolveWhisperModel( storyAlignArgs:StoryAlignArgs ) throws -> String  {
        let whisperModel = try resolveOrDownload(
            providedPath: storyAlignArgs.whisperModel,
            remoteURLs: [
                 URL(string:"https://codeberg.org/richwaters/whisper.cpp-static-binaries/releases/download/v1.8.3-static-xcframework/ggml-tiny.en.bin")!,
                 URL(string:"https://codeberg.org/richwaters/whisper.cpp-static-binaries/releases/download/v1.8.3-static-xcframework/ggml-tiny.en-encoder.mlmodelc.zip")!
            ],
    //                                                              //  column mark
            downloadPrompt:
    """
    
    whisper.cpp model not specified. 
    
    \(toolName) can download the tiny.en model files and install them
    into a '.\(toolName)' hidden folder under your home directory. This 
    will use about 80MB or so. If you use whisper.cpp model files for
    other apps and prefer to manage them yourself, please use the 
    --whisper-model option to tell \(toolName) the model's location.
    
    Would you like to continue with the download (Y/N)?
    """
        )
        guard let whisperModel else {
            throw CliError( "whisper-model not specified" )
        }
        return whisperModel
    }
}

extension StoryAlignMain {
    static func resolveOrDownload(
        providedPath: String?,
        remoteURLs: [URL],
        downloadPrompt: String
    ) throws -> String? {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let dir = home.appendingPathComponent(".storyalign")
        
        if let path = providedPath {
            return path
        }
        let targets = remoteURLs.map {
            let targetName = $0.lastPathComponent
            let target = dir.appendingPathComponent(targetName)
            return target
        }
        let allTargetsExist = targets.allSatisfy {
            if fm.fileExists(atPath: $0.path) {
                return true
            }
            if $0.path.pathExtension == "zip" {
                if fm.fileExists(atPath: $0.deletingPathExtension().path ) {
                    return true
                }
            }
            return false
        }
        if allTargetsExist {
            return targets.first!.path
        }
        //print( "\(downloadPrompt): ", terminator: " ")
        if !getYesNoResponse(prompt: downloadPrompt) {
            return nil
        }

        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        for (remoteURL, target) in zip(remoteURLs, targets) {
            print( "Downloading \(remoteURL) ...", terminator: "")
            fflush(stdout)

            let data = try Data(contentsOf: remoteURL)
            try data.write(to: target)
            
            if target.pathExtension == "zip" {
                try fm.unzipItem(at: target, to: dir, overwrite: true)
                try fm.removeItem(at: target)
            }
            
            print ( "complete" )
            fflush(stdout)
        }
        return targets.first!.path
    }
    
    static func getYesNoResponse( prompt:String ) -> Bool {
        if ProcessInfo.isXcodeEnv {
            let xcodePrompt = "In normal operation, the prompt below would be displayed in the terminal. Unfortunately, a few years ago Apple disabled the ability to obtain input from the command line in Xcode. This popup dialog fills in for that inadequacy\n\n----\n\(prompt)"
            
            let script = """
               display dialog "\(xcodePrompt)" with title "Xcode prompt" buttons {"No", "Yes"} default button "Yes"
               """
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            task.arguments = ["-e", script]
            
            let pipe = Pipe()
            task.standardOutput = pipe
            
            do {
                try task.run()
                task.waitUntilExit()
                
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    return output.contains("button returned:Yes")
                }
            } catch {
                return false
            }
            
            return false
        }
        
        var resp = ""
        while resp.lowercased() != "y" && resp.lowercased() != "n" {
            print( "\(prompt): ", terminator: "")
            resp = readLine() ?? ""
        }
        return resp.lowercased() == "y"
    }
}

#else

@main
struct StoryAlignMain {
    static func main() async throws {
        throw CliError("storyalign command line tool is not available on iOS")
    }
}


#endif
