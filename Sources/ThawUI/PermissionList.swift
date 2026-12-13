//
//  PermissionList.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

// MARK: - PermissionRowPresentable

/// What a permission list's row needs on top of PermissionPresentable: where a request stands, and the line under the title.
@MainActor
public protocol PermissionRowPresentable: PermissionPresentable {
    /// A prompt or file panel is up, so the row shows it as waiting.
    var awaitingPromptAnswer: Bool { get }
    /// A declined prompt sent the person to System Settings, so the row keeps waiting beside its control.
    var waitsAfterDecline: Bool { get }
    /// After a declined file panel the request control opens System Settings, so the row keeps the panel too.
    var offersChoosingFileAgain: Bool { get }
    /// The line under the row's title. grantedWhileShown is true once the permission is granted while its row is on screen.
    func rowSubtitle(grantedWhileShown: Bool) -> Text
}

// MARK: - PermissionListStrings

public nonisolated struct PermissionListStrings: Sendable {
    /// The words of each row's status control.
    public var status: PermissionStrings
    /// What VoiceOver reads for the spinner beside a control that leads to System Settings.
    public var waitingForAccess: LocalizedStringResource
    public var chooseFile: LocalizedStringResource
    /// Beside the spinner while a prompt or file panel is up.
    public var waiting: LocalizedStringResource

    public init(
        status: PermissionStrings,
        waitingForAccess: LocalizedStringResource,
        chooseFile: LocalizedStringResource,
        waiting: LocalizedStringResource
    ) {
        self.status = status
        self.waitingForAccess = waitingForAccess
        self.chooseFile = chooseFile
        self.waiting = waiting
    }
}

// MARK: - PermissionList

/// Permissions as rows in one rounded group, as a grouped form draws them.
public struct PermissionList<Permission: PermissionRowPresentable & Identifiable>: View {
    private let permissions: [Permission]
    private let strings: PermissionListStrings
    @ThawScaledMetric private var iconColumn = PermissionRow<Permission>.iconColumn

    public init(permissions: [Permission], strings: PermissionListStrings) {
        self.permissions = permissions
        self.strings = strings
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(permissions.enumerated()), id: \.element.id) { index, permission in
                if index > 0 {
                    Divider()
                        .padding(.leading, ThawSpacing.inset + iconColumn + ThawSpacing.inset)
                }
                PermissionRow(permission: permission, strings: strings)
            }
        }
        .onboardingCard()
    }
}

// MARK: - PermissionRow

/// A permission's name, what it is for, and its Grant Access button or granted mark.
public struct PermissionRow<Permission: PermissionRowPresentable>: View {
    private let permission: Permission
    private let strings: PermissionListStrings

    /// True once the permission is granted while this row is on screen, so the mark bounces only then.
    @State private var grantedWhileShown = false
    @ThawScaledMetric private var iconColumn = Self.iconColumn

    /// The width the permissions' icons share at the default text size.
    static var iconColumn: CGFloat {
        24
    }

    public init(permission: Permission, strings: PermissionListStrings) {
        self.permission = permission
        self.strings = strings
    }

