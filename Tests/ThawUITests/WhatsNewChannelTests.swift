//
//  WhatsNewChannelTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Testing
@testable import ThawUI

@Suite("What's New channels")
struct WhatsNewChannelTests {
    @Test("A version's tag picks its channel", arguments: [
        ("3.0.0-alpha.11", UpdateChannel.alpha),
        ("3.0.0-alpha.4.1", .alpha),
        ("3.0.0-beta.3", .beta),
        ("2.0.1-rc.2", .beta),
        ("3.0.0", .stable),
        ("3.1.0", .stable),
    ])
    func channelFromVersion(version: String, channel: UpdateChannel) {
        #expect(UpdateChannel(version: version) == channel)
    }

    @Test("Each channel lists the releases it installs, in file order")
    @MainActor
    func splitsReleases() {
        let document = ChangelogDocument.parse("""
        ## [3.0.1] - 2026-12-15

        - Stable.

        ## [3.0.0-rc.2] - 2026-12-05

        - Beta.

        ## [3.0.0-alpha.17] - 2026-12-02

        - Alpha.
        """)
        let releases = ChangelogDocument.displayReleases(in: document)
        let versions = { (channel: UpdateChannel) in WhatsNewView.releases(releases, on: channel).map(\.version) }
        #expect(versions(.alpha) == ["3.0.1", "3.0.0-rc.2", "3.0.0-alpha.17"])
        #expect(versions(.beta) == ["3.0.1", "3.0.0-rc.2"])
        #expect(versions(.stable) == ["3.0.1"])
    }

    @Test("The page opens on the installed version, not a newer release", arguments: [
        (["3.0.0-beta.7", "3.0.0-beta.6", "3.0.0-beta.5"], "3.0.0-beta.6", "3.0.0-beta.6"),
        (["3.0.0-beta.6", "3.0.0-beta.5"], "3.0.0-beta.6", "3.0.0-beta.6"),
        (["3.0.0-beta.6", "3.0.0-beta.5"], "3.0.0-alpha.13", "3.0.0-beta.6"),
        (["3.0.0-beta.6"], "3.0.0-beta.7", "3.0.0-beta.6"),
        ([], "3.0.0-beta.6", nil),
    ] as [([String], String, String?)])
    @MainActor
    func opensOnInstalled(versions: [String], installed: String, expected: String?) {
        #expect(WhatsNewView.openingVersion(in: versions, installed: installed) == expected)
    }

    @Test("Each channel tab has its own icon")
    func channelIcons() {
        #expect(Set(UpdateChannel.allCases.map(\.systemImage)).count == UpdateChannel.allCases.count)
    }

    @Test("What's New has a tab for every channel, Stable first")
    func channelTabs() {
        #expect(UpdateChannel.allCases == [.stable, .beta, .alpha])
    }
}
