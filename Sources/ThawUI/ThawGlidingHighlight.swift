//
//  ThawGlidingHighlight.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

public extension View {
    /// Marks an item the highlight of thawGlidingHighlight can sit behind.
    func thawHighlightTarget(_ id: some Hashable & Sendable) -> some View {
        anchorPreference(key: HighlightTargets.self, value: .bounds) { [AnyHashable(id): $0] }
    }

    /// Slides one highlight behind the active target, fading in where the pointer enters. Pass selected as the strength for a press.
    /// For a small group of icons; in a long list it would trail the pointer.
    func thawGlidingHighlight(_ active: (some Hashable)?, strength: ThawGlass.SelectionStrength = .hover, in shape: some InsettableShape) -> some View {
        backgroundPreferenceValue(HighlightTargets.self) { targets in
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    if let active, let target = targets[AnyHashable(active)] {
                        let frame = geometry[target]
                        Color.clear
                            .thawGlass(.selection(.accentColor, strength: strength), in: shape)
                            .frame(width: frame.width, height: frame.height)
                            .offset(x: frame.minX, y: frame.minY)
                            .transition(.opacity)
                    }
                }
                .thawAnimation(ThawMotion.interactive, value: active)
            }
            // The anchors resolve left to right, whatever the reading direction.
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

private struct HighlightTargets: PreferenceKey {
    static var defaultValue: [AnyHashable: Anchor<CGRect>] {
        [:]
    }

    static func reduce(value: inout [AnyHashable: Anchor<CGRect>], nextValue: () -> [AnyHashable: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}
