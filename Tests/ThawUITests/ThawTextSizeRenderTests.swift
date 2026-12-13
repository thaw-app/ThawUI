//
//  ThawTextSizeRenderTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import SwiftUI
import Testing
@testable import ThawUI

/// What a text needed and what it got: its laid-out size, its one-line size, and its height at the width it got.
@MainActor
private final class FitLog {
    struct Fit {
        var shown = CGSize.zero
        var oneLine = CGSize.zero
        var wrapped: CGFloat = 0

        /// It needs more lines than it got, or it keeps one line that is narrower than the text.
        var isCutShort: Bool {
            wrapped > shown.height + 0.5 || (shown.width + 0.5 < oneLine.width && wrapped <= oneLine.height + 0.5)
        }
    }

    var fits: [String: Fit] = [:]
}

private extension View {
    func fitProbe(_ name: String, in log: FitLog) -> some View {
        onGeometryChange(for: CGSize.self, of: \.size) { log.fits[name, default: .init()].shown = $0 }
            .background {
                fixedSize().hidden()
                    .onGeometryChange(for: CGSize.self, of: \.size) { log.fits[name, default: .init()].oneLine = $0 }
            }
            .background {
                fixedSize(horizontal: false, vertical: true).hidden()
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { log.fits[name, default: .init()].wrapped = $0 }
            }
    }
}

/// The settings window's size, where extra large text has to fit.
private let settingsWindow = CGSize(width: 1018, height: 1400)

private struct SettingsPage: View {
    enum Page: String {
        case general = "General"
        case layout = "Menu Bar Layout"
        case shortcuts = "Keyboard Shortcuts"
        case about = "About"
    }

    let log: FitLog
    @Environment(\.thawTextSize) private var textSize
    @State private var isOn = true
    @State private var isOff = false
    @State private var seconds = 2.5
    @State private var window = 1
    @State private var tab = 0
    @State private var filter = ""
    @State private var hotkey: KeyCombination? = KeyCombination(key: .space, modifiers: [.command, .option])

    private static let hotkeyStrings = HotkeyRecorderStrings(
        typeShortcut: "Type a shortcut",
        recordShortcut: "Record a shortcut",
        cancel: "Cancel",
        clear: "Clear",
        record: "Record",
        spaceKey: "Space",
        reservedTitle: "Reserved",
        reservedMessage: "In use",
        chooseAnother: "OK"
    )

    var body: some View {
        HStack(spacing: 0) {
            ThawSidebar(
                rows: [.page(Page.general), .page(.layout), .heading("Input"), .page(.shortcuts), .gap, .page(.about)],
                current: .general,
                select: { _ in /* never pressed here */ },
                title: { Text(verbatim: $0.rawValue) },
                icon: { _ in Image(systemName: "keyboard") }
            )
            .frame(width: textSize.scaled(ThawSidebar<Page, Image>.width))
            Divider()
            ThawForm {
                ThawSection {
                    Text(verbatim: "Appearance").fitProbe("section header", in: log)
                } content: {
                    ThawTextSizePicker(strings: ThawTextSizeStrings(title: "Text size") { _ in "Extra Large" })
                    ThawPicker(selection: $window) {
                        Text(verbatim: "Match the system").tag(1)
                    } label: {
                        Text(verbatim: "Settings window").fitProbe("picker", in: log)
                    }
                    Toggle(isOn: $isOn) {
                        Text(verbatim: "Show setting descriptions").fitProbe("switch", in: log)
                    }
                    .annotation("Captions under each setting explain what it does.")
                    LabeledContent {
                        ThawTogglePills {
                            Toggle("Mon", isOn: $isOn)
                            Toggle("Tue", isOn: $isOff)
                            Toggle("Wed", isOn: $isOn)
                        }
                    } label: {
                        Text(verbatim: "Days").fitProbe("pills", in: log)
                    }
                } footer: {
                    Text(verbatim: "Applies to every window.").fitProbe("section footer", in: log)
                }
                ThawSection("Behavior") {
                    Toggle(isOn: $isOn) {
                        ThawRowLabel("Launch at login", detail: "Opens in the menu bar when you log in.")
                    }
                    SecondsSliderRow("Rehide after", value: $seconds, in: 0 ... 10, step: 0.5)
                    HotkeyRecorder(keyCombination: $hotkey, strings: Self.hotkeyStrings) {
                        Text(verbatim: "Show hidden items").fitProbe("hotkey", in: log)
                    }
                    LabeledContent {
                        HStack {
                            ThawBadge("Customized", tone: .tinted(.accentColor))
                            ThawBadge.beta("BETA")
                        }
                    } label: {
                        Text(verbatim: "Layout").fitProbe("badges", in: log)
                    }
                    Toggle(isOn: $isOff) {
                        Text(verbatim: "Remember the last search").fitProbe("checkbox", in: log)
                    }
                    .toggleStyle(.thawCheckbox(onValue: "On", offValue: "Off"))
                }
                ThawSection {
                    ThawTabStrip(
                        selection: $tab,
                        items: [.init(0, title: "Shown", systemImage: "eye"), .init(1, title: "Always Hidden", systemImage: "eye.trianglebadge.exclamationmark")]
                    )
                    SettingsFilterField(prompt: "Filter items", clearLabel: "Clear", text: $filter)
                }
            }
        }
    }
}

