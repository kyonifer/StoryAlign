//
//  WhisperLogger.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025-2026 Rich Waters
//

import Foundation
import whisper

final class WhisperLogger : AlignmentSessionProviding, @unchecked Sendable {
    nonisolated(unsafe) static var shared: WhisperLogger?
    let session: AlignmentSession
    var memUsage: Int = 0
    var collectInfo: Bool = false
    var modelType = ""
    var qntvr = ""
    var vocab = ""
    var ftype = ""
    var fingerprint: String { "\(modelType)-\(qntvr)-\(ftype)" }

    init(session: AlignmentSession) {
        self.session = session
    }

    func log( _ level: LogLevel = .info, _ message: @autoclosure () -> String ) {
        let msg = message()
        if collectInfo {
            let parsedMemUsed = { () -> Int in
                // whisper logs these as "... <label> = 12.34 MB"
                guard msg.contains("kv self size")
                        || msg.contains("kv cross size")
                        || msg.contains("kv pad size")
                        || msg.contains("compute buffer")
                        || msg.contains("model size"),
                      let m = msg.firstMatch(of: /=\s*([0-9]+(?:\.[0-9]+)?)\s*MB/),
                      let mb = Double(m.1)
                else { return 0 }
                return Int(mb * 1024 * 1000)
            }()
            memUsage += parsedMemUsed

            let parseVal:(String) -> String = {
                return String($0.split(separator: "=").last ?? "").trimmed()
            }
            if msg.contains("whisper_model_load: ftype") {
                self.ftype = parseVal(msg)
            }
            if msg.contains("whisper_model_load: qntvr") {
                self.qntvr = parseVal(msg)
            }
            if msg.contains("whisper_model_load: type") {
                self.modelType = parseVal(msg)
            }
            if msg.contains("whisper_model_load: n_vocab ") {
                self.vocab = parseVal(msg)
            }
        }
        session.logger.log(level, msg)
    }

    static func setupWhisperLogging( session:AlignmentSession ) -> WhisperLogger {
        let whisperLogger = WhisperLogger(session: session)
        let ptr = Unmanaged.passUnretained(whisperLogger).toOpaque()
        whisper_log_set(logCallback, ptr ) ;
        WhisperLogger.shared = whisperLogger
        return whisperLogger
    }

}

private let logCallback:ggml_log_callback = { (log_level:ggml_log_level, text:UnsafePointer<Int8>?, userData:UnsafeMutableRawPointer?) in
    guard let userData else {
        return
    }
    guard let text else {
        return
    }

    let whisperLogger = Unmanaged<WhisperLogger>
        .fromOpaque(userData).takeUnretainedValue()
    
    let str = String(cString:text)

    let logLevel:LogLevel =  {
        switch log_level {
            case GGML_LOG_LEVEL_NONE:
                return .error
            case  GGML_LOG_LEVEL_DEBUG:
                return .debug
            case GGML_LOG_LEVEL_INFO:
                return .info
            case GGML_LOG_LEVEL_WARN:
                if str.starts(with:"ggml_metal_device_init: tensor API disabled for pre-M5") {
                    return .info
                }
                return .warn
            case GGML_LOG_LEVEL_ERROR:
                return .error
            case GGML_LOG_LEVEL_CONT:
                return .error
            default:
                return .warn
        }
    }()
    
    whisperLogger.log( logLevel, str )
}

