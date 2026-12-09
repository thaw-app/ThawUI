//
//  ThawAnnouncement.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit

/// Speaks a change VoiceOver can't see on its own, such as a highlight that only moves visually.
@MainActor
public enum ThawAnnouncement {
    /// Asks VoiceOver to read text. Nothing is posted while VoiceOver is off, or for empty text. High priority
    /// interrupts what VoiceOver is saying, for a result that replaces it; medium waits its turn.
    public static func post(_ text: String, priority: NSAccessibilityPriorityLevel = .medium) {
        guard !text.isEmpty, isVoiceOverRunning() else { return }
        deliver(text, priority)
    }

    /// Tests replace this and deliver.
    static var isVoiceOverRunning: () -> Bool = { NSWorkspace.shared.isVoiceOverEnabled }

    static var deliver: (String, NSAccessibilityPriorityLevel) -> Void = { text, priority in
        NSAccessibility.post(
            element: NSApplication.shared,
            notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: priority.rawValue]
        )
    }
}