@MainActor
@Suite("Text size renders", .serialized)
struct ThawTextSizeRenderTests {
    private static func idealSizes(_ make: (ThawTextSize) -> some View) -> [CGSize] {
        ThawTextSize.allCases.map { NSHostingView(rootView: make($0).fixedSize()).fittingSize }
    }

    private static func growsAtEachStep(_ values: [CGFloat]) -> Bool {
        zip(values, values.dropFirst()).allSatisfy { $0 < $1 }
    }

    @Test("At the default size the settings page draws exactly as it does without a text size")
    func defaultDrawsAsBefore() async throws {
        let plain = OffscreenRender(SettingsPage(log: FitLog()), size: settingsWindow)
        let sized = OffscreenRender(SettingsPage(log: FitLog()).thawTextSize(.default), size: settingsWindow)
        await plain.settle { (try? plain.pixels())?.contains { $0 != 0 } == true }
        await sized.settle { (try? sized.pixels())?.contains { $0 != 0 } == true }
        #expect(try plain.pixels() == sized.pixels())
    }

    @Test("The settings page's text grows at each step and none of it is cut short in the settings window")
    func settingsPage() async {
        var widths: [String: [CGFloat]] = [:]
        for size in ThawTextSize.allCases {
            let log = FitLog()
            let render = OffscreenRender(SettingsPage(log: log).thawTextSize(size), size: settingsWindow)
            await render.settle { log.fits.count == 8 && log.fits.values.allSatisfy { $0.shown != .zero && $0.wrapped > 0 } }
            #expect(log.fits.count == 8, "\(log.fits.keys.sorted())")
            for (name, fit) in log.fits {
                #expect(!fit.isCutShort, "\(name) is cut short at \(size)")
                widths[name, default: []].append(fit.oneLine.width)
            }
        }
        for (name, values) in widths {
            #expect(Self.growsAtEachStep(values), "\(name) doesn't grow: \(values)")
        }
    }

    /// The point size of the words in the segmented control that make draws, at each text size.
    private static func segmentWords(_ make: () -> some View) throws -> [CGFloat] {
        func control(in view: NSView) -> NSSegmentedControl? {
            view as? NSSegmentedControl ?? view.subviews.lazy.compactMap(control).first
        }
        return try ThawTextSize.allCases.map { size in
            let host = NSHostingView(rootView: make().thawTextSize(size))
            host.layoutSubtreeIfNeeded()
            return try #require(control(in: host)?.font).pointSize
        }
    }

    @Test("The words inside ThawUI's controls are smaller at small text and larger at large and extra large")
    func controlWords() throws {
        guard #available(macOS 27, *) else { return }
        let segments = try Self.segmentWords { ThawTextSizePicker(strings: ThawTextSizeStrings(title: "Text size") { _ in "Large" }) }
        let tabs = try Self.segmentWords {
            ThawTabStrip(selection: .constant(0), items: [.init(0, title: "Hidden", systemImage: "eye.slash"), .init(1, title: "Always Hidden", systemImage: "eye")])
        }
        #expect(segments == [12, 13, 15, 17])
        #expect(tabs == [12, 13, 15, 17])

        let controls = [
            "segments": Self.idealSizes { ThawTextSizePicker(strings: ThawTextSizeStrings(title: "Text size") { _ in "Large" }).thawTextSize($0) },
            "pop-up": Self.idealSizes { ThawPicker("Window", selection: .constant(1)) { Text(verbatim: "Match the system").tag(1) }.labelsHidden().thawTextSize($0) },
            "menu": Self.idealSizes { ThawMenu { Button("Beta") { /* never pressed here */ } } title: { Text(verbatim: "Stable") }.thawTextSize($0) },
            "button": Self.idealSizes { Button("Check Now") { /* never pressed here */ }.buttonStyle(.settingsGlass).thawTextSize($0) },
        ]
        for (name, sizes) in controls {
            #expect(Self.growsAtEachStep(sizes.map(\.width)), "\(name): \(sizes)")
            #expect(sizes[0].height <= sizes[1].height && sizes[1].height < sizes[3].height, "\(name): \(sizes)")
        }
    }

