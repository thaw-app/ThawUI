//
//  ButtonFeedbackTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Testing
@testable import ThawUI

@Suite("Button feedback")
struct ButtonFeedbackTests {
    @Test("A prominent button deepens more pressed than hovered, and not at rest")
    func prominentDeepening() {
        #expect(ThawProminentButtonStyle.deepening(isPressed: true, isHovered: true) == 0.1)
        #expect(ThawProminentButtonStyle.deepening(isPressed: false, isHovered: true) == 0.05)
        #expect(ThawProminentButtonStyle.deepening(isPressed: false, isHovered: false) == 0)
    }

    @Test("A link dims while pressed, and a disabled one stays faded")
    func linkOpacity() {
        #expect(ThawLinkButtonStyle.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(ThawLinkButtonStyle.opacity(isPressed: true, isEnabled: true) == 0.6)
        #expect(ThawLinkButtonStyle.opacity(isPressed: true, isEnabled: false) == ThawInk.disabledOpacity)
    }
}
