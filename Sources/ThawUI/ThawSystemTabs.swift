//
//  ThawSystemTabs.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI

/// The system's tabs control, new in macOS 27, hosted directly so its titles can follow the text size: SwiftUI's
/// tabs picker draws them at the control's own size whatever the font. Fitted, it shows titles or symbols alone;
/// filling, its segments share the row evenly.
@available(macOS 27, *)
struct ThawSystemTabs<Value: Hashable>: NSViewRepresentable {
    @Binding var selection: Value
    let segments: [ThawSegment<Value>]
    let sizing: ThawCapsuleSegments<Value>.Sizing

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, values: segments.map(\.value))
    }

    func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl()
        control.role = .tabs
        control.trackingMode = .selectOne
        control.segmentDistribution = .fillEqually
        // A regular control is a rounded rectangle unless asked; pickers and strips are both pills.
        control.borderShape = .capsule
        control.target = context.coordinator
        control.action = #selector(Coordinator.select(_:))
        context.coordinator.systemFont = control.font
        return control
    }

    func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.selection = $selection
        context.coordinator.values = segments.map(\.value)
        let environment = context.environment
        control.font = environment.thawTextSize == .default
            ? context.coordinator.systemFont
            : .systemFont(ofSize: environment.thawTextSize.controlFontSize(environment.thawBaseControlSize ?? environment.controlSize))
        control.segmentCount = segments.count
        for (index, segment) in segments.enumerated() {
            let title = String(localized: segment.title)
            let symbol = sizing == .filling || !sizing.showsTitles ? segment.systemImage : nil
            if sizing.showsTitles {
                control.setLabel(title, forSegment: index)
            }
            control.setImage(symbol.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: title) }, forSegment: index)
            control.setToolTip(segment.help.map { String(localized: $0) }, forSegment: index)
        }
        control.selectedSegment = segments.firstIndex { $0.value == selection } ?? -1
        control.invalidateIntrinsicContentSize()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView control: NSSegmentedControl, context _: Context) -> CGSize? {
        let fitting = control.intrinsicContentSize
        guard sizing == .filling else { return fitting }
        // Narrower than its labels, the control shortens them rather than pushing its column wider.
        return CGSize(width: proposal.width ?? fitting.width, height: fitting.height)
    }

    final class Coordinator: NSObject {
        var selection: Binding<Value>
        var values: [Value]
        /// The control's own font, which the default text size keeps.
        var systemFont: NSFont?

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
