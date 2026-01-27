//
// ProgressUpdater.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters


import Foundation


public protocol ProgressListener : Sendable {
    func show(_ progressSnapshot:ProgressSnapshot ) -> Void
}


public enum ProgressUnit : Int, Sendable {
    case none = 0
    case bytes
    case seconds
    case sentences
    case words
    case phrases
    case chapters
    case tracks
}


public enum ProgressStageEvent : Int, Sendable {
    case start
    case update
    case end
}


public enum ProgressStage: String, OrderedCaseIterable, Codable, Sendable {
    case epub
    case audio
    case model
    case transcribe
    case align
    case alignWords
    case xml
    case export
    case report
    
    public static var orderedCases: [ProgressStage] {
        return [.epub, .audio, .model, .transcribe, .align, .alignWords, .xml, .export, .report]
    }
}

public extension ProgressStage {
    var unit: ProgressUnit {
        switch self {
            case .epub: return .chapters
            case .audio: return .tracks
            case .model: return .none
            case .transcribe: return .seconds
            case .align: return .sentences
            case .alignWords: return .words
            case .xml: return .bytes
            case .export: return .bytes
            case .report: return .none
        }
    }

}

