// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import CoreGraphics
import Foundation

/// The five places the island's pages live in, each a tab beside the camera.
enum NotchRoom: String, CaseIterable, Identifiable {
    case now, keep, play, desk, mac

    var id: String { rawValue }

    /// Stands in for the name where the tabs have no room for words.
    var symbol: String {
        switch self {
        case .now: return "sun.horizon"
        case .keep: return "tray"
        case .play: return "play.circle"
        case .desk: return "macwindow.on.rectangle"
        case .mac: return "laptopcomputer"
        }
    }

    func accent(_ style: NotchStyle) -> NotchRGB {
        switch (self, style.isLight) {
        case (.now, false): return NotchRGB(hex: 0x9CBCFF)
        case (.keep, false): return NotchRGB(hex: 0xF4B78F)
        case (.play, false): return NotchRGB(hex: 0xFF9DB2)
        case (.desk, false): return NotchRGB(hex: 0x8FD6D9)
        case (.mac, false): return NotchRGB(hex: 0xA8D8B0)
        case (.now, true): return NotchRGB(hex: 0x2F5BEA)
        case (.keep, true): return NotchRGB(hex: 0xA14A12)
        case (.play, true): return NotchRGB(hex: 0xB8325A)
        case (.desk, true): return NotchRGB(hex: 0x0F6F75)
        case (.mac, true): return NotchRGB(hex: 0x23703A)
        }
    }

    /// The rooms with a page to show, in their one order.
    static func open(in modules: [NotchModule]) -> [NotchRoom] {
        allCases.filter { room in modules.contains { $0.room == room } }
    }

    /// The pages grouped by room, in the chosen order inside each one.
    static func ordered(_ modules: [NotchModule]) -> [NotchModule] {
        allCases.flatMap { room in modules.filter { $0.room == room } }
    }

    func pages(in modules: [NotchModule]) -> [NotchModule] { modules.filter { $0.room == self } }

    /// The page the room opens on: the one last used there while it is still
    /// on, or its first.
    func page(in modules: [NotchModule], last: NotchModule?) -> NotchModule? {
        let pages = pages(in: modules)
        return last.flatMap { pages.contains($0) ? $0 : nil } ?? pages.first
    }
}

extension NotchModule {
    var room: NotchRoom {
        switch self {
        case .calendar, .timer, .notifications, .agents, .watch: return .now
        case .clipboard, .files, .captures, .scratchpad, .downloads, .helpers: return .keep
        case .music, .video, .browser, .mixer, .camera, .sound: return .play
        case .windows, .dock, .mouse, .keyboard: return .desk
        case .controls, .system, .tools, .display, .upkeep: return .mac
        }
    }
}

/// The names of a room's pages in the row under the tabs, measured before
/// they are drawn so the open page knows how much of the row is its own.
struct NotchRoomPages: Equatable {
    static let padding: CGFloat = 10
    static let spacing: CGFloat = 2
    static let symbolWidth: CGFloat = 32
    /// Most of the row the names may take; the page's controls need the rest.
    static let share: CGFloat = 0.72

    let showsTitles: Bool
    let width: CGFloat

    init(titleWidths: [CGFloat], selected: Int, room: CGFloat) {
        guard titleWidths.count > 1 else { showsTitles = false; width = 0; return }
        let gaps = CGFloat(titleWidths.count - 1) * Self.spacing
        let titled = titleWidths.reduce(0) { $0 + $1 + Self.padding * 2 } + gaps
        showsTitles = titled <= room * Self.share
        let open = titleWidths.indices.contains(selected) ? titleWidths[selected] + Self.padding * 2 : Self.symbolWidth
        width = showsTitles ? titled : CGFloat(titleWidths.count - 1) * Self.symbolWidth + open + gaps
    }
}
