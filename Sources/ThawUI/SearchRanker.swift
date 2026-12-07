//
//  SearchRanker.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

// MARK: - SearchWeights

/// Field weights for a fuzzy search.
///
/// A diff score gets worse (higher) as weight increases, so a lower
/// weight value means a match in that field ranks the result higher. Not
/// every search surface has all three fields, so callers simply omit any
/// field they don't have.
public nonisolated struct SearchWeights: Sendable {
    public let title: Double
    public let keywords: Double
    public let description: Double

    public init(title: Double, keywords: Double, description: Double) {
        self.title = title
        self.keywords = keywords
        self.description = description
    }

    /// The weighting used by the settings search
    /// (SettingsSearchModel): a title match ranks above a keywords
    /// match, which ranks above a description match.
    public static let settings = SearchWeights(title: 0.3, keywords: 0.6, description: 1.0)
}

// MARK: - SearchRanker

/// Shared fuzzy-search ranking helpers, so an app's search surfaces can't
/// silently drift apart.
///
/// Deliberately has no dependency on a matcher. Each search surface still
/// owns its own scoring; this only standardizes the weighting recipe and
/// the relevance sort applied to the scores.
public nonisolated enum SearchRanker {
    /// Pure relevance sort: a diffScore is 0 for a perfect match and grows
    /// with worse matches.
    ///
    /// Equal scores keep their input order. sorted(by:) is not documented as
    /// stable, and ties are common (a matcher scores every equally good short
    /// name the same), so without the tiebreak results could permute between runs.
    public static func sortedByRelevance<T>(_ items: [(item: T, diffScore: Double)]) -> [T] {
        items.enumerated()
            .sorted { lhs, rhs in
                lhs.element.diffScore == rhs.element.diffScore
                    ? lhs.offset < rhs.offset
                    : lhs.element.diffScore < rhs.element.diffScore
            }
            .map(\.element.item)
    }
}
