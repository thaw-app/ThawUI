//
//  ThawInk.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// SwiftUI's .secondary and .tertiary fall below the 4.5:1 text floor (as low as 1.85:1), so secondary text goes
/// through here. .tertiary and .quaternary stay fine for non-text marks, where 3:1 applies.
public enum ThawInk {
    /// Supporting copy such as captions and annotations: 5.45:1 light,
    /// 6.02:1 dark, and stronger still under Increase Contrast, as the system's secondary label is.
    public static let supporting = Color(SupportingInk())

    /// Opacity for a disabled hand-drawn control.
    public static let disabledOpacity = 0.5

    /// How much of the primary color supporting text keeps at each contrast.
    static func supportingOpacity(for contrast: ColorSchemeContrast) -> Double {
        switch contrast {
        case .increased: 0.85
        default: 0.7
        }
    }
}

/// Still a Color for callers, but resolved where it's drawn, so it can read the contrast setting there.
private struct SupportingInk: ShapeStyle, Hashable {
    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        Color.primary
            .opacity(ThawInk.supportingOpacity(for: environment.colorSchemeContrast))
            .resolve(in: environment)
    }
}
