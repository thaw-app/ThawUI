//
//  ThawLift.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

public extension View {
    /// Raises the view while it is picked up: a shadow fades in beneath it, from the press rather than the first movement.
    /// Nothing changes size, so the row around it stays still.
    func thawLift(_ isLifted: Bool, in shape: some InsettableShape) -> some View {
        modifier(ThawLift(isLifted: isLifted, shape: shape))
    }
}

private struct ThawLift<S: InsettableShape>: ViewModifier {
    let isLifted: Bool
    let shape: S

    func body(content: Content) -> some View {
        content
            // The shadow has its own layer that only fades, so a moving view never redraws a changing shadow.
            .background {
                shape
                    .fill(.background)
                    .thawShadow(.raised)
                    .opacity(isLifted ? 1 : 0)
                    .thawAnimation(isLifted ? ThawMotion.quick : ThawMotion.settle, value: isLifted, reduced: .fade)
            }
            .zIndex(isLifted ? 1 : 0)
    }
}
