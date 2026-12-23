// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation
import Carbon.HIToolbox

/// The generated members are the real tile model, activation method and icon
/// methods. Only their environment is replaced: no windows, taps or capture.
enum QuickLauncherContract {
    static var events: [String] = []
    static var cameraInNotch = false
    enum ReviewDefaults { static var current: UserDefaults! }
    enum QuickLauncherService { static let columns = 3 }
    struct NSEvent {
        struct ModifierFlags: OptionSet {
            let rawValue: Int
            static let command = Self(rawValue: 1)
            static let control = Self(rawValue: 2)
            static let option = Self(rawValue: 4)
            static let shift = Self(rawValue: 8)
        }
        let keyCode: UInt16
        var modifierFlags: ModifierFlags = []
        var window: Window?
    }
    final class Window { var firstResponder: AnyObject? }
    final class NSTextView {
        var composing = false
        func hasMarkedText() -> Bool { composing }
    }

    struct State {
        var isActive = false
        var isMuted = false
        var warning: String?
        var isRecording = false
    }

    struct Deadline {
        let delay: Double
        static func now() -> Deadline { Deadline(delay: 0) }
        static func + (lhs: Deadline, rhs: Double) -> Deadline { Deadline(delay: lhs.delay + rhs) }
    }

    final class Queue {
        var jobs: [(Deadline, () -> Void)] = []
        func asyncAfter(deadline: Deadline, execute: @escaping () -> Void) {
            jobs.append((deadline, execute))
        }
        func drain() {
            let pending = jobs
            jobs.removeAll()
            pending.forEach { $0.1() }
        }
    }

    enum DispatchQueue { static let main = Queue() }
    struct Spy {
        let name: String
        func toggle() { events.append(name + ".toggle") }
        func capture() { events.append(name + ".capture") }
        func pick() { events.append(name + ".pick") }
        func show() { events.append(name + ".show") }
        func showInNotchIfEnabled() -> Bool {
            guard name == "camera", cameraInNotch else { return false }
            events.append("camera.notch")
            return true
        }
        func showHistoryWindow() { events.append(name + ".showHistoryWindow") }
        func activate() { events.append(name + ".activate") }
    }
    enum KeepAwakeManager { static let shared = Spy(name: "keepAwake") }
    enum MicMuteService { static let shared = Spy(name: "micMute") }
    enum ScreenTextService { static let shared = Spy(name: "screenOCR") }
    enum ScreenshotService { static let shared = Spy(name: "screenshot") }
    enum ScreenRecorderService { static let shared = Spy(name: "recorder") }
    enum ColorSamplerService { static let shared = Spy(name: "colorPicker") }
    enum CameraPreviewService { static let shared = Spy(name: "camera") }
    enum ScratchpadService { static let shared = Spy(name: "scratchpad") }
    enum ClipboardHistoryService { static let shared = Spy(name: "clipboard") }
    enum CleaningModeManager { static let shared = Spy(name: "cleaning") }

    static func run(_ suite: TestSuite) {
        let domain = "com.nook.tests.quick-launcher-presentation"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        ReviewDefaults.current = defaults
        defer {
            ReviewDefaults.current = nil
            defaults.removePersistentDomain(forName: domain)
        }
        for feature in AppFeature.allCases { defaults.set(true, forKey: feature.availabilityKey) }
        cameraInNotch = false
        events.removeAll()
        DispatchQueue.main.jobs.removeAll()
        cameraInNotch = true
        Launcher().run(.cameraPreview)
        suite.expect(events == ["camera.notch", "hide"] && DispatchQueue.main.jobs.isEmpty,
                     "an embedded camera switches the notch before hiding the launcher, without a close-and-reopen delay")
        cameraInNotch = false
        var tile = Tile()
        tile.micMute.isMuted = true
        suite.expect(tile.display(.micMute) == ("mic.slash.fill", true), "the launcher shows a confirmed active mute")
        tile.micMute.warning = "Partial mute"
        suite.expect(tile.display(.micMute) == ("exclamationmark.triangle", true),
                     "the launcher warns about incomplete confirmation while keeping the mute action active")
        suite.expect(tile.display(.screenRecorder) == ("record.circle", false),
                     "an idle recording tile offers recording")
        tile.recorder.isRecording = true
        suite.expect(tile.display(.screenRecorder) == ("stop.circle", true),
                     "an active recording tile offers stopping and shows its active state")
        suite.expect(QuickLauncherItem.allCases.allSatisfy { !tile.display($0).0.isEmpty },
                     "every tile has an icon")
        presentationContracts(suite)
        compositionContracts(suite)
        railContracts(suite)
    }

    private static func presentationContracts(_ suite: TestSuite) {
        let launcher = Launcher()
        let oldPresentation = launcher.presentationID
        launcher.isEditing = true
        launcher.editingOptionsItem = .clipboard
        launcher.prepareForPresentation()
        suite.expect(launcher.presentationID != oldPresentation && !launcher.isEditing
                     && launcher.editingOptionsItem == nil && launcher.selectedIndex == 0,
                     "a new presentation resets edit controls and selects its first available tile")
        events.removeAll()
        let enter = NSEvent(keyCode: UInt16(kVK_Return))
        suite.expect(launcher.handlePanelKey(enter) == nil && events == ["keepAwake.toggle"],
                     "Return activates the first item immediately after presentation")
        events.removeAll()
        suite.expect(launcher.handlePanelKey(NSEvent(keyCode: UInt16(kVK_ANSI_Keypad1))) == nil
                     && events == ["keepAwake.toggle"],
                     "the numeric keypad's 1 activates the first item like the top row's")
        launcher.candidates = []
        launcher.prepareForPresentation()
        events.removeAll()
        suite.expect(launcher.selectedIndex == nil && launcher.handlePanelKey(enter) == nil && events.isEmpty,
                     "an empty launcher has no imaginary initial action")
    }

    /// Each Esc step, reached while a utility's field holds an input method
    /// that is still composing: none may take the key from it.
    private static func compositionContracts(_ suite: TestSuite) {
        let field = NSTextView()
        let window = Window()
        window.firstResponder = field
        let escape = NSEvent(keyCode: UInt16(kVK_Escape), window: window)
    }

    /// Hover and the arrows both select, but only the arrows move the
    /// island's rail: scrolling to a hovered tile slid the next one under the
    /// pointer, and the rail kept going.
    private static func railContracts(_ suite: TestSuite) {
        let launcher = Launcher()
        launcher.prepareForPresentation()
        suite.expect(launcher.keyboardIndex == 0, "a new presentation starts the rail at its first tile")
        launcher.select(launcher.visibleItems[3])
        suite.expect(launcher.selectedIndex == 3 && launcher.keyboardIndex == nil,
                     "hovering a tile selects it without scrolling the rail")
        let right = NSEvent(keyCode: UInt16(kVK_RightArrow))
        suite.expect(launcher.handlePanelKey(right, flow: .columns(rows: 2)) == nil
                     && launcher.selectedIndex == 5 && launcher.keyboardIndex == 5,
                     "an arrow moves on from the hovered tile and scrolls the rail to the new one")
    }
}
