//
//  MicrointeractionTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Testing
@testable import ThawUI

@MainActor
@Suite("Microinteractions")
struct MicrointeractionTests {
    private struct Refused: Error {}

    private func event(_ type: NSEvent.EventType, _ key: KeyCode, flags: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try #require(NSEvent.keyEvent(
            with: type, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: UInt16(key.rawValue)
        ))
    }

    @Test("A key's cap stays down until its key-up")
    func plainKey() throws {
        let held = HeldKeys()
        try held.note(event(.keyDown, .a))
        #expect(held.keys == [.key(.a)])
        try held.note(event(.keyUp, .a))
        #expect(held.keys.isEmpty)
    }

    @Test("With Command held the key's cap comes up by itself, and Command's stays down")
    func commandKey() async throws {
        let held = HeldKeys()
        try held.note(event(.flagsChanged, .a, flags: .command))
        try held.note(event(.keyDown, .a, flags: .command))
        #expect(held.keys == [.modifier(.command), .key(.a)])
        let deadline = ContinuousClock.now + .seconds(30)
        while held.keys.count > 1, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(held.keys == [.modifier(.command)])
    }

    @Test("Caps follow the system's modifier order, with the key last")
    func capOrder() {
        let caps = ShortcutCap.caps(for: KeyCombination(key: .space, modifiers: [.command, .shift, .control]), spaceName: "space")
        #expect(caps.map(\.text) == ["⌃", "⇧", "⌘", "Space"])
    }

    @Test("The undo clock keeps its remaining time across a pause")
    func countdownPauses() {
        var countdown = UndoCountdown()
        let start = Date(timeIntervalSinceReferenceDate: 0)
        countdown.run(at: start)
        countdown.pause(at: start + 2)
        countdown.pause(at: start + 5)
        #expect(countdown.remaining == UndoCountdown.length - 2)
        countdown.run(at: start + 10)
        countdown.pause(at: start + 100)
        #expect(countdown.remaining == 0)
    }

    @Test("The undo capsule leaves when dragged far or flicked down, and gives only a little upwards")
    func undoFlick() {
        #expect(UndoFlick.leaves(distance: 45, speed: 0))
        #expect(UndoFlick.leaves(distance: 10, speed: 500))
        #expect(!UndoFlick.leaves(distance: 30, speed: 100))
        #expect(!UndoFlick.leaves(distance: -60, speed: -900))
        #expect(UndoFlick.offset(for: 20) == 20)
        #expect((-8 ... 0).contains(UndoFlick.offset(for: -500)))
    }

    @Test("Quick work still shows for the shortest time, and a throw ends in failure")
    func outcomes() async {
        let started = ContinuousClock.now
        let done = await ThawProgressButton.outcome(of: {}, shortest: .milliseconds(50))
        #expect(done == .done)
        #expect(ContinuousClock.now - started >= .milliseconds(50))
        let failed = await ThawProgressButton.outcome(of: { throw Refused() }, shortest: .zero)
        #expect(failed == .failed)
    }
}
