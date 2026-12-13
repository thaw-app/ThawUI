//
//  ThawTabSegments.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 René Jiménez
//  Licensed under the GNU GPLv3

import SwiftUI

/// The system's tabs control, new in macOS 27, for ThawPillPicker and ThawTabStrip: the selection
/// is the system's own glass lens, which swells on press and follows a drag across the segments.
@available(macOS 27, *)
struct ThawTabSegments<Value: Hashable>: View {
    @Binding var selection: Value
    let segments: [ThawSegment<Value>]
    let sizing: ThawCapsuleSegments<Value>.Sizing

    var body: some View {
        if sizing == .filling {
            ThawSystemTabs(selection: $selection, segments: segments, sizing: sizing)
                .thawControlSize(.large)
        } else {
            ThawSystemTabs(selection: $selection, segments: segments, sizing: sizing)
                .thawControlSize(.regular)
                .fixedSize()
        }
    }
}
