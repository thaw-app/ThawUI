//
//  OnboardingPageTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

@MainActor
@Suite("Onboarding page")
struct OnboardingPageTests {
    private static let width: CGFloat = 560

    private func page(_ layout: OnboardingPageLayout, contentHeight: CGFloat) -> some View {
        OnboardingPage(layout: layout) {
            Color.clear.frame(height: contentHeight)
        } footer: {
            OnboardingQuitButton(title: "Quit", help: "Quit without finishing")
            OnboardingContinueButton(title: "Next") { /* never pressed here */ }
        }
    }

    /// A page of the flow as the apps build one: its content, then the way out and the way on.
    private func flowPage(isReplay: Bool, @ViewBuilder content: () -> some View) -> some View {
        OnboardingPage(layout: .fitted(width: Self.width), content: content) {
            leaveButton(isReplay: isReplay)
            Spacer(minLength: ThawSpacing.base)
            OnboardingContinueButton(title: "Next") { /* never pressed here */ }
        }
    }

    /// The page's size as the window takes it: as wide as the window, as tall as what it holds. The content's
    /// height is measured as it lays out, so the page settles over a few passes.
    private func size(of page: some View) async -> NSSize {
        let view = NSHostingView(rootView: page)
        for _ in 0 ..< 5 {
            view.layoutSubtreeIfNeeded()
            try? await Task.sleep(for: .milliseconds(5))
        }
        return view.fittingSize
    }

    private func leaveButton(isReplay: Bool) -> OnboardingLeaveButton {
        OnboardingLeaveButton(
            isReplay: isReplay,
            closeTitle: Text(verbatim: "Close"),
            quitTitle: Text(verbatim: "Quit the Sample App"),
            quitHelp: Text(verbatim: "Quit without finishing")
        ) { /* never pressed here */ }
    }

    @Test("A filling page puts its button bar under its content")
    func fillLayout() {
        let height = NSHostingView(rootView: page(.fill, contentHeight: 200)).fittingSize.height
        #expect(height > 200 + 2 * ThawSpacing.section)
    }

    @Test(arguments: [false, true])
    func everyPageIsAsWideAsTheWindowAndAsTallAsItsContent(isReplay: Bool) async {
        let header = OnboardingHeader(title: Text(verbatim: "Allow access"), message: Text(verbatim: "Nothing is asked until you click."))
        let pages: [AnyView] = [
            AnyView(flowPage(isReplay: isReplay) { header }),
            AnyView(flowPage(isReplay: isReplay) {
                VStack(spacing: ThawSpacing.gutter) {
                    header
                    Color.clear.frame(height: 160).onboardingCard()
                }
            }),
        ]
        for page in pages {
            let size = await size(of: page)
            #expect(size.width == Self.width)
            #expect(size.height > 100 && size.height < 800)
        }
    }

    @Test func aPageTallerThanTheScreenAllowsScrollsAndKeepsItsButtonsInReach() async {
        let page = OnboardingPage(layout: .fitted(width: Self.width)) {
            Color.clear.frame(height: 5000)
        } footer: {
            Button(action: { /* never pressed here */ }, label: { Text(verbatim: "Continue") })
        }
        let limit = OnboardingPage<Color, Button<Text>>.contentLimit(screenHeight: NSScreen.main?.visibleFrame.height)
        let height = await size(of: page).height
        #expect(height > limit && height < limit + 120, "the content stops at the limit and the button bar stays below it")
        #expect(OnboardingPage<Color, Button<Text>>.contentLimit(screenHeight: 800) == 620)
        #expect(OnboardingPage<Color, Button<Text>>.contentLimit(screenHeight: 300) == 240, "a tiny screen still shows some content")
        #expect(OnboardingPage<Color, Button<Text>>.contentLimit(screenHeight: nil) == 620)
    }

    @Test("A page leaves by Close when it was opened again from Settings, and by Quit otherwise")
    func leaveButtonTitles() {
        let close = NSHostingView(rootView: leaveButton(isReplay: true)).fittingSize.width
        let quit = NSHostingView(rootView: leaveButton(isReplay: false)).fittingSize.width
        #expect(quit > close)
    }

    @Test("The continue button takes a resource or text the app already resolved")
    func continueTitles() {
        let resource = OnboardingContinueButton(title: "Next") { /* never pressed here */ }
        let text = OnboardingContinueButton(title: Text(verbatim: "Next")) { /* never pressed here */ }
        #expect(NSHostingView(rootView: resource).fittingSize == NSHostingView(rootView: text).fittingSize)
    }
}
