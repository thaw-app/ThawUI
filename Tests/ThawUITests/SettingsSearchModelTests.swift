//
//  SettingsSearchModelTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

@MainActor
@Suite("Settings search model")
struct SettingsSearchModelTests {
    private enum Page: String {
        case general
        case privacy
        case about
        case extensions
    }

    private struct Entry: Identifiable, Equatable {
        let id: String
        let page: Page
    }

    private final class Hidden {
        var ids: Set<String> = []
    }

    private static let entries = [
        Entry(id: "dock hiding", page: .general),
        Entry(id: "dock size", page: .privacy),
        Entry(id: "about", page: .about),
        Entry(id: "dock", page: .general),
    ]

    /// What an installed extension adds to the index once a search begins.
    private static let commands = [Entry(id: "convert units", page: .extensions)]

    private static let resultLimit = 50

    /// How much longer an entry's id is than the query it contains: 0 for the query itself.
    private static func score(query: String, entries: [Entry]) -> [(item: Entry, diffScore: Double)] {
        entries.compactMap { entry in
            entry.id.contains(query) ? (item: entry, diffScore: Double(entry.id.count - query.count)) : nil
        }
    }

    private func model(limit: Int? = nil, hidden: Hidden = Hidden()) -> SettingsSearchModel<Page, Entry> {
        SettingsSearchModel(entries: Self.entries, resultLimit: limit, pane: \.page, isIncluded: { !hidden.ids.contains($0.id) }, score: Self.score)
    }

    private func shown(_ model: SettingsSearchModel<Page, Entry>) -> [String] {
        model.orderedResults.map(\.id)
    }

    @Test(arguments: ["", "   ", "\n"])
    func anEmptyQueryIsNotASearch(query: String) {
        let model = model()
        model.searchText = query
        #expect(!model.isSearching)
        #expect(model.displayedGroups.isEmpty)
        #expect(model.resultCount == 0)
    }

    @Test func aQueryWithNoMatchIsStillASearch() {
        let model = model()
        model.searchText = "qqqqzzzz"
        #expect(model.isSearching)
        #expect(model.displayedGroups.isEmpty)
    }

    @Test func clearingTheQueryEndsTheSearch() {
        let model = model()
        model.searchText = "dock"
        #expect(model.isSearching)
        #expect(model.resultCount > 0)
        model.searchText = ""
        #expect(!model.isSearching)
        #expect(model.displayedGroups.isEmpty)
    }

    @Test func resultsAreGroupedByPaneWithTheBestMatchingPaneFirst() throws {
        let model = model()
        model.searchText = "dock"
        let panes = model.displayedGroups.map(\.pane)
        #expect(Set(panes).count == panes.count)
        #expect(panes.contains(.general))
        #expect(panes.contains(.privacy))
        let general = try #require(model.displayedGroups.first { $0.pane == .general })
        #expect(general.entries.allSatisfy { $0.page == .general })
        #expect(model.resultCount == model.displayedGroups.reduce(0) { $0 + $1.entries.count })
    }

    @Test("The best match's pane comes first, and the best match first within it")
    func bestFirst() {
        let model = model()
        model.searchText = " dock "
        #expect(model.displayedGroups.map(\.id) == [.general, .privacy])
        #expect(model.displayedGroups.first?.entries.map(\.id) == ["dock", "dock hiding"])
    }

    @Test func extensionsAreFoundOnlyOnceTheirCommandsAreSet() throws {
        let model = model()
        model.searchText = "convert units"
        #expect(model.displayedGroups.isEmpty)
        // Setting the commands refreshes the results of the query already typed.
        model.setEntries(Self.entries + Self.commands)
        let group = try #require(model.displayedGroups.first)
        #expect(group.pane == .extensions)
        #expect(group.entries.first?.id == "convert units")
    }

    @Test func removedExtensionsLeaveTheIndex() {
        let model = model()
        model.setEntries(Self.entries + Self.commands)
        model.setEntries(Self.entries)
        model.searchText = "convert units"
        #expect(model.displayedGroups.isEmpty)
    }

    @Test func resultsStopAtTheLimit() {
        let model = model(limit: Self.resultLimit)
        model.setEntries((0 ..< Self.resultLimit + 20).map { Entry(id: "widget \($0)", page: .extensions) })
        model.searchText = "widget"
        #expect(model.resultCount == Self.resultLimit)
    }

    @Test func theArrowsWalkTheResultsInTheOrderShownAndStopAtTheEnds() throws {
        let model = model()
        model.searchText = "dock"
        let shown = model.orderedResults.map(\.id)
        try #require(shown.count > 1)
        #expect(model.highlighted == shown.first, "a new search starts on its first result, which Return opens")
        model.moveHighlight(by: -1)
        #expect(model.highlighted == shown.first)
        model.moveHighlight(by: 1)
        #expect(model.highlightedEntry?.id == shown[1])
        for _ in shown {
            model.moveHighlight(by: 1)
        }
        #expect(model.highlighted == shown.last)
        model.searchText = ""
        #expect(model.highlighted == nil)
    }

    @Test("An entry the app leaves out is skipped, and is back once the app says so and asks again")
    func leftOutEntries() {
        let hidden = Hidden()
        let model = model(hidden: hidden)
        hidden.ids = ["dock"]
        model.searchText = "dock"
        #expect(shown(model) == ["dock size", "dock hiding"])

        hidden.ids = []
        model.updateDisplayedItems()
        #expect(shown(model) == ["dock", "dock hiding", "dock size"])
    }

    @Test("The results list and the search keyboard take the model as it is")
    func fitsTheSearchViews() {
        let model = model()
        model.searchText = "dock"
        var opened: [String?] = []
        let keyboard = SettingsSearchKeyboard(isSearching: model.isSearching, previousLabel: "Up", nextLabel: "Down") {
            model.moveHighlight(by: $0)
        } submit: {
            opened.append(model.highlightedEntry?.id)
        }
        keyboard.move(1)
        keyboard.submit()
        #expect(keyboard.isSearching)
        #expect(opened == ["dock hiding"])

        let list = SettingsSearchResultsList(
            groups: model.displayedGroups,
            entries: \.entries,
            highlighted: model.highlighted,
            onSelect: { _ in /* never pressed here */ },
            groupTitle: { Text(verbatim: $0.pane.rawValue) },
            result: { SettingsSearchResultText(title: Text(verbatim: $0.id)) },
            groupIcon: { _ in Image(systemName: "gear") }
        )
        #expect(NSHostingView(rootView: list.frame(width: 320, height: 240)).fittingSize == CGSize(width: 320, height: 240))
    }
}
