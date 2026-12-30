// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

#if NOOK_DEVELOPMENT
import AppKit
import SwiftUI

/// Pictures of the real island for the website, filled with made-up content:
/// `Nook --site-pictures <folder> <sample files folder>`. It reads no
/// calendar, player or clipboard, and outside an app bundle it has no data folder.
enum SitePicturesProbe {
    static let flag = "--site-pictures"
    /// Three pixels a point keeps the text sharp when the page enlarges a piece.
    private static let scale = 3

    static func runAndExit(folder: String, samples: String) -> Never {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        Task { @MainActor in
            let service = NotchService.shared
            service.syncWithPreferences()
            let files = ((try? FileManager.default.contentsOfDirectory(atPath: samples)) ?? [])
                .filter { !$0.hasPrefix(".") && $0 != "cover.png" }.sorted()
                .map { URL(fileURLWithPath: samples).appendingPathComponent($0) }
            ShelfService.shared.clear()
            for file in files { _ = ShelfService.shared.addFiles([file]) }
            NotchTimerService.shared.start(mode: .timer, minutes: 25)
            for module in service.modules where module != .camera {
                for _ in 0..<4 {
                    service.open(module, takeFocus: false)
                    hide()
                    try? await Task.sleep(for: .milliseconds(400))
                    let cover = NSImage(contentsOfFile: samples + "/cover.png")
                    fill(cover: cover)
                    try? await Task.sleep(for: .milliseconds(900))
                    // Once more: the calendar's own reading can end in between.
                    fill(cover: cover)
                    try? await Task.sleep(for: .milliseconds(400))
                    hide()
                    if service.expanded { break }
                }
                save(to: folder + "/\(module.room.rawValue)-\(module.rawValue).png")
            }
            print("SITE PICTURES OK")
            exit(0)
        }
        app.run()
        exit(1)
    }

    @MainActor private static func fill(cover: NSImage?) {
        Permissions.shared.showSampleCalendar()
        let calendar = Calendar.current, day = calendar.startOfDay(for: Date())
        func event(_ title: String, _ hour: Int, _ minute: Int, _ length: Int, _ place: String,
                   _ color: NotchCalendarColor) -> NotchCalendarEvent {
            let start = calendar.date(byAdding: .minute, value: hour * 60 + minute, to: day)!
            return NotchCalendarEvent(id: title, title: title, calendar: "Studio", start: start,
                                      end: start.addingTimeInterval(Double(length) * 60), allDay: false,
                                      location: place, color: color)
        }
        // Late in the day, so none is over yet when the pictures are taken.
        NotchCalendarService.shared.showSample([
            event("Design review", 23, 0, 15, "Studio", .init(red: 0.98, green: 0.62, blue: 0.3)),
            event("Call with Lena", 23, 20, 15, "Online", .init(red: 0.45, green: 0.62, blue: 1)),
            event("Pack for Lisbon", 23, 40, 15, "Home", .init(red: 0.45, green: 0.8, blue: 0.55)),
        ])
        NotchMusicService.shared.showSample(
            NotchPlayback(track: .init(title: "Slow Harbor", artist: "Paper Lanterns", album: "Low Tide",
                                       artworkData: nil, appBundleIdentifier: "com.apple.Music", appPID: nil),
                          isPlaying: true, elapsed: 84, duration: 227, rate: 1, sampledAt: Date(), canSeek: true,
                          canSendCommandsDirectly: true, canSkipNext: true, canSkipPrevious: true),
            artwork: cover)
        func copy(_ text: String, _ minutes: Double, _ app: String, pinned: Bool = false) -> ClipboardHistoryEntry {
            let date = Date().addingTimeInterval(-minutes * 60)
            var entry = ClipboardHistoryEntry(text: text, copiedAt: date, pinnedAt: pinned ? date : nil)
            entry.sourceBundleID = app
            return entry
        }
        ClipboardHistoryService.shared.showSample([
            copy("Thanks for the quick reply. I’ll send the final files on Friday.", 300, "com.apple.mail", pinned: true),
            copy("git switch -c harbor-poster", 2, "com.apple.Terminal"),
            copy("https://example.com/lisbon/ferry-times", 9, "com.apple.Safari"),
            copy("Harbor blue  #1F4E79", 26, "com.apple.Notes"),
            copy("Table for four, Saturday at 20:00", 48, "com.apple.MobileSMS"),
            copy("Poster size: 50 × 70 cm, 3 mm bleed", 75, "com.apple.Notes"),
        ])
    }

    @MainActor private static func hide() {
        for window in NSApp.windows { window.alphaValue = 0; window.ignoresMouseEvents = true }
    }

    @MainActor private static func save(to path: String) {
        guard let view = NSApp.windows.compactMap({ $0 as? NotchPanel }).max(by: { $0.frame.width < $1.frame.width })?.contentView,
              let picture = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * scale,
                                             pixelsHigh: Int(view.bounds.height) * scale, bitsPerSample: 8,
                                             samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                             colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { print("no window for \(path)"); return }
        picture.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: picture)
        try? picture.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
#endif
