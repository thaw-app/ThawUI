//
//  NSMenuItemSymbolsTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Testing
@testable import ThawUI

@MainActor
@Suite("Menu item symbols")
struct NSMenuItemSymbolsTests {
    @Test("A symbol is assigned only when it is asked to be visible")
    func assignsOnlyVisibleSymbols() {
        let item = NSMenuItem()
        item.setSymbolImage(systemName: "gear", accessibilityDescription: "Settings", preferredVisibility: .visible)
        #expect(item.image?.accessibilityDescription == "Settings")
        item.setSymbolImage(systemName: "gear", accessibilityDescription: nil)
        #expect(item.image == nil)
        item.setSymbolImage(systemName: "gear", accessibilityDescription: nil, preferredVisibility: .hidden)
        #expect(item.image == nil)
    }

    @Test("The preference reaches AppKit where AppKit has one")
    func preferenceReachesAppKit() {
        let item = NSMenuItem()
        guard item.responds(to: NSSelectorFromString("preferredImageVisibility")) else { return }
        item.setSymbolImage(systemName: "gear", accessibilityDescription: nil, preferredVisibility: .visible)
        #expect(item.value(forKey: "preferredImageVisibility") as? Int == 1)
        item.setSymbolImage(systemName: "gear", accessibilityDescription: nil, preferredVisibility: .hidden)
        #expect(item.value(forKey: "preferredImageVisibility") as? Int == 2)
        item.setSymbolImage(systemName: "gear", accessibilityDescription: nil)
        #expect(item.value(forKey: "preferredImageVisibility") as? Int == 0)
    }
}
