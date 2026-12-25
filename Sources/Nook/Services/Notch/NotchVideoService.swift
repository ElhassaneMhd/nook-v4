// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import AVKit
import Combine

/// Plays one video for the island. The player outlives the Video page, so the
/// sound goes on when the island closes or shows another page. YouTube plays
/// in its own player, which it allows only in view, so that one pauses then.
final class NotchVideoService: ObservableObject {
    static let shared = NotchVideoService()

    @Published private(set) var url: URL?
    @Published private(set) var isPlaying = false
    @Published private(set) var failure: String?
    @Published private(set) var isFullScreen = false

    @Published private(set) var youTube: NotchYouTubePlayer?
    /// What a search found. It stays behind the video chosen from it.
    @Published private(set) var results: NotchYouTubeResults?
    /// YouTube keeps this video to its own site.
    @Published private(set) var refused = false

    let player = AVPlayer()
    private var pageIsShown = false
    private var subscriptions = Set<AnyCancellable>()
    private var itemStatus: AnyCancellable?
    private var chooser: NSOpenPanel?
    private var cover: NotchVideoCover?

    /// The page keeps the island open for as long as someone watches it.
    var holdsIsland: Bool { isPlaying || isFullScreen || chooser != nil }

    /// Whether anything has used the player yet. Switching the page off must
    /// not be what creates it.
    private(set) static var isLoaded = false

