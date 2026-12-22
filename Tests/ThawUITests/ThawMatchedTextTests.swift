//
//  ThawMatchedTextTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI
import Testing
@testable import ThawUI

@Suite("Matched text")
struct ThawMatchedTextTests {
    @Test("Each word marks its match, at a word's start before the middle of one", arguments: [
        ("Battery", "bat", ["Bat"]),
        ("Rebate Battery", "bat", ["Bat"]),
        ("Combat", "bat", ["bat"]),
        ("Café Menu", "cafe men", ["Café", "Men"]),
        ("Wi-Fi", "fi", ["Fi"]),
        ("Battery", "btry", []),
        ("Battery", "  ", []),
    ])
    @MainActor
    func matches(text: String, query: String, expected: [String]) {
        #expect(ThawMatchedText.matches(in: text, query: query).map { String(text[$0]) } == expected)
    }

    @Test("Only the matched letters are bold, and the text itself is unchanged")
    @MainActor
    func marked() throws {
        let text = "Visual Studio"
        let ranges = try ["V", "S"].map { try #require(text.range(of: $0)) }
        let marked = ThawMatchedText.marked(text, ranges: ranges)
        #expect(String(marked.characters) == text)
        let bold = marked.runs.filter { $0.inlinePresentationIntent == .stronglyEmphasized }
        #expect(bold.map { String(marked[$0.range].characters) } == ["V", "S"])
    }
}
