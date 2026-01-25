//
//  ProgressSnapshot.swift
//  StoryAlign
//
//  Created by Rich Waters on 1/24/26.
//


import Foundation

public struct ProgressSnapshot : Sendable {
    public let stage:ProgressStage
    public let event:ProgressStageEvent
    public let stageProgress:Double
    public let stageTotal:Double
    public let unit:ProgressUnit
    public let item:String
    public let stageRunTime:Double
    public let runTime:Double
    public let completedStages:[ProgressStage]
    public let plannedStages:[ProgressStage]
}

public extension ProgressSnapshot {
    var isFinalStage: Bool {
        self.stage == plannedStages.last
    }
    var isFirstStage: Bool {
        self.stage == plannedStages.first
    }
}

public extension ProgressSnapshot {
   var workflowProgress: Double {
       guard plannedStages.count > 0 else { return 0.0 }
       
       let stageFrac: Double = {
           guard stageTotal > 0 else { return 0.0 }
           return min(1.0, max(0.0, stageProgress / stageTotal))
       }()
       
       let overall = (Double(completedStages.count) + stageFrac) / Double(plannedStages.count)
       return min(1.0, max(0.0, overall))
   }
   func timeEstimateProgress(weights: [ProgressStage: Double]? = nil ) -> Double {
       var weights = (weights ?? defaultRelativeWeights)
       let skippedStages = ProgressStage.orderedCases.filter { !plannedStages.contains($0) }
       for stage in skippedStages {
           weights[stage]? = 0
       }
       let normalizedWeights = self.normalizedWeights(weights)
       
       let sumW = normalizedWeights.values.reduce(0.0, +)
       guard sumW > 0 else { return 0.0 }
       
       let frac: Double = {
           guard stageTotal > 0 else { return 0 }
           return min(1, max(0, stageProgress / stageTotal))
       }()
       
       var completedW = 0.0
       for s in completedStages {
           completedW += normalizedWeights[s] ?? 0.0
       }

       let currentW = normalizedWeights[stage] ?? 0.0
       return min(1, max(0, (completedW + currentW * frac) / sumW))
   }

   var defaultRelativeWeights: [ProgressStage: Double] {
       [
           .epub : 1,
           .audio : 1,
           .transcribe : 70,
           .model : 5,
           .align:15,
           .alignWords:2,
           .xml:2,
           .export:3.5,
           .report:0.5
       ]
   }
   
   func normalizedWeights(_ weights: [ProgressStage: Double]) -> [ProgressStage: Double] {
       let sum = weights.values.reduce(0.0, +)
       guard sum > 0 else { return weights }
       return weights.mapValues { $0 / sum }
   }
}
