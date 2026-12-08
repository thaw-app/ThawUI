//
//  ThawLinkButtonStyle.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Text that acts as a link, such as About's footer: the label as drawn, the pointing hand under
/// the pointer and a brief dim while pressed, as links in the system's own apps behave.
public struct ThawLinkButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        LinkButton(configuration: configuration)
    }

    /// How much of the label shows: dimmed while pressed, and faded like other controls when disabled.
    static func opacity(isPressed: Bool, isEnabled: Bool) -> Double {
        guard isEnabled else { return ThawInk.disabledOpacity }
        return isPressed ? 0.6 : 1
    }

    private struct LinkButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .opacity(ThawLinkButtonStyle.opacity(isPressed: configuration.isPressed, isEnabled: isEnabled))
                .thawAnimation(ThawMotion.instant, value: configuration.isPressed, reduced: .fade)
                .pointerStyle(isEnabled ? .link : nil)
                .contentShape(Rectangle())
        }
    }
}

public extension ButtonStyle where Self == ThawLinkButtonStyle {
    /// Text that acts as a link; see ThawLinkButtonStyle.
    static var thawLink: ThawLinkButtonStyle {
        ThawLinkButtonStyle()
    }
}
