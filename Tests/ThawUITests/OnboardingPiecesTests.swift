//
//  OnboardingPiecesTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

@MainActor
@Suite("Onboarding pieces")
struct OnboardingPiecesTests {
    private static func fittingSize(_ view: some View) -> CGSize {
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: host.fittingSize)
        host.layoutSubtreeIfNeeded()
        if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: bitmap)
        }
        return host.fittingSize
    }

    @Test("A card draws on either surface at its content's size", arguments: [OnboardingCardSurface.flat, .glass])
    func card(surface: OnboardingCardSurface) {
        let content = Text(verbatim: "Accessibility").frame(width: 240, height: 60)
        #expect(Self.fittingSize(content.onboardingCard(surface)) == CGSize(width: 240, height: 60))
    }

    @Test("A header shows its title above its message")
    func header() {
        let titleOnly = Self.fittingSize(Text(verbatim: "Welcome").font(ThawType.display))
        let header = Self.fittingSize(OnboardingHeader(title: Text(verbatim: "Welcome"), message: Text(verbatim: "Glad you came")))
        #expect(header.height > titleOnly.height)
    }

    @Test("A step animation leaves the view's size alone")
    func stepAnimation() {
        let view = Text(verbatim: "Step").frame(width: 80, height: 20)
        #expect(Self.fittingSize(view.onboardingStepAnimation(value: 1)) == CGSize(width: 80, height: 20))
    }

    @Test("The background is a behind-window blend")
    func background() {
        let host = NSHostingView(rootView: VisualEffectBackground().frame(width: 40, height: 40))
        host.frame = CGRect(x: 0, y: 0, width: 40, height: 40)
        host.layoutSubtreeIfNeeded()
        func effects(in view: NSView) -> [NSVisualEffectView] {
            view.subviews.flatMap { subview in
                (subview as? NSVisualEffectView).map { [$0] } ?? effects(in: subview)
            }
        }
        let effect = effects(in: host).first
        #expect(effect?.blendingMode == .behindWindow)
        #expect(effect?.material == .hudWindow)
    }

    @Test("The background clears the window it joins, whenever it joins")
    func backgroundClearsWindow() {
        let host = NSHostingView(rootView: VisualEffectBackground().frame(width: 40, height: 40))
        host.frame = CGRect(x: 0, y: 0, width: 40, height: 40)
        host.layoutSubtreeIfNeeded()
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        #expect(window.isOpaque)
        window.contentView = host
        #expect(!window.isOpaque)
        #expect(window.backgroundColor == .clear)
    }
}
