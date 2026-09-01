//
//  WhisperCancelFlag.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation
import whisper
import Synchronization
import os

protocol WhisperCancelFlagProtocol : Sendable {
    func requestCancel()
    func isCancelled() -> Bool
    static var whisperCppAbortCallBack: ggml_abort_callback { get }
}

@available(iOS 18.0, *)
final class WhisperCancelFlag: WhisperCancelFlagProtocol {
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

final class WhisperCancelFlag_iOS17: WhisperCancelFlagProtocol {
    private let cancelled = OSAllocatedUnfairLock(initialState: false)

    func requestCancel() {
        cancelled.withLock { $0 = true }
    }

    func isCancelled() -> Bool {
        cancelled.withLock { $0 }
    }

    static let whisperCppAbortCallBack: ggml_abort_callback = { (userData) in
        guard let userData else {
            return false
        }
        let whisperCancelFlag = Unmanaged<WhisperCancelFlag_iOS17>
            .fromOpaque(userData).takeUnretainedValue()
        return whisperCancelFlag.isCancelled()
    }
}

class WhisperCancelFlagFactory {
    static func cancelFlag() -> WhisperCancelFlagProtocol {
        if #available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) {
            return WhisperCancelFlag()
        }
        return WhisperCancelFlag_iOS17()
    }
}
