//
//  PanelSections.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI
import ThawUI

private let tileShape = RoundedRectangle(cornerRadius: ThawRadius.row, style: .continuous)

struct MockItem: Identifiable {
    let name: String
    let symbol: String
    var id: String {
        name
    }

    static let all = [
        MockItem(name: "Wi-Fi", symbol: "wifi"),
        MockItem(name: "Battery", symbol: "battery.75percent"),
        MockItem(name: "Sound", symbol: "speaker.wave.2.fill"),
        MockItem(name: "Keyboard Brightness", symbol: "light.max"),
        MockItem(name: "Focus", symbol: "moon.fill"),
        MockItem(name: "Now Playing", symbol: "play.fill"),
        MockItem(name: "Screen Recording", symbol: "record.circle"),
        MockItem(name: "Backup", symbol: "clock.arrow.circlepath"),
    ]
}

// MARK: - Tooltips

struct TooltipSection: View {
    var body: some View {
        Section {
            LabeledContent("Stays warm") { row(staysWarm: true) }
            LabeledContent("Waits each time") { row(staysWarm: false) }
        } header: {
            Text("Tooltips that follow you")
        } footer: {
            Text("Rest on one icon until its name shows, then run along the row.")
        }
    }

    private func row(staysWarm: Bool) -> some View {
        HStack(spacing: 2) {
            ForEach(MockItem.all.prefix(6)) { item in
                Image(systemName: item.symbol)
                    .frame(width: 32, height: 26)
                    .overlay { TooltipArea(text: item.name, staysWarm: staysWarm) }
            }
        }
    }
}

private struct TooltipArea: NSViewRepresentable {
    let text: String
    let staysWarm: Bool

    func makeNSView(context _: Context) -> TooltipAreaView {
        TooltipAreaView(text: text, staysWarm: staysWarm)
    }

    func updateNSView(_: TooltipAreaView, context _: Context) {
        // The mock items never change.
    }
}

private final class TooltipAreaView: NSView {
    private let text: String
    private let staysWarm: Bool
    private lazy var tooltip = CustomTooltipController(text: text, view: self)

    init(text: String, staysWarm: Bool) {
        self.text = text
        self.staysWarm = staysWarm
        super.init(frame: .zero)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseEntered(with _: NSEvent) {
        tooltip.scheduleShow(delay: 0.5)
    }

    override func mouseExited(with _: NSEvent) {
        if staysWarm {
            tooltip.pointerLeft()
        } else {
            tooltip.cancel()
        }
    }

    override func mouseDown(with _: NSEvent) {
        tooltip.cancel()
    }
}

// MARK: - Panel origin

struct PanelSection: View {
    @State private var demo = DemoPanel()

    var body: some View {
        Section {
            LabeledContent("From the icon you click") {
                HStack(spacing: 2) {
                    ForEach(MockItem.all.prefix(6)) { item in
                        Button {
                            demo.toggle(at: NSEvent.mouseLocation, growsFromPoint: true)
                        } label: {
                            Image(systemName: item.symbol)
                                .frame(width: 32, height: 26)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.name)
                    }
                }
            }
            LabeledContent("From its center") {
                Button("Open") { demo.toggle(at: NSEvent.mouseLocation, growsFromPoint: false) }
                    .buttonStyle(.settingsGlass)
            }
        } header: {
            Text("Panels that open from what you clicked")
        } footer: {
            Text("Click once to open and again to close. Compare the first icon with the last.")
        }
        .onDisappear { demo.close() }
    }
}

private final class DemoPanel {
    private static let size = CGSize(width: 300, height: 130)

    private lazy var panel: NSPanel = {
        let panel = NSPanel(contentRect: CGRect(origin: .zero, size: Self.size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.animationBehavior = .none
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: DemoPanelContent())
        return panel
    }()

    func toggle(at point: CGPoint, growsFromPoint: Bool) {
        guard !panel.isVisible else {
            close()
            return
        }
        let window = NSApp.keyWindow?.frame ?? .zero
        let x = min(max(point.x - Self.size.width / 2, window.minX), window.maxX - Self.size.width)
        panel.setFrame(CGRect(x: x, y: point.y - Self.size.height - 22, width: Self.size.width, height: Self.size.height), display: true)
        PanelEntrance.present(panel, fromScreenX: growsFromPoint ? point.x : nil)
    }

    func close() {
        PanelEntrance.dismiss(panel)
    }
}

private struct DemoPanelContent: View {
    var body: some View {
        VStack(alignment: .leading, spacing: ThawSpacing.base) {
            ForEach(MockItem.all.prefix(3)) { Label($0.name, systemImage: $0.symbol) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(ThawSpacing.inset)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Matched letters

struct MatchSection: View {
    @State private var query = "ba"

    private var results: [MockItem] {
        query.isEmpty ? MockItem.all : MockItem.all.filter { $0.name.localizedStandardContains(query) }
    }

    var body: some View {
        Section {
            TextField("Search", text: $query)
            VStack(alignment: .leading, spacing: ThawSpacing.base) {
                ForEach(results) { item in
                    Label {
                        ThawMatchedText(item.name, query: query)
                    } icon: {
                        Image(systemName: item.symbol)
                    }
                }
                if results.isEmpty {
                    Text("No matches").foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        } header: {
            Text("Matched letters stand out")
        }
    }
}

// MARK: - Landing

struct LandingSection: View {
    @State private var items = Array(MockItem.all.prefix(6))
    @State private var previous: [MockItem]?
    @State private var moved: String?
    @State private var landings = 0

    var body: some View {
        Section {
            HStack(spacing: 4) {
                ForEach(items) { item in
                    Image(systemName: item.symbol)
                        .frame(width: 36, height: 28)
                        .thawLanding(trigger: moved == item.id ? landings : 0, delay: 0.2, in: tileShape)
                        .background(tileShape.fill(.quaternary))
                        .accessibilityLabel(item.name)
                }
            }
            HStack {
                Button("Move Wi-Fi") { move() }
                Button("Undo") { undo() }.disabled(previous == nil)
            }
        } header: {
            Text("See where it landed")
        }
    }

    private func move() {
        guard let index = items.firstIndex(where: { $0.id == "Wi-Fi" }) else { return }
        previous = items
        var changed = items
        let item = changed.remove(at: index)
        changed.insert(item, at: index == changed.count ? 0 : changed.count)
        land(changed)
    }

    private func undo() {
        guard let previous else { return }
        self.previous = nil
        land(previous)
    }

    private func land(_ changed: [MockItem]) {
        withThawAnimation(ThawMotion.settle) { items = changed }
        moved = "Wi-Fi"
        landings += 1
    }
}
