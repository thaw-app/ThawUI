//
//  ThawActionGroup.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Related buttons in one glass capsule with a hairline between each. Give the
/// buttons .buttonStyle(.thawGrouped) so they draw flat inside the capsule.
public struct ThawActionGroup<Content: View>: View {
    private let content: Content
    @ThawScaledMetric private var dividerHeight: CGFloat = 16

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(subviews) { subview in
                    if subview.id != subviews.first?.id {
                        Divider()
                            .frame(height: dividerHeight)
                            .accessibilityHidden(true)
                    }
                    subview
                }
            }
        }
        .padding(ThawSpacing.capsuleInset)
        .thawGlass(.control, in: Capsule(style: .continuous))
    }
}

/// A button drawn flat for ThawActionGroup: its label, a capsule under the pointer,
/// and a darker one while pressed.
public struct ThawGroupedButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        GroupedButton(configuration: configuration)
    }

    /// How strongly the capsule under the label is filled: darker while pressed, lighter
    /// under the pointer, and nil when nothing is drawn. A disabled button shows no hover.
    static func fillOpacity(isPressed: Bool, isHovered: Bool, isEnabled: Bool) -> Double? {
        if isPressed {
            return 0.14
        }
        return isHovered && isEnabled ? 0.07 : nil
    }

    /// Short enough that the group's capsule, with its inset, is as tall as a regular glass button.
    static let height: CGFloat = 24 - 2 * ThawSpacing.capsuleInset

    private struct GroupedButton: View {
        let configuration: Configuration
        @State private var isHovered = false
        @Environment(\.isEnabled) private var isEnabled
        @ThawScaledMetric private var height = ThawGroupedButtonStyle.height

        var body: some View {
            let shape = Capsule(style: .continuous)
            configuration.label
                .font(ThawType.body)
                // Its own ink, as a glass button has: a Settings row draws its value side in grey.
                .foregroundStyle(.primary)
                .padding(.horizontal, ThawSpacing.inset)
                .frame(minHeight: height)
                .background {
                    if let opacity = ThawGroupedButtonStyle.fillOpacity(
                        isPressed: configuration.isPressed,
                        isHovered: isHovered,
                        isEnabled: isEnabled
                    ) {
                        shape.fill(.primary.opacity(opacity))
                    }
                }
                .contentShape([.interaction, .focusEffect], shape)
                .opacity(isEnabled ? 1 : ThawInk.disabledOpacity)
                .thawAnimation(ThawMotion.quick, value: isHovered, reduced: .fade)
                .thawAnimation(ThawMotion.instant, value: configuration.isPressed, reduced: .fade)
                .onHover { isHovered = $0 }
        }
    }
}

public extension ButtonStyle where Self == ThawGroupedButtonStyle {
    /// A button inside ThawActionGroup.
    static var thawGrouped: ThawGroupedButtonStyle {
        ThawGroupedButtonStyle()
    }
}

#if DEBUG
    #Preview("Action group") {
        VStack(alignment: .leading, spacing: 16) {
            ThawActionGroup {
                Button("Back") { /* Preview only. */ }
                Button("Forward") { /* Preview only. */ }
            }
            ThawActionGroup {
                Button("One") { /* Preview only. */ }
                Button("Two") { /* Preview only. */ }
                Button("Three, disabled") { /* Preview only. */ }.disabled(true)
            }
            ThawActionGroup {
                Button("Alone") { /* Preview only. */ }
            }
        }
        .buttonStyle(.thawGrouped)
        .padding()
    }
#endif
