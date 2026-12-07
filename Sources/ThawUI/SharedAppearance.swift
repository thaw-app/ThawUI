//
//  SharedAppearance.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import CoreGraphics
import Foundation

/// The menu bar appearance as partner apps receive it: the resolved look for the
/// current color scheme, not Thaw's settings model. Additive changes keep version.
public nonisolated struct SharedAppearance: Codable, Equatable, Sendable {
    public static let currentVersion = 1

    /// Posted to the distributed center when the shared appearance changes. It carries
    /// no payload; a receiver fetches the appearance again with thaw://get-appearance.
    public static let didChangeNotification = Notification.Name("com.stonerl.Thaw.appearanceDidChange")

    /// Components in sRGB, each from 0 to 1.
    public struct Color: Codable, Equatable, Sendable {
        public let red: Double
        public let green: Double
        public let blue: Double
        public let alpha: Double

        public init(red: Double, green: Double, blue: Double, alpha: Double) {
            self.red = red
            self.green = green
            self.blue = blue
            self.alpha = alpha
        }

        /// nil when the color has no sRGB form, such as a pattern color.
        public init?(_ color: CGColor) {
            guard let components = ForegroundContrast.sRGBComponents(of: color) else { return nil }
            self.red = components.red
            self.green = components.green
            self.blue = components.blue
            self.alpha = components.alpha
        }
    }

    public struct GradientStop: Codable, Equatable, Sendable {
        public let color: Color
        /// From 0 at the start to 1 at the end, along the fill's direction.
        public let location: Double

        public init(color: Color, location: Double) {
            self.color = color
            self.location = location
        }
    }

    /// One fill layer. color is set for solid, stops for gradient, and
    /// glassStyle and glassIsColored for glass.
    public struct Fill: Codable, Equatable, Sendable {
        public let kind: String
        public let opacity: Double
        public let color: Color?
        public let stops: [GradientStop]?
        /// Degrees, set alongside stops: 0 runs top to bottom, 90 leading to trailing.
        public let angle: Double?
        public let glassStyle: String?
        public let glassIsColored: Bool?

        public init(
            kind: String,
            opacity: Double,
            color: Color? = nil,
            stops: [GradientStop]? = nil,
            angle: Double? = nil,
            glassStyle: String? = nil,
            glassIsColored: Bool? = nil
        ) {
            self.kind = kind
            self.opacity = opacity
            self.color = color
            self.stops = stops
            self.angle = angle
            self.glassStyle = glassStyle
            self.glassIsColored = glassIsColored
        }
    }

    public struct Border: Codable, Equatable, Sendable {
        public let color: Color?
        public let width: Double
        public let style: String

        public init(color: Color?, width: Double, style: String) {
            self.color = color
            self.width = width
            self.style = style
        }
    }

    public let version: Int
    /// "light" or "dark": the scheme these values were resolved for.
    public let colorScheme: String
    /// "none", "full", "split" or "notch".
    public let shape: String
    public let hasRoundedShape: Bool
    public let hasShadow: Bool
    /// nil when the border is off.
    public let border: Border?
    public let tint: Fill
    public let background: Fill

    public init(
        version: Int = SharedAppearance.currentVersion,
        colorScheme: String,
        shape: String,
        hasRoundedShape: Bool,
        hasShadow: Bool,
        border: Border?,
        tint: Fill,
        background: Fill
    ) {
        self.version = version
        self.colorScheme = colorScheme
        self.shape = shape
        self.hasRoundedShape = hasRoundedShape
        self.hasShadow = hasShadow
        self.border = border
        self.tint = tint
        self.background = background
    }
}
