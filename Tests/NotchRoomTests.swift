// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import CoreGraphics
import Foundation

/// The five rooms that hold the island's pages, and the frame around them.
enum NotchRoomTests {
    static func run(_ suite: TestSuite) {
        rooms(suite)
        pages(suite)
        colors(suite)
        geometry(suite)
    }

    private static func rooms(_ suite: TestSuite) {
        suite.expect(NotchRoom.allCases == [.now, .keep, .play, .desk, .mac], "the rooms keep one order")
        suite.expect(NotchModule.calendar.room == .now && NotchModule.agents.room == .now
                        && NotchModule.clipboard.room == .keep && NotchModule.downloads.room == .keep
                        && NotchModule.video.room == .play && NotchModule.mixer.room == .play
                        && NotchModule.controls.room == .mac && NotchModule.system.room == .mac,
                     "each page lives in its room")
        let mixed: [NotchModule] = [.system, .video, .files, .calendar, .clipboard, .music, .controls]
        suite.expect(NotchRoom.ordered(mixed) == [.calendar, .files, .clipboard, .video, .music, .system, .controls],
                     "pages group by room and keep the chosen order inside each one")
        suite.expect(Set(NotchRoom.ordered(NotchModule.allCases)) == Set(NotchModule.allCases)
                        && NotchRoom.ordered(NotchModule.allCases).count == NotchModule.allCases.count,
                     "grouping never loses or repeats a page")
        suite.expect(NotchRoom.open(in: [.music, .clipboard]) == [.keep, .play], "a room with no page shows no tab")
        suite.expect(NotchRoom.open(in: []).isEmpty, "with every page off there are no tabs")
        suite.expect(NotchRoom.keep.page(in: mixed, last: .clipboard) == .clipboard, "a room reopens the page last used there")
        suite.expect(NotchRoom.keep.page(in: mixed, last: nil) == .files, "a room first opens its first page")
        suite.expect(NotchRoom.keep.page(in: mixed, last: .downloads) == .files, "a last page since turned off gives way to the first")
        suite.expect(NotchRoom.desk.page(in: mixed, last: nil) == nil, "an empty room opens nothing")
        let fresh = UserDefaults(suiteName: "com.nook.tests.rooms-fresh")!
        fresh.removePersistentDomain(forName: "com.nook.tests.rooms-fresh")
        suite.expect(NotchQuickAccessConfiguration.stored(in: fresh).buttons.isEmpty,
                     "a fresh island floats no extra buttons, as the tabs lead everywhere")
        for language in AppLanguage.allCases {
            let text = FeatureStrings.notchRooms(language)
            let titles = NotchRoom.allCases.map(text.title)
            suite.expect(Set(titles).count == titles.count && !titles.contains("") && !text.search.isEmpty,
                         "\(language) names every room differently")
        }
    }

    private static func pages(_ suite: TestSuite) {
        let wide = NotchRoomPages(titleWidths: [40, 60, 50], selected: 1, room: 400)
        suite.expect(wide.showsTitles, "page names show while they fit")
        suite.expectClose(Double(wide.width), Double(150 + NotchRoomPages.padding * 6 + NotchRoomPages.spacing * 2),
                          "the names take their own width", tol: 0.01)
        let narrow = NotchRoomPages(titleWidths: [120, 120, 120], selected: 0, room: 300)
        suite.expect(!narrow.showsTitles && narrow.width < 300, "names that do not fit give way to symbols, all but the open page's")
        suite.expect(NotchRoomPages(titleWidths: [40], selected: 0, room: 400).width == 0, "a room with one page needs no page picker")
        suite.expect(NotchRoomPages(titleWidths: [], selected: 0, room: 400).width == 0, "no pages take no room")
    }

    private static func colors(_ suite: TestSuite) {
        for style in NotchStyle.allCases {
            let accents = NotchRoom.allCases.map { $0.accent(style) }
            for (index, accent) in accents.enumerated() {
                suite.expect(!accents[..<index].contains(accent), "\(style) gives every room its own color")
                suite.expect(NotchRGB.contrast(accent, style.panel) >= 4.5,
                             "\(style) \(NotchRoom.allCases[index]) reads clearly on the panel")
            }
        }
    }

    private static func geometry(_ suite: TestSuite) {
        func make(_ layout: NotchSize, notched: Bool = true, screen: CGFloat = 1512, custom: Double = 600) -> NotchGeometry {
            var result = NotchGeometry(screen: CGRect(x: 0, y: 0, width: screen, height: 982), safeAreaTop: notched ? 32 : 0,
                                       cameraWidth: notched ? 200 : 0, layout: layout, customWidth: custom)
            result.showsRooms = true
            return result
        }
        for layout in [NotchSize.compact, .spacious] {
            let island = make(layout)
            suite.expect(island.headerCameraGap == 200, "\(layout) puts the tabs beside the camera")
            suite.expect(island.expandedWidth >= 780, "\(layout) is wide enough for five tabs beside the camera")
            suite.expect(island.headerTopInset == 0 && island.pageTopInset
                            == island.headerRowHeight + NotchLayout.roomPagesTop + NotchLayout.roomPagesHeight + NotchLayout.spacing,
                         "\(layout) keeps a row for the room's pages under the tabs")
            suite.expect(island.contentSize(for: CGSize(width: 860, height: 400)).width == 860 - NotchLayout.roomPageInset * 2
                            && NotchLayout.roomPageInset > NotchLayout.shoulder + NotchLayout.roomPanelInset
                            && NotchLayout.roomPageBottomInset > NotchLayout.roomPanelInset,
                         "\(layout) keeps the page inside the panel's edges")
            var music = island
            music.pageTop = .wrapsCamera
            suite.expect(music.pageTopInset == island.pageTopInset && music.musicBandHeight == 0,
                         "\(layout) keeps the player below the tabs")
            let band = NotchBand(geometry: island, contentWidth: island.contentWidth)
            suite.expect(!band.besideCamera && band.side == island.contentWidth && !band.sectionsButton && !band.pageSectionsButton,
                         "\(layout) gives a page's own controls the row under the tabs")
        }
        var reserved = make(.compact)
        reserved.roomPagesWidth = 300
        suite.expect(NotchBand(geometry: reserved, contentWidth: 700).leadingRoom == 700 - 300 - NotchBand.roomPagesGap,
                     "a page's controls keep clear of the room's page names")
        suite.expect(make(.custom).expandedWidth == 600, "a width set by hand is kept")
        suite.expect(make(.custom, custom: 440).headerCameraGap == 0, "an island too narrow for the tabs puts them below the camera")
        suite.expect(make(.compact, screen: 700).expandedWidth <= 700 - 24, "a small display bounds the island")
        let flat = make(.compact, notched: false)
        suite.expect(flat.headerCameraGap == 0 && flat.headerRowHeight == NotchLayout.headerHeight,
                     "without a camera the tabs take one full row")
        var plain = make(.compact)
        plain.showsRooms = false
        suite.expect(plain.expandedWidth == 480, "without rooms the island keeps its preset")
    }
}
