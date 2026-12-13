//
//  ThawTogglePills.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Switches that turn on and off independently, in the capsule a ThawPillPicker
/// draws, for a row where several choices can be on at once.
public struct ThawTogglePills<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        let sizing = ThawTogglePillStyle.sizing
        HStack(spacing: sizing.spacing) {
            content
        }
        .toggleStyle(ThawTogglePillStyle())
        .padding(sizing.inset)
        .thawGlass(.control, in: Capsule(style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// One switch drawn as a ThawPillPicker segment: filled and heavier while on.
struct ThawTogglePillStyle: ToggleStyle {
    static let sizing = ThawCapsuleSegments<Int>.Sizing.fitted(showsTitles: true)
    /// The whole capsule stands 24 pt tall, the height of the system's tabs picker beside it.
    static let segmentHeight: CGFloat = 24 - 2 * sizing.inset
    @ThawScaledMetric private var segmentHeight = Self.segmentHeight
    @ThawScaledMetric private var minWidth = Self.sizing.minWidth ?? 0

    func makeBody(configuration: Configuration) -> some View {
        let isOn = configuration.isOn
        let shape = Capsule(style: .continuous)
        return Button {
            configuration.isOn.toggle()
        } label: {
            configuration.label
                .font(ThawType.body.weight(isOn ? .semibold : .regular))
                .foregroundStyle(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.horizontal, Self.sizing.horizontalPadding)
                .frame(minWidth: minWidth, minHeight: segmentHeight)
                .thawSelectedFill(isOn, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .thawSelectionCue(isSelected: isOn, in: shape)
        .thawAnimation(ThawMotion.quick, value: isOn, reduced: .fade)
        // A system switch reads its state in the user's language, so ThawUI needs no text of its own.
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

#if DEBUG
    private struct ThawTogglePillsPreview: View {
        @State private var mon = true
        @State private var tue = false
        @State private var wed = true

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                ThawTogglePills {
                    Toggle("Mon", isOn: $mon)
                    Toggle("Tue", isOn: $tue)
                    Toggle("Wed", isOn: $wed)
                }
                ThawTogglePills {
                    Toggle("Disabled on", isOn: .constant(true))
                    Toggle("Disabled off", isOn: .constant(false))
                }
                .disabled(true)
            }
            .padding()
        }
    }

    #Preview("Toggle pills") {
        ThawTogglePillsPreview()
    }
#endif
