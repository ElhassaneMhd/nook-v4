// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

#if NOOK_DEVELOPMENT
import AppKit
import SwiftUI

/// Opens every page of the real island in an unseen window and saves each as
/// a picture, so a change to the look can be checked page by page:
/// `Nook --rooms-pictures <folder>`. Preferences come from launch arguments,
/// such as `-notchStyle light`.
enum NotchRoomsProbe {
    static let flag = "--rooms-pictures"

    static func runAndExit(folder: String) -> Never {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        Task { @MainActor in
            let service = NotchService.shared
            service.syncWithPreferences()
            for module in service.modules where module != .camera {
                for _ in 0..<4 {
                    service.open(module, takeFocus: false)
                    hide()
                    try? await Task.sleep(for: .milliseconds(1300))
                    hide()
                    if service.expanded { break }
                    // Someone using the Mac meanwhile can close it.
                    print("closed on \(module.rawValue), opening it again")
                }
                save(to: folder + "/\(module.room.rawValue)-\(module.rawValue).png")
            }
            service.toggleSections()
            try? await Task.sleep(for: .milliseconds(1300))
            save(to: folder + "/search.png")
            // A tab returns to the page last open in its room, and closes the search.
            service.open(.video, takeFocus: false)
            service.open(room: .keep)
            let left = service.openRoom == .keep && !service.showingSections
            service.open(room: .play)
            guard left, service.selected == .video else { print("ROOMS FAILED: the tab lost its page"); exit(1) }
            // The page each tool opens in Settings, for the ones turned on.
            let settings = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 960, height: 680), styleMask: [.titled],
                                    backing: .buffered, defer: false)
            settings.contentViewController = NSHostingController(rootView: SettingsView())
            settings.setContentSize(CGSize(width: 960, height: 680))
            settings.alphaValue = 0
            settings.ignoresMouseEvents = true
            settings.orderFrontRegardless()
            for tool in NotchFeaturePages.features(.upkeep) where tool.isAvailable {
                SettingsRouter.shared.request(tool.settingsDestination)
                try? await Task.sleep(for: .milliseconds(1500))
                guard let view = settings.contentView,
                      let picture = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                view.cacheDisplay(in: view.bounds, to: picture)
                try? picture.representation(using: .png, properties: [:])?
                    .write(to: URL(fileURLWithPath: folder + "/settings-\(tool.rawValue).png"))
            }
            settings.orderOut(nil)
            // Every switch, apart from those that would change this Mac or its Finder menu.
            let writesToSystem: Set<AppFeature> = [.spacesOrder, .mouseAcceleration, .superKey, .audioPriority,
                                                   .extraBrightness, .bluetoothSleep, .finderNewFile]
            for feature in NotchFeaturePages.pages.flatMap(NotchFeaturePages.features) where !writesToSystem.contains(feature) {
                NotchFeaturePages.set(feature, on: true)
                let on = NotchFeaturePages.isOn(feature)
                NotchFeaturePages.set(feature, on: false)
                guard on, !NotchFeaturePages.isOn(feature), !feature.isAvailable else {
                    print("SWITCH FAILED: \(feature.rawValue) on \(on), after off \(NotchFeaturePages.isOn(feature)), installed \(feature.isAvailable)"); exit(1)
                }
            }
            print("SWITCHES OK")
            print("ROOMS PICTURES OK")
            exit(0)
        }
        app.run()
        exit(1)
    }

    @MainActor private static func hide() {
        for window in NSApp.windows { window.alphaValue = 0; window.ignoresMouseEvents = true }
    }

    @MainActor private static func save(to path: String) {
        guard let view = NSApp.windows.compactMap({ $0 as? NotchPanel }).max(by: { $0.frame.width < $1.frame.width })?.contentView,
              let picture = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { print("no window for \(path)"); return }
        view.cacheDisplay(in: view.bounds, to: picture)
        try? picture.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
#endif
