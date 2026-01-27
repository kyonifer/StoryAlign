//
// CliProgressUpdater.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//


import Foundation
import StoryAlignCore

public enum ProgressKind: String, OrderedCaseIterable, Codable, Sendable {
    case none
    case detailed
    case workflow
    case time
    
    public static var orderedCases: [ProgressKind] {
        return [.detailed, .workflow, .time, .none]
    }
}


struct CliProgressUpdater : ProgressListener {
    let kind:ProgressKind
    
    func show(_ snapshot: ProgressSnapshot) {
        switch kind {
        case .none:
            return
        case .detailed:
            showDetailed(snapshot)
        case .workflow, .time:
            showOverall(snapshot)
        }
    }

    func showOverall(_ snapshot: ProgressSnapshot) {
        let timeColumn  = 60
        let percentColumn = 44
        
        let progressFormatter = ProgressFormatter()
        
        let completedFraction = kind == .workflow ? snapshot.workflowProgress : snapshot.timeEstimateProgress()
        let percent = String( format:"%.1f%%",(completedFraction*100))
        
        let left = {
            if snapshot.stage == .model {
                return "Loading model '\(modelName(for: snapshot.item))' ..."
            }
            
            let countOverTot = progressFormatter.format(count: snapshot.stageProgress, overTot: snapshot.stageTotal, unit: snapshot.unit)
            let label = progressFormatter.title(for: snapshot.stage)
            if snapshot.stageTotal == 0 {
                return label
            }
            return "\(label): \(countOverTot)"
        }()
        
        let mid = percent.padLeft(percentColumn-left.count)
        let leftMid = left + mid
        singleLineProgress(lineWithElapsed(left: leftMid, timeColumn: timeColumn, elapsed: snapshot.runTime ))
    }
    
    func showDetailed(_ snapshot: ProgressSnapshot) {

        let timeColumn  = 54

        let progressFormatter = ProgressFormatter()
        let countOverTot = progressFormatter.format(count: snapshot.stageProgress, overTot: snapshot.stageTotal, unit: snapshot.unit)

        if snapshot.event == .end {
            printStageEndDetail(snapshot: snapshot, countOverTot: countOverTot, timeColumn: timeColumn, formatter: progressFormatter)
            return
        }
        if snapshot.stage == .model {
            singleLineProgress(lineWithElapsed(left: "Loading model '\(modelName(for: snapshot.item))' ...", timeColumn: timeColumn, elapsed: snapshot.stageRunTime))
            return
        }
        //let item = itemString(for: progress)
        let item = ""
        let label = "\(progressFormatter.title(for: snapshot.stage))\(item)"
        let left = {
            if snapshot.stageTotal == 0 {
                return label
            }
            if snapshot.stageProgress == 0 {
                return label + "..."
            }
            return  "\(label): \(countOverTot)"
        }()
        singleLineProgress(lineWithElapsed(left: left, timeColumn: timeColumn, elapsed: snapshot.stageRunTime))
    }
    
    func singleLineProgress(_ msg: String) {
        print("\r\(msg)", terminator: " ")
        fflush(stdout)
    }
    
    func lineWithElapsed(left: String, timeColumn: Int, elapsed: Double) -> String {
        let elapsedStr = elapsed < 1 ? elapsed.HHMMSSs : (elapsed.HHMMSS + "   ")
        return left + elapsedStr.padLeft(timeColumn - left.count)
    }

    
    func printStageEndDetail( snapshot: ProgressSnapshot, countOverTot: String, timeColumn: Int, formatter: ProgressFormatter ) {
        if snapshot.stage == .model {
            print("\r\(lineWithElapsed(left: "Loaded model '\(modelName(for: snapshot.item))'", timeColumn: timeColumn, elapsed: snapshot.stageRunTime))")
            fflush(stdout)
            return
        }
        
        let tot = countOverTot.split(separator: "/").last ?? ""
        let completedTitle = formatter.completedTitle(for: snapshot.stage)
        let left = snapshot.stageTotal == 0 ? completedTitle : "\(completedTitle) \(tot)"
        print("\r\(lineWithElapsed(left: left, timeColumn: timeColumn, elapsed: snapshot.stageRunTime ))")
    
        if snapshot.isFinalStage {
            print(String(repeating: "-", count: timeColumn))
            print(lineWithElapsed(left: "Total: ", timeColumn: timeColumn, elapsed: snapshot.runTime ))
        }
    
        fflush(stdout)
    }
    
    func modelName( for item:String) -> String {
        return String(item.replacingOccurrences(of: "ggml-", with: "").deletingPathExtension().prefix(24))
    }
}
