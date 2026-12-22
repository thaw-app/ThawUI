//
//  ControlSections.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI
import ThawUI

private let recorderStrings = HotkeyRecorderStrings(
    typeShortcut: "Type shortcut",
    recordShortcut: "Record shortcut",
    cancel: "Cancel",
    clear: "Clear",
    record: "Record",
    spaceKey: "Space",
    reservedTitle: "Shortcut is reserved by macOS",
    reservedMessage: "macOS uses this shortcut. Try another.",
    chooseAnother: "Choose Another"
)

// MARK: - Shortcut recorder

struct RecorderSection: View {
    @State private var first: KeyCombination? = KeyCombination(key: .b, modifiers: [.command, .shift])
    @State private var second: KeyCombination?
    @State private var third: KeyCombination?

    /// One macOS really holds on this Mac, since each can be turned off in System Settings.
    private let reserved = [
        KeyCombination(key: .space, modifiers: .command),
        KeyCombination(key: .space, modifiers: [.command, .option]),
        KeyCombination(key: .three, modifiers: [.command, .shift]),
        KeyCombination(key: .five, modifiers: [.command, .shift]),
        KeyCombination(key: .tab, modifiers: .command),
        KeyCombination(key: .upArrow, modifiers: .control),
        KeyCombination(key: .leftArrow, modifiers: .control),
    ].first(where: \.isSystemReserved)?.displayValue(spaceName: "Space") ?? "a macOS shortcut"

    private var conflict: LocalizedStringResource? {
        second != nil && second == first ? "Already used by Show hidden items." : nil
    }

    var body: some View {
        Section {
            HotkeyRecorder(keyCombination: $first, strings: recorderStrings) { Text("Show hidden items") }
            HotkeyRecorder(keyCombination: $second, strings: recorderStrings, note: conflict) {
                Text("Search")
                Text("Give it the shortcut above to see the conflict line.")
            }
            HotkeyRecorder(keyCombination: $third, strings: recorderStrings, reservedWarning: .note) {
                Text("Reserved keys as a line")
                Text("Try \(reserved). The others show an alert.")
            }
        } header: {
            Text("Shortcut recorder")
        } footer: {
            Text("Click, then hold ⌘ and add ⇧. A plain letter shakes.")
        }
    }
}

// MARK: - Key caps

struct HeldCapsSection: View {
    @State private var last = "Nothing yet"

    var body: some View {
        Section {
            HStack {
                Text(last).foregroundStyle(.secondary)
                Spacer()
                hint("Rename…", KeyCombination(key: .e, modifiers: .command), "e")
                hint("Actions…", KeyCombination(key: .k, modifiers: .command), "k")
            }
            .buttonStyle(SearchPanelButtonStyle())
        } header: {
            Text("Key caps that press down")
        } footer: {
            Text("Hold ⌘, then press E or K.")
        }
    }

    private func hint(_ title: String, _ keys: KeyCombination, _ key: KeyEquivalent) -> some View {
        ShortcutHintButton(title: title) { last = title } hint: {
            ShortcutCapsView(keys, spaceName: "Space")
        }
        .keyboardShortcut(key, modifiers: .command)
    }
}

// MARK: - Progress button

struct ProgressSection: View {
    private struct Refused: Error {}

    var body: some View {
        Section("Button that shows its work") {
            LabeledContent("Folds around the spinner") {
                ThawProgressButton("Capture Hidden Items", done: "Captured", failed: "Couldn’t capture") {
                    try await Task.sleep(for: .seconds(1.5))
                }
            }
            LabeledContent("Says what it’s doing") {
                ThawProgressButton("Apply to Menu Bar", working: "Applying…", done: "Applied", failed: "Couldn’t apply") {
                    try await Task.sleep(for: .seconds(1.5))
                }
            }
            LabeledContent("Finishes at once") {
                ThawProgressButton("Export", done: "Exported", failed: "Couldn’t export") { /* Shows the shortest spinner. */ }
            }
            LabeledContent("Fails") {
                ThawProgressButton("Reset Layout", working: "Resetting…", done: "Reset", failed: "Couldn’t reset") {
                    try await Task.sleep(for: .seconds(1))
                    throw Refused()
                }
            }
        }
    }
}

// MARK: - Undo

