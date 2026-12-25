// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AVKit
import SwiftUI

/// The video page: a way to pick one, then the video itself.
struct NotchVideoView: View {
    @ObservedObject private var video = NotchVideoService.shared
    @ObservedObject private var l10n = L10n.shared
    private var text: NotchMediaPagesStrings { FeatureStrings.notchMediaPages(l10n.language) }

    var body: some View {
        if let failure = video.failure {
            NotchEmptyView(symbol: "exclamationmark.triangle", message: failure) { openButton }
        } else if video.url != nil {
            NotchVideoSurface(player: video.player)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            NotchEmptyView(symbol: "play.rectangle", message: text.dropVideo) { openButton }
        }
    }

    private var openButton: some View {
        NotchPillButton(title: text.openVideo, prominent: true, action: video.choose)
    }
}

/// Full screen and stop, in the island's top row clear of the picture.
struct NotchVideoButtons: View {
    @ObservedObject private var video = NotchVideoService.shared
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        if video.url != nil {
            HStack(spacing: 2) {
                if video.failure == nil {
                    NotchIconButton(symbol: "arrow.up.left.and.arrow.down.right",
                                    title: FeatureStrings.windowLayout(l10n.language).fullScreen,
                                    action: video.enterFullScreen)
                }
                NotchIconButton(symbol: "stop.fill", title: FeatureStrings.notchMediaPages(l10n.language).stopVideo,
                                action: video.stop)
            }
        }
    }
}

private struct NotchVideoSurface: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .floating
        view.videoGravity = .resizeAspect
        // The island's own Music page must not take the video for a song.
        view.updatesNowPlayingInfoCenter = false
        view.player = player
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {}

    /// Only the picture leaves with the page; the player goes on.
    static func dismantleNSView(_ view: AVPlayerView, coordinator: ()) { view.player = nil }
}

/// The closed island while a video plays: what it is left of the camera and
/// that it is heard on the right. Both open the Video page.
struct NotchVideoStrip: View {
    @ObservedObject var service: NotchService
    var displayGeometry: NotchGeometry? = nil
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        let geometry = displayGeometry ?? service.compactActivityGeometry
        let height = geometry.compactActivityContentHeight
        let wing = geometry.compactActivityWingWidth
        let size = NotchTimerSupport.stripIconSize(height: height)
        let inset = geometry.compactActivityEdgeInset(boxHeight: size, radius: size / 2)
        Button { service.openActivity(.video) } label: {
            HStack(spacing: 0) {
                mark(NotchVideoSupport.symbol, size: size, shown: wing >= 28)
                    .padding(.leading, inset)
                    .frame(width: wing, height: height, alignment: .leading)
                Color.clear.frame(width: geometry.compactActivityCameraGap)
                mark(NotchVideoSupport.soundSymbol, size: size, shown: wing >= 28)
                    .padding(.trailing, inset)
                    .frame(width: wing, height: height, alignment: .trailing)
            }
            .frame(height: height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, geometry.compactActivityHorizontalPadding)
        .padding(.top, geometry.compactActivityTopPadding)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(NotchCompactActivity.video.title(l10n.language))
        .accessibilityHint(FeatureStrings.notch(l10n.language).open)
        .accessibilityIdentifier("notch.video")
    }

    @ViewBuilder private func mark(_ symbol: String, size: CGFloat, shown: Bool) -> some View {
        if shown { Image(systemName: symbol).font(.system(size: size, weight: .medium)) }
    }
}
