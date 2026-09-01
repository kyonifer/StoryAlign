//
// WordNormalizer.swift
//
// SPDX-License-Identifier: MIT
// Copyright (c) 2025 Rich Waters
//

import Foundation
import Synchronization
import os

final class WordNormalizer:Sendable {
    static let shared = WordNormalizer()
    static let emDash = "—"


    private let cache:WordNormalizerCacheProtocol = {
        if #available(iOS 18.0, *) {
            return WordNormalizerCache()
        }
        return WordNormalizerCache_iOS17()
    }()

    private let numberFormatter: NumberFormatter

    public init() {
        let f = NumberFormatter()
        f.numberStyle = .spellOut
        self.numberFormatter = f
    }
    
    private let punctuationMap:[Character: Character] = [
        "“": "\"",
        "”": "\"",
        "„": "\"",
        "‟": "\"",
        "«": "\"",
        "»": "\"",
        "〝": "\"",
        "〞": "\"",
        "‘": "'",
        "’": "'",
        "‚": "'",
        "‛": "'",
        "‐": "-", // Unicode Hyphen
        "‑": "-", // Non-breaking Hyphen
        "‒": "-", // Figure Dash  -- used for phone numbers
        "–": "-", // En Dash -- used for ranges 10-47

        
        // These break up tokens -- so don't map them to hyphens
        // Em-Dash == —
        // "—": "—", // Em Dash -- used to separate thoughts - almost like a period
        //
        "―": WordNormalizer.emDash.first!, // Horizontal Bar -- map to EM Dash
        
        //"…": "...",
        "‹": "<",
        "›": ">"
    ]

    func normalizePunctuation(_ input: String) -> String {
        let nuChars = input.map {
            if let nuChar = punctuationMap[$0] {
                return nuChar
            }
            return $0
        }
        return String(nuChars).replacingOccurrences(of: "--", with: Self.emDash)
    }

    func normalizedWord(_ word: String) -> (String, Int) {
        if let cached = cache.normalizedWordInfo(for: word) {
            return cached
        }
        let result = computeNormalizedWord(word)
        cache.store(normalizedWordInfo: result, key: word)
        return result
    }
    private func computeNormalizedWord(_ word: String) -> (String, Int) {
        let leading  = word.prefix { $0.isWhitespace }
        let trailingChars = word.reversed().prefix { $0.isPunctuation || $0.isWhitespace }
        let trailing = String(trailingChars.reversed())
        let core = String( word.dropFirst(leading.count).dropLast(trailing.count) )
        
        let numberValue:Int? = {
            let allDigits = core.allSatisfy { $0.isNumber }
            if allDigits {
                return Int(core)
            }
            if isRomanNumeral(core) {
                return intFromRomanNumeral(core)
            }
            return nil
        }()
        
        
        guard let i = numberValue else {
            let parts = core.split(separator: ".", omittingEmptySubsequences: false)
            let leadsWithDot = parts.first?.isEmpty == true
            let hasDots = parts.count >= 2
            let nonEmptyNumeric = parts.dropFirst(leadsWithDot ? 1 : 0).allSatisfy { !$0.isEmpty && $0.allSatisfy(\.isNumber) }
            let hasInternalEmpties = parts.dropFirst().contains { $0.isEmpty }
            if hasDots, nonEmptyNumeric, !hasInternalEmpties {

                let spelledParts = parts.dropFirst(leadsWithDot ? 1 : 0).map { spell($0) }
                let body = spelledParts.joined(separator: " point ")
                let joined = leadsWithDot ? "point \(body)" : body
                if trailing.contains("%") {
                    let rest = trailing.replacingOccurrences(of: "%", with: "")
                    let newWord = "\(leading)\(joined) percent\(rest)"
                    return (newWord, newWord.count - word.count)
                }
                let newWord = "\(leading)\(joined)\(trailing)"
                return (newWord, newWord.count - word.count)
            }
            let afterLeading = word.dropFirst(leading.count)
            if afterLeading.first == "%", afterLeading.dropFirst().allSatisfy({ $0.isPunctuation }) {
                let rest = String(afterLeading.dropFirst())
                let newWord = "\(leading)percent\(rest)"
                return (newWord, newWord.count - word.count)
            }
            let wordWithNormalizedPunct = normalizePunctuation(word)
            return (wordWithNormalizedPunct, 0)
        }


        let key = String(core)
        let spelled = spelledNumber( for: key, i )
        if trailing.contains("%") {
            let rest = trailing.replacingOccurrences(of: "%", with: "")
            let newWord = "\(leading)\(spelled) percent\(rest)"
            return (newWord, newWord.count - word.count)
        }
        
        let newWord = "\(leading)\(spelled)\(trailing)"
        return (newWord, newWord.count - word.count)
    }
    
    
    func normalizeWordsInSentence(_ sentence: String) -> String {
        //let tokens = Tokenizer().tokenize(text: sentence)
        let tokens = Tokenizer().tokenizeWords(text: sentence)
        let words = tokens.map {
            normalizedWord($0).0
        }
        let out = words.joined()
        return out 
        /*
        let re = try! NSRegularExpression(pattern: #"(\S+)|(\s+)"#)
        let ns = sentence as NSString
        var out = ""
        re.enumerateMatches(in: sentence, range: NSRange(location:0, length:ns.length)) { m, _, _ in
            guard let m = m else { return }
            let run = ns.substring(with: m.range)
            if run.first!.isWhitespace {
                out += run
            } else {
                out += normalizedWord(run).0
            }
        }
        return out
         */
    }
    
    //func isRomanNumeral(_ core:String ) -> Bool {
    //core.range(of: "^[IVXLCDM]{2,}$", options: .regularExpression) != nil
    //}
    
    func isRomanNumeral(_ core: String) -> Bool {
        if core.count < 2 { return false }

        for u in core.utf8 {
            switch u {
            case 73, 86, 88, 76, 67, 68, 77: // I V X L C D M
                continue
            default:
                return false
            }
        }
        return true
    }
    
    func intFromRomanNumeral(_ s:String ) -> Int? {
        let vals: [Character:Int] = [
            "I":1, "V":5,  "X":10, "L":50,
            "C":100, "D":500, "M":1000
        ]
        var total = 0
        var prev = 0
        for c in s.uppercased().reversed() {
            guard let v = vals[c] else { return nil }
            if v < prev {
                total -= v
            } else {
                total += v
                prev = v
            }
        }
        return total
    }

    func spell(_ s: Substring) -> String {
        let key = String(s)
        return spelledNumber( for: key, Int(key)! )
    }
    func spelledNumber( for key:String, _ value:Int ) -> String {
        if let cached = cache.spelledNumber(for: key) {
            return cached
        }
        let out = numberFormatter.string(from: NSNumber(value: value))!
        cache.store(spelledNumber: out, key: key)
        return out
    }

}


