//
//  ThawProminentButtonStyle.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// The main action of a sheet, step or notice, in the sidebar's selected-row fill and label colour,
/// so the accent never sits under text it makes hard to read.
public struct ThawProminentButtonStyle: ButtonStyle {
    private let tint: Color

    /// The tint is the fill's colour, the accent unless a notice brings its own.
    public init(tint: Color = .accentColor) {
        self.tint = tint
    }

    public func makeBody(configuration: Configuration) -> some View {
        ProminentButton(configuration: configuration, tint: tint)
    }

    /// How much the label's ink deepens the fill: a step while pressed, as the system buttons do,
    /// and half a step under the pointer.
    static func deepening(isPressed: Bool, isHovered: Bool) -> Double {
        if isPressed {
            return 0.1
        }
        return isHovered ? 0.05 : 0
    }

    private struct ProminentButton: View {
        let configuration: Configuration
        let tint: Color
        @State private var isHovered = false
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.controlSize) private var controlSize

        var body: some View {
            let shape = Capsule(style: .continuous)
            configuration.label
                .foregroundStyle(isEnabled ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .padding(.horizontal, padding.horizontal)
                .padding(.vertical, padding.vertical)
                .background {
                    if isEnabled {
                        shape.fill(Color.primary.opacity(ThawProminentButtonStyle.deepening(
                            isPressed: configuration.isPressed,
                            isHovered: isHovered
                        )))
                    } else {
                        shape.fill(.quaternary)
                    }
                }
                .thawSelectedFill(isEnabled, tint: tint, in: shape)
                .contentShape([.interaction, .focusEffect], shape)
                .thawAnimation(ThawMotion.quick, value: isHovered, reduced: .fade)
                .thawAnimation(ThawMotion.instant, value: configuration.isPressed, reduced: .fade)
                .onHover { isHovered = $0 }
        }

        /// Vertical padding keeps each size as tall as the system glass button beside it.
        private var padding: (horizontal: CGFloat, vertical: CGFloat) {
            switch controlSize {
            case .mini: (6, 1)
            case .small: (10, 3)
            case .large, .extraLarge: (16, 6)
            default: (12, 4)
            }
        }
    }
}

public extension ButtonStyle where Self == ThawProminentButtonStyle {
    static var thawProminent: ThawProminentButtonStyle {
        ThawProminentButtonStyle()
    }

    static func thawProminent(tint: Color) -> ThawProminentButtonStyle {
        ThawProminentButtonStyle(tint: tint)
    }
}
