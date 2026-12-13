//
//  ThawTextSizePicker.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// The words on the text size picker.
public nonisolated struct ThawTextSizeStrings: Sendable {
    /// The row's label.
    public var title: LocalizedStringResource
    public var name: @Sendable (ThawTextSize) -> LocalizedStringResource

    public init(title: LocalizedStringResource, name: @escaping @Sendable (ThawTextSize) -> LocalizedStringResource) {
        self.title = title
        self.name = name
    }
}

/// The text size setting for a settings page: one pill per size. It writes what thawTextSize() reads, so every
/// window with it changes at once.
public struct ThawTextSizePicker: View {
    @AppStorage(ThawTextSize.defaultsKey) private var size = ThawTextSize.default
    let strings: ThawTextSizeStrings

    public init(strings: ThawTextSizeStrings) {
        self.strings = strings
    }

    public var body: some View {
        ThawPillPicker(strings.title, selection: $size, values: ThawTextSize.allCases, title: strings.name)
    }
}

#if DEBUG
    #Preview("Text size picker") {
        Form {
            ThawTextSizePicker(strings: ThawTextSizeStrings(title: "Text size") { size in
                switch size {
                case .small: "Small"
                case .default: "Default"
                case .large: "Large"
                case .extraLarge: "Extra Large"
                }
            })
            Toggle("Launch at login", isOn: .constant(true))
        }
        .formStyle(.grouped)
        .thawTextSize()
        .frame(width: 520, height: 160)
    }
#endif
