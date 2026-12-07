//
//  GrantedBounceTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

/// A granted permission's checkmark appeared without any sign that something had just happened.
@MainActor
@Suite("Granted bounce")
struct GrantedBounceTests {
    @Test("The checkmark bounces only for a grant made while it is shown, and never under Reduce Motion", arguments: [false, true])
    func bouncesOnlyForAFreshGrant(reduceMotion: Bool) {
        #expect(GrantedBounce.bounces(justGranted: true, reduceMotion: reduceMotion) == !reduceMotion)
        #expect(!GrantedBounce.bounces(justGranted: false, reduceMotion: reduceMotion))
    }

    @Test("Content keeps its size with the bounce applied")
    func keepsLayout() {
        let plain = NSHostingView(rootView: Image(systemName: "checkmark.circle.fill"))
        let bounced = NSHostingView(rootView: Image(systemName: "checkmark.circle.fill").modifier(GrantedBounce(justGranted: true)))
        #expect(plain.fittingSize == bounced.fittingSize)
    }
}
