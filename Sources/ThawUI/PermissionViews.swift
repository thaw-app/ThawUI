//
//  PermissionViews.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.
//

import SwiftUI

// MARK: - PermissionPresentable

/// What the permission views need from an app's permission model. Checks and requests stay in the app.
@MainActor
public protocol PermissionPresentable {
    var titleText: Text { get }
    var iconName: String { get }
    var iconColor: Color { get }
    /// Whether the app needs this permission to work. Anything else carries the optional badge.
    var isRequired: Bool { get }
    var hasPermission: Bool { get }
    /// A shown system prompt went ungranted.
    var wasDeclined: Bool { get }
    var hasSettingsPane: Bool { get }
    func performRequest()
    func openSettingsPane()
}

// MARK: - PermissionStrings

public nonisolated struct PermissionStrings: Sendable {
    public var optional: LocalizedStringResource
    public var granted: LocalizedStringResource
    public var grantAccess: LocalizedStringResource
    public var openSettings: LocalizedStringResource

    public init(
        optional: LocalizedStringResource,
        granted: LocalizedStringResource,
        grantAccess: LocalizedStringResource,
        openSettings: LocalizedStringResource
    ) {
        self.optional = optional
        self.granted = granted
        self.grantAccess = grantAccess
        self.openSettings = openSettings
    }
}

// MARK: - PermissionLabel

/// A permission's icon, name, and requirement badge. Only the type scale differs: onboarding sets
/// its own so the cards read as headings, while a settings row inherits the form's.
public struct PermissionLabel: View {
    /// Where the requirement badge sits.
    public enum BadgePlacement: Sendable {
        /// Directly after the title, so the two read as one phrase.
        case adjacent
        /// At the trailing edge of the available width.
        case trailing
        /// On its own line under the title, for the card layout: in a narrow column a trailing badge
        /// leaves a long gap after the name, and an adjacent one crowds a heading that already wraps.
        case below
    }

    private let permission: any PermissionPresentable
    private let strings: PermissionStrings

    /// The title's font, or nil to inherit from the surrounding view.
    private let titleFont: ThawFont?

    private let badgePlacement: BadgePlacement
    @ThawScaledMetric private var iconBox = ListStyle.iconBox

    public init(
        permission: any PermissionPresentable,
        strings: PermissionStrings,
        titleFont: ThawFont? = nil,
        badgePlacement: BadgePlacement = .adjacent
    ) {
        self.permission = permission
        self.strings = strings
        self.titleFont = titleFont
        self.badgePlacement = badgePlacement
    }

    public var body: some View {
        HStack(alignment: badgePlacement == .below ? .top : .center, spacing: ThawSpacing.base) {
            // In the sidebar's box, so every permission's title starts in the same place.
            Image(systemName: permission.iconName)
                .font(ListStyle.symbolFont)
                .foregroundStyle(permission.iconColor)
                .frame(width: iconBox, height: iconBox)

            if badgePlacement == .below {
                VStack(alignment: .leading, spacing: ThawSpacing.tight) {
                    title
                    badge
                }
            } else {
                title

                if badgePlacement == .trailing {
                    Spacer()
                }

                badge
            }
        }
    }

    private var title: some View {
        permission.titleText
            .font(optional: titleFont)
    }

    @ViewBuilder
    private var badge: some View {
        if !permission.isRequired {
            ThawBadge(strings.optional)
        }
    }
}

// MARK: - PermissionStatusControl

/// A permission's state and the one control that changes it. Granted isn't a disabled button: one that
/// cannot be pressed still reads as something to press, and here there is nothing left to do.
public struct PermissionStatusControl: View {
    /// How much room the control should take.
    public enum Layout: Sendable {
        /// Sits at the trailing edge of a settings row at the form's own scale.
        case inline
        /// Fills its container as a card's call to action.
        case filled
    }

    private let permission: any PermissionPresentable
    private let strings: PermissionStrings
    private let layout: Layout
    @ThawScaledMetric private var filledHeight: CGFloat = 30

    public init(
        permission: any PermissionPresentable,
        strings: PermissionStrings,
        layout: Layout = .inline
    ) {
        self.permission = permission
        self.strings = strings
        self.layout = layout
    }

