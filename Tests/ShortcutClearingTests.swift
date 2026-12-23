// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Foundation

/// The generator supplies the production row actions, registrars, takeover,
/// recording lifecycle, snippet sync and backup import. Only OS calls, windows
/// and unrelated feature services are doubles. No real hotkey or tap is installed.
/// Native SwiftUI rendering and physical keyboard delivery remain integration checks.
enum ShortcutClearingTests {
    enum UserDefaults {
        static let suiteName = "vorss.tests.shortcut-clearing.\(UUID().uuidString)"
        static let standard = Foundation.UserDefaults(suiteName: suiteName)!
        static func reopened() -> Foundation.UserDefaults {
            Foundation.UserDefaults(suiteName: suiteName)!
        }
    }

    typealias EventHotKeyRef = Int
    typealias EventHandlerRef = Int

    struct RegisteredKey: Equatable {
        let code: UInt32
        let modifiers: UInt32
        init(_ shortcut: GlobalShortcut) {
            code = shortcut.carbonKeyCode
            modifiers = shortcut.carbonModifiers
        }
        init(code: UInt32, modifiers: UInt32) {
            self.code = code
            self.modifiers = modifiers
        }
    }
    static var registrations: [Int: RegisteredKey] = [:]
    static var nextReference = 0
    static var registrationAttempts = 0
    static var refuseRegistration = false

    static func GetEventDispatcherTarget() -> Int { 0 }
    @discardableResult
    static func InstallEventHandler(_ target: Int,
                                   _ handler: @escaping (Int?, Int?, UnsafeMutableRawPointer?) -> OSStatus,
                                   _ count: Int, _ spec: inout EventTypeSpec,
                                   _ data: UnsafeMutableRawPointer?, _ ref: inout EventHandlerRef?) -> OSStatus {
        ref = 1
        return noErr
    }
    @discardableResult
    static func GetEventParameter(_ event: Int, _ name: EventParamName, _ type: EventParamType,
                                 _ actualType: UnsafeMutablePointer<EventParamType>?, _ size: Int,
                                 _ actualSize: UnsafeMutablePointer<Int>?, _ id: inout EventHotKeyID) -> OSStatus {
        noErr
    }
    static func RegisterEventHotKey(_ code: UInt32, _ modifiers: UInt32, _ id: EventHotKeyID,
                                   _ target: Int, _ options: Int, _ ref: inout EventHotKeyRef?) -> OSStatus {
        registrationAttempts += 1
        guard !refuseRegistration else { return OSStatus(-1) }
        nextReference += 1
        registrations[nextReference] = RegisteredKey(code: code, modifiers: modifiers)
        ref = nextReference
        return noErr
    }
    @discardableResult
    static func UnregisterEventHotKey(_ ref: EventHotKeyRef) -> OSStatus {
        registrations.removeValue(forKey: ref)
        return noErr
    }
    static func isRegistered(_ shortcut: GlobalShortcut) -> Bool {
        registrations.values.contains(RegisteredKey(shortcut))
    }

    enum SymbolicHotKeys {
        static var shortcuts: [Int32: GlobalShortcut] = [:]
        static var enabled: [Int32: Bool] = [:]
        static let setEnabled: ((Int32, Bool) -> CGError)? = { id, value in
            enabled[id] = value
            return .success
        }
        static let isEnabled: ((Int32) -> Bool)? = { enabled[$0] ?? false }
        static func liveEntries() -> [LiveSystemShortcut]? {
            // A nonempty table avoids the production fallback to the real
            // macOS preferences plist. This disabled row reserves nothing.
            let unused = LiveSystemShortcut(id: 511, shortcut: .shelfDefault, enabled: false)
            return [unused] + shortcuts.map {
                LiveSystemShortcut(id: $0.key, shortcut: $0.value, enabled: enabled[$0.key] ?? false)
            }
        }
    }
    enum NSWorkspace {
        static let shared = Workspace()
        static let didWakeNotification = Notification.Name("fixture.shortcut.wake")
        final class Workspace { let notificationCenter = NotificationCenter() }
    }
    enum NSSound { static func beep() {} }