    @Test("A small button stepped up to regular at extra large keeps a small button's title")
    func steppedButtonTitle() {
        func width(_ button: some View) -> CGFloat {
            NSHostingView(rootView: button.thawTextSize(.extraLarge).fixedSize()).fittingSize.width
        }
        let button = Button("Check Now") { /* never pressed here */ }.buttonStyle(.settingsGlass)
        #expect(width(button.thawControlSize(.small)) < width(button.controlSize(.regular)))
    }

    @Test("The sidebar's longest page name fits its width at every size")
    func sidebar() {
        let ideal = Self.idealSizes { size in
            ThawSidebar(
                rows: [ThawSidebarRow<Int>.page(0), .heading("Input")],
                current: 0,
                select: { _ in /* never pressed here */ },
                title: { _ in Text(verbatim: "Keyboard Shortcuts") },
                icon: { _ in Image(systemName: "keyboard") }
            )
            .thawTextSize(size)
        }
        #expect(Self.growsAtEachStep(ideal.map(\.width)))
        for (size, fitting) in zip(ThawTextSize.allCases, ideal) {
            #expect(fitting.width <= size.scaled(ThawSidebar<Int, Image>.width), "\(size)")
        }
    }

    @Test("Launcher rows grow with the text and fit the launcher at extra large")
    func launcherRows() throws {
        struct Row: Identifiable {
            let id: Int
        }
        let ideal = Self.idealSizes { size in
            VStack(spacing: 0) {
                SearchQueryField(prompt: "Search", text: .constant("se"), focusToken: 0) {
                    KeyCapView(text: "⌘")
                }
                LauncherResultList(rows: [Row(id: 0)], selection: 0, section: { _ in "Commands" }, select: { _ in }, activate: { _ in }) { _, selected in
                    PaletteRow(title: "Show Clipboard History", subtitle: "Counts down in the menu bar", selected: selected, matched: [0, 1]) {
                        ListRowIcon(source: .symbol("clipboard"))
                    } trailing: {
                        KeyCapView(systemImage: "return")
                    }
                }
                .frame(height: 120)
            }
            .thawTextSize(size)
        }
        let rows = Self.idealSizes { size in
            PaletteRow(title: "Show Clipboard History", subtitle: "Counts down in the menu bar", selected: false) {
                ListRowIcon(source: .symbol("clipboard"))
            } trailing: {
                KeyCapView(systemImage: "return")
            }
            .thawTextSize(size)
        }
        #expect(Self.growsAtEachStep(rows.map(\.height)))
        #expect(Self.growsAtEachStep(rows.map(\.width)))
        #expect(Self.growsAtEachStep(ideal.map(\.width)))
        #expect(try #require(ideal.last).width <= 680)
    }

    @Test("An onboarding card and the About page grow with the text")
    func onboardingAndAbout() throws {
        let cards = Self.idealSizes { size in
            OnboardingHeader(title: Text(verbatim: "Welcome to the app"), message: Text(verbatim: "A few steps and you're set."))
                .padding(ThawSpacing.gutter)
                .onboardingCard()
                .thawTextSize(size)
        }
        #expect(Self.growsAtEachStep(cards.map(\.height)))
        #expect(Self.growsAtEachStep(cards.map(\.width)))

        let about = Self.idealSizes { size in
            AboutSettingsPane(
                appName: "App",
                version: AboutVersionDetails(version: "3.0", build: "42", commit: "abc123", report: "App 3.0"),
                links: AboutLinks(sourceCode: nil, reportBug: nil, support: nil),
                copyright: Text(verbatim: "Copyright"),
                strings: AboutStrings(
                    tagline: "Keeps the menu bar tidy",
                    versionLabel: { "Version \($0) build \($1) commit \($2)" },
                    copied: "Done",
                    copyHelp: "Copy",
                    copyLabel: "Copy",
                    whatsNew: "News",
                    reportBug: "Bug",
                    more: "More",
                    sourceCode: "Code",
                    credits: "Thanks",
                    support: "Give"
                ),
                showWhatsNew: { /* never pressed here */ },
                showCredits: { /* never pressed here */ }
            )
            .thawTextSize(size)
        }
        #expect(Self.growsAtEachStep(about.map(\.height)))
        let detailWidth = settingsWindow.width - ThawTextSize.extraLarge.scaled(ThawSidebar<Int, Image>.width)
        #expect(try #require(about.last).width <= detailWidth)
    }
}
