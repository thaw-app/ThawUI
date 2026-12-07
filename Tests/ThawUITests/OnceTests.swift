//
//  OnceTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Testing
@testable import ThawUI

@Suite("Once")
struct OnceTests {
    @Test("The action runs the first time it is called, and never again")
    func runsOnce() {
        var runs = 0
        var once = OnceAction { runs += 1 }
        once()
        once()
        #expect(runs == 1)
    }
}
