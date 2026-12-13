//
//  ThawTextSize.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// How large an app draws its text. macOS draws text styles at one size whatever the system's text settings,
/// so an app keeps its own: ThawType fonts and ThawScaledMetric lengths follow it under thawTextSize().
public enum ThawTextSize: String, CaseIterable, Sendable {
    case small
    case `default`
    case large
    case extraLarge

    /// Where thawTextSize() and ThawTextSizePicker keep the setting.
    public static let defaultsKey = "AppTextSize"

    /// Body text is 12, 13, 15 and 17 points, and every other style keeps its proportion to it.
    public var scale: CGFloat {
        switch self {
        case .small: 12.0 / 13
        case .default: 1
        case .large: 15.0 / 13
        case .extraLarge: 17.0 / 13
        }
    }

    /// A length that has to grow with text, such as a row's height or an icon's box, in whole points.
    public func scaled(_ length: CGFloat) -> CGFloat {
        self == .default ? length : (length * scale).rounded()
    }

    /// The size for a system control that has base at the default text size: buttons, menus and segmented
    /// pickers size their titles by control size and not by font. Large text steps them one size up. Small
    /// text is a point smaller than the default, less than a step down, and extra large stops at one step:
    /// the next size up outgrows the rows the controls sit in.
    public func controlSize(from base: ControlSize) -> ControlSize {
        let sizes: [ControlSize] = [.mini, .small, .regular, .large, .extraLarge]
        guard self == .large || self == .extraLarge, let index = sizes.firstIndex(of: base) else { return base }
        return sizes[min(index + 1, sizes.count - 1)]
    }
}

public extension EnvironmentValues {
    /// The size ThawType fonts and ThawScaledMetric lengths are drawn at. Set with thawTextSize().
    @Entry var thawTextSize = ThawTextSize.default
}

public extension View {
    /// Draws this window's text at the size the app stores under ThawTextSize.defaultsKey, and follows it as
    /// it changes. A window hosted from AppKit starts with a new environment, so it goes on each hosting root.
    func thawTextSize() -> some View {
        modifier(StoredTextSize())
    }

    /// Draws this view's text at size: ThawType fonts, text with no font of its own and ThawScaledMetric
    /// lengths. The default size changes nothing. System controls keep their sizes, as a grouped form draws
    /// its switches small only while no control size is set; thawControlSize steps the ones a view sizes.
    func thawTextSize(_ size: ThawTextSize) -> some View {
        modifier(TextSizeModifier(size: size))
    }

    /// A control size that steps with the text size, where a view would otherwise set a fixed one.
    func thawControlSize(_ base: ControlSize) -> some View {
        modifier(ControlSizeModifier(base: base))
    }
}

private struct StoredTextSize: ViewModifier {
    @AppStorage(ThawTextSize.defaultsKey) private var size = ThawTextSize.default

    func body(content: Content) -> some View {
        content.thawTextSize(size)
    }
}

private struct TextSizeModifier: ViewModifier {
    let size: ThawTextSize

    func body(content: Content) -> some View {
        content
            .transformEnvironment(\.font) { font in
                if font == nil, size != .default {
                    font = ThawType.body.resolved(size)
                }
            }
            .environment(\.thawTextSize, size)
    }
}

private struct ControlSizeModifier: ViewModifier {
    let base: ControlSize
    @Environment(\.thawTextSize) private var textSize

    func body(content: Content) -> some View {
        content.controlSize(textSize.controlSize(from: base))
    }
}

/// A length that grows with the text size, for what would clip larger text: a row's height, an icon's box,
/// a chip. Give it the length at the default size; spacing between elements stays a plain number.
@propertyWrapper
public struct ThawScaledMetric: DynamicProperty {
    @Environment(\.thawTextSize) private var textSize
    private let base: CGFloat

    public init(wrappedValue: CGFloat) {
        base = wrappedValue
    }

    public var wrappedValue: CGFloat {
        textSize.scaled(base)
    }
}
