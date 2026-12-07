//
//  SettingsSearchModel.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.

import SwiftUI

// MARK: - SettingsSearchGroup

/// A group of search results that belong to the same settings pane.
public struct SettingsSearchGroup<Page: Hashable, Entry: Identifiable>: Identifiable {
    public let pane: Page
    public let entries: [Entry]

    public init(pane: Page, entries: [Entry]) {
        self.pane = pane
        self.entries = entries
    }

    public var id: Page {
        pane
    }
}

// MARK: - SettingsSearchModel

/// The model behind the settings search.
///
/// The app scores its own index against the query; the model ranks the
/// scores, then groups the ranked results by pane into SettingsSearchGroups
/// for SettingsSearchResultsList.
@MainActor
@Observable
public final class SettingsSearchModel<Page: Hashable, Entry: Identifiable> {
    /// The entries that match the query, each with its diff score: 0 for a perfect match, growing with worse ones.
    public typealias Score = (_ query: String, _ entries: [Entry]) -> [(item: Entry, diffScore: Double)]

    public var searchText = "" {
        didSet {
            updateDisplayedItems()
        }
    }

    public private(set) var displayedGroups = [SettingsSearchGroup<Page, Entry>]()

    /// True while the query has something in it. Stored, and written only when it flips, so
    /// views that swap on it are not invalidated by every keystroke.
    public private(set) var isSearching = false

    /// The anchor of the result that was just chosen, until its pane scrolls to it.
    public var requestedAnchor: String?

    /// The id of the result that was just chosen, until a pane with tabs opens the tab that holds it.
    public var requestedEntry: Entry.ID?

    /// The result the arrow keys are on, by its id, which Return chooses. The first of each new search.
    public private(set) var highlighted: Entry.ID?

    /// The results in the order they are shown, group by group.
    public var orderedResults: [Entry] {
        displayedGroups.flatMap(\.entries)
    }

    /// Moves the highlight down the results or up them, and stops at either end.
    public func moveHighlight(by offset: Int) {
        highlighted = SectionedListNavigation.step(from: highlighted, by: offset, in: orderedResults.map { (id: $0.id, isSelectable: true) })
    }

    public var highlightedEntry: Entry? {
        orderedResults.first { $0.id == highlighted }
    }

    public var resultCount: Int {
        displayedGroups.reduce(0) { $0 + $1.entries.count }
    }

    @ObservationIgnored
    private var entries: [Entry]

    /// More results than this is a sign to type more, not a list to read. Nil shows every match.
    @ObservationIgnored
    private let resultLimit: Int?

    @ObservationIgnored
    private let paneOf: (Entry) -> Page

    @ObservationIgnored
    private let isIncluded: (Entry) -> Bool

    @ObservationIgnored
    private let score: Score

    /// - Parameters:
    ///   - resultLimit: The most results to show, best first. Nil shows every match.
    ///   - pane: The settings pane an entry belongs to.
    ///   - isIncluded: False for an entry to leave out for now, such as one on a page that is turned off.
    ///     Read on every search; call updateDisplayedItems() when its answer changes.
    public init(
        entries: [Entry],
        resultLimit: Int? = nil,
        pane: @escaping (Entry) -> Page,
        isIncluded: @escaping (Entry) -> Bool = { _ in true },
        score: @escaping Score
    ) {
        self.entries = entries
        self.resultLimit = resultLimit
        self.paneOf = pane
        self.isIncluded = isIncluded
        self.score = score
    }

    /// Replaces what is searched.
    ///
    /// Called when a search begins, not when a pane is shown, so switching panes never pays for it.
    public func setEntries(_ entries: [Entry]) {
        self.entries = entries
        updateDisplayedItems()
    }

    /// Rebuilds displayedGroups from the current searchText.
    public func updateDisplayedItems() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if isSearching == query.isEmpty {
            isSearching = !query.isEmpty
        }
        guard !query.isEmpty else {
            // The view renders the normal pane list when the query is empty, so
            // the model only ever owns filtered results.
            if !displayedGroups.isEmpty {
                displayedGroups = []
            }
            highlighted = nil
            return
        }

        let scored = score(query, entries).filter { isIncluded($0.item) }

        // Rank globally by relevance, then group by pane preserving the rank
        // order within each pane. Pane order follows the best-scoring entry.
        var ranked = SearchRanker.sortedByRelevance(scored)
        if let resultLimit {
            ranked = Array(ranked.prefix(resultLimit))
        }

        var grouped: [Page: [Entry]] = [:]
        var paneOrder: [Page] = []
        for item in ranked {
            let pane = paneOf(item)
            if grouped[pane] == nil {
                paneOrder.append(pane)
            }
            grouped[pane, default: []].append(item)
        }

        displayedGroups = paneOrder.map { pane in
            SettingsSearchGroup(pane: pane, entries: grouped[pane] ?? [])
        }
        highlighted = displayedGroups.first?.entries.first?.id
    }
}
