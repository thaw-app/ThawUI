//
//  ThawUndoBar.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// Something just removed, with the way back.
public struct ThawUndoNotice: Identifiable {
    public let id: UUID
    let message: LocalizedStringResource
    let undo: @MainActor () -> Void

    /// Passing the notice on screen's id with a new message, such as a higher count, updates it and starts its time again.
    public init(id: UUID = UUID(), message: LocalizedStringResource, undo: @escaping @MainActor () -> Void) {
        self.id = id
        self.message = message
        self.undo = undo
    }
}

public extension View {
    /// Shows a capsule with an Undo button at the bottom of the view until its time runs out. The pointer over it stops the clock.
    /// The change is already made: running out only takes the button away.
    func thawUndoBar(_ notice: Binding<ThawUndoNotice?>, undoTitle: LocalizedStringResource) -> some View {
        overlay(alignment: .bottom) {
            ThawUndoBarHost(notice: notice, undoTitle: undoTitle)
        }
    }
}

private struct ThawUndoBarHost: View {
    @Binding var notice: ThawUndoNotice?
    let undoTitle: LocalizedStringResource
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let notice {
                ThawUndoBar(
                    message: notice.message,
                    undoTitle: undoTitle,
                    undo: {
                        self.notice = nil
                        notice.undo()
                    },
                    expire: { self.notice = nil }
                )
                .id(notice.id)
                .transition(transition)
            }
        }
        .padding(ThawSpacing.gutter)
        .thawAnimation(ThawMotion.settle, value: notice?.id, reduced: .fade)
    }

    private var transition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(y: 18)).combined(with: .scale(scale: 0.96, anchor: .bottom)),
            removal: .opacity.combined(with: .offset(y: 18)).animation(.easeIn(duration: 0.12))
        )
    }
}

/// When a drag on the capsule dismisses it.
nonisolated enum UndoFlick {
    /// Dragged this far down, the capsule leaves.
    static let distance: CGFloat = 45
    /// Let go while moving down faster than this, in points a second, it leaves from any distance.
    static let speed: CGFloat = 300

    static func leaves(distance: CGFloat, speed: CGFloat) -> Bool {
        distance >= Self.distance || (distance > 4 && speed > Self.speed)
    }

    /// Down follows the pointer; up gives a little and holds.
    static func offset(for distance: CGFloat) -> CGFloat {
        distance >= 0 ? distance : -8 * (1 - exp(distance / 40))
    }
}

/// What is left of a notice's time, across pauses.
nonisolated struct UndoCountdown: Equatable {
    static let length: TimeInterval = 6

    private(set) var remaining = length
    private var runningSince: Date?

    var fraction: Double {
        remaining / Self.length
    }

    mutating func run(at now: Date) {
        guard runningSince == nil else { return }
        runningSince = now
    }

    mutating func pause(at now: Date) {
        guard let started = runningSince else { return }
        remaining = max(0, remaining - now.timeIntervalSince(started))
        runningSince = nil
    }

    mutating func restart() {
        self = UndoCountdown()
    }
}

private struct ThawUndoBar: View {
    let message: LocalizedStringResource
    let undoTitle: LocalizedStringResource
    let undo: () -> Void
    let expire: () -> Void

    @State private var countdown = UndoCountdown()
    @State private var ring = 1.0
    @State private var isHovered = false
    @State private var isDragging = false
    @State private var travel: CGFloat = 0
    @State private var expiry: Task<Void, Never>?

    private var text: String {
        String(localized: message)
    }

    var body: some View {
        HStack(spacing: ThawSpacing.row) {
            Circle()
                .trim(from: 0, to: ring)
                .stroke(.secondary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 14, height: 14)
                .accessibilityHidden(true)
            Text(verbatim: text)
                .font(ThawType.body)
                .monospacedDigit()
                .contentTransition(.numericText())
                .thawAnimation(ThawMotion.settle, value: text)
            Button(undoTitle, action: undo)
                .buttonStyle(.settingsGlass)
        }
        .padding(.leading, ThawSpacing.inset)
        .padding(.trailing, ThawSpacing.compact)
        .padding(.vertical, ThawSpacing.compact)
        .thawGlass(.panel, in: Capsule())
        .onHover { hovering in
            isHovered = hovering
            hovering ? pause() : run()
        }
        .offset(y: travel)
        .gesture(flick)
        .onAppear {
            ThawAnnouncement.post(text)
            run()
        }
        .onChange(of: text) { _, new in
            ThawAnnouncement.post(new)
            refill()
        }
        .onDisappear { expiry?.cancel() }
    }

    private var flick: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { drag in
                if !isDragging {
                    isDragging = true
                    pause()
                }
                travel = UndoFlick.offset(for: drag.translation.height)
            }
            .onEnded { drag in
                isDragging = false
                if UndoFlick.leaves(distance: drag.translation.height, speed: drag.velocity.height) {
                    expire()
                } else {
                    withThawAnimation(ThawMotion.interactive) { travel = 0 }
                    run()
                }
            }
    }

    private func run() {
        // VoiceOver takes longer than the clock to reach the button.
        guard !isHovered, !isDragging, !NSWorkspace.shared.isVoiceOverEnabled else { return }
        countdown.run(at: .now)
        let left = countdown.remaining
        withAnimation(.linear(duration: left)) { ring = 0 }
        expiry?.cancel()
        expiry = Task {
            try? await Task.sleep(for: .seconds(left))
            guard !Task.isCancelled else { return }
            expire()
        }
    }

    private func pause() {
        expiry?.cancel()
        countdown.pause(at: .now)
        withAnimation(.linear(duration: 0.01)) { ring = countdown.fraction }
    }

    private func refill() {
        expiry?.cancel()
        countdown.restart()
        withThawAnimation(ThawMotion.quick) { ring = 1 }
        // Filling and draining in one update would only drain.
        expiry = Task {
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            run()
        }
    }
}
