// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit

/// Which links the Video page hands to YouTube's own player.
enum NotchYouTubeTests {
    static func run(_ suite: TestSuite) {
        func video(_ text: String) -> NotchYouTubeVideo? { URL(string: text).flatMap(NotchYouTubeVideo.init) }
        for link in ["https://www.youtube.com/watch?v=M7lc1UVf-VE", "https://m.youtube.com/watch?app=desktop&v=M7lc1UVf-VE",
                     "https://youtu.be/M7lc1UVf-VE?si=abc", "http://youtube.com/shorts/M7lc1UVf-VE",
                     "https://www.youtube.com/live/M7lc1UVf-VE", "https://www.youtube.com/embed/M7lc1UVf-VE",
                     "https://music.youtube.com/watch?v=M7lc1UVf-VE", "https://www.youtube-nocookie.com/embed/M7lc1UVf-VE"] {
            suite.expect(video(link)?.id == "M7lc1UVf-VE", "\(link) names its video")
        }
        for link in ["https://www.youtube.com/", "https://www.youtube.com/@nook", "https://www.youtube.com/watch?v=short",
                     "https://www.youtube.com/watch?v=M7lc1UVf-V%22", "https://notyoutube.com/watch?v=M7lc1UVf-VE",
                     "https://youtube.com.evil.org/watch?v=M7lc1UVf-VE", "https://example.com/M7lc1UVf-VE",
                     "ftp://youtu.be/M7lc1UVf-VE"] {
            suite.expect(video(link) == nil, "\(link) is not a YouTube video")
        }
        suite.expect(video("https://youtu.be/M7lc1UVf-VE?t=90")?.start == 90
                        && video("https://youtu.be/M7lc1UVf-VE?t=1h2m3s")?.start == 3723
                        && video("https://youtu.be/M7lc1UVf-VE?t=x")?.start == 0
                        && video("https://youtu.be/M7lc1UVf-VE")?.start == 0, "a link's start time is kept")
        let page = video("https://youtu.be/M7lc1UVf-VE?t=90")?.html ?? ""
        suite.expect(page.contains("'M7lc1UVf-VE'") && page.contains("start: 90"), "the player page asks for that video at that time")

        func link(_ text: String) -> String? { NotchVideoSupport.link(from: text)?.absoluteString }
        suite.expect(link(" youtu.be/M7lc1UVf-VE ") == "https://youtu.be/M7lc1UVf-VE", "a pasted YouTube link needs no https")
        suite.expect(link("https://x.org/a.mp4") == "https://x.org/a.mp4", "a link to a video file plays too")
        suite.expect(link("funny cats") == nil && link("https://x.org/a.html") == nil && link("") == nil,
                     "anything else is told apart")
        suite.expect(NotchYouTubeVideo.search("cats")?.absoluteString == "https://m.youtube.com/results?search_query=cats",
                     "one word is enough to search YouTube")
        suite.expect(NotchYouTubeVideo.search(" a&b c+d é ")?.absoluteString
                        == "https://m.youtube.com/results?search_query=a%26b%20c%2Bd%20%C3%A9",
                     "a search keeps every character it was typed with")
        suite.expect(NotchYouTubeVideo.search("  ") == nil, "nothing typed searches for nothing")

        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        board.clearContents()
        board.writeObjects([URL(string: "https://youtu.be/M7lc1UVf-VE")! as NSURL])
        suite.expect(NotchVideoSupport.video(in: board)?.host == "youtu.be", "a YouTube link dropped on the page plays")
        board.clearContents()
        board.writeObjects([URL(string: "https://example.com")! as NSURL])
        suite.expect(NotchVideoSupport.video(in: board) == nil, "other links stay with the shelf")

        for language in AppLanguage.allCases {
            let text = FeatureStrings.notchYouTube(language)
            suite.expect([text.linkPrompt, text.blocked, text.openInBrowser, text.playInVideo]
                            .allSatisfy { !$0.isEmpty }, "YouTube in the Video page reads fully in \(language.rawValue)")
        }
    }
}
