//
//  UpdateChannelTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Testing
@testable import ThawUI

@Suite("Update channels")
struct UpdateChannelTests {
    @Test("Alpha gets betas too, so an alpha build updates to the next beta")
    func alphaIncludesBeta() {
        #expect(UpdateChannel.alpha.allowedSparkleChannels.isSuperset(of: UpdateChannel.beta.allowedSparkleChannels))
        #expect(UpdateChannel.alpha.allowedSparkleChannels.contains("alpha"))
    }

    @Test("Beta doesn't get alphas, and Stable gets only the default channel")
    func betaAndStable() {
        #expect(!UpdateChannel.beta.allowedSparkleChannels.contains("alpha"))
        #expect(UpdateChannel.stable.allowedSparkleChannels.isEmpty)
    }

    @Test("A channel offers the builds Sparkle installs on it")
    func offers() {
        #expect(UpdateChannel.allCases.allSatisfy { $0.offers(.stable) && $0.offers($0) })
        #expect(UpdateChannel.alpha.offers(.beta))
        #expect(!UpdateChannel.beta.offers(.alpha))
        #expect(!UpdateChannel.stable.offers(.beta))
    }

    @Test("About says the running build stays only when the chosen channel doesn't install it", arguments: [
        ("3.0.2-beta", UpdateChannel.stable, true),
        ("3.1.0-alpha.1", .beta, true),
        ("3.0.2-beta", .beta, false),
        ("3.0.2-beta", .alpha, false),
        ("3.0.1", .stable, false),
    ])
    func staysOnNote(version: String, chosen: UpdateChannel, shown: Bool) {
        let strings = AboutUpdateStrings(
            updateChannel: "Channel",
            automaticUpdates: "Automatic",
            checkNow: "Check",
            notChecked: "Never",
            lastChecked: { "Checked \($0)" },
            channelName: { "\($0.rawValue)" },
            automaticUpdatesName: { "\($0)" },
            automaticUpdatesShortName: { "\($0)" },
            staysOn: { version, channel in "Stays on \(version) until \(channel)" }
        )
        let note = strings.staysOnNote(runningVersion: version, chosen: chosen)
        #expect((note != nil) == shown)
        if let note {
            #expect(String(localized: note) == "Stays on \(version) until \(chosen.rawValue)")
        }
    }
}
