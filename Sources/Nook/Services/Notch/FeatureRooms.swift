// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

extension AppFeature {
    /// The room a feature belongs to, in the island, Settings and the welcome
    /// alike. The island itself and what works everywhere have none.
    var room: NotchRoom? {
        switch self {
        case .notch, .notchGestures, .notchMascot, .commandBar:
            return nil
        case .notchCalendar, .notchTimer, .notchNotifications, .notchAgents, .notchWatch:
            return .now
        case .clipboardHistory, .shelf, .scratchpad, .screenshot, .screenRecorder, .screenOCR, .colorPicker,
             .mediaTools, .notchDownloads, .textSnippets, .pastePlain, .urlCleaner, .finderCutPaste, .finderRename,
             .finderNewFile, .diskImageInstaller:
            return .keep
        case .mixer, .soundOutputSwitcher, .audioPriority, .micMute, .musicBlock, .cameraPreview, .notchLyrics,
             .notchQueue, .notchLiveEqualizer:
            return .play
        case .switcher, .windowLayout, .windowMaximizer, .autoQuit, .spacesOrder, .dockPreview, .dockClick,
             .scrollInverter, .scrollHorizontal, .scrollZoom, .focusFollowsMouse, .smoothScroll, .linearScroll,
             .scrollSpeed, .mouseAcceleration, .mouseNavigation, .mouseButtonShortcuts, .middleClick,
             .mouseClickDebounce, .keyboardDebounce, .superKey, .quitWindowProtection:
            return .desk
        case .quickLauncher, .quickToggles, .quitApps, .cleaningMode, .cleaner, .uninstaller, .homebrew, .appUpdates,
             .radialMenu, .wallpaper, .killProcess, .portManager, .keepAwake, .brightness, .extraBrightness,
             .bluetoothSleep, .notchAccessories, .monitorCPU, .monitorGPU, .monitorMemory, .monitorNetwork,
             .monitorDisk, .monitorPower, .connectedDevices, .fanControl:
            return .mac
        }
    }

    static func features(in room: NotchRoom?) -> [AppFeature] { allCases.filter { $0.room == room } }
}
