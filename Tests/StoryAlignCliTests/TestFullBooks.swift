//
// TestFullBooks.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//



import XCTest
@testable import StoryAlignCore


struct TestConfig : Codable {
    let modelName:String?
    let beamSize:Int?
    let expectedSha256:String
    let granularity:String
    let startChapter:String?
    let endChapter:String?
    let transcriberType:TranscriberType?
    let audioLoaderType:AudioLoaderType?
    let expectedSha256_Xcode:String?
}

struct TestBookInfo : Codable {
    let audioBookURL:URL?
    let audioBookSource:String?
    let epubURL:URL?
    let epubSource:String?
    let epubSha256:String?
    
    let testConfigs:[TestConfig]
}

protocol FullBookTester {
    var testBookDir:String { get }
}

extension FullBookTester {
    static var SRCROOT:String { ProcessInfo.processInfo.environment["SRCROOT"] ?? "." }
}



extension FullBookTester {
    
    func buildSession( with testConfig:TestConfig, epubURL:URL, audioURL:URL ) throws -> AlignmentSession {
        
        let logger =  CliLogger(minimumLevel: .warn)
        
        let args = StoryAlignArgs( startChapter: testConfig.startChapter, endChapter: testConfig.endChapter , positionals: [epubURL.path(), audioURL.path()] )
        let (startChapter, endChapter) = try StoryAlignChapterHelper.resolveStartAndEndIds(storyAlignArgs: args, logger: logger)
        
        //let audioLoaderType:AudioLoaderType = .avfoundation
        let audioLoaderType = testConfig.audioLoaderType ?? .avfoundation

        let (granularity,expansion) = try StoryAlignArgs.parseGranularity(testConfig.granularity) ?? (.sentence,nil)
        
        let epubURL = args.epubURL
        let progressUpdater = CliProgressUpdater(kind: .workflow)

        let req = try AlignmentRequest(epubURL: epubURL, audioBookURLs: [audioURL])
        
        var concurrency = 0
        let transcriberFactory:TranscriberFactory = {
            if testConfig.transcriberType == .speechanalyzer {
                concurrency = 1
                return SpeechAnalyzerTranscriberFactory(speechAnalyzerConfig:.init())
            }
            let model =  {
                let modelName = testConfig.modelName!
                if modelName.first == "/" {
                    return modelName
                }
                let home = FileManager.default.homeDirectoryForCurrentUser
                let dir = home.appendingPathComponent(".storyalign")
                return dir.appendingPathComponent(modelName).path()
            }()
            return WhisperTranscriberFactory(whisperConfig: .init(modelFile: model, beamSize: testConfig.beamSize) )
        }()
        
        let config = AlignmentConfig(audioLoaderType: audioLoaderType, concurrency: concurrency, reportType: .full, startChapter: startChapter, endChapter: endChapter, granularity: granularity, granularityExpansion: expansion )

        //let transcriptionStore = try CliTranscriptionStore(rootStoragePath: "/Users/raw/.storyalign/transcriptions", epubURL: epubURL, alignmentConfig: config, transcriberFactory: transcriberFactory)
        let transcriptionStore:TranscriptionStore? = nil

        let session = AlignmentSession(request: req, config: config, logger: logger, transcriberFactory: transcriberFactory, transcriptionStore: transcriptionStore)
        
        session.addProgressListener(progressUpdater)
        return session
    }
    
