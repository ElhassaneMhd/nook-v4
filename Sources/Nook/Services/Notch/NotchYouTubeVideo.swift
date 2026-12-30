// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// A YouTube video named by a link, and the page that plays it in YouTube's
/// own embedded player.
struct NotchYouTubeVideo: Equatable {
    let id: String
    let start: Int

    private static let hosts: Set<String> = ["youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com",
                                             "youtube-nocookie.com", "www.youtube-nocookie.com"]

    init?(_ url: URL) {
        guard NotchBrowserSupport.isWeb(url), let host = url.host?.lowercased() else { return nil }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let path = url.pathComponents.filter { $0 != "/" }
        let candidate: String?
        if host == "youtu.be" || host == "www.youtu.be" {
            candidate = path.first
        } else if Self.hosts.contains(host) {
            candidate = path.first == "watch" ? query.first { $0.name == "v" }?.value
                : path.count > 1 && ["shorts", "live", "embed", "v"].contains(path[0]) ? path[1] : nil
        } else { return nil }
        // The name goes into a page, so nothing but a video's own letters may.
        guard let candidate, candidate.count == 11,
              candidate.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else { return nil }
        id = candidate
        start = Self.seconds(query.first { $0.name == "t" || $0.name == "start" }?.value ?? "")
    }

    /// "90", "90s" and "1h2m3s".
    private static func seconds(_ text: String) -> Int {
        var total = 0, digits = ""
        for character in text.lowercased() + "s" {
            if character.isASCII, character.isNumber { digits.append(character); continue }
            guard let scale = ["h": 3600, "m": 60, "s": 1][character] else { return 0 }
            if let value = Int(digits), value < 1_000_000 { total += value * scale }
            digits = ""
        }
        return total
    }

    static func search(_ text: String) -> URL? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return NotchBrowserSupport.query(text).flatMap { URL(string: "https://m.youtube.com/results?search_query=" + $0) }
    }

    /// YouTube refuses a player that does not say who shows it.
    static let origin = URL(string: "https://com.elhassanemhd.nook")!

    var html: String {
        """
        <!doctype html><meta charset="utf-8"><meta name="referrer" content="strict-origin-when-cross-origin">
        <style>html,body{margin:0;height:100%;background:#000;overflow:hidden}#player{width:100%;height:100%;border:0;display:block}</style>
        <div id="player"></div>
        <script>
        const tell = (kind, value) => webkit.messageHandlers.youtube.postMessage([kind, value]);
        let player;
        function onYouTubeIframeAPIReady() {
          player = new YT.Player('player', {
            host: 'https://www.youtube-nocookie.com', width: '100%', height: '100%', videoId: '\(id)',
            playerVars: { autoplay: 1, playsinline: 1, fs: 0, rel: 0, start: \(start), origin: location.origin },
            events: { onStateChange: e => tell('state', e.data), onError: e => tell('error', e.data) }
          });
        }
        </script>
        <script src="https://www.youtube.com/iframe_api" onerror="tell('offline', 0)"></script>
        """
    }
}
