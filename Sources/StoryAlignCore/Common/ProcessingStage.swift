
//
// ProcessingStage.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation


public protocol OrderedCaseIterable: CaseIterable, Comparable, Sendable {
    static var orderedCases: [Self] { get }
    var ordinalValue: Int { get }
}

public extension OrderedCaseIterable {
    var ordinalValue: Int { Self.orderedCases.firstIndex(of: self)! }
    
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.ordinalValue < rhs.ordinalValue
    }
    static func > (lhs: Self, rhs: Self) -> Bool {
        lhs.ordinalValue > rhs.ordinalValue
    }
    static func >= (lhs: Self, rhs: Self) -> Bool {
        lhs.ordinalValue >= rhs.ordinalValue
    }
}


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

