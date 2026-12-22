//
//  ThawShake.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

public extension View {
    /// Shakes the view sideways each time trigger changes, for something turned down. Still under Reduce Motion.
    func thawShake(trigger: Int) -> some View {
        modifier(ThawShake(trigger: trigger))
    }
}

private struct ThawShake: ViewModifier {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Reduce Motion stills the offset rather than the trigger, so switching it doesn't replay a shake.
    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: CGFloat.zero, trigger: trigger) { view, offset in
            view.offset(x: reduceMotion ? 0 : offset)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(-5, duration: 0.05)
                CubicKeyframe(5, duration: 0.07)
                CubicKeyframe(-3, duration: 0.07)
                CubicKeyframe(3, duration: 0.07)
                CubicKeyframe(0, duration: 0.06)
            }
        }
    }
}
