//
//  OnboardingLeaveButton.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.

import AppKit
import SwiftUI

/// How a page lets the window go without going on: Quit at the first launch, Close on a welcome reopened from Settings.
public struct OnboardingLeaveButton: View {
    private let isReplay: Bool
    private let closeTitle: Text
    private let quitTitle: Text
    /// What Quit leaves undone, for its help tag.
    private let quitHelp: Text
    private let close: () -> Void

    /// isReplay is true for a welcome opened again from Settings, which offers Close; the quit title names the app.
    public init(isReplay: Bool, closeTitle: Text, quitTitle: Text, quitHelp: Text, close: @escaping () -> Void) {
        self.isReplay = isReplay
        self.closeTitle = closeTitle
        self.quitTitle = quitTitle
        self.quitHelp = quitHelp
        self.close = close
    }

    public var body: some View {
        if isReplay {
            Button(action: close) {
                closeTitle
            }
            .keyboardShortcut(.cancelAction)
        } else {
            Button {
                NSApp.terminate(nil)
            } label: {
                quitTitle
            }
            .keyboardShortcut("q")
            .help(quitHelp)
        }
    }
}

#if DEBUG
    #Preview("Leave button") {
        VStack(spacing: ThawSpacing.gutter) {
            ForEach([false, true], id: \.self) { isReplay in
                OnboardingLeaveButton(
                    isReplay: isReplay,
                    closeTitle: Text("Close"),
                    quitTitle: Text("Quit Sample"),
                    quitHelp: Text("Quit Sample without granting access"),
                    close: { /* Preview only. */ }
                )
            }
        }
        .buttonStyle(.settingsGlass)
        .padding()
    }
#endif
