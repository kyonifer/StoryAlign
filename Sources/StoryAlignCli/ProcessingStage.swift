
//
// ProcessingStage.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import StoryAlignCore


public enum ProcessingStage: String, Codable, OrderedCaseIterable, CodingKeyRepresentable {
    case epub
    case audio
    case transcribe
    case align
    case xml
    case export
    case report
    case all

    public static let orderedCases: [ProcessingStage] = [
        .epub,
        .audio,
        .transcribe,
        .align,
        .xml,
        .export,
        .report,
        .all
    ]


}

