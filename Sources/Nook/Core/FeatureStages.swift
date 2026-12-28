// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// Features arrive in the stages listed in docs/ROOMS.md. One whose stage has
/// not come stays out of every list and cannot be switched on, whatever the
/// saved settings say, so nothing in it ever starts.
extension AppFeature {
    static let heldBack: Set<AppFeature> = [
        // Keep, Play and display
        .textSnippets, .pastePlain, .finderCutPaste, .finderRename, .finderNewFile, .urlCleaner, .diskImageInstaller,
        .soundOutputSwitcher, .audioPriority, .musicBlock, .extraBrightness, .bluetoothSleep,
        // Mac upkeep
        .quitApps, .cleaningMode, .cleaner, .uninstaller, .homebrew, .appUpdates, .radialMenu, .wallpaper,
        .killProcess, .portManager,
    ]

    var isReleased: Bool {
        #if NOOK_ALL_FEATURES
        return true // The test build reads the later stages too.
        #else
        return !Self.heldBack.contains(self)
        #endif
    }

    /// What every list of features shows, in catalog order.
    static let allCases: [AppFeature] = everyCase.filter(\.isReleased)
}
