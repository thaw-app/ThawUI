//
//  ThawFillingTabs.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI

/// The system's tabs control with its segments sharing the row evenly, as Calendar's inbox switcher draws it.
/// SwiftUI's tabs picker keeps each segment at its label's width, so a tab strip uses the control directly.
@available(macOS 27, *)
struct ThawFillingTabs<Value: Hashable>: NSViewRepresentable {
    @Binding var selection: Value
    let segments: [ThawSegment<Value>]

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, values: segments.map(\.value))
    }

    func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl()
        control.role = .tabs
        control.trackingMode = .selectOne
        control.segmentDistribution = .fillEqually
        control.borderShape = .capsule
        control.target = context.coordinator
        control.action = #selector(Coordinator.select(_:))
        return control
    }

    func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.selection = $selection
        context.coordinator.values = segments.map(\.value)
        control.segmentCount = segments.count
        for (index, segment) in segments.enumerated() {
            control.setLabel(String(localized: segment.title), forSegment: index)
            control.setImage(segment.systemImage.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }, forSegment: index)
            control.setToolTip(segment.help.map { String(localized: $0) }, forSegment: index)
        }
        control.selectedSegment = segments.firstIndex { $0.value == selection } ?? -1
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView control: NSSegmentedControl, context _: Context) -> CGSize? {
        // Narrower than its labels, the control shortens them rather than pushing its column wider.
        let fitting = control.intrinsicContentSize
        return CGSize(width: proposal.width ?? fitting.width, height: fitting.height)
    }

    final class Coordinator: NSObject {
        var selection: Binding<Value>
        var values: [Value]

        init(selection: Binding<Value>, values: [Value]) {
            self.selection = selection
            self.values = values
        }

        @objc func select(_ control: NSSegmentedControl) {
            guard values.indices.contains(control.selectedSegment) else { return }
            selection.wrappedValue = values[control.selectedSegment]
        }
    }
}
