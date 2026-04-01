//
// CliTranscriptionStore.swift
// StoryAlign
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//

import Foundation
import StoryAlignCore

struct CliTranscriptionStore : TranscriptionStore {
    let rootStoragePath:String
    let fullPath:String
    
    init( rootStoragePath:String, epubURL:URL, alignmentConfig:AlignmentConfig, transcriberFactory:TranscriberFactory ) throws {
        self.rootStoragePath = rootStoragePath
        let bookName = Self.cleanupFolderName( epubURL.deletingLastPathComponent().lastPathComponent)
        let audioLoader = alignmentConfig.audioLoaderType
        
        let transcriberPath = try {
            if let whisperConfig = (transcriberFactory as? WhisperTranscriberFactory)?.whisperConfig {
                return "whisper/\(CliProgressUpdater.modelName(for: whisperConfig.modelName))_\(whisperConfig.beamSize)_dtw_\(whisperConfig.dtw)"
            }
            if let speechAnalyzerConfig = (transcriberFactory as? SpeechAnalyzerTranscriberFactory)?.speechAnalyzerConfig {
                return "speechanalyzer/\(speechAnalyzerConfig.bias)_\(speechAnalyzerConfig.localeId ?? "default")"
            }
            throw CliError( "Error intializing transcriptionStore" )
        }()
        let subdir = "\(bookName)_\(audioLoader)_\(transcriberPath)"
        let fullPath = rootStoragePath.appendingPathComponent(subdir)
        try FileManager.default.createDirectory(atPath: fullPath, withIntermediateDirectories: true)
        self.fullPath = fullPath
    }
    
    func store(data:Data, key: String, context: TranscriptionStoreContext) async throws {
        try FileManager.default.createDirectory(atPath: fullPath, withIntermediateDirectories: true)
        let transcriptionPath = transcriptionPath(for: key, context: context)
        try FileManager.default.createDirectory(atPath: transcriptionPath.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: URL(fileURLWithPath: transcriptionPath))
    }
    
    func fetch( key: String, context: TranscriptionStoreContext) async throws -> Data? {
        let transcriptionPath = transcriptionPath(for: key, context: context)
        guard FileManager.default.isReadableFile(atPath: transcriptionPath) else {
            return nil
        }
        let data = try Data(contentsOf: URL(fileURLWithPath: transcriptionPath))
        return data
    }
    
    func subdir( for context:TranscriptionStoreContext ) -> String {
        let audioPart = Self.cleanupFolderName(context.audioFileName)
        return audioPart.appendingPathComponent("pcm_\(context.pcmSamplesHash.prefix(16))")
    }
    
    func transcriptionPath( for key:String, context:TranscriptionStoreContext ) -> String {
        let subPath = self.subdir(for: context)
        let fileKey = String(key.sha256.prefix(16))
        let transcriptionPath = fullPath.appendingPathComponent(subPath).appendingPathComponent(fileKey)
        return transcriptionPath
    }
    
    
    
    static func cleanupFolderName(_ name:String ) -> String {
        return name.replacing( /[\\s\/:.]+/, with: "_" )
    }
}
