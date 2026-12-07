//
//  PopoverAnchorTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Testing
@testable import ThawUI

@MainActor
@Suite("Popover anchor")
struct PopoverAnchorTests {
    @Test("The anchor parks one click-through point at the spot asked for, and reuses it")
    func parksAtOrigin() throws {
        let anchor = PopoverAnchor()
        defer { anchor.hide() }
        let view = try #require(anchor.view(at: CGPoint(x: 40, y: 60)))
        let window = try #require(view.window)
        #expect(window.frame == CGRect(x: 40, y: 60, width: 1, height: 1))
        #expect(window.ignoresMouseEvents)
        #expect(window.isVisible)

        #expect(anchor.view(at: CGPoint(x: 80, y: 90)) === view)
        #expect(window.frame.origin == CGPoint(x: 80, y: 90))

        anchor.hide()
        #expect(!window.isVisible)
    }

    @Test("At the top of a screen the anchor sits at its middle, just inside the visible frame")
    func topOfScreen() throws {
        let screen = try #require(NSScreen.screens.first)
        let anchor = PopoverAnchor()
        defer { anchor.hide() }
        let origin = try #require(anchor.view(atTopOf: screen)?.window?.frame.origin)
        #expect(abs(origin.x - screen.visibleFrame.midX) < 1)
        #expect(abs(origin.y - (screen.visibleFrame.maxY - 1)) < 1)
    }
}
