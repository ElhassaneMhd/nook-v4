// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// The perl helper finds the adapter's entry points by name, so the names it
/// asks for must be the ones the adapter exports.
enum NowPlayingAdapterNameTests {
    static func run(_ suite: TestSuite) {
        guard let script = try? String(contentsOfFile: "Resources/now-playing.pl", encoding: .utf8),
              let adapter = try? String(contentsOfFile: "Sources/NowPlayingAdapter/NowPlayingAdapter.swift",
                                        encoding: .utf8) else {
            suite.expect(false, "the Now Playing helper and adapter sources can be read")
            return
        }
        let prefix = "nook_now_playing_"
        suite.expect(script.contains("\"\(prefix)$_\""),
                     "the Now Playing helper looks up the adapter's nook_now_playing_ entry points")
        for mode in ["get", "watch", "watch_all"] {
            suite.expect(adapter.contains("@_cdecl(\"\(prefix)\(mode)\")"),
                         "the adapter exports \(prefix)\(mode)")
        }
    }
}
