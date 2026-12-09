//
//  ThawInkTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI
import Testing
@testable import ThawUI

@Suite("Ink")
struct ThawInkTests {
    private func environment(_ scheme: ColorScheme, _ contrast: ColorSchemeContrast) -> EnvironmentValues {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        environment._colorSchemeContrast = contrast
        return environment
    }

    @Test("Supporting text is unchanged at standard contrast and stronger under Increase Contrast", arguments: [ColorScheme.light, .dark])
    func supportingFollowsContrast(scheme: ColorScheme) {
        let standard = environment(scheme, .standard)
        let increased = environment(scheme, .increased)
        #expect(ThawInk.supporting.resolve(in: standard) == Color.primary.opacity(0.7).resolve(in: standard))
        #expect(ThawInk.supporting.resolve(in: increased).opacity > Color.primary.opacity(0.7).resolve(in: increased).opacity)
    }
}
