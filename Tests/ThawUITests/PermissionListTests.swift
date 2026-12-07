//
//  PermissionListTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

@MainActor
@Suite("Permission list")
struct PermissionListTests {
    @Observable
    final class Stub: PermissionRowPresentable, Identifiable {
        let titleText = Text(verbatim: "Reading")
        let iconName = "eye"
        let iconColor = Color.blue
        let isRequired = true
        var hasPermission = false
        let wasDeclined = false
        let hasSettingsPane = true
        var awaitingPromptAnswer = false
        var waitsAfterDecline = false
        var offersChoosingFileAgain = false
        @ObservationIgnored private(set) var subtitleRequests: [Bool] = []

        func rowSubtitle(grantedWhileShown: Bool) -> Text {
            subtitleRequests.append(grantedWhileShown)
            return Text(verbatim: "What it is for")
        }

        func performRequest() { /* never pressed here */ }
        func openSettingsPane() { /* never pressed here */ }
    }

    private static let strings = PermissionListStrings(
        status: PermissionStrings(optional: "Extra", granted: "Allowed", grantAccess: "Allow", openSettings: "Go to Settings"),
        waitingForAccess: "Holding on",
        chooseFile: "Pick a file",
        waiting: "Holding"
    )

    private func size(_ configure: (Stub) -> Void = { _ in /* as it starts */ }) -> CGSize {
        let permission = Stub()
        configure(permission)
        return NSHostingView(rootView: PermissionRow(permission: permission, strings: Self.strings)).fittingSize
    }

    @Test("A row keeps its size while a prompt is up, its control hidden rather than removed")
    func waitingKeepsSize() {
        #expect(size { $0.awaitingPromptAnswer = true } == size())
    }

    @Test("A declined file panel puts the file button above the control")
    func fileButton() {
        #expect(size { $0.offersChoosingFileAgain = true }.height > size().height)
    }

    @Test("A row waiting on System Settings shows a spinner beside its control")
    func spinner() {
        #expect(size { $0.waitsAfterDecline = true }.width > size().width)
    }

    @Test("A grant made while the row is shown reaches the line under the title")
    func grantWhileShown() async {
        let permission = Stub()
        let render = OffscreenRender(PermissionRow(permission: permission, strings: Self.strings), size: CGSize(width: 480, height: 80))
        _ = try? render.pixels()
        #expect(!permission.subtitleRequests.contains(true))

        permission.hasPermission = true
        #expect(await render.settle { permission.subtitleRequests.contains(true) })
    }

    @Test("The list draws a row for each permission")
    func listGrows() {
        func height(_ count: Int) -> CGFloat {
            let list = PermissionList(permissions: (0 ..< count).map { _ in Stub() }, strings: Self.strings)
            return NSHostingView(rootView: list).fittingSize.height
        }
        #expect(height(2) > height(1) * 2, "two rows and the divider between them")
    }
}
