//
//  ThawPageSwap.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Swaps the content of numbered tabs. The new page comes in a few points from the side its tab is on, and the old one just goes.
public struct ThawPageSwap<Content: View>: View {
    private let index: Int
    private let content: Content
    @State private var previous: Int

    public init(index: Int, @ViewBuilder content: () -> Content) {
        self.index = index
        self.content = content()
        _previous = State(initialValue: index)
    }

    public var body: some View {
        content
            .modifier(PageArrival(direction: (index - previous).signum()))
            .id(index)
            .onChange(of: index) { _, new in previous = new }
    }
}

private struct PageArrival: ViewModifier {
    static let travel: CGFloat = 12

    /// State, so the page keeps the direction it was made with once the swap is over.
    @State private var direction: Int
    @State private var hasArrived: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(direction: Int) {
        _direction = State(initialValue: direction)
        _hasArrived = State(initialValue: direction == 0)
    }

    func body(content: Content) -> some View {
        content
            .opacity(hasArrived ? 1 : 0)
            .offset(x: hasArrived || reduceMotion ? 0 : CGFloat(direction) * Self.travel)
            .onAppear {
                withThawAnimation(.smooth(duration: 0.2), reduced: .fade) { hasArrived = true }
            }
    }
}
