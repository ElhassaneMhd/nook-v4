// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import Carbon.HIToolbox
import SwiftUI

enum HaloLayout {
    static let panel: CGFloat = 300
    static let backdrop: CGFloat = 268
    static let radius: CGFloat = 96
    static let orb: CGFloat = 34
    static let deadZone: CGFloat = 34
    static let reach: CGFloat = 190
}

/// What the ring shows. Owned by `HaloService`, drawn by `HaloRingView`.
final class HaloModel: ObservableObject {
    @Published var items: [NotchModule] = []
    @Published private(set) var hovered: Int?
    /// The light arc's angle, kept unwrapped so it always turns the short way.
    @Published private(set) var arcAngle: Double = 0
    @Published var visible = false
    @Published var sticky = false
    var onActivate: ((Int) -> Void)?
    var onDismiss: (() -> Void)?

    var geometry: HaloRingGeometry {
        HaloRingGeometry(count: items.count, radius: HaloLayout.radius,
                         deadZone: HaloLayout.deadZone, reach: HaloLayout.reach)
    }

    /// Returns whether the choice changed.
    @discardableResult
    func hover(_ index: Int?) -> Bool {
        guard index != hovered else { return false }
        if let index {
            var target = geometry.angle(of: index)
            if hovered == nil { arcAngle = target }
            while target - arcAngle > 180 { target -= 360 }
            while arcAngle - target > 180 { target += 360 }
            arcAngle = target
        }
        hovered = index
        return true
    }
}

/// Borderless and non-activating: the ring never takes focus from the app in use.
final class HaloPanel: NSPanel {
    init(model: HaloModel) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: HaloLayout.panel, height: HaloLayout.panel),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .popUpMenu
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isFloatingPanel = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let host = NSHostingView(rootView: HaloRingView(model: model))
        host.frame = NSRect(x: 0, y: 0, width: HaloLayout.panel, height: HaloLayout.panel)
        contentView = host
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Halo: a ring of island pages that opens at the pointer. Hold the shortcut,
/// point at a page and let go to open it; tap the shortcut to leave the ring
/// open and click a page instead.
final class HaloService {
    static let shared = HaloService()

    static let defaultModules: [NotchModule] = [.music, .clipboard, .files, .timer,
                                               .calendar, .scratchpad, .agents, .captures]

    private let hotkey = QuickToolHotkey(id: 90)
    private let escapeKey = QuickToolHotkey(id: 91)
    private let model = HaloModel()
    private var panel: HaloPanel?
    private var timer: Timer?
    private var clickMonitor: Any?
    private var shortcut = GlobalShortcut.haloDefault
    private var center = CGPoint.zero
    private var pressedAt: TimeInterval = 0
    private var awayTicks = 0
    private var generation = 0

    var isOpen: Bool { panel?.isVisible == true && model.visible }

    private init() {
        hotkey.onPress = { [weak self] in self?.shortcutPressed() }
        escapeKey.onPress = { [weak self] in self?.close() }
        model.onActivate = { [weak self] index in self?.activate(index) }
        model.onDismiss = { [weak self] in self?.close() }
    }

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        NotchSupport.isEnabled(in: defaults) && defaults.bool(forKey: DefaultsKey.haloEnabled)
    }

    static func modules(in defaults: UserDefaults = .standard) -> [NotchModule] {
        HaloSupport.pick(stored: defaults.string(forKey: DefaultsKey.haloModules),
                         available: NotchSupport.modules(in: defaults).map(\.rawValue),
                         defaults: defaultModules.map(\.rawValue))
            .compactMap(NotchModule.init(rawValue:))
    }

    /// Follows the island's own shortcut sync, so it also waits while a
    /// shortcut field is recording.
    func sync() {
        shortcut = GlobalShortcut.saved(for: DefaultsKey.haloShortcut, fallback: .haloDefault)
        let enabled = Self.isEnabled() && !ShortcutCapture.isCapturing
        hotkey.sync(enabled: enabled, shortcut: shortcut, storageKey: DefaultsKey.haloShortcut)
        if !enabled { close(animated: false) }
    }

    func stop() {
        hotkey.unregister()
        close(animated: false)
    }

    // MARK: - Opening and closing

    private func shortcutPressed() {
        if isOpen { close(); return }
        open()
    }

    private func open() {
        let items = Self.modules()
        guard !items.isEmpty else { return }
        generation += 1
        let panel = self.panel ?? HaloPanel(model: model)
        self.panel = panel

        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        let half = HaloLayout.panel / 2
        var point = pointer
        if let bounds = screen?.visibleFrame.insetBy(dx: half, dy: half), bounds.width > 0, bounds.height > 0 {
            point.x = min(max(point.x, bounds.minX), bounds.maxX)
            point.y = min(max(point.y, bounds.minY), bounds.maxY)
        }
        center = point
        panel.setFrame(NSRect(x: point.x - half, y: point.y - half, width: HaloLayout.panel, height: HaloLayout.panel),
                       display: false)

        model.items = items
        model.hover(nil)
        model.sticky = false
        model.visible = false
        panel.ignoresMouseEvents = true
        panel.orderFrontRegardless()
        DispatchQueue.main.async { [model] in model.visible = true }

        pressedAt = ProcessInfo.processInfo.systemUptime
        awayTicks = 0
        timer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func close(animated: Bool = true) {
        timer?.invalidate()
        timer = nil
        escapeKey.unregister()
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
        guard let panel, panel.isVisible else { return }
        panel.ignoresMouseEvents = true
        model.visible = false
        model.sticky = false
        let closing = generation
        let hide = { [weak self] in
            guard let self, self.generation == closing else { return }
            panel.orderOut(nil)
            self.model.hover(nil)
        }
        if animated { DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: hide) } else { hide() }
    }

    private func activate(_ index: Int) {
        guard model.items.indices.contains(index) else { return }
        let module = model.items[index]
        close()
        NotchService.shared.open(module)
    }

    // MARK: - Following the pointer and the keys

    private func tick() {
        let pointer = NSEvent.mouseLocation
        let offset = CGVector(dx: pointer.x - center.x, dy: pointer.y - center.y)
        if model.hover(model.geometry.index(at: offset)), model.hovered != nil, NotchSupport.usesHapticFeedback() {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }

        if model.sticky {
            // A ring left open closes once the pointer has been away a moment.
            awayTicks = hypot(offset.dx, offset.dy) > HaloLayout.reach + 40 ? awayTicks + 1 : 0
            if awayTicks > 36 { close() }
            return
        }

        let held = GlobalShortcutModifiers(eventFlags: NSEvent.modifierFlags)
        guard !held.isSuperset(of: shortcut.modifiers) else { return }
        if HaloPress.isTap(ProcessInfo.processInfo.systemUptime - pressedAt) {
            becomeSticky()
        } else if let index = model.hovered {
            activate(index)
        } else {
            close()
        }
    }

    private func becomeSticky() {
        model.sticky = true
        panel?.ignoresMouseEvents = false
        escapeKey.sync(enabled: true, shortcut: GlobalShortcut(keyCode: Int64(kVK_Escape), modifiers: []),
                       storageKey: "haloEscape")
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.close()
        }
    }
}
