// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import CoreGraphics
import Foundation

/// Pages made of switches, one for every feature on them: the whole Desk room,
/// and one page each in Keep, Play and Mac.
enum NotchFeaturePages {
    static let pages: [NotchModule] = [.windows, .dock, .mouse, .keyboard, .helpers, .sound, .display]

    static func features(_ page: NotchModule) -> [AppFeature] {
        let features: [AppFeature]
        switch page {
        case .windows: features = [.switcher, .windowLayout, .windowMaximizer, .autoQuit, .spacesOrder]
        case .dock: features = [.dockPreview, .dockClick]
        case .mouse:
            features = [.scrollInverter, .scrollHorizontal, .smoothScroll, .linearScroll, .scrollSpeed, .scrollZoom,
                        .mouseAcceleration, .focusFollowsMouse, .mouseNavigation, .mouseButtonShortcuts,
                        .middleClick, .mouseClickDebounce]
        case .keyboard: features = [.superKey, .quitWindowProtection, .keyboardDebounce]
        case .helpers:
            features = [.textSnippets, .pastePlain, .urlCleaner, .finderCutPaste, .finderRename, .finderNewFile,
                        .diskImageInstaller]
        case .sound: features = [.soundOutputSwitcher, .audioPriority, .musicBlock]
        case .display: features = [.extraBrightness, .bluetoothSleep]
        default: features = []
        }
        return features.filter(\.isReleased)
    }

    /// A feature is on once it is installed and one of its own switches is on.
    /// One without a switch works as soon as it is installed.
    static func isOn(_ feature: AppFeature, in defaults: UserDefaults = .standard) -> Bool {
        guard feature.isAvailable(in: defaults) else { return false }
        return feature.enabledKeys.isEmpty || feature.enabledKeys.contains(where: defaults.bool(forKey:))
    }

    /// The permissions a feature that is on still waits for.
    static func missing(_ feature: AppFeature, accessibility: Bool, screenRecording: Bool,
                        in defaults: UserDefaults = .standard) -> AppPermission? {
        guard isOn(feature, in: defaults) else { return nil }
        if !accessibility, AppFeature.activeFeatures(using: .accessibility, defaults: defaults).contains(feature) {
            return .accessibility
        }
        if !screenRecording, AppFeature.activeFeatures(using: .screenRecording, defaults: defaults).contains(feature) {
            return .screenRecording
        }
        return nil
    }

    // MARK: Layout

    static let rowHeight: CGFloat = 40
    static let rowSpacing: CGFloat = 4
    static let columnSpacing: CGFloat = 22
    static let columnMinimum: CGFloat = 270
    static let layoutsHeight: CGFloat = 70
    static let layoutsSpacing: CGFloat = 12

    static func columns(width: CGFloat) -> Int { width >= columnMinimum * 2 + columnSpacing ? 2 : 1 }

    static func height(_ page: NotchModule, width: CGFloat) -> CGFloat {
        let rows = CGFloat((features(page).count + columns(width: width) - 1) / columns(width: width))
        return rows * rowHeight + max(0, rows - 1) * rowSpacing + (page == .windows ? layoutsHeight + layoutsSpacing : 0)
    }

    /// The places offered for the front window, most used first.
    static let layouts: [WindowLayoutAction] = [
        .leftHalf, .rightHalf, .topHalf, .bottomHalf, .maximize, .center, .leftThird, .rightTwoThirds, .restore,
    ]
}