    func runTest( for bookName:String) async throws {
        let testInfoPath = URL(fileURLWithPath: "\(testBookDir)/\(bookName)/testInfo.json")
        let data = try Data(contentsOf: testInfoPath)
        let testInfo = try JSONDecoder().decode(TestBookInfo.self, from: data)
        
        for testConfig in testInfo.testConfigs {
            try await runTest(for: bookName, testInfo:testInfo, testConfig:testConfig)
        }
    }

    
    func runTest( for bookName:String, testInfo:TestBookInfo, testConfig:TestConfig) async throws {
        let epubURL = URL(fileURLWithPath: "\(testBookDir)/\(bookName)/\(bookName).epub")
        let pathExtension = testInfo.audioBookURL?.absoluteString.suffix(4) == ".zip" ? "zip" : "m4b"
        let audioURL = URL(fileURLWithPath: "\(testBookDir)/\(bookName)/\(bookName).\(pathExtension)")
        let fm = FileManager.default
        if !fm.fileExists(atPath: epubURL.path()) {
            if let downloadEpubUrl = testInfo.epubURL {
                print( "Downloading test epub from: \(downloadEpubUrl)" )
                let data = try Data( contentsOf: downloadEpubUrl)
                try data.write(to: epubURL)
            }
        }
        if !fm.fileExists(atPath: epubURL.path()) {
            var msg = "No epub for \(bookName)"
            if let epubSource = testInfo.epubSource {
                msg += " -- Download from \(epubSource)"
            }
            throw XCTSkip(msg)
        }

        if let epubSha256 = testInfo.epubSha256 {
            let calculatedSha256 = try runEpubStrip(epubURL,checksumOnly: true)
            if calculatedSha256 != epubSha256 {
                throw XCTSkip("Epub SHA256 mismatch for \(bookName)")
            }
        }
        if !fm.fileExists(atPath: audioURL.path()) {
            if let downloadAudioUrl = testInfo.audioBookURL {
                print( "Downloading test audiobook from: \(downloadAudioUrl)" )
                let data = try Data( contentsOf: downloadAudioUrl)
                try data.write(to: audioURL)
            }
        }
        if !fm.fileExists(atPath: audioURL.path()) {
            var msg = "No audiobook for \(bookName)"
            if let audioSource = testInfo.audioBookSource {
                msg += " -- Download from \(audioSource)"
            }
            throw XCTSkip(msg)
        }
        
        
        let session = try buildSession( with: testConfig, epubURL: epubURL, audioURL:audioURL)
        let cfg = session.config
        
        let shortModelName =  {
            if testConfig.transcriberType == .speechanalyzer {
                return testConfig.transcriberType!.rawValue
            }
            return CliProgressUpdater.modelName(for: testConfig.modelName!)
            //testConfig.modelName!.replacingOccurrences(of: ".bin", with: "").replacingOccurrences(of: "ggml-", with: "")
        }()
        let granSfx = (cfg.granularity == .sentence && cfg.granularityExpansion == nil) ? "" : "_\(testConfig.granularity.replacing(":", with:("-")))"
        let sfx = "_narrated_\(shortModelName)\(granSfx)"

        let expectedPath:URL = URL(fileURLWithPath: "\(testBookDir)/\(bookName)/expected")        
        let expectedRptFile = expectedPath.appendingPathComponent("\(bookName)\(sfx).json")
        let expectedRpt = try JSONDecoder().decode(AlignmentReport.self, from: Data(contentsOf: expectedRptFile))
        let storyAligner = StoryAligner()
        let alignmentResult = try await storyAligner.alignStory(session: session)
        
        print( "\nRunning epub check" )
        try runEpubCheck(alignmentResult.alignedEpubURL)

        var disableScoreCheck = false
        let ckSum = try runEpubStrip(alignmentResult.alignedEpubURL)
        if ckSum.trimmed() != testConfig.expectedSha256.trimmed() {
            guard ProcessInfo.isXcodeEnv else {
                session.logger.log( .error, "Checksum mismatch for \(bookName)")
                XCTFail( "Checksum mismatch for \(bookName)" )
                return
            }
            session.logger.log( .info, "Checksum mismatch for \(bookName). Checking against xcodebuild checksum")

            guard ckSum.trimmed() == testConfig.expectedSha256_Xcode?.trimmed() else {
                session.logger.log( .error, "Checksum mismatch for \(bookName)")
                XCTFail( "Checksum mismatch for \(bookName)" )
                return
            }
            disableScoreCheck = true
        }

        let rpt = alignmentResult.report!
        let score = rpt.score
        let expectedScore = expectedRpt.score
        
        if !disableScoreCheck && score != expectedScore {
            XCTFail("Score mismatch for \(bookName): \(score) != \(expectedScore)")
            return
        }
        
        let runtime = rpt.runtime
        let expectedRunTime = expectedRpt.runtime
         
        guard runtime < (expectedRunTime * 2) else {
            if !ProcessInfo.isXcodeEnv {
                XCTFail("Align \(bookName) too slow: \(runtime), Expected \(expectedRunTime)")
            }
            return
        }
        
        session.cleanup()
    }
    
    func runEpubStrip(_ file:URL, checksumOnly:Bool=false) throws -> String  {
        let stripScriptPath = "\(Self.SRCROOT)/scripts/epubstrip.sh"
        let args = (checksumOnly ? ["--sum-only"] : []) + [file.path(), file.path()+".stripped"]
        let sum = try runScript(stripScriptPath, args: args)
        return sum.trimmed()
    }
    
    func runEpubCheck(_ file:URL) throws  {
        let scriptPath = "/usr/bin/env"
        let output = try runScript(scriptPath, args: [ "bash", "epubcheck", "--quiet", file.path() ] )
        if output.isEmpty {
            return
        }

        throw( StoryAlignError(output))
    }

    func runScript(_ cmd:String, args:[String]=[]) throws -> String {
        let scriptURL = URL(fileURLWithPath: cmd)
        
        //let process = Process()
        let process = Process()
        process.executableURL = scriptURL
        //process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        //process.arguments = ["bash"] + [scriptURL.path()] + args
        process.arguments = args
        var env = process.environment ?? [:]
        env["PATH"] = ProcessInfo.processInfo.environment["PATH"]!
        process.environment = env
        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError  = outputPipe
        let handle = outputPipe.fileHandleForReading
        
        var fullData = Data()
        let bufferSize = 16*1024
        try process.run()
        while process.isRunning {
            let chunk = handle.readData(ofLength: bufferSize)
            if chunk.isEmpty { break }
            fullData.append(chunk)
        }
        process.waitUntilExit()
        let output = String( data: fullData, encoding: .utf8)!
        return output
    }
}


class TestFullBooks: XCTestCase, FullBookTester {
    let testBookDir = "\(SRCROOT)/Tests/TestBooks"

    override func setUp() {
        super.setUp()
        executionTimeAllowance = 60 * 60 * 2
     }
}

extension TestFullBooks {
    func testAliceInWonderland() async throws {
        try await runTest(for: "AliceInWonderland")
    }
    func testDragonsteelPrime() async throws {
        try await runTest(for: "DragonsteelPrime")
    }

    func testFlatland2() async throws {
        try await runTest(for: "Flatland2" )
    }
    func testMemoirsOfSherlockHolmes() async throws {
        try await runTest(for: "MemoirsOfSherlockHolmes")
    }
}



class TestEpub2Books: XCTestCase, FullBookTester {
    let testBookDir = "\(SRCROOT)/Tests/TestBooks/epub2"

    override func setUp() {
        super.setUp()
        executionTimeAllowance = 60 * 60 * 2
     }

    func testTheTimeMachine() async throws {
        try await runTest(for: "The_Time_Machine")
    }
}
