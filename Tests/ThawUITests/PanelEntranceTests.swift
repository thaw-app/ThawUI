//
//  PanelEntranceTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Testing
@testable import ThawUI

/// How a panel appears: a short drop out of the menu bar, or a fade under Reduce Motion.
@MainActor
@Suite("Panel entrance")
struct PanelEntranceTests {
    @Test("The entrance is brief, and shorter still under Reduce Motion")
    func durations() {
        #expect(PanelEntrance.duration(reduceMotion: false) == 0.16)
        #expect(PanelEntrance.duration(reduceMotion: true) == 0.1)
    }

    @Test("The start pose sits above the rest pose and is scaled about the top center")
    func startTransformDropsFromTheMenuBar() {
        let size = CGSize(width: 200, height: 40)
        let start = PanelEntrance.startTransform(size: size)
        func apply(_ point: CGPoint) -> CGPoint {
            CGPoint(x: point.x * start.m11 + point.y * start.m21 + start.m41, y: point.x * start.m12 + point.y * start.m22 + start.m42)
        }
        let topCenter = apply(CGPoint(x: 100, y: 40))
        #expect(abs(topCenter.x - 100) < 0.001, "the top center stays centered")
        #expect(abs(topCenter.y - 46) < 0.001, "and starts 6 pt toward the menu bar")
        #expect(abs(start.m11 - 0.97) < 0.001)
    }

    @Test("A clicked panel grows from the click, held inside the panel's own width", arguments: [(30.0, 30.0), (-50, 0), (900, 200)])
    func growsFromTheClick(anchor: CGFloat, fixed: CGFloat) {
        let start = PanelEntrance.startTransform(size: CGSize(width: 200, height: 40), anchorX: anchor)
        #expect(start.m11 < 0.97, "more growth than from the center, so the origin shows")
        #expect(abs(fixed * start.m11 + start.m41 - fixed) < 0.001)
        #expect(abs(40 * start.m22 + start.m42 - 46) < 0.001)
    }

    @Test("Dismissing mid-entrance leaves the panel opaque with no animation left")
    func dismissResetsThePanel() {
        let panel = NSPanel(contentRect: CGRect(x: 0, y: 0, width: 50, height: 20), styleMask: .borderless, backing: .buffered, defer: true)
        panel.contentView?.wantsLayer = true
        panel.alphaValue = 0.3
        panel.contentView?.layer?.add(CABasicAnimation(keyPath: "transform"), forKey: PanelEntrance.animationKey)
        PanelEntrance.dismiss(panel)
        #expect(panel.alphaValue == 1)
        #expect(panel.contentView?.layer?.animation(forKey: PanelEntrance.animationKey) == nil)
        #expect(!panel.isVisible)
    }

    @Test("Presenting fades the panel in with the drop, and a reopen while visible doesn't restart the drop")
    func presentPlaysOnce() throws {
        let panel = NSPanel(contentRect: CGRect(x: -20000, y: -20000, width: 50, height: 20), styleMask: .borderless, backing: .buffered, defer: false)
        defer { PanelEntrance.dismiss(panel) }
        PanelEntrance.present(panel, reduceMotion: false)
        #expect(panel.isVisible)
        let layer = try #require(panel.contentView?.layer)
        #expect(layer.animation(forKey: PanelEntrance.animationKey) != nil)
        layer.removeAnimation(forKey: PanelEntrance.animationKey)
        PanelEntrance.present(panel, reduceMotion: false)
        #expect(layer.animation(forKey: PanelEntrance.animationKey) == nil, "already visible, so no second drop")

        let calm = NSPanel(contentRect: CGRect(x: -20000, y: -20000, width: 50, height: 20), styleMask: .borderless, backing: .buffered, defer: false)
        defer { PanelEntrance.dismiss(calm) }
        PanelEntrance.present(calm, reduceMotion: true)
        #expect(calm.contentView?.layer?.animation(forKey: PanelEntrance.animationKey) == nil)
    }

    @Test("The content's animation starts at the drop and ends at rest, with no movement under Reduce Motion")
    func contentAnimation() {
        let moving = PanelEntrance.contentAnimation(size: CGSize(width: 200, height: 40), reduceMotion: false)
        #expect(moving?.keyPath == "transform")
        let end = (moving?.toValue as? NSValue)?.caTransform3DValue
        #expect(end.map(CATransform3DIsIdentity) == true)
        #expect(PanelEntrance.contentAnimation(size: CGSize(width: 200, height: 40), reduceMotion: true) == nil)
    }
}
