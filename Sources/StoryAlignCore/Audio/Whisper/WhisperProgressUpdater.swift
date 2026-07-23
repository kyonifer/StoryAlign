//
//  WhisperProgressUpdater.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation
import whisper

class WhisperProgressUpdater : AlignmentSessionProviding {
    let session:AlignmentSession
    let audioFile:AudioFile
    var lastReportedProgress:TimeInterval = 0

    init(session: AlignmentSession, audioFile: AudioFile) {
        self.session = session
        self.audioFile = audioFile
    }
    
    func updateProgress(percent:Int, event:ProgressStageEvent = .update) {
        let progress = (audioFile.duration * Double(percent) / 100) ///60.0
        let incr = progress - lastReportedProgress
        if incr <= 0 {
            return
        }
        progressTracker.updateProgress(for: .transcribe, event:event, increment: incr)
        lastReportedProgress = progress
    }

    static let whisperCppProgressCallBack: whisper_progress_callback = { (ctx, state, progress, userData) in
        guard let userData else {
            return
        }
        let whisperProgressUpdater = Unmanaged<WhisperProgressUpdater>
            .fromOpaque(userData).takeUnretainedValue()
        whisperProgressUpdater.updateProgress(percent: Int(progress))
    }
}



