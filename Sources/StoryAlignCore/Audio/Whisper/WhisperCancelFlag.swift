//
//  WhisperCancelFlag.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation
import whisper
import Synchronization

final class WhisperCancelFlag: Sendable {
    private let cancelled = Atomic(false)

    func requestCancel() {
        cancelled.store(true, ordering: .relaxed)
    }

    func isCancelled() -> Bool {
        cancelled.load(ordering: .relaxed)
    }

    static let whisperCppAbortCallBack: ggml_abort_callback = { (userData) in
        guard let userData else {
            return false
        }
        let whisperCancelFlag = Unmanaged<WhisperCancelFlag>
            .fromOpaque(userData).takeUnretainedValue()
        return whisperCancelFlag.isCancelled()
    }
}

/*
func whisperCppAbortCallBack(_ userData: UnsafeMutableRawPointer? ) -> Bool {
    guard let userData else {
        return false
    }
    let whisperCancelFlag = Unmanaged<WhisperCancelFlag>
        .fromOpaque(userData).takeUnretainedValue()
    return whisperCancelFlag.isCancelled()
}
*/
