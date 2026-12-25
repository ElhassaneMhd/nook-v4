// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

enum NotchBrowserSupport {
    /// Sites lay themselves out for a phone, which is close to the island's width.
    static let mobileUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 "
        + "(KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1"

    /// What the player opens. WebM is left to the browser, which can play it.
    private static let videoTypes: Set<String> = ["video/mp4", "video/quicktime", "video/x-m4v"]
    private static let videoExtensions: Set<String> = ["mp4", "m4v", "mov"]

    static let audibleMessage = "audible"
    /// Every frame, embedded players included, says once a second that it is
    /// playing something a person can hear. Silence needs no message, so a
    /// frame that goes away is never left counted. Muted videos do not count:
    /// many pages start one by themselves.
    static let audibleMediaScript = """
        setInterval(() => {
          if ([...document.querySelectorAll('video,audio')]
                .some(m => !m.paused && !m.ended && !m.muted && m.volume > 0)) {
            webkit.messageHandlers.audible.postMessage(1);
          }
        }, 1000);
        """

    /// Where the field leads: an address as typed, a bare domain over https,
    /// a local server over http, and anything else to a search.
    static func url(for input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        guard !text.contains(where: \.isWhitespace) else { return search(text) }
        let lowercased = text.lowercased()
        if lowercased.hasPrefix("https://") || lowercased.hasPrefix("http://") {
            guard let url = URL(string: text), url.host?.isEmpty == false else { return search(text) }
            return url
        }
        let authority = text.prefix { !"/?#".contains($0) }
        let parts = authority.split(separator: ":", omittingEmptySubsequences: false)
        guard let host = parts.first.map(String.init), !host.isEmpty, !authority.contains("@"),
              parts.count == 1 || (parts.count == 2 && UInt16(parts[1]) != nil) else { return search(text) }
        if host.lowercased() == "localhost" || host == "127.0.0.1" { return URL(string: "http://" + text) }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        let isAddress = labels.count == 4 && labels.allSatisfy { UInt8($0) != nil }
        let isDomain = labels.count > 1 && labels.allSatisfy { !$0.isEmpty }
            && labels.last.map { $0.count > 1 && $0.allSatisfy { $0.isLetter || $0 == "-" } || $0.hasPrefix("xn--") } == true
        guard isAddress || isDomain else { return search(text) }
        return URL(string: "https://" + text) ?? search(text)
    }

    static func isWeb(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased() ?? "") }

    /// Decided by what the site sends, since pages about a video often have an
    /// address that ends like one. A file sent without a type goes by its name.
    static func isVideo(mimeType: String?, url: URL) -> Bool {
        guard isWeb(url), let type = mimeType?.lowercased() else { return false }
        if videoTypes.contains(type) { return true }
        return ["application/octet-stream", "binary/octet-stream"].contains(type)
            && namesVideo(url)
    }

    static func namesVideo(_ url: URL) -> Bool { videoExtensions.contains(url.pathExtension.lowercased()) }

    private static func search(_ text: String) -> URL? {
        query(text).flatMap { URL(string: "https://duckduckgo.com/?q=" + $0) }
    }

    static func query(_ text: String) -> String? {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return text.addingPercentEncoding(withAllowedCharacters: allowed)
    }
}
