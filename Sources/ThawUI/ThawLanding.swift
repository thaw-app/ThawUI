//
//  ThawLanding.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

public extension View {
    /// Lights the view up once each time trigger changes, to show where something landed. It comes on fast and goes slowly.
    /// Pass how long the view takes to get there as the delay. Nothing moves, so it plays under Reduce Motion as well.
    func thawLanding(trigger: Int, delay: TimeInterval = 0, in shape: some Shape) -> some View {
        background {
            Color.clear.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, opacity in
                view.background { shape.fill(.tint).opacity(opacity) }
            } keyframes: { _ in
                LinearKeyframe(0, duration: delay)
                LinearKeyframe(0.35, duration: 0.12)
                LinearKeyframe(0.35, duration: 0.2)
                CubicKeyframe(0, duration: 0.6)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
