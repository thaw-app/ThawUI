//
//  ThawMatchedText.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// A search result's name with the letters the search matched in bold.
public struct ThawMatchedText: View {
    private let text: String
    private let ranges: [Range<String.Index>]

    /// Marks where the query's words appear in the text.
    public init(_ text: String, query: String) {
        self.init(text, ranges: Self.matches(in: text, query: query))
    }

    /// Marks the ranges of text a search found itself, such as the letters a fuzzy one matched.
    public init(_ text: String, ranges: [Range<String.Index>]) {
        self.text = text
        self.ranges = ranges
    }

    public var body: some View {
        Text(Self.marked(text, ranges: ranges))
    }

    static func marked(_ text: String, ranges: [Range<String.Index>]) -> AttributedString {
        var marked = AttributedString(text)
        for range in ranges {
            if let range = Range(range, in: marked) {
                marked[range].inlinePresentationIntent = .stronglyEmphasized
            }
        }
        return marked
    }

    /// Where each word of the query appears, at the start of a word if it can. Case and accents don't count,
    /// and a word that only matched loosely marks nothing.
    static func matches(in text: String, query: String) -> [Range<String.Index>] {
        query.split(whereSeparator: \.isWhitespace).compactMap { word in
            var first: Range<String.Index>?
            var start = text.startIndex
            while let found = text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive], range: start ..< text.endIndex) {
                if found.lowerBound == text.startIndex || !text[text.index(before: found.lowerBound)].isLetter {
                    return found
                }
                first = first ?? found
                start = text.index(after: found.lowerBound)
            }
            return first
        }
    }
}
