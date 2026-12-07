//
//  OnboardingPage.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3
//  Floe changes © 2026 René Jiménez, under the same license.

import AppKit
import SwiftUI

/// How an onboarding page takes its height.
public enum OnboardingPageLayout: Equatable, Sendable {
    /// The content fills the window, whatever size the app gives it.
    case fill
    /// The page is as wide as given and as tall as its content, which scrolls only when the page would be taller
    /// than the screen allows, so its buttons stay in reach.
    case fitted(width: CGFloat)
}

/// One screen of the onboarding window: its content, then a bar with the page's buttons in the app's
/// own styles, as Thaw's sheets lay them out.
public struct OnboardingPage<Content: View, Footer: View>: View {
    private let layout: OnboardingPageLayout
    private let content: Content
    private let footer: Footer

    /// The content's own height, measured inside the scroll view.
    @State private var contentHeight: CGFloat = 0

    public init(
        layout: OnboardingPageLayout = .fill,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer
    ) {
        self.layout = layout
        self.content = content()
        self.footer = footer()
    }

    /// What the window may give the content: the screen's visible height, less the title bar, the button bar and a margin.
    static func contentLimit(screenHeight: CGFloat?) -> CGFloat {
        max((screenHeight ?? 800) - 180, 240)
    }

    public var body: some View {
        switch layout {
        case .fill:
            VStack(spacing: 0) {
                content
                    .padding(ThawSpacing.section)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()

                buttonBar
            }
            .background(VisualEffectBackground())
        case let .fitted(width):
            VStack(spacing: 0) {
                ScrollView {
                    content
                        .padding(ThawSpacing.section)
                        .frame(maxWidth: .infinity)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: min(contentHeight, Self.contentLimit(screenHeight: NSScreen.main?.visibleFrame.height)))

                Divider()

                buttonBar
            }
            .frame(width: width)
            .fixedSize(horizontal: false, vertical: true)
            .background(VisualEffectBackground())
        }
    }

    private var buttonBar: some View {
        HStack(spacing: ThawSpacing.base) {
            footer
        }
        .buttonStyle(.settingsGlass)
        .padding(.horizontal, ThawSpacing.section)
        .padding(.vertical, ThawSpacing.gutter)
    }
}

/// The button that moves the onboarding window on.
public struct OnboardingContinueButton: View {
    private let title: Text
    private let action: () -> Void

    public init(title: LocalizedStringResource, action: @escaping () -> Void) {
        self.init(title: Text(title), action: action)
    }

    /// For a title the app has already resolved.
    public init(title: Text, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            title
        }
        .buttonStyle(.thawProminent)
        .keyboardShortcut(.defaultAction)
    }
}

/// The onboarding window may have no close button, so its pages offer Quit.
public struct OnboardingQuitButton: View {
    private let title: LocalizedStringResource
    private let help: LocalizedStringResource

    /// The title names the app, such as "Quit Thaw". The help says what quitting here leaves undone.
    public init(title: LocalizedStringResource, help: LocalizedStringResource) {
        self.title = title
        self.help = help
    }

    public var body: some View {
        Button(title) {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
        .help(Text(help))
    }
}

#if DEBUG
    private struct OnboardingPagePreview: View {
        let layout: OnboardingPageLayout
        var paragraphs = 1

        var body: some View {
            OnboardingPage(layout: layout) {
                VStack(spacing: ThawSpacing.gutter) {
                    OnboardingHeader(title: Text("Allow access"), message: Text("Sample needs these to do its work. Checks stay on your Mac."))
                    ForEach(0 ..< paragraphs, id: \.self) { _ in
                        Text("A card of sample content for the preview.")
                            .frame(maxWidth: .infinity, minHeight: 120)
                            .onboardingCard()
                    }
                }
            } footer: {
                OnboardingQuitButton(title: "Quit Sample", help: "Quit Sample without granting access")
                Spacer(minLength: ThawSpacing.base)
                OnboardingContinueButton(title: "Continue", action: { /* Preview only. */ })
            }
        }
    }

    #Preview("Page, filling its window") {
        OnboardingPagePreview(layout: .fill)
            .frame(width: 560, height: 420)
    }

    #Preview("Page, fitted to its content") {
        OnboardingPagePreview(layout: .fitted(width: 560))
    }

    #Preview("Page, taller than the screen allows") {
        OnboardingPagePreview(layout: .fitted(width: 560), paragraphs: 12)
    }

    #Preview("Continue button, disabled") {
        OnboardingContinueButton(title: Text("Continue Without Access"), action: { /* Preview only. */ })
            .disabled(true)
            .padding()
    }
#endif