struct UndoSection: View {
    @Binding var notice: ThawUndoNotice?
    @State private var profiles = Self.all
    /// The list before the first removal on the bar, which Undo brings back whole.
    @State private var before: [String]?

    private static let all = ["Work", "Home", "Presenting", "Travel"]

    var body: some View {
        Section {
            ForEach(profiles, id: \.self) { name in
                LabeledContent(name) {
                    Button("Delete", role: .destructive) { delete(name) }
                        .buttonStyle(.settingsGlass)
                }
                .transition(.opacity)
            }
            if profiles.count < Self.all.count {
                Button("Put them all back") {
                    notice = nil
                    withThawAnimation(ThawMotion.settle) { profiles = Self.all }
                }
            }
        } header: {
            Text("Undo you can see")
        } footer: {
            Text("Delete several quickly: one capsule counts them. The pointer over it stops the clock. Drag or flick it down to dismiss it.")
        }
        .onChange(of: notice == nil) { _, isGone in
            if isGone {
                before = nil
            }
        }
    }

    private func delete(_ name: String) {
        let restored = before ?? profiles
        before = restored
        withThawAnimation(ThawMotion.settle) { profiles.removeAll { $0 == name } }
        let count = restored.count - profiles.count
        notice = ThawUndoNotice(
            id: notice?.id ?? UUID(),
            message: count == 1 ? "Deleted “\(name)”" : "Deleted \(count) profiles"
        ) {
            withThawAnimation(ThawMotion.settle) { profiles = restored }
        }
    }
}

// MARK: - Lift

struct LiftSection: View {
    private static let side: CGFloat = 34
    private static let step: CGFloat = side + 6

    @State private var symbols = ["wifi", "battery.75percent", "speaker.wave.2.fill", "magnifyingglass", "moon.fill", "bell.fill"]
    @State private var held: String?
    @State private var travel: CGFloat = 0
    /// How far the held tile's slot has moved, which its offset takes back.
    @State private var slotShift: CGFloat = 0

    var body: some View {
        Section {
            HStack(spacing: Self.step - Self.side) {
                ForEach(symbols, id: \.self, content: tile)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, ThawSpacing.base)
        } header: {
            Text("Lift while dragging")
        } footer: {
            Text("The shadow comes in on the press, before you move.")
        }
    }

    private func tile(_ symbol: String) -> some View {
        let isHeld = held == symbol
        let shape = RoundedRectangle(cornerRadius: ThawRadius.row, style: .continuous)
        return Image(systemName: symbol)
            .frame(width: Self.side, height: Self.side)
            .background(shape.fill(.quaternary))
            .thawLift(isHeld, in: shape)
            .offset(x: isHeld ? travel - slotShift : 0)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { drag(symbol, by: $0.translation.width) }
                    .onEnded { _ in drop() }
            )
    }

    private func drag(_ symbol: String, by distance: CGFloat) {
        if held == nil {
            held = symbol
            slotShift = 0
        }
        guard held == symbol, let index = symbols.firstIndex(of: symbol) else { return }
        travel = distance
        let steps = Int(((travel - slotShift) / Self.step).rounded())
        let target = min(max(index + steps, 0), symbols.count - 1)
        guard target != index else { return }
        withThawAnimation(ThawMotion.settle) {
            symbols.remove(at: index)
            symbols.insert(symbol, at: target)
            slotShift += CGFloat(target - index) * Self.step
        }
    }

    private func drop() {
        withThawAnimation(ThawMotion.interactive) {
            held = nil
            travel = 0
            slotShift = 0
        }
    }
}

// MARK: - Exits

struct ExitSection: View {
    @State private var isShown = true

    var body: some View {
        Section {
            LabeledContent("Leaves as it came") { chip(leave: ThawMotion.arrive) }
            LabeledContent("Leaves faster") { chip(leave: ThawMotion.leave) }
            Button(isShown ? "Hide Both" : "Show Both") { isShown.toggle() }
        } header: {
            Text("Faster exits")
        }
    }

    private func chip(leave: Animation) -> some View {
        let whole = AnyTransition.opacity.combined(with: .scale(scale: 0.8))
        return ZStack {
            if isShown {
                KeyCapView(text: "Selected")
                    .transition(.asymmetric(insertion: whole.animation(ThawMotion.arrive), removal: whole.animation(leave)))
            }
        }
        .frame(height: 22)
    }
}
