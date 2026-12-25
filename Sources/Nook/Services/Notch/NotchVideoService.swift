// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import AVKit
import Combine

/// Plays one video for the island. The player outlives the Video page, so the
/// sound goes on when the island closes or shows another page.
final class NotchVideoService: ObservableObject {
    static let shared = NotchVideoService()

    @Published private(set) var url: URL?
    @Published private(set) var isPlaying = false
    @Published private(set) var failure: String?
    @Published private(set) var isFullScreen = false

    let player = AVPlayer()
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
            guard let self else { return }
            let playing = status != .paused && self.url != nil && self.failure == nil
            if self.isPlaying != playing { self.isPlaying = playing }
        }.store(in: &subscriptions)
    }

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: DefaultsKey.notchVideoEnabled)
    }

    func open(_ url: URL, cookies: [HTTPCookie] = []) {
        failure = nil
        self.url = url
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

    /// The island left the screen, as when the Mac locks. The video waits.
    func suspend() {
        leaveFullScreen(returning: false)
        player.pause()
    }

    func stop() {
        leaveFullScreen(returning: false)
        chooser?.cancel(nil)
        itemStatus = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        url = nil
        failure = nil
        isPlaying = false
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
        let cover = NotchVideoCover(screen: screen, player: player) { [weak self] in self?.leaveFullScreen() }
        self.cover = cover
        isFullScreen = true
        NSApp.activate(ignoringOtherApps: true)
        cover.makeKeyAndOrderFront(nil)
    }

    func leaveFullScreen(returning: Bool = true) {
        guard let cover else { return }
        self.cover = nil
        cover.dismiss()
        isFullScreen = false
        if returning { NotchService.shared.open(.video, feedback: false) }
    }
}

/// The video across a whole display. The island floats above ordinary
/// windows, full-screen ones included, so the cover stands one level higher.
private final class NotchVideoCover: NSPanel {
    private let leave: () -> Void
    private let playerView = AVPlayerView()
    private let closeButton = NSButton()
    private var hideWork: DispatchWorkItem?

    init(screen: NSScreen, player: AVPlayer, leave: @escaping () -> Void) {
        self.leave = leave
        super.init(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        level = NSWindow.Level(rawValue: NotchPanel.normalLevel.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        backgroundColor = .black
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        acceptsMouseMovedEvents = true
        setFrame(screen.frame, display: false)

        let content = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        playerView.player = player
        playerView.controlsStyle = .floating
        playerView.updatesNowPlayingInfoCenter = false
        playerView.frame = content.bounds
        playerView.autoresizingMask = [.width, .height]
        content.addSubview(playerView)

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
        initialFirstResponder = playerView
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
        playerView.player = nil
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
