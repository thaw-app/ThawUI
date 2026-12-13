//
//  ThawTextSizeTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

@MainActor
@Suite("Text size")
struct ThawTextSizeTests {
    private static func size(_ view: some View) -> CGSize {
        NSHostingView(rootView: view.fixedSize()).fittingSize
    }

    private static func sizes(_ view: some View) -> [CGSize] {
        ThawTextSize.allCases.map { size(view.thawTextSize($0)) }
    }

    @Test("Body text is 12, 13, 15 and 17 points")
    func bodySizes() {
        #expect(ThawTextSize.allCases.map { $0.scaled(13) } == [12, 13, 15, 17])
    }

    @Test("The default size leaves fonts and lengths exactly as they are")
    func defaultIsIdentity() {
        #expect(ThawType.body.resolved(.default) == ThawType.body.base)
        #expect(ThawType.heading.resolved(.default) == ThawType.heading.base)
        #expect(ThawTextSize.default.scaled(13.3) == 13.3)
    }

    @Test("A length scales to whole points")
    func wholePoints() {
        #expect(ThawTextSize.extraLarge.scaled(13.3) == 17)
        #expect(ThawTextSize.small.scaled(24) == 22)
    }

    @Test(
        "A ThawType font draws larger at each step",
        arguments: [ThawType.micro, ThawType.caption, ThawType.body, ThawType.heading.monospacedDigit(), ThawType.display]
    )
    func tokenGrows(font: ThawFont) {
        let heights = Self.sizes(Text(verbatim: "Hidden items").font(font)).map(\.height)
        #expect(heights == heights.sorted())
        #expect(Set(heights).count == heights.count)
    }

    @Test("Text with no font of its own follows the size, and text with a system font keeps it")
    func inheritedAndFixedFonts() {
        let inherited = Self.sizes(Text(verbatim: "Hidden items")).map(\.width)
        #expect(Set(inherited).count == inherited.count)
        #expect(inherited == inherited.sorted())
        #expect(Set(Self.sizes(Text(verbatim: "Hidden items").font(.callout))).count == 1)
    }

    @Test("A ThawType font set on a container reaches the text inside at the container's size")
    func containerFont() {
        let text = Text(verbatim: "Hidden items")
        let contained = VStack { text }.font(ThawType.heading).thawTextSize(.large)
        #expect(Self.size(contained) == Self.size(text.font(ThawType.heading).thawTextSize(.large)))
        #expect(Self.size(contained) != Self.size(text.font(ThawType.heading)))
    }

    @Test("A scaled metric follows the size it is drawn at")
    func scaledMetric() {
        struct Box: View {
            @ThawScaledMetric var side: CGFloat = 20

            var body: some View {
                Color.clear.frame(width: side, height: side)
            }
        }
        #expect(Self.sizes(Box()).map(\.width) == [18, 20, 23, 26])
    }

    @Test("Controls step one size up for large text, and stay put otherwise")
    func controlSizes() {
        #expect(ThawTextSize.allCases.map { $0.controlSize(from: .regular) } == [.regular, .regular, .large, .large])
        #expect(ThawTextSize.extraLarge.controlSize(from: .extraLarge) == .extraLarge)
    }

    @Test("A window follows the stored size as it changes, and an unknown value draws the default")
    func followsStoredSize() async throws {
        let suite = "ThawTextSizeTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("huge", forKey: ThawTextSize.defaultsKey)

        let text = Text(verbatim: "Hidden items").fixedSize()
        let render = OffscreenRender(text.thawTextSize().defaultAppStorage(defaults), size: CGSize(width: 300, height: 100))
        let width = { render.host.fittingSize.width }
        #expect(width() == Self.size(text).width)

        defaults.set(ThawTextSize.extraLarge.rawValue, forKey: ThawTextSize.defaultsKey)
        #expect(await render.settle { width() == Self.size(text.thawTextSize(.extraLarge)).width })
    }
}
