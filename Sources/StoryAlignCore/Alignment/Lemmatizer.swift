// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//
//  Lemmatizer.swift
//  StoryAlign
//

import Foundation
import NaturalLanguage
import Synchronization

/// Lemmatizes words for the alignment matchers. NLTagger needs sentence context for best
/// results, but cache works best on single words, so build up cache from sentence results
/// and prefer 1st encountered for duplicates
///
public final class Lemmatizer {
    private var cache:[String:String] = [:]
    private let tagger = NLTagger(tagSchemes: [.lemma])

    public func wordsMatchFromCache( _ lhsBare:[String], _ rhsBare:[String] ) -> Bool? {
        var needsTagging = false
        for index in lhsBare.indices {
            if lhsBare[index] == rhsBare[index] {
                continue
            }
            guard let lhsLemma = cache[lhsBare[index]],
                  let rhsLemma = cache[rhsBare[index]] else {
                needsTagging = true
                continue
            }
            if lhsLemma != rhsLemma {
                return false
            }
        }
        if !needsTagging {
            return true
        }
        return nil
    }

    public func wordsMatch( _ lhs:[String], _ rhs:[String] ) -> Bool {
        guard lhs.count == rhs.count else {
            return false
        }
        guard lhs.isEmpty == false else {
            return true
        }

        let lhsBare = lhs.map { normalize($0) }
        let rhsBare = rhs.map { normalize($0) }

        if let didMatch = wordsMatchFromCache(lhsBare, rhsBare) {
            return didMatch
        }

        _ = lemmatize( sentence: lhs, bareWords: lhsBare )
        if let didMatch = wordsMatchFromCache(lhsBare, rhsBare) {
            return didMatch
        }
        _ = lemmatize( sentence: rhs, bareWords: rhsBare )
        return wordsMatchFromCache(lhsBare, rhsBare) ?? false
    }

    /// Lemmas for a sentence's words, in order, one per input word. Populates the cache.
    public func lemmas( for words:[String] ) -> [String] {
        return lemmatize( sentence: words, bareWords: words.map { normalize($0) } )
    }
    public func lemmas( for text:String ) -> [String] {
        let words = Tokenizer().tokenizeWords(text: text)
        return lemmatize( sentence: words, bareWords: words.map { normalize($0) } )
    }
}


private extension Lemmatizer {

    func normalize( _ word:String ) -> String {
        return word.trimmed()
        //return word.lowercased().removeWhiteSpace().removePunctuation()
    }

    /// Tags the joined sentence and returns one lemma per input word. NLTagger tokenizes differently
    /// than the caller does -- contractions and hyphenates can split -- so tags are attributed to the
    /// input word whose range contains them, and a word with no tag of its own falls back to its bare
    /// form.
    func lemmatize( sentence words:[String], bareWords:[String] ) -> [String] {
        var out = [String](repeating: "", count: bareWords.count)

        let text = words.joined()
        guard text.isEmpty == false else {
            return out
        }

        // Character offset of each input word, so tagged ranges can be attributed back.
        var wordStarts:[Int] = []
        var offset = 0
        for word in words {
            wordStarts.append(offset)
            offset += word.count
        }

        tagger.string = text
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lemma, options: [.omitPunctuation, .omitWhitespace]) { tag, range in
            guard let tag else {
                return true
            }
            let tagStart = text.distance(from: text.startIndex, to: range.lowerBound)
            guard let wordIndex = wordStarts.lastIndex(where: { $0 <= tagStart }) else {
                return true
            }
            out[wordIndex] += tag.rawValue.lowercased()

            return true
        }

        for index in out.indices where out[index].isEmpty {
            out[index] = bareWords[index]
        }
        for index in bareWords.indices where bareWords[index].isEmpty == false {
            if cache[bareWords[index]] == nil {
                cache[bareWords[index]] = out[index]
            }
        }
        return out
    }
}
