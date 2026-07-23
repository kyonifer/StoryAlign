//
//  WhisperConfig.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation

public struct WhisperConfig : TranscriberConfig {
    ///   - modelFile: Whisper model `.bin` file.
    ///   - whisperBeamSize: Beam size override. If nil, a default is chosen based on the model name.
    ///   - whisperDtw: Enable DTW (experimental, defaults to false).
    public let modelFile:String
    public let beamSize:Int
    public let dtw:Bool
    public var formattedConfig: String {
           return "{ modelFile:\(modelName), beamSize:\(beamSize), dtw:\(dtw)}"
    }

    public init(modelFile: String, beamSize: Int? = nil,  dtw: Bool? = nil) {
        self.modelFile = modelFile
        self.dtw = dtw ?? false
        
        self.beamSize = {
            if let beamSize = beamSize {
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
    
    public var sha256:String {
        [
            "whisperModel" : modelName,
            "beamSize": "\(beamSize)",
            "dtw" : "\(dtw)"
        ].sha256
    }
}
