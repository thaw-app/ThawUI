//
//  CustomTooltipTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Testing
@testable import ThawUI

@MainActor
@Suite("Custom tooltip", .serialized)
struct CustomTooltipTests {
    private typealias Screen = (frame: NSRect, visibleFrame: NSRect)

    private static let size = CGSize(width: 100, height: 20)
    private static let screen: Screen = (CGRect(x: 0, y: 0, width: 1000, height: 800), CGRect(x: 0, y: 0, width: 1000, height: 770))

    private func origin(near point: CGPoint, screens: [Screen] = [screen], preferred: NSRect? = nil) -> CGPoint? {
        CustomTooltipPanel.placementOrigin(for: Self.size, near: point, screens: screens, preferred: preferred)
    }

    @Test("A tooltip hangs centred below its point")
    func hangsBelow() {
        #expect(origin(near: CGPoint(x: 500, y: 400)) == CGPoint(x: 450, y: 362))
    }

    @Test("A tooltip near an edge stays inside the screen's visible frame")
    func staysOnScreen() {
        #expect(origin(near: CGPoint(x: 5, y: 5)) == CGPoint(x: 2, y: 2))
        #expect(origin(near: CGPoint(x: 995, y: 795)) == CGPoint(x: 898, y: 748))
    }

    @Test("A point outside every screen places nothing")
    func offScreen() {
        #expect(origin(near: CGPoint(x: -50, y: 400)) == nil)
    }

    @Test("Where screens overlap the preferred one decides, and the first one otherwise")
    func overlappingScreens() {
        let wide: Screen = (CGRect(x: 0, y: 0, width: 2000, height: 800), CGRect(x: 0, y: 0, width: 2000, height: 700))
        let point = CGPoint(x: 500, y: 795)
        #expect(origin(near: point, screens: [Self.screen, wide])?.y == 748)
        #expect(origin(near: point, screens: [Self.screen, wide], preferred: wide.frame)?.y == 678)
    }

    @Test("Only the owner that showed the tooltip, or a caller naming none, takes it down")
    func ownerDismisses() throws {
        let screen = try #require(NSScreen.screens.first)
        let panel = CustomTooltipPanel.shared
        defer { panel.dismiss() }
        let point = CGPoint(x: screen.frame.midX, y: screen.frame.midY)

        panel.show(text: "Name", near: point, in: screen, owner: "a")
        #expect(panel.isVisible)
        panel.dismiss(owner: "b")
        #expect(panel.isVisible)
        panel.dismiss(owner: "a")
        #expect(!panel.isVisible)

        panel.show(text: "Name", near: CGPoint(x: -100_000, y: -100_000), in: screen, owner: "a")
        #expect(!panel.isVisible, "a point on no screen shows nothing")
    }

    @Test("A controller with no delay shows its text under its view at once, and cancelling takes it down")
    func controller() throws {
        let screen = try #require(NSScreen.screens.first)
        let window = NSWindow(contentRect: CGRect(x: screen.frame.midX, y: screen.frame.midY, width: 40, height: 20), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let view = try #require(window.contentView)
        let controller = CustomTooltipController(text: "Tip", view: view)
        defer { controller.cancel() }

        controller.scheduleShow(delay: 0)
        #expect(CustomTooltipPanel.shared.isVisible)
        controller.cancel()
        #expect(!CustomTooltipPanel.shared.isVisible)
    }

    @Test("After the pointer leaves one view, the next tooltip shows without its delay, and a cancelled one doesn't count")
    func staysWarm() throws {
        let screen = try #require(NSScreen.screens.first)
        let window = NSWindow(contentRect: CGRect(x: screen.frame.midX, y: screen.frame.midY, width: 40, height: 20), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let view = try #require(window.contentView)
        let first = CustomTooltipController(text: "First", view: view)
        let second = CustomTooltipController(text: "Second", view: view)
        let panel = CustomTooltipPanel.shared
        defer { panel.dismiss() }

        first.scheduleShow(delay: 0)
        first.pointerLeft()
        #expect(panel.isLeaving)
        second.scheduleShow(delay: 60)
        #expect(panel.currentOwner != nil, "shown at once")
        #expect(!panel.isLeaving)
        #expect(panel.isVisible)

        second.cancel()
        #expect(!panel.isVisible)
        first.scheduleShow(delay: 60)
        #expect(!panel.isVisible, "a click cools it down")
        first.cancel()
    }

    @Test("A tooltip nobody follows is gone once it has faded, and is opaque for the next show")
    func fadesAway() async throws {
        let screen = try #require(NSScreen.screens.first)
        let panel = CustomTooltipPanel.shared
        defer { panel.dismiss() }
        panel.show(text: "Name", near: CGPoint(x: screen.frame.midX, y: screen.frame.midY), in: screen, owner: "a")
        panel.leave(owner: "b")
        #expect(!panel.isLeaving, "only its owner can leave it")
        panel.leave(owner: "a")
        while panel.isLeaving {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!panel.isVisible)
        #expect(panel.alphaValue == 1)
    }

    @Test("A tooltip slides on from a near one, centered on it, and not from a far one")
    func glideStart() {
        let old = NSRect(x: 100, y: 100, width: 40, height: 20)
        let near = NSRect(x: 130, y: 100, width: 60, height: 20)
        #expect(CustomTooltipPanel.glideStart(from: old, to: near) == NSRect(x: 90, y: 100, width: 60, height: 20))
        #expect(CustomTooltipPanel.glideStart(from: old, to: near.offsetBy(dx: 400, dy: 0)) == nil)
    }

    @Test("The tooltip's text is the view's VoiceOver help, and follows it")
    func textIsAccessibilityHelp() {
        let view = NSView()
        let controller = CustomTooltipController(text: "Opens the editor", view: view)
        #expect(view.accessibilityHelp() == "Opens the editor")
        controller.text = "Opens the inspector"
        #expect(view.accessibilityHelp() == "Opens the inspector")
    }

    @Test("A tooltip that repeats the label adds no help, and help the view's owner set is kept")
    func helpDefersToOwner() {
        let labelled = NSView()
        labelled.setAccessibilityLabel("Wi-Fi")
        _ = CustomTooltipController(text: "Wi-Fi", view: labelled)
        #expect(labelled.accessibilityHelp() == nil)

        let owned = NSView()
        let controller = CustomTooltipController(text: "Wi-Fi", view: owned)
        owned.setAccessibilityHelp("Wi-Fi isn\u{2019}t responding")
        controller.text = "Bluetooth"
        #expect(owned.accessibilityHelp() == "Wi-Fi isn\u{2019}t responding")
    }
}
