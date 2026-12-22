//
//  ShortcutCaps.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI

/// One key of a combination, as a cap draws it.
nonisolated struct ShortcutCap: Identifiable, Hashable {
    enum Key: Hashable {
        case modifier(Modifiers)
        case key(KeyCode)
    }

    let id: Key
    let text: String

    /// A cap for each modifier, in the system's order.
    static func caps(for modifiers: Modifiers) -> [ShortcutCap] {
        Modifiers.canonicalOrder
            .filter { modifiers.contains($0) }
            .map { ShortcutCap(id: .modifier($0), text: $0.symbolicValue) }
    }

    @MainActor
    static func caps(for keyCombination: KeyCombination, spaceName: String) -> [ShortcutCap] {
        let key = keyCombination.key
        return caps(for: keyCombination.modifiers) + [ShortcutCap(id: .key(key), text: key.stringValue(spaceName: spaceName).capitalized)]
    }
}

/// Caps side by side. One that joins grows in, one that leaves goes faster, and the rest slide over.
struct ShortcutCapsRow: View {
    let caps: [ShortcutCap]
    let pressed: Set<ShortcutCap.Key>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: ThawSpacing.hairline) {
            ForEach(caps) { cap in
                KeyCapView(text: cap.text, isPressed: pressed.contains(cap.id))
                    .transition(transition)
            }
        }
    }

    private var transition: AnyTransition {
        let whole: AnyTransition = reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.8))
        return .asymmetric(insertion: whole.animation(ThawMotion.arrive), removal: whole.animation(ThawMotion.leave))
    }
}

/// A shortcut's caps, each going down while its key is held in this app. It only watches: the key still does its work.
public struct ShortcutCapsView: View {
    private let caps: [ShortcutCap]
    @State private var held = HeldKeys()

    /// The space name is the app's word for the space bar.
    @MainActor
    public init(_ keyCombination: KeyCombination, spaceName: String) {
        caps = ShortcutCap.caps(for: keyCombination, spaceName: spaceName)
    }

    public var body: some View {
        ShortcutCapsRow(caps: caps, pressed: held.keys)
            .onAppear { held.start() }
            .onDisappear { held.stop() }
    }
}

/// The keys held down in this app.
@MainActor
@Observable
final class HeldKeys {
    private(set) var keys: Set<ShortcutCap.Key> = []

    /// macOS sends no key-up for a key pressed with Command held, so its cap comes up by itself after this long.
    static let commandHold: Duration = .milliseconds(170)

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var resignation: (any NSObjectProtocol)?
    @ObservationIgnored private var releases: [ShortcutCap.Key: Task<Void, Never>] = [:]

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            self?.note(event)
            return event
        }
        // Keys let go in another app are never reported here.
        resignation = NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.clear() }
        }
    }

    func stop() {
        monitor.map(NSEvent.removeMonitor)
        monitor = nil
        resignation.map(NotificationCenter.default.removeObserver)
        resignation = nil
        clear()
    }

    func note(_ event: NSEvent) {
        switch event.type {
        case .flagsChanged:
            let modifiers = Modifiers(nsEventFlags: event.modifierFlags)
            let pressed = Modifiers.canonicalOrder.filter { modifiers.contains($0) }.map(ShortcutCap.Key.modifier)
            let others = keys.filter {
                if case .key = $0 {
                    true
                } else {
                    false
                }
            }
            set(others.union(pressed))
        case .keyDown:
            let key = ShortcutCap.Key.key(KeyCode(rawValue: Int(event.keyCode)))
            set(keys.union([key]))
            releases.removeValue(forKey: key)?.cancel()
            if event.modifierFlags.contains(.command) {
                releaseSoon(key)
            }
        case .keyUp:
            release(.key(KeyCode(rawValue: Int(event.keyCode))))
        default:
            break
        }
    }

    private func releaseSoon(_ key: ShortcutCap.Key) {
        releases[key] = Task { [weak self] in
            try? await Task.sleep(for: Self.commandHold)
            guard !Task.isCancelled else { return }
            self?.release(key)
        }
    }

    private func release(_ key: ShortcutCap.Key) {
        releases.removeValue(forKey: key)?.cancel()
        set(keys.subtracting([key]))
    }

    private func clear() {
        releases.values.forEach { $0.cancel() }
        releases = [:]
        set([])
    }

    /// Key repeat reports the same keys over and over, which must not redraw the caps.
    private func set(_ new: Set<ShortcutCap.Key>) {
        guard new != keys else { return }
        keys = new
    }
}
