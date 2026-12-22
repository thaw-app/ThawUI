//
//  ThawRing.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

public extension View {
    /// Sends one ring out from the view each time trigger changes, to show where something is. Under Reduce Motion the ring
    /// stays on the view and only fades.
    func thawRing(trigger: Int, in shape: some InsettableShape) -> some View {
        modifier(ThawRing(trigger: trigger, shape: shape))
    }
}

private struct ThawRing<S: InsettableShape>: ViewModifier {
    private struct Frame {
        var spread: CGFloat = 0
        var opacity = 0.0
    }

    /// Points past the view, so a wide view's ring doesn't travel further than a small one's.
    private static var reach: CGFloat {
        10
    }

    let trigger: Int
    let shape: S
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay {
            Color.clear.keyframeAnimator(initialValue: Frame(), trigger: trigger) { view, frame in
                view.overlay {
                    shape
                        .strokeBorder(.tint, lineWidth: 2)
                        .padding(reduceMotion ? 0 : -frame.spread)
                        .opacity(frame.opacity)
                }
            } keyframes: { _ in
                KeyframeTrack(\.spread) {
                    CubicKeyframe(Self.reach, duration: 0.6)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0.9, duration: 0.06)
                    LinearKeyframe(0.7, duration: 0.14)
                    CubicKeyframe(0, duration: 0.4)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
