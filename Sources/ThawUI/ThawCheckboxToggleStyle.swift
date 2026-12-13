//
//  ThawCheckboxToggleStyle.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// A checkbox drawn like the sidebar's selected row: the see-through gold
/// fill with a checkmark in the label colour, where macOS would fill it solid gold.
public struct ThawCheckboxToggleStyle: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled
    @ThawScaledMetric private var side: CGFloat = 14

    /// The checkmark, 9 pt in the 14 pt box at the default text size.
    private static let checkmark = ThawFont(.system(size: 9, weight: .bold))
    private static let shape = RoundedRectangle(cornerRadius: ThawRadius.small, style: .continuous)

    let onValue: LocalizedStringResource
    let offValue: LocalizedStringResource

    /// The two values name the state for VoiceOver.
    public init(onValue: LocalizedStringResource, offValue: LocalizedStringResource) {
        self.onValue = onValue
        self.offValue = offValue
    }

    public func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: ThawSpacing.compact) {
                box(isOn: configuration.isOn)
                    .thawAnimation(ThawMotion.quick, value: configuration.isOn)
                configuration.label
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : ThawInk.disabledOpacity)
        .accessibilityValue(Text(configuration.isOn ? onValue : offValue))
        .accessibilityAddTraits(.isToggle)
    }

    @ViewBuilder
    private func box(isOn: Bool) -> some View {
        if isOn {
            Image(systemName: "checkmark")
                .font(Self.checkmark)
                .foregroundStyle(.primary)
                .frame(width: side, height: side)
                .thawSelectedFill(true, in: Self.shape)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
        } else {
            Self.shape
                .strokeBorder(.secondary, lineWidth: 1)
                .frame(width: side, height: side)
        }
    }
}

public extension ToggleStyle where Self == ThawCheckboxToggleStyle {
    /// A checkbox in the sidebar's selection style, see ThawCheckboxToggleStyle.
    static func thawCheckbox(onValue: LocalizedStringResource, offValue: LocalizedStringResource) -> ThawCheckboxToggleStyle {
        ThawCheckboxToggleStyle(onValue: onValue, offValue: offValue)
    }
}
