//
//  SharedAppearanceLauncherLookTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Testing
@testable import ThawUI

/// A launcher panel follows the menu bar's look, as Floe does when it follows Thaw.
@Suite("Shared appearance launcher look")
struct SharedAppearanceLauncherLookTests {
    private typealias Fill = SharedAppearance.Fill

    private static let none = Fill(kind: "none", opacity: 1)

    private static func color(_ red: Double, _ green: Double, _ blue: Double) -> SharedAppearance.Color {
        SharedAppearance.Color(red: red, green: green, blue: blue, alpha: 1)
    }

    private static func stored(_ red: Double, _ green: Double, _ blue: Double) -> StoredColor {
        var color = StoredColor()
        (color.red, color.green, color.blue) = (red, green, blue)
        return color
    }

    private func look(
        tint: Fill = none,
        background: Fill = none,
        border: SharedAppearance.Border? = nil,
        hasShadow: Bool = false,
        over base: LauncherLook = LauncherLook()
    ) -> LauncherLook {
        SharedAppearance(colorScheme: "dark", shape: "full", hasRoundedShape: true, hasShadow: hasShadow, border: border, tint: tint, background: background)
            .launcherLook(over: base)
    }

    @Test("A plain bar leaves the launcher's own glass, with no tint, border or shadow")
    func plainBar() {
        let look = look()
        #expect(look.glass.style == .regular)
        #expect(look.tint.kind == .none)
        #expect(look.border == nil)
        #expect(!look.hasShadow)
    }

    @Test("The bar's Dynamic Glass, border and shadow carry over")
    func dynamicGlass() {
        let look = look(
            tint: Fill(kind: "glass", opacity: 1, glassStyle: "dynamic", glassIsColored: false),
            border: .init(color: nil, width: 2, style: "solid"),
            hasShadow: true
        )
        #expect(look.glass.style == .dynamic)
        #expect(look.tint.kind == .none, "a glass is not a tint")
        #expect(look.border == LauncherBorder(width: 2), "a border without a colour takes the launcher's")
        #expect(look.hasShadow)
    }

    @Test("A solid tint becomes the launcher's tint, at its opacity")
    func solidTint() {
        let look = look(tint: Fill(kind: "solid", opacity: 0.4, color: Self.color(1, 0.5, 0)))
        #expect(look.tint.kind == .solid)
        #expect(look.tint.opacity == 0.4)
        #expect(look.tint.solid.red == 1)
        #expect(look.tint.backgroundStyle != nil)
    }

    @Test("A gradient takes its outermost stops and its angle")
    func gradientTint() {
        let stops: [SharedAppearance.GradientStop] = [
            .init(color: Self.color(0, 1, 0), location: 0.5),
            .init(color: Self.color(0, 0, 1), location: 1),
            .init(color: Self.color(1, 0, 0), location: 0),
        ]
        let look = look(tint: Fill(kind: "gradient", opacity: 1, stops: stops, angle: 30))
        #expect(look.tint.kind == .gradient)
        #expect(look.tint.gradient.start.red == 1)
        #expect(look.tint.gradient.end.blue == 1)
        #expect(look.tint.gradient.angle == 30)
        #expect(self.look(tint: Fill(kind: "gradient", opacity: 1, stops: stops)).tint.gradient.angle == 90, "a payload from before angles runs leading to trailing")
    }

    @Test("An adaptive tint has no colour to copy, so the launcher keeps its own")
    func adaptiveTintIsNotCopied() {
        let look = look(tint: Fill(kind: "adaptive", opacity: 0.6))
        #expect(look.tint == LauncherTint())
    }

    @Test("A fill missing its colours is left alone", arguments: ["solid", "gradient"])
    func fillWithoutColours(kind: String) {
        let own = LauncherLook(tint: LauncherTint(kind: .gradient, opacity: 0.7))
        #expect(look(tint: Fill(kind: kind, opacity: 1), over: own).tint == own.tint)
    }

    @Test("The background is the tint when the bar has no tint of its own")
    func backgroundStandsIn() {
        let solid = Fill(kind: "solid", opacity: 0.4, color: Self.color(1, 0.5, 0))
        let gradient = Fill(kind: "gradient", opacity: 1, stops: [.init(color: Self.color(1, 0, 0), location: 0)])
        #expect(look(background: gradient).tint.kind == .gradient)
        #expect(look(tint: solid, background: gradient).tint.kind == .solid, "the tint is drawn over the background")
    }

    @Test("A coloured glass brings its colour and opacity, from the tint or the background")
    func colouredGlass() {
        let glass = Fill(kind: "glass", opacity: 0.5, color: Self.color(0.2, 0.4, 0.6), glassStyle: "liquid", glassIsColored: true)
        for look in [look(tint: glass), look(background: glass)] {
            #expect(look.glass == LauncherGlass(style: .liquid, isColored: true, color: Self.stored(0.2, 0.4, 0.6), opacity: 0.5))
        }
    }

    @Test("Without a glass in the bar the launcher's glass keeps its style and drops its colour")
    func ownGlassLosesItsColour() {
        let own = LauncherLook(glass: LauncherGlass(style: .dynamic, isColored: true))
        let glass = look(tint: Fill(kind: "glass", opacity: 1, glassStyle: "frosted"), over: own).glass
        #expect(glass.style == .dynamic, "a style the launcher does not know is not taken")
        #expect(!glass.isColored)
    }

    @Test("Opacity and components outside zero to one are clamped")
    func clamps() {
        let loud = Fill(kind: "solid", opacity: 3, color: SharedAppearance.Color(red: 2, green: -1, blue: 0.5, alpha: 1))
        let tint = look(tint: loud, border: .init(color: Self.color(1, 1, 1), width: -4, style: "solid")).tint
        #expect(tint.opacity == 1)
        #expect(tint.solid == Self.stored(1, 0, 0.5))
        #expect(look(border: .init(color: nil, width: -4, style: "solid")).border?.width == 0)
    }
}