    private init() {
        Self.isLoaded = true
        for name in [NSApplication.didChangeScreenParametersNotification, NSApplication.didResignActiveNotification] {
            NotificationCenter.default.publisher(for: name).sink { [weak self] _ in
                // Another app or another set of displays: the cover would hide
                // the first and no longer fit the second. The sound goes on.
                self?.leaveFullScreen(returning: false)
            }.store(in: &subscriptions)
        }
        player.publisher(for: \.timeControlStatus).receive(on: DispatchQueue.main).sink { [weak self] status in
            guard let self, self.youTube == nil else { return }
            let playing = status != .paused && self.url != nil && self.failure == nil
            if self.isPlaying != playing { self.isPlaying = playing }
        }.store(in: &subscriptions)
    }

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: DefaultsKey.notchVideoEnabled)
    }

    func open(_ url: URL, cookies: [HTTPCookie] = []) {
        closeYouTube()
        failure = nil
        self.url = url
        if let video = NotchYouTubeVideo(url) { openYouTube(video); return }
        let item = AVPlayerItem(asset: AVURLAsset(url: url, options: [AVURLAssetHTTPCookiesKey: cookies]))
        itemStatus = item.publisher(for: \.status).receive(on: DispatchQueue.main).sink { [weak self, weak item] status in
            guard let self, status == .failed, let item, self.player.currentItem === item else { return }
            self.player.pause()
            self.isPlaying = false
            self.failure = item.error?.localizedDescription ?? url.lastPathComponent
            self.leaveFullScreen()
        }
        player.replaceCurrentItem(with: item)
        player.play()
    }

    /// Plays the video a link names, and searches YouTube for anything else.
    func submit(_ text: String) {
        if let url = NotchVideoSupport.link(from: text) { open(url); return }
        guard let search = NotchYouTubeVideo.search(text) else { return }
        backToResults()
        if results == nil {
            results = NotchYouTubeResults { [weak self] event in
                guard let self, self.results != nil else { return }
                switch event {
                case .video(let url): self.open(url)
                case .link(let url): self.showInBrowser(url)
                case .failed(let message): self.fail(message)
                }
            }
        }
        results?.search(search)
    }

    /// Ends the video and shows what the search had found.
    func backToResults() {
        leaveFullScreen(returning: false)
        itemStatus = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        closeYouTube()
        url = nil
        failure = nil
        isPlaying = false
    }

    private func openYouTube(_ video: NotchYouTubeVideo) {
        itemStatus = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        isPlaying = false
        youTube = NotchYouTubePlayer(video) { [weak self] event in
            guard let self, self.youTube != nil else { return }
            switch event {
            case .playing(let playing):
                // One that starts after its page has gone waits for it.
                if playing, !self.isInView { self.youTube?.pause(); return }
                if self.isPlaying != playing { self.isPlaying = playing }
            case .refused:
                self.fail(FeatureStrings.notchYouTube(L10n.shared.language).blocked)
                self.refused = true
            case .offline:
                self.fail(URLError(.notConnectedToInternet).localizedDescription)
            case .link(let url):
                self.showInBrowser(url)
            }
        }
    }

    private func fail(_ message: String) {
        leaveFullScreen()
        closeYouTube()
        isPlaying = false
        failure = message
    }

    private func closeYouTube() {
        refused = false
        guard let closing = youTube else { return }
        youTube = nil
        closing.close()
    }

    /// The video's own site, in the island's browser or, with that page off,
    /// the Mac's.
    func showInBrowser(_ target: URL? = nil) {
        guard let target = target ?? url else { return }
        leaveFullScreen(returning: false)
        youTube?.pause()
        guard NotchService.shared.modules.contains(.browser) else { NSWorkspace.shared.open(target); return }
        NotchBrowserService.shared.load(target)
        NotchService.shared.open(.browser, takeFocus: nil)
    }

    private var isInView: Bool { pageIsShown || isFullScreen }

    func pageAppeared() { pageIsShown = true }

    func pageDisappeared() {
        pageIsShown = false
        pauseOutOfView()
    }

    private func pauseOutOfView() {
        guard let youTube, !isInView else { return }
        youTube.pause()
        isPlaying = false
    }

    /// The island left the screen, as when the Mac locks. The video waits.
    func suspend() {
        leaveFullScreen(returning: false)
        player.pause()
        youTube?.pause()
    }

    func stop() {
        chooser?.cancel(nil)
        backToResults()
        results?.close()
        results = nil
    }

    /// Attached to the island, a sheet would move it. The panel stands above
    /// it instead, and `holdsIsland` keeps the page there meanwhile.
    func choose() {
        if let chooser { chooser.makeKeyAndOrderFront(nil); return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = NotchVideoSupport.contentTypes
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if let parent = NotchService.shared.presentationWindow {
            panel.level = NSWindow.Level(rawValue: parent.level.rawValue + 1)
        }
        panel.hidesOnDeactivate = false
        chooser = panel
        panel.begin { [weak self, weak panel] response in
            guard let self, let panel, self.chooser === panel else { return }
            self.chooser = nil
            if response == .OK, let url = panel.url { self.open(url) }
            // The closing panel gives its keyboard back after this callback.
            DispatchQueue.main.async {
                guard NotchService.shared.modules.contains(.video) else { return }
                NotchService.shared.open(.video, feedback: false)
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func enterFullScreen() {
        guard cover == nil, url != nil,
              let screen = NotchService.shared.presentationWindow?.screen ?? NSScreen.main else { return }
        let picture: NSView
        if let youTube {
            youTube.webView.removeFromSuperview()
            picture = youTube.webView
        } else {
            let view = AVPlayerView()
            view.player = player
            view.controlsStyle = .floating
            view.updatesNowPlayingInfoCenter = false
            picture = view
        }
        // Set first, so the page gives the picture up instead of taking it back.
        isFullScreen = true
        let cover = NotchVideoCover(screen: screen, picture: picture) { [weak self] in self?.leaveFullScreen() }
        self.cover = cover
        NSApp.activate(ignoringOtherApps: true)
        cover.makeKeyAndOrderFront(nil)
    }

    func leaveFullScreen(returning: Bool = true) {
        guard let cover else { return }
        self.cover = nil
        cover.dismiss()
        isFullScreen = false
        if returning { NotchService.shared.open(.video, feedback: false) } else { pauseOutOfView() }
    }
}

/// The video across a whole display. The island floats above ordinary
/// windows, full-screen ones included, so the cover stands one level higher.
private final class NotchVideoCover: NSPanel {
    private let leave: () -> Void
    private let picture: NSView
    private let closeButton = NSButton()
    private var hideWork: DispatchWorkItem?

    init(screen: NSScreen, picture: NSView, leave: @escaping () -> Void) {
        self.leave = leave
        self.picture = picture
        super.init(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        level = NSWindow.Level(rawValue: NotchPanel.normalLevel.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        backgroundColor = .black
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        acceptsMouseMovedEvents = true
        setFrame(screen.frame, display: false)

        let content = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        picture.frame = content.bounds
        picture.autoresizingMask = [.width, .height]
        content.addSubview(picture)

        let title = Strings.localized(L10n.shared.language).menuClose
        closeButton.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: title)?
            .withSymbolConfiguration(.init(pointSize: 26, weight: .medium))
        closeButton.isBordered = false
        closeButton.contentTintColor = .white
        closeButton.toolTip = title
        closeButton.target = self
        closeButton.action = #selector(closePressed)
        let top = max(screen.safeAreaInsets.top, 0) + 20
        closeButton.frame = NSRect(x: content.bounds.maxX - 64, y: content.bounds.maxY - top - 44, width: 44, height: 44)
        closeButton.autoresizingMask = [.minXMargin, .minYMargin]
        content.addSubview(closeButton)
        contentView = content
        initialFirstResponder = picture
        revealClose()
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .keyDown where event.keyCode == 53: leave(); return
        case .mouseMoved, .leftMouseDragged: revealClose()
        default: break
        }
        super.sendEvent(event)
    }

    func dismiss() {
        hideWork?.cancel(); hideWork = nil
        (picture as? AVPlayerView)?.player = nil
        picture.removeFromSuperview()
        orderOut(nil)
    }

    @objc private func closePressed() { leave() }

    /// The way out shows with the pointer, and leaves the picture alone after it rests.
    private func revealClose() {
        hideWork?.cancel()
        closeButton.animator().alphaValue = 1
        let work = DispatchWorkItem { [weak self] in self?.closeButton.animator().alphaValue = 0 }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: work)
    }
}
