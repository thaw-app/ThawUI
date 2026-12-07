//
//  SharedAppearanceTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import CoreGraphics
import Foundation
import Testing
@testable import ThawUI

@Suite("Shared appearance payload")
struct SharedAppearanceTests {
    private typealias Fill = SharedAppearance.Fill

    private static let red = SharedAppearance.Color(red: 1, green: 0, blue: 0, alpha: 1)
    private static let black = SharedAppearance.Color(red: 0, green: 0, blue: 0, alpha: 1)

    /// The example in Thaw's docs/URI_SCHEMES.md, as it stands.
    private static let documented = """
    {"version":1,"colorScheme":"dark","shape":"full","hasRoundedShape":true,"hasShadow":true,
     "border":{"color":{"red":0,"green":0,"blue":0,"alpha":1},"width":1,"style":"solid"},
     "tint":{"kind":"solid","opacity":0.2,"color":{"red":0,"green":0,"blue":0,"alpha":1}},
     "background":{"kind":"none","opacity":1}}
    """

    private func shared(
        border: SharedAppearance.Border? = nil,
        tint: Fill = Fill(kind: "none", opacity: 1),
        background: Fill = Fill(kind: "none", opacity: 1)
    ) -> SharedAppearance {
        SharedAppearance(colorScheme: "dark", shape: "notch", hasRoundedShape: true, hasShadow: true, border: border, tint: tint, background: background)
    }

    private func json(_ appearance: SharedAppearance) throws -> [String: Any] {
        let data = try JSONEncoder().encode(appearance)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func keys(_ value: Any?) -> Set<String> {
        Set((value as? [String: Any] ?? [:]).keys)
    }

    @Test("The payload names its version, scheme and shape")
    func carriesVersionSchemeAndShape() throws {
        let object = try json(shared())
        #expect(object["version"] as? Int == SharedAppearance.currentVersion)
        #expect(object["colorScheme"] as? String == "dark")
        #expect(object["shape"] as? String == "notch")
        #expect(object["hasRoundedShape"] as? Bool == true)
    }

    @Test("The encoded keys and the notification name are the ones shipped builds read")
    func encodedKeys() throws {
        let gradient = Fill(kind: "gradient", opacity: 1, stops: [.init(color: Self.red, location: 0)], angle: 90)
        let glass = Fill(kind: "glass", opacity: 0.5, color: Self.red, glassStyle: "liquid", glassIsColored: true)
        let object = try json(shared(border: .init(color: Self.red, width: 1, style: "solid"), tint: gradient, background: glass))
        #expect(keys(object) == ["version", "colorScheme", "shape", "hasRoundedShape", "hasShadow", "border", "tint", "background"])
        let border = object["border"] as? [String: Any]
        #expect(keys(border) == ["color", "width", "style"])
        #expect(keys(border?["color"]) == ["red", "green", "blue", "alpha"])
        let tint = object["tint"] as? [String: Any]
        #expect(keys(tint) == ["kind", "opacity", "stops", "angle"])
        #expect(keys((tint?["stops"] as? [Any])?.first) == ["color", "location"])
        #expect(keys(object["background"]) == ["kind", "opacity", "color", "glassStyle", "glassIsColored"])
        #expect(SharedAppearance.didChangeNotification.rawValue == "com.stonerl.Thaw.appearanceDidChange")
    }

    @Test("A border that is off and a fill's unset fields are left out")
    func borderIsOmittedWhenOff() throws {
        let object = try json(shared())
        #expect(object["border"] == nil)
        #expect(keys(object["tint"]) == ["kind", "opacity"])
    }

    @Test("The documented payload decodes, and encodes back to the same value")
    func decodes() throws {
        let appearance = try JSONDecoder().decode(SharedAppearance.self, from: Data(Self.documented.utf8))
        #expect(appearance == SharedAppearance(
            colorScheme: "dark",
            shape: "full",
            hasRoundedShape: true,
            hasShadow: true,
            border: .init(color: Self.black, width: 1, style: "solid"),
            tint: Fill(kind: "solid", opacity: 0.2, color: Self.black),
            background: Fill(kind: "none", opacity: 1)
        ))
        #expect(try JSONDecoder().decode(SharedAppearance.self, from: JSONEncoder().encode(appearance)) == appearance)
    }

    @Test("A color carries its components in sRGB")
    func colorFromCGColor() {
        let color = SharedAppearance.Color(CGColor(srgbRed: 1, green: 0.5, blue: 0, alpha: 0.25))
        #expect(color == SharedAppearance.Color(red: 1, green: 0.5, blue: 0, alpha: 0.25))
    }
}