    final class Window: NSObject {
        weak var firstResponder: AnyObject?
        var acceptsFocus = true
        func makeFirstResponder(_ responder: AnyObject) -> Bool {
            guard acceptsFocus else { return false }
            firstResponder = responder
            return true
        }
    }
    class NSButton: NSObject {
        var window: Window? = Window()
        var isEnabled = true
        var title = ""
        var acceptsFirstResponder: Bool { false }
        func resignFirstResponder() -> Bool { true }
        func viewDidMoveToWindow() {}
        func performKeyEquivalent(with event: NSEvent) -> Bool { false }
        func keyDown(with event: NSEvent) {}
        func flagsChanged(with event: NSEvent) {}
    }
    enum ShortcutRecordingTap {
        static var handler: ((Int64, GlobalShortcutModifiers, CGEventFlags) -> Void)?
        static func begin(_ callback: @escaping (Int64, GlobalShortcutModifiers, CGEventFlags) -> Void) {
            handler = callback
        }
        static func end() { handler = nil }
        static func press(_ code: Int64, modifiers: GlobalShortcutModifiers = []) {
            handler?(code, modifiers, [])
        }
    }
    final class AppSwitcher {
        static let shared = AppSwitcher()
        var capturing = false
        func setCapturingShortcut(_ value: Bool) { capturing = value }
    }
    final class Suspension {
        var count = 0
        func suspendShortcut() { count += 1 }
        func suspendShortcuts() { count += 1 }
    }
    enum ShelfService { static let shared = Suspension() }
    enum ClipboardHistoryService { static let shared = Suspension() }
    enum SoundOutputSwitcher { static let shared = Suspension() }
    enum WindowLayoutService { static let shared = Suspension() }
    final class FeatureRuntime {
        static let shared = FeatureRuntime()
        var lastSynced: [AppFeature] = []
        var onSync: ([AppFeature]) -> Void = { _ in }
        func sync(_ features: [AppFeature]) {
            lastSynced = features
            onSync(features)
        }
    }

    class LibraryState {
        var shortcutRegistrationFailed = false
        var isVisible = false
        var hides = 0
        var reloads = 0
        func hide() { hides += 1; isVisible = false }
        func reloadSnippets() { reloads += 1 }
        func refreshPanelLayout() {}
    }
    class RowState {
        struct English { let s = Strings.enUS }
        let l10n = English()
        let role: GlobalShortcutRole
        var includeInactiveConflicts = true
        var additionalConflict: (GlobalShortcut) -> String? = { _ in nil }
        var errorText: String?
        var pendingTakeOver: GlobalShortcut?
        var changes = 0
        var rawValue: String {
            get { UserDefaults.standard.string(forKey: role.storageKey) ?? role.defaultShortcut.storageValue }
            set { UserDefaults.standard.set(newValue, forKey: role.storageKey) }
        }
        init(_ role: GlobalShortcutRole) { self.role = role }
        func onChange() { changes += 1; sync(role) }
    }

    static func sync(_ role: GlobalShortcutRole) {
    }
    static func assigned(_ role: GlobalShortcutRole) -> GlobalShortcut? {
        role.assignedShortcut(storedValue: { UserDefaults.standard.string(forKey: $0) })
    }

    static func run(_ suite: TestSuite) {
        let defaults = UserDefaults.standard
        defaults.removePersistentDomain(forName: UserDefaults.suiteName)
        let registration = defaults.volatileDomain(forName: Foundation.UserDefaults.registrationDomain)
        defaults.register(defaults: Defaults.registeredDefaults)
        defaults.register(defaults: AppFeature.availabilityDefaults)
        let extraShortcut = GlobalShortcut(keyCode: Int64(kVK_F18), modifiers: [.control, .shift])
        let replacement = GlobalShortcut(keyCode: Int64(kVK_F17), modifiers: [.control, .shift])
        let systemShortcut = GlobalShortcut(keyCode: Int64(kVK_ANSI_4), modifiers: [.command, .shift])
        FeatureRuntime.shared.onSync = { features in
            if features.contains(.keepAwake) { sync(.keepAwake) }
            if features.contains(.colorPicker) {
            }
        }
        defer {
            FeatureRuntime.shared.onSync = { _ in }
            ShortcutRecordingTap.end()
            defaults.removePersistentDomain(forName: UserDefaults.suiteName)
            defaults.setVolatileDomain(registration, forName: Foundation.UserDefaults.registrationDomain)
        }

        let emojiKey = DefaultsKey.commandBarEmojiShortcut
        let original = GlobalShortcut.commandBarEmojiDefault
        let changed = GlobalShortcut(keyCode: Int64(kVK_ANSI_3), modifiers: [.command, .shift])
        SymbolicHotKeys.shortcuts = [50: original, 28: changed]
        SymbolicHotKeys.enabled = [50: true, 28: true]
        defaults.set(original.storageValue, forKey: emojiKey)
        // Even if a registration was possible before macOS began using this
        // combination, reconciling its claim must not suppress the new system key.
        suite.expect(SymbolicHotKeys.enabled[28] == true,
                     "a live claim without matching consent leaves the system key alone")

    }
}
