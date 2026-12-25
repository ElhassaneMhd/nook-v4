// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit

/// What the Video page plays, and how a playing video stands on the closed island.
enum NotchVideoSupportTests {
    static func run(_ suite: TestSuite) {
        func file(_ name: String) -> Bool { NotchVideoSupport.accepts(URL(fileURLWithPath: "/tmp/" + name)) }
        suite.expect(file("a.mp4") && file("a.MOV") && file("a.m4v"), "the player takes the Mac's usual video files")
        suite.expect(!file("a.mkv") && !file("a.webm"), "files the Mac's player cannot open are refused, not shown black")
        suite.expect(!file("a.pdf") && !file("a.mp3") && !file("mp4"), "documents and songs are not videos")
        let now = Date()
        func takes(open: Bool, closed seconds: TimeInterval?) -> Bool {
            NotchVideoSupport.takesDrop(pageIsOpen: open, closedAt: seconds.map { now.addingTimeInterval(-$0) }, now: now)
        }
        suite.expect(takes(open: true, closed: nil), "a video dropped on its page plays")
        suite.expect(takes(open: false, closed: 4),
                     "picking the file up in Finder closes the island, and the drop still returns to the Video page")
        suite.expect(!takes(open: false, closed: 120) && !takes(open: false, closed: nil),
                     "long after the page closed, a video is a file for the shelf again")

        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let video = URL(fileURLWithPath: "/tmp/film.mp4"), note = URL(fileURLWithPath: "/tmp/note.txt")
        board.clearContents()
        board.writeObjects([note as NSURL, video as NSURL])
        suite.expect(NotchVideoSupport.video(in: board)?.path == video.path, "a drop plays the first video among its files")
        board.clearContents()
        board.writeObjects([note as NSURL])
        suite.expect(NotchVideoSupport.video(in: board) == nil, "a drop without a video stays with the shelf")

        suite.expect(NotchCompactActivity.video.module == .video && NotchCompactActivity.video.symbol == "play.rectangle.fill",
                     "the closed island's play mark opens the Video page")
        for language in AppLanguage.allCases {
            suite.expect(NotchCompactActivity.video.title(language) == FeatureStrings.notchMediaPages(language).videoTitle,
                         "the activity picker names the video as its page does in \(language.rawValue)")
        }
        suite.expect(NotchSupport.compactActivities(timer: true, downloads: false, agents: false, calendar: false,
                                                    music: true, video: true, keepAwake: true)
                        == [.timer, .music, .video, .keepAwake],
                     "a video stands after music and before Keep Awake")
        suite.expect(!NotchSupport.compactActivities(timer: false, downloads: false, agents: false, calendar: false,
                                                     music: true).contains(.video), "no video, no mark")

        let notched = NotchGeometry(screen: CGRect(x: 0, y: 0, width: 1470, height: 956), safeAreaTop: 32,
                                    cameraWidth: 180, compactSideRoom: 100)
        let wing = NotchVideoSupport.stripWing(in: notched)
        suite.expect(wing >= NotchTimerSupport.stripIconSize(height: 32) && wing <= 100,
                     "the play mark fits beside the camera")
    }
}
