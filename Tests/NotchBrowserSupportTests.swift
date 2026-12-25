// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit

/// The browser's one field takes an address or a search.
enum NotchBrowserSupportTests {
    private final class OwnScrolling: NSView, NotchOwnsScrolling {}

    static func run(_ suite: TestSuite) {
        func address(_ input: String) -> String? { NotchBrowserSupport.url(for: input)?.absoluteString }
        suite.expect(address("example.com") == "https://example.com", "a bare domain opens over https")
        suite.expect(address(" example.com/path?q=1 ") == "https://example.com/path?q=1", "a domain keeps its path")
        suite.expect(address("https://x.org/a") == "https://x.org/a", "a full address is kept as typed")
        suite.expect(address("localhost:3000") == "http://localhost:3000", "a local server opens over http")
        suite.expect(address("127.0.0.1:8080/a") == "http://127.0.0.1:8080/a", "a loopback address opens over http")
        suite.expect(address("two words") == "https://duckduckgo.com/?q=two%20words", "words are searched")
        suite.expect(address("swift") == "https://duckduckgo.com/?q=swift", "one word is searched")
        suite.expect(address("a&b=c+d") == "https://duckduckgo.com/?q=a%26b%3Dc%2Bd",
                     "a search keeps the characters a query would swallow")
        suite.expect(address("what is 3.5 inches") == "https://duckduckgo.com/?q=what%20is%203.5%20inches",
                     "a sentence with a dot is still a search")
        suite.expect(address("") == nil && address("   ") == nil, "an empty field goes nowhere")
        for blocked in ["file:///etc/passwd", "javascript:alert(1)", "data:text/html,hi"] {
            suite.expect(address(blocked)?.hasPrefix("https://duckduckgo.com/?q=") == true,
                         "\(blocked) is searched, never opened")
        }
        func video(_ type: String?, _ link: String) -> Bool {
            URL(string: link).map { NotchBrowserSupport.isVideo(mimeType: type, url: $0) } ?? false
        }
        suite.expect(video("video/mp4", "https://x.org/watch") && video("VIDEO/QuickTime", "https://x.org/a.mov"),
                     "what the site sends as a video opens in the player, whatever its address")
        suite.expect(!video("text/html", "https://x.org/blob/main/demo.mp4"),
                     "a page about a video, whose address ends like one, opens as a page")
        suite.expect(!video("video/webm", "https://x.org/a.webm"), "WebM stays in the browser, which can play it where the player cannot")
        suite.expect(video("application/octet-stream", "https://x.org/a.MP4?t=1") && !video("application/octet-stream", "https://x.org/a.zip")
                        && !video(nil, "https://x.org/a.html"), "an unnamed file is a video only when its address says so")
        let page = OwnScrolling(frame: .zero)
        let inner = NSView(frame: .zero)
        page.addSubview(inner)
        suite.expect(NotchGestureSupport.nativeInteraction(at: inner).scroll,
                     "a swipe over a web page scrolls it instead of changing the island's page")
        suite.expect(!NotchGestureSupport.nativeInteraction(at: NSView(frame: .zero)).scroll,
                     "a swipe over an ordinary page still changes it")
    }
}