////////////////////////////////////////
// MARK: WordNormalizedCache
//
protocol WordNormalizerCacheProtocol : Sendable {
    func spelledNumber(for key:String ) -> String?
    func store( spelledNumber:String, key:String )
    func normalizedWordInfo(for key:String ) -> (String,Int)?
    func store( normalizedWordInfo:(String,Int), key:String )
}

@available(iOS 18.0, *)
final class WordNormalizerCache : WordNormalizerCacheProtocol {
    private let spelledNumberCache = Mutex<[String:String]>([:])
    private let normalizedWordCache = Mutex<[String:(String,Int)]>([:])

    func spelledNumber(for key:String ) -> String? {
        spelledNumberCache.withLock { $0[key] }
    }
    func store( spelledNumber:String, key:String ) {
        spelledNumberCache.withLock { $0[key] = spelledNumber }
    }
    func normalizedWordInfo(for key:String ) -> (String,Int)? {
        normalizedWordCache.withLock { $0[key] }
    }
    func store( normalizedWordInfo:(String,Int), key:String ) {
        normalizedWordCache.withLock { $0[key] = normalizedWordInfo }
    }
}
final class WordNormalizerCache_iOS17 :WordNormalizerCacheProtocol {
    private let spelledNumberCache = OSAllocatedUnfairLock(initialState: [String:String]() )
    private let normalizedWordCache = OSAllocatedUnfairLock(initialState:[String:(String,Int)]() )

    func spelledNumber(for key:String ) -> String? {
        spelledNumberCache.withLock { $0[key] }
    }
    func store( spelledNumber:String, key:String ) {
        spelledNumberCache.withLock { $0[key] = spelledNumber }
    }
    func normalizedWordInfo(for key:String ) -> (String,Int)? {
        normalizedWordCache.withLock { $0[key] }
    }
    func store( normalizedWordInfo:(String,Int), key:String ) {
        normalizedWordCache.withLock { $0[key] = normalizedWordInfo }
    }
}