    public var body: some View {
        switch layout {
        case .inline:
            if permission.hasPermission {
                Label {
                    Text(strings.granted)
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                }
                .foregroundStyle(.green)
                .labelStyle(.titleAndIcon)
            } else {
                Button(requestTitle, action: request)
            }
        case .filled:
            // One view in both states, so the symbol can swap in place when access is granted.
            let granted = permission.hasPermission
            Button(action: request) {
                Label {
                    Text(granted ? strings.granted : requestTitle)
                } icon: {
                    Image(systemName: Self.symbolName(granted: granted))
                        .contentTransition(.symbolEffect(.replace))
                }
                .font(ThawType.detail.weight(granted ? .medium : .semibold))
                .foregroundStyle(granted ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                .frame(maxWidth: .infinity)
                .frame(height: filledHeight)
            }
            .buttonStyle(.glass)
            .allowsHitTesting(!granted)
            .accessibilityAddTraits(granted ? .isStaticText : [])
        }
    }

    /// The card's symbol: an empty circle that fills with a checkmark once access is granted.
    static func symbolName(granted: Bool) -> String {
        granted ? "checkmark.circle.fill" : "circle"
    }

    /// After a declined prompt macOS will not ask again, so the control leads to System Settings.
    private var offersSettings: Bool {
        permission.wasDeclined && permission.hasSettingsPane
    }

    var requestTitle: LocalizedStringResource {
        offersSettings ? strings.openSettings : strings.grantAccess
    }

    func request() {
        if offersSettings {
            permission.openSettingsPane()
        } else {
            permission.performRequest()
        }
    }
}

#if DEBUG
    private struct SamplePermission: PermissionPresentable {
        var titleText: Text
        var iconName: String
        var iconColor: Color
        var isRequired: Bool
        var hasPermission: Bool
        var wasDeclined = false
        var hasSettingsPane = true

        // The sample does nothing: the preview must not ask the system for anything.
        func performRequest() { /* Preview only. */ }
        func openSettingsPane() { /* Preview only. */ }
    }

    private enum PermissionPreviewData {
        static let strings = PermissionStrings(
            optional: "Optional",
            granted: "Granted",
            grantAccess: "Grant access",
            openSettings: "Open Settings"
        )

        static let samples = [
            SamplePermission(
                titleText: Text("Accessibility"),
                iconName: "accessibility",
                iconColor: .blue,
                isRequired: true,
                hasPermission: false
            ),
            SamplePermission(
                titleText: Text("Screen recording"),
                iconName: "record.circle",
                iconColor: .red,
                isRequired: false,
                hasPermission: true
            ),
            SamplePermission(
                titleText: Text("Notifications"),
                iconName: "bell.badge",
                iconColor: .orange,
                isRequired: false,
                hasPermission: false,
                wasDeclined: true
            ),
        ]
    }

    #Preview("Permission rows") {
        Form {
            ForEach(Array(PermissionPreviewData.samples.enumerated()), id: \.offset) { _, permission in
                LabeledContent {
                    PermissionStatusControl(permission: permission, strings: PermissionPreviewData.strings)
                } label: {
                    PermissionLabel(
                        permission: permission,
                        strings: PermissionPreviewData.strings,
                        badgePlacement: .trailing
                    )
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 260)
    }

    #Preview("Permission cards") {
        HStack(alignment: .top, spacing: ThawSpacing.inset) {
            ForEach(Array(PermissionPreviewData.samples.enumerated()), id: \.offset) { _, permission in
                VStack(alignment: .leading, spacing: ThawSpacing.inset) {
                    PermissionLabel(
                        permission: permission,
                        strings: PermissionPreviewData.strings,
                        titleFont: ThawType.heading,
                        badgePlacement: .below
                    )
                    PermissionStatusControl(
                        permission: permission,
                        strings: PermissionPreviewData.strings,
                        layout: .filled
                    )
                }
                .padding(ThawSpacing.inset)
                .onboardingCard()
            }
        }
        .padding()
        .frame(width: 640)
    }
#endif
