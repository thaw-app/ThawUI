//
//  ThawProgressButton.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI

/// A button for work that takes a moment. It shows the work, then a check or the failure, then its title again.
/// The action shows its own error details; throwing only tells the button how it ended.
public struct ThawProgressButton: View {
    enum Phase: Equatable {
        case ready
        case working
        case done
        case failed
    }

    /// Quick work still shows as a step this long, rather than as a flash.
    static let shortestWork: Duration = .milliseconds(450)
    private static let doneHold: Duration = .milliseconds(1200)
    private static let failedHold: Duration = .milliseconds(1800)
    private static let symbolWidth: CGFloat = 12

    private let title: LocalizedStringResource
    private let working: LocalizedStringResource?
    private let done: LocalizedStringResource
    private let failed: LocalizedStringResource
    private let announcesResult: Bool
    private let action: @MainActor () async throws -> Void

    @State private var phase = Phase.ready
    @State private var failures = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Without a working title the button folds around its spinner. Pass false for announcesResult when the action
    /// tells VoiceOver how it went itself.
    public init(
        _ title: LocalizedStringResource,
        working: LocalizedStringResource? = nil,
        done: LocalizedStringResource,
        failed: LocalizedStringResource,
        announcesResult: Bool = true,
        action: @escaping @MainActor () async throws -> Void
    ) {
        self.title = title
        self.working = working
        self.done = done
        self.failed = failed
        self.announcesResult = announcesResult
        self.action = action
    }

    public var body: some View {
        Button(action: run) {
            face
                .fixedSize()
                .thawAnimation(ThawMotion.settle, value: phase)
        }
        .buttonStyle(.settingsGlass)
        .thawAnimation(ThawMotion.settle, value: phase)
        .thawShake(trigger: failures)
        .accessibilityLabel(Text(phase == .working ? working ?? title : title))
    }

    @ViewBuilder
    private var face: some View {
        switch phase {
        case .ready:
            Text(title).transition(swap)
        case .working:
            HStack(spacing: ThawSpacing.compact) {
                // A text's height, so the button doesn't grow around the spinner.
                Text(verbatim: " ")
                    .hidden()
                    .overlay { ProgressView().controlSize(.mini) }
                    .frame(width: Self.symbolWidth)
                if let working {
                    Text(working)
                }
            }
            .transition(swap)
        case .done:
            result(done, systemImage: "checkmark")
        case .failed:
            result(failed, systemImage: "exclamationmark.triangle.fill", tint: .orange)
        }
    }

    private func result(_ text: LocalizedStringResource, systemImage: String, tint: Color? = nil) -> some View {
        HStack(spacing: ThawSpacing.compact) {
            Group {
                // Any style set here, even the foreground, would keep the check bright while the button dims.
                if let tint {
                    DrawnSymbol(systemImage: systemImage).foregroundStyle(tint)
                } else {
                    DrawnSymbol(systemImage: systemImage)
                }
            }
            // The spinner's width, so the symbol draws where the spinner was.
            .frame(minWidth: Self.symbolWidth)
            Text(text)
        }
        .transition(swap)
    }

    /// The old face leaves before the new one is fully in, so the two never read over each other.
    private var swap: AnyTransition {
        .asymmetric(
            insertion: .opacity.animation(ThawMotion.quick.delay(reduceMotion ? 0 : 0.04)),
            removal: .opacity.animation(ThawMotion.leave)
        )
    }

    private func run() {
        guard phase == .ready else { return }
        phase = .working
        Task {
            let ended = await Self.outcome(of: action)
            phase = ended
            if ended == .failed {
                failures += 1
            }
            if announcesResult {
                ThawAnnouncement.post(String(localized: ended == .done ? done : failed))
            }
            try? await Task.sleep(for: ended == .done ? Self.doneHold : Self.failedHold)
            phase = .ready
        }
    }

    static func outcome(of action: @MainActor () async throws -> Void, shortest: Duration = shortestWork) async -> Phase {
        let started = ContinuousClock.now
        var ended = Phase.done
        do {
            try await action()
        } catch {
            ended = .failed
        }
        try? await Task.sleep(until: started + shortest, clock: .continuous)
        return ended
    }
}

/// A symbol that draws itself as it appears.
private struct DrawnSymbol: View {
    let systemImage: String
    @State private var isDrawn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: systemImage)
            .fontWeight(.medium)
            .symbolEffect(.drawOn, isActive: !isDrawn && !reduceMotion)
            .onAppear { isDrawn = true }
            .accessibilityHidden(true)
    }
}
