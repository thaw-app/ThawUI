//
//  CustomTooltip.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import Cocoa

// MARK: - CustomTooltipPanel

/// Native-looking tooltip with custom display timing.
public final class CustomTooltipPanel: NSPanel {
    public static let shared = CustomTooltipPanel()

    /// Owner token prevents other owners from dismissing the shared tooltip.
    private(set) var currentOwner: AnyHashable?

    /// Missed hover exits must not strand the singleton onscreen.
    /// Each show rearms the watchdog; it dismisses after 10 seconds without a refresh.
    private var hideWatchdog: Timer?

    /// Until then, a tooltip asked for skips its delay.
    private var warmUntil: TimeInterval = 0
    /// Tells a fade that another show or dismissal overtook it.
    private var leaveToken = 0
    private(set) var isLeaving = false

    static let warmth: TimeInterval = 0.4
    static let leaveDuration: TimeInterval = 0.15
    static let glideDuration: TimeInterval = 0.18

    var isWarm: Bool {
        ProcessInfo.processInfo.systemUptime < warmUntil
    }

    private let label: NSTextField = {
        let field = NSTextField(labelWithString: "")
        field.font = .toolTipsFont(ofSize: NSFont.smallSystemFontSize)
        field.textColor = .labelColor
        field.backgroundColor = .clear
        field.isBezeled = false
        field.isEditable = false
        field.isSelectable = false
        field.translatesAutoresizingMaskIntoConstraints = false
        field.setContentHuggingPriority(.required, for: .horizontal)
        field.setContentHuggingPriority(.required, for: .vertical)
        return field
    }()

    private let glassView: NSGlassEffectView = {
        let view = NSGlassEffectView()
        view.cornerRadius = 4
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        // Stay above ThawBarPanel's mainMenu + 1 level so grid items cannot obscure tooltips.
        level = .mainMenu + 2
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        animationBehavior = .none
        hidesOnDeactivate = false

        let contentView = NSView()
        contentView.translatesAutoresizingMaskIntoConstraints = false

        let labelContainer = NSView()
        labelContainer.translatesAutoresizingMaskIntoConstraints = false
        labelContainer.addSubview(label)

        glassView.contentView = labelContainer
        contentView.addSubview(glassView)
        self.contentView = contentView

        NSLayoutConstraint.activate([
            glassView.topAnchor.constraint(equalTo: contentView.topAnchor),
            glassView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            glassView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            glassView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            label.topAnchor.constraint(equalTo: labelContainer.topAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: labelContainer.leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: labelContainer.trailingAnchor, constant: -6),
            label.bottomAnchor.constraint(equalTo: labelContainer.bottomAnchor, constant: -2),
        ])
    }

    /// The owner token prevents other callers from dismissing this tooltip.
    public func show(text: String, near point: CGPoint, in screen: NSScreen?, owner: AnyHashable? = nil) {
        label.stringValue = text
        label.sizeToFit()

        let padding = NSSize(width: 12, height: 4)
        let labelSize = label.intrinsicContentSize
        let panelSize = NSSize(
            width: labelSize.width + padding.width,
            height: labelSize.height + padding.height
        )

        let screens = NSScreen.screens.map { (frame: $0.frame, visibleFrame: $0.visibleFrame) }
        guard let origin = Self.placementOrigin(
            for: panelSize,
            near: point,
            screens: screens,
            preferred: screen?.frame
        ) else {
            // Stale or parked bounds outside all screens cannot place a tooltip safely.
            return
        }

        let target = NSRect(origin: origin, size: panelSize)
        let glideStart = isLeaving && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            ? Self.glideStart(from: frame, to: target)
            : nil
        endLeaving()

        currentOwner = owner
        place(at: glideStart ?? target)
        orderFrontRegardless()
        if glideStart != nil {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Self.glideDuration
                context.timingFunction = ThawMotion.softLanding
                animator().setFrame(target, display: true)
            }
        }

