//
//  ThawAnnouncementTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Testing
@testable import ThawUI

@MainActor
@Suite("Announcements", .serialized)
struct ThawAnnouncementTests {
    /// Runs body with VoiceOver reported on or off and returns what reached VoiceOver.
    private func delivered(voiceOver: Bool, _ body: () -> Void) -> [String] {
        let (running, deliver) = (ThawAnnouncement.isVoiceOverRunning, ThawAnnouncement.deliver)
        defer { (ThawAnnouncement.isVoiceOverRunning, ThawAnnouncement.deliver) = (running, deliver) }
        var spoken: [String] = []
        ThawAnnouncement.isVoiceOverRunning = { voiceOver }
        ThawAnnouncement.deliver = { text, priority in spoken.append("\(priority.rawValue): \(text)") }
        body()
        return spoken
    }

    @Test("Nothing is posted while VoiceOver is off, or for empty text")
    func quietWithoutVoiceOver() {
        #expect(delivered(voiceOver: false) { ThawAnnouncement.post("Moved") }.isEmpty)
        #expect(delivered(voiceOver: true) { ThawAnnouncement.post("") }.isEmpty)
    }

    @Test("With VoiceOver on, text goes out at medium priority unless asked otherwise, and the HUD's at high")
    func priorities() {
        let spoken = delivered(voiceOver: true) {
            ThawAnnouncement.post("Saved")
            ThawHUD.announce("Moved")
        }
        #expect(spoken == [
            "\(NSAccessibilityPriorityLevel.medium.rawValue): Saved",
            "\(NSAccessibilityPriorityLevel.high.rawValue): Moved",
        ])
    }
}
