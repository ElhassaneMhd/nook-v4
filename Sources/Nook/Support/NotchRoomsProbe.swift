// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

#if NOOK_DEVELOPMENT
import AppKit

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
                service.open(module, takeFocus: false)
                hide()
                try? await Task.sleep(for: .milliseconds(1300))
                hide()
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
