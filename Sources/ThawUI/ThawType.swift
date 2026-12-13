//
//  ThawType.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Shared typography tokens: the system typeface, differentiated by weight. Numbers a user might compare use
/// metric so digits don't jitter. Each token is a text style at the default text size, and .font(_:) scales it
/// to the window's ThawTextSize: macOS draws text styles at one size whatever the system's text settings.
public enum ThawType {
    /// Pane titles. .title2 (17pt) because .title (22pt) reads too heavy and out of proportion with heading.
    public static let display = ThawFont(.system(.title2, weight: .semibold))

    /// Section headers inside a pane. .headline is already semibold at 13pt; the weight is only spelled out.
    public static let heading = ThawFont(.system(.headline, weight: .semibold))

    /// Same as SwiftUI's default body, so call sites can express intent.
    public static let body = ThawFont(.body)

    /// Row labels and links that want more presence than body copy. Only the weight differs.
    public static let label = ThawFont(.system(.body, weight: .medium))

    /// Detail copy one step under body. .callout, 12pt at the default size; call sites add their own weight.
    public static let detail = ThawFont(.system(.callout))

    /// A small label over a value, or a line under a heading. .subheadline, 11pt at the default size.
    public static let sublabel = ThawFont(.subheadline)

    /// A standing note under a control, between detail and caption.
    public static let footnote = ThawFont(.footnote)

    /// Annotations under controls (showSettingDescriptions copy).
    public static let caption = ThawFont(.caption)

    /// The smallest legible size: chevrons, badge text. The same 10pt as caption on macOS, kept apart so
    /// the two can be told apart at call sites.
    public static let micro = ThawFont(.caption2)

    /// An SF Symbol beside text or in a fixed button slot. .body matches the label next to it and grows
    /// with it; call sites keep their weight and imageScale.
    public static let symbol = ThawFont(.system(.body))

    /// A sidebar row's icon. .title3 is 15pt at the default size and grows with the row's title.
    public static let sidebarSymbol = ThawFont(.system(.title3))

    /// A large SF Symbol above an empty state's message. .title (22pt); .title2 (17pt) would lose
    /// the "this is a placeholder, not a row" reading.
    public static let symbolLarge = ThawFont(.system(.title))

    /// A reading page's title, and the app's name on the About pane. .largeTitle, the biggest macOS text style (26pt).
    public static let hero = ThawFont(.system(.largeTitle, weight: .semibold))

    /// Numeric readouts: counts, intervals, percentages. Monospaced digits keep changing values stable.
    public static let metric = ThawFont(.system(.callout, weight: .medium).monospacedDigit())
}

/// A font that follows the text size: drawn as given at the default size and scaled at the others.
/// .font(_:) resolves it against the environment; resolved(_:) is for a place that takes a Font, such as
/// an attributed string or a Text that has to stay a Text.
public struct ThawFont: Hashable, Sendable {
    /// The font at the default text size.
    public let base: Font

    /// Any font, such as .callout or .system(size: 11), made to follow the text size.
    public init(_ base: Font) {
        self.base = base
    }

    /// The font at a text size; the default size gives base itself.
    public func resolved(_ size: ThawTextSize) -> Font {
        size == .default ? base : base.scaled(by: size.scale)
    }

    public func weight(_ weight: Font.Weight) -> ThawFont {
        ThawFont(base.weight(weight))
    }

    public func bold() -> ThawFont {
        ThawFont(base.bold())
    }

    public func italic() -> ThawFont {
        ThawFont(base.italic())
    }

    public func monospaced() -> ThawFont {
        ThawFont(base.monospaced())
    }

    public func monospacedDigit() -> ThawFont {
        ThawFont(base.monospacedDigit())
    }
}

public extension View {
    /// The font at the environment's text size, so it grows and shrinks with the app's text size.
    func font(_ font: ThawFont) -> some View {
        modifier(ThawFontModifier(font: font))
    }
}

extension View {
    /// For a font a caller may leave out: nil keeps the font the view inherits.
    func font(optional font: ThawFont?) -> some View {
        modifier(ThawFontModifier(font: font))
    }
}

private struct ThawFontModifier: ViewModifier {
    let font: ThawFont?
    @Environment(\.thawTextSize) private var textSize

    func body(content: Content) -> some View {
        content.transformEnvironment(\.font) { inherited in
            if let font {
                inherited = font.resolved(textSize)
            }
        }
    }
}
