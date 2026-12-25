// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import AVFoundation
import UniformTypeIdentifiers

enum NotchVideoSupport {
    /// The closed island's marks while a video plays: what it is, and that it is heard.
    static let symbol = "play.rectangle.fill"
    static let soundSymbol = "speaker.wave.2.fill"

    /// The movie files this Mac's player opens. Other movies, such as MKV and
    /// WebM, would leave a black page behind.
    static let contentTypes: [UTType] = AVURLAsset.audiovisualTypes()
        .compactMap { UTType($0.rawValue) }
        .filter { $0.conforms(to: .movie) && !$0.identifier.hasPrefix("org.webmproject") }

    static func accepts(_ url: URL) -> Bool {
        guard url.isFileURL, let type = UTType(filenameExtension: url.pathExtension.lowercased()) else { return false }
        return contentTypes.contains(type)
    }

    /// Picking a file up in Finder is a click away from the island, which
    /// closes it. A drag that comes straight back still means the page.
    static func takesDrop(pageIsOpen: Bool, closedAt: Date?, now: Date = Date()) -> Bool {
        pageIsOpen || closedAt.map { (0..<30).contains(now.timeIntervalSince($0)) } == true
    }

    /// The first video among the files being dragged, or a YouTube link.
    static func video(in pasteboard: NSPasteboard) -> URL? {
        let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL]
        return urls?.first { accepts($0) || NotchYouTubeVideo($0) != nil }
    }

    /// What was typed or pasted, when it names a video.
    static func link(from text: String) -> URL? {
        guard let url = NotchBrowserSupport.url(for: text),
              NotchYouTubeVideo(url) != nil || NotchBrowserSupport.namesVideo(url) else { return nil }
        return url
    }

    /// The wider of the strip's two marks, with the timer's clearance from
    /// the silhouette's curve and air beside the camera.
    static func stripWing(in geometry: NotchGeometry) -> CGFloat {
        let provisional = geometry.compactTimerGeometry(showsDownloads: false,
                                                        wing: NotchTimerSupport.stripWingRange.lowerBound)
        let size = NotchTimerSupport.stripIconSize(height: provisional.compactActivityContentHeight)
        return max(NotchKeepAwakeSupport.symbolWidth(symbol, size: size),
                   NotchKeepAwakeSupport.symbolWidth(soundSymbol, size: size))
            + provisional.compactActivityEdgeInset(boxHeight: size, radius: size / 2)
            + NotchTimerSupport.stripCameraGap
    }
}
