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
        func link(_ text: String) -> Bool { URL(string: text).map(NotchVideoSupport.accepts) ?? false }
        suite.expect(link("https://x.org/a.mp4?t=1") && !link("https://x.org/a.html") && !link("ftp://x.org/a.mp4"),
                     "links follow the browser's rule for videos")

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