        // Rearm on every show to prevent a stuck owner from pinning the tooltip indefinitely.
        hideWatchdog?.invalidate()
        hideWatchdog = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.forceDismiss()
            }
        }
    }

    /// Where a tooltip starts so it slides on from the one leaving: its own size, centered on the old one.
    /// nil when the two are too far apart to read as one tooltip moving.
    static nonisolated func glideStart(from old: NSRect, to target: NSRect) -> NSRect? {
        guard hypot(target.midX - old.midX, target.midY - old.midY) <= 160 else { return nil }
        return NSRect(x: old.midX - target.width / 2, y: old.maxY - target.height, width: target.width, height: target.height)
    }

    /// Sets the frame through a zero-length animation, which also ends a glide still running.
    private func place(at frame: NSRect) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            animator().setFrame(frame, display: true)
        }
    }

    private func endLeaving() {
        leaveToken &+= 1
        guard isLeaving else { return }
        isLeaving = false
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            animator().alphaValue = 1
        }
    }

    /// Fades the tooltip out as the pointer leaves its view. Until it is gone, the next tooltip slides on from it,
    /// and for a moment after that the next one still shows without its delay.
    func leave(owner: AnyHashable) {
        guard isVisible, owner == currentOwner else { return }
        currentOwner = nil
        warmUntil = ProcessInfo.processInfo.systemUptime + Self.warmth
        stopWatchdog()
        leaveToken &+= 1
        isLeaving = true
        let token = leaveToken
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.leaveDuration
            animator().alphaValue = 0
        }
        Task {
            try? await Task.sleep(for: .seconds(Self.leaveDuration))
            guard token == leaveToken else { return }
            orderOut(nil)
            endLeaving()
        }
    }

    /// Clamp to the screen containing point; return nil for stale or parked coordinates outside all screens.
    /// preferred only breaks ties between overlapping screens that contain point.
    static nonisolated func placementOrigin(
        for panelSize: NSSize,
        near point: NSPoint,
        screens: [(frame: NSRect, visibleFrame: NSRect)],
        preferred: NSRect?
    ) -> NSPoint? {
        let candidates = screens.filter { $0.frame.contains(point) }
        guard !candidates.isEmpty else {
            return nil
        }

        let match: (frame: NSRect, visibleFrame: NSRect) = if let preferred, let preferredMatch = candidates.first(where: { $0.frame == preferred }) {
            preferredMatch
        } else {
            candidates[0]
        }

        let screenFrame = match.visibleFrame

        // Position: centered horizontally below the cursor, offset down by 18pt.
        var origin = NSPoint(
            x: point.x - panelSize.width / 2,
            y: point.y - panelSize.height - 18
        )

        origin.x = max(screenFrame.minX + 2, min(origin.x, screenFrame.maxX - panelSize.width - 2))
        origin.y = max(screenFrame.minY + 2, min(origin.y, screenFrame.maxY - panelSize.height - 2))

        return origin
    }

    /// Dismiss only for a matching owner; nil dismisses unconditionally.
    public func dismiss(owner: AnyHashable? = nil) {
        // One already leaving belongs to nobody, and the next tooltip needs it to slide on from.
        if let owner, isLeaving || (currentOwner != nil && owner != currentOwner) {
            return
        }
        forceDismiss()
    }

    private func stopWatchdog() {
        hideWatchdog?.invalidate()
        hideWatchdog = nil
    }

    /// The watchdog dismisses regardless of owner after its timeout.
    private func forceDismiss() {
        currentOwner = nil
        warmUntil = 0
        orderOut(nil)
        endLeaving()
        stopWatchdog()
    }
}

// MARK: - CustomTooltipController

/// Each view needing delayed tooltips owns a controller for the shared panel.
@MainActor
public final class CustomTooltipController {
    private var timer: Timer?
    private weak var view: NSView?

    /// A unique identifier for this controller, used as the tooltip owner token.
    private let id = UUID()

    /// Also the view's VoiceOver help, which never sees the tooltip panel.
    public var text: String {
        didSet { applyAccessibilityHelp() }
    }

    /// The help this controller set, so help from the view's owner is left alone.
    private var appliedHelp: String?

    public init(text: String, view: NSView? = nil) {
        self.text = text
        self.view = view
        applyAccessibilityHelp()
    }

    isolated deinit {
        timer?.invalidate()
    }

    @MainActor
    public func scheduleShow(delay: TimeInterval) {
        cancel()
        if delay <= 0 || CustomTooltipPanel.shared.isWarm {
            showNow()
        } else {
            timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                Task { @MainActor in
                    self?.showNow()
                }
            }
        }
    }

    @MainActor
    public func cancel() {
        timer?.invalidate()
        timer = nil
        CustomTooltipPanel.shared.dismiss(owner: id)
    }

    /// For the pointer moving off the view: like cancel, but the tooltip fades, and the next one follows on from it.
    /// Use cancel for a click or a closing panel, where the tooltip has to go at once.
    @MainActor
    public func pointerLeft() {
        timer?.invalidate()
        timer = nil
        CustomTooltipPanel.shared.leave(owner: id)
    }

    /// Leaves help the view's owner set, and gives none when the text only repeats the view's label.
    private func applyAccessibilityHelp() {
        guard let view else { return }
        let current = view.accessibilityHelp()
        guard current == nil || current == appliedHelp else { return }
        let help = text.isEmpty || text == view.accessibilityLabel() ? nil : text
        view.setAccessibilityHelp(help)
        appliedHelp = help
    }

    @MainActor
    private func showNow() {
        guard let view, let window = view.window else { return }

        let viewCenter = NSPoint(x: view.bounds.midX, y: view.bounds.minY)
        let windowPoint = view.convert(viewCenter, to: nil)
        let screenPoint = window.convertPoint(toScreen: windowPoint)

        CustomTooltipPanel.shared.show(
            text: text,
            near: screenPoint,
            in: window.screen,
            owner: id
        )
    }
}
