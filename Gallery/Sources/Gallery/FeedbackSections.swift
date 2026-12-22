//
//  FeedbackSections.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI
import ThawUI

// MARK: - HUD

struct HUDSection: View {
    @State private var isShown = false

    var body: some View {
        Section {
            LabeledContent("Hidden items") {
                Button(isShown ? "Hide" : "Show") {
                    isShown.toggle()
                    if isShown {
                        ThawHUD.show(symbol: "eye", text: "Items shown")
                    } else {
                        ThawHUD.show(symbol: "eye.slash", text: "Items hidden again")
                    }
                }
                .buttonStyle(.settingsGlass)
            }
        } header: {
            Text("Confirmation that changes in place")
        } footer: {
            Text("Click twice within a second and watch under the menu bar.")
        }
    }
}

// MARK: - Gliding highlight

private let iconShape = RoundedRectangle(cornerRadius: ThawRadius.row, style: .continuous)

struct GlideSection: View {
    private static let symbols = ["wifi", "battery.75percent", "speaker.wave.2.fill", "magnifyingglass", "moon.fill", "bell.fill"]
    @State private var gliding: String?
    @State private var separate: String?

    var body: some View {
        Section {
            LabeledContent("Glides") {
                icons { gliding = $0 }
                    .thawGlidingHighlight(gliding, in: iconShape)
                    .onHover {
                        if !$0 {
                            gliding = nil
                        }
                    }
            }
            LabeledContent("One each") {
                HStack(spacing: 2) {
                    ForEach(Self.symbols, id: \.self) { symbol in
                        icon(symbol)
                            .background {
                                if separate == symbol {
                                    Color.clear.thawGlass(.selection(.accentColor, strength: .hover), in: iconShape)
                                }
                            }
                            .onHover { separate = $0 ? symbol : (separate == symbol ? nil : separate) }
                    }
                }
            }
        } header: {
            Text("Highlight that glides")
        } footer: {
            Text("Run the pointer along both rows.")
        }
    }

    private func icons(entered: @escaping (String) -> Void) -> some View {
        HStack(spacing: 2) {
            ForEach(Self.symbols, id: \.self) { symbol in
                icon(symbol)
                    .thawHighlightTarget(symbol)
                    .onHover {
                        if $0 {
                            entered(symbol)
                        }
                    }
            }
        }
    }

    private func icon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .frame(width: 32, height: 26)
            .contentShape(Rectangle())
    }
}

// MARK: - Pages

struct PageSection: View {
    @State private var page = 0

    var body: some View {
        Section {
            Picker("Page", selection: $page) {
                Text("Items").tag(0)
                Text("Groups").tag(1)
                Text("Spacers").tag(2)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            ThawPageSwap(index: page) {
                VStack(alignment: .leading, spacing: ThawSpacing.base) {
                    ForEach(rows, id: \.self) { Text($0) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } header: {
            Text("Tabs that move the way you went")
        }
    }

    private var rows: [String] {
        [["Wi-Fi", "Battery", "Sound"], ["Work apps", "Media", "System"], ["Wide spacer", "Thin spacer", "Divider"]][page]
    }
}

// MARK: - Ring

struct RingSection: View {
    @State private var isRevealed = false
    @State private var rings = 0

    var body: some View {
        Section {
            HStack(spacing: ThawSpacing.gutter) {
                Spacer()
                if isRevealed {
                    Image(systemName: "cup.and.saucer.fill")
                        .frame(width: 28, height: 22)
                        .thawRing(trigger: rings, in: iconShape)
                        .transition(.opacity)
                }
                Image(systemName: "wifi")
                Image(systemName: "battery.75percent")
                Text(verbatim: "9:41")
            }
            .padding(.horizontal, ThawSpacing.inset)
            .frame(height: 28)
            .background(iconShape.fill(.quaternary))
            Button(isRevealed ? "Hide It" : "Show the Coffee Item") {
                withThawAnimation(ThawMotion.settle) { isRevealed.toggle() }
                guard isRevealed else { return }
                Task {
                    // The ring waits for the item to be in place.
                    try? await Task.sleep(for: .milliseconds(300))
                    rings += 1
                }
            }
        } header: {
            Text("A ring around what you looked for")
        } footer: {
            Text("A mock menu bar. The real one isn’t touched.")
        }
    }
}