    public var body: some View {
        HStack(spacing: ThawSpacing.inset) {
            Image(systemName: permission.iconName)
                .font(ThawType.sidebarSymbol)
                .foregroundStyle(permission.iconColor)
                .frame(width: iconColumn)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: ThawSpacing.hairline) {
                permission.titleText
                    .font(ThawType.label)
                permission.rowSubtitle(grantedWhileShown: grantedWhileShown)
                    .font(ThawType.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if permission.waitsAfterDecline {
                ProgressView()
                    .thawControlSize(.small)
                    .accessibilityLabel(Text(strings.waitingForAccess))
                    .transition(.opacity)
            }

            VStack(alignment: .trailing, spacing: ThawSpacing.compact) {
                if permission.offersChoosingFileAgain {
                    Button(strings.chooseFile, action: permission.performRequest)
                        .transition(.opacity)
                }
                control
            }
            .buttonStyle(.settingsGlass)
            .fixedSize()
        }
        .padding(.horizontal, ThawSpacing.inset)
        .padding(.vertical, ThawSpacing.row)
        .accessibilityElement(children: .contain)
        .thawAnimation(ThawMotion.settle, value: permission.awaitingPromptAnswer)
        .thawAnimation(ThawMotion.settle, value: permission.offersChoosingFileAgain)
        .thawAnimation(ThawMotion.settle, value: permission.waitsAfterDecline)
        .thawAnimation(ThawMotion.settle, value: permission.hasPermission)
        .onChange(of: permission.hasPermission) { _, granted in
            grantedWhileShown = granted
        }
    }

    /// Hidden rather than removed while waiting, so the row keeps its width and the granted bounce still fires.
    private var control: some View {
        let waiting = permission.awaitingPromptAnswer
        return PermissionStatusControl(permission: permission, strings: strings.status)
            .modifier(GrantedBounce(justGranted: grantedWhileShown))
            .opacity(waiting ? 0 : 1)
            .allowsHitTesting(!waiting)
            .accessibilityHidden(waiting)
            .overlay(alignment: .trailing) {
                if waiting {
                    HStack(spacing: ThawSpacing.compact) {
                        ProgressView()
                            .thawControlSize(.small)
                        Text(strings.waiting)
                            .font(ThawType.caption)
                            .foregroundStyle(.secondary)
                    }
                    .fixedSize()
                    .accessibilityElement(children: .combine)
                    .transition(.opacity)
                }
            }
    }
}

#if DEBUG
    @Observable
    private final class SampleRowPermission: PermissionRowPresentable, Identifiable {
        let titleText: Text
        let iconName: String
        let iconColor: Color
        let summary: Text
        var isRequired = true
        var hasPermission = false
        var wasDeclined = false
        var hasSettingsPane = true
        var awaitingPromptAnswer = false
        var waitsAfterDecline = false
        var offersChoosingFileAgain = false

        init(_ title: String, icon: String, color: Color, summary: String) {
            self.titleText = Text(title)
            self.iconName = icon
            self.iconColor = color
            self.summary = Text(summary)
        }

        func rowSubtitle(grantedWhileShown _: Bool) -> Text {
            summary
        }

        /// Grants at once, so the preview shows the bounce without asking the system for anything.
        func performRequest() {
            hasPermission = true
        }

        func openSettingsPane() { /* Preview only. */ }
    }

    private enum PermissionListPreviewData {
        static let strings = PermissionListStrings(
            status: PermissionStrings(
                optional: "Optional",
                granted: "Granted",
                grantAccess: "Grant Access",
                openSettings: "Open System Settings"
            ),
            waitingForAccess: "Waiting for access",
            chooseFile: "Choose File…",
            waiting: "Waiting…"
        )

        @MainActor
        static func samples() -> [SampleRowPermission] {
            let accessibility = SampleRowPermission("Accessibility", icon: "accessibility", color: .blue, summary: "Lets the app read what is on screen.")
            let layout = SampleRowPermission("Saved Layout", icon: "doc", color: .purple, summary: "Turn the app on in Privacy & Security.")
            layout.wasDeclined = true
            layout.offersChoosingFileAgain = true
            let recording = SampleRowPermission("Screen Recording", icon: "record.circle", color: .red, summary: "Shows live previews. Sample text for the preview.")
            recording.awaitingPromptAnswer = true
            let calendar = SampleRowPermission("Calendar", icon: "calendar", color: .orange, summary: "Your next events in the search.")
            calendar.wasDeclined = true
            calendar.waitsAfterDecline = true
            return [accessibility, layout, recording, calendar]
        }
    }

    #Preview("Permission list") {
        PermissionList(permissions: PermissionListPreviewData.samples(), strings: PermissionListPreviewData.strings)
            .padding()
            .frame(width: 560)
            .background(VisualEffectBackground())
    }

    #Preview("Permission row, granted") {
        let permission = PermissionListPreviewData.samples()[0]
        permission.hasPermission = true
        return PermissionRow(permission: permission, strings: PermissionListPreviewData.strings)
            .onboardingCard()
            .padding()
            .frame(width: 560)
    }
#endif
