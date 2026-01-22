//
//  StoryAlignChapterHelper.swift
//  StoryAlign
//
//  Created by Rich Waters on 1/19/26.
//
import Foundation
import StoryAlignCore

struct StoryAlignChapterHelper {
    static func resolveStartAndEndIds( storyAlignArgs:StoryAlignArgs, logger: Logger ) throws -> (String?, String?) {
        guard storyAlignArgs.startChapter != nil || storyAlignArgs.endChapter != nil else {
            return (nil, nil)
        }
        
        let epubURL = URL(fileURLWithPath: storyAlignArgs.ebook )
        let chapters = try EpubParser.chapterEntries(from: epubURL, logger: logger)
        
        func resolve(_ input: String?, _ argDescription: String) -> String? {
            guard let input else { return nil }
            if let hit = chapters.first(where: { $0.manifestId == input }) { return hit.manifestId }
            let foundId = chapters.first(where: { $0.navLabel == input })?.manifestId
            if foundId == nil {
                logger.log(.warn, "\(argDescription) \(input) not found. To view alignable chapters use the --list-chapters option.")
            }
            return foundId
        }
        
        let start = resolve(storyAlignArgs.startChapter, "Start chapter")
        let end = resolve(storyAlignArgs.endChapter, "End chapter")

        return ( start, end )
    }
    
    
    static func chapterListText(epubPath: String, logger: Logger) throws -> String  {
        let startMark = "▶ "
        let endMark = "◀ "
        let epubURL = URL(fileURLWithPath: epubPath)
        let chapterEntries = try EpubParser.chapterEntries(from: epubURL, logger: logger)
        
        let defaultFirstId = chapterEntries.first( where: {$0.role == .bodymatter} )?.manifestId ?? chapterEntries.first?.manifestId
        let defaultLastId = chapterEntries.first( where: {$0.role == .backmatter} )?.manifestId ?? chapterEntries.last?.manifestId
        
        let labelWidth = min( 42, max(10, chapterEntries.map { $0.navLabel.count }.max() ?? 10) )
        let chapterLines = chapterEntries.map { entry in
            let mark = entry.manifestId == defaultFirstId ? startMark : entry.manifestId == defaultLastId ? endMark : ""
            let entryLabelWidth = mark.isEmpty ? labelWidth : labelWidth - 2
            let label = entry.navLabel.truncated(entryLabelWidth).padRight(entryLabelWidth)
            let id = entry.manifestId
            return "\(mark)\(label) | \(id)"
        }
        
        let header = "\( "Chapter Name".padRight(labelWidth) ) | Chapter ID"
        let underline = String(repeating: "-", count: header.count)
        let body = chapterLines.joined(separator: "\n")
        let description =  CliUsageFormatter.wrap( text: "The alignable chapters from the epub are listed below. Use the values 'Chapter ID' column with --start-chapter and/or --end-chapter to improve alignment and performance. The default start and end chapters are marked with \(startMark.trimmed()) and \(endMark.trimmed())")
        let s = """
            
            \(description)
            
            \(header)
            \(underline)
            \(body)
            """
        return( s )
    }
}
