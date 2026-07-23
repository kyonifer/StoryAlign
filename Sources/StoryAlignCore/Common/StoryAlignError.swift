//
// StoryAlignError.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters

import Foundation


struct StoryAlignError: LocalizedError, CustomStringConvertible {
    let message: String
    let recoverySuggestion: String?

    init(_ message: String, recoverySuggestion: String? = nil) {
        self.message = message
        self.recoverySuggestion = recoverySuggestion
    }

    var description: String { message }
    var errorDescription: String? { message }
}
