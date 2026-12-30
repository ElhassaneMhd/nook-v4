// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The short tour of the island, with drawn art.
struct UpdateHighlightsView: View {
    @ObservedObject private var l10n = L10n.shared
    var availableSize = NSScreen.pointerVisibleFrame.size
    let onFinish: () -> Void

    private var text: NotchTourStrings { FeatureStrings.notchTour(l10n.language) }

    var body: some View {
        let size = UpdateHighlightsLayout.size(in: availableSize)
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(AppInfo.name).font(.title2.weight(.semibold))
                Text(AppInfo.isDeveloperBuild ? text.preview : "Nook \(AppInfo.version)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .frame(height: 42)
            .onNookFrame()

            ScrollView {
                VStack(spacing: 16) {
                    NookIslandArt()
                        .frame(height: UpdateHighlightsLayout.artworkHeight(in: size))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Text(text.caption)
                        .font(.callout).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity)
            }
            .nookPanel()

            HStack {
                Button(l10n.s.highlightsConfigure) {
                    if !AppFeature.notch.isAvailable {
                        FeatureRuntime.shared.setAvailable([.notch], true)
                    }
                    SettingsRouter.shared.request(AppFeature.notch.settingsDestination)
                    appDelegate()?.openSettingsFromHighlights()
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white.opacity(0.72))
                Spacer()
                Button(l10n.s.supportIntroDoneButton, action: onFinish)
                    .buttonStyle(NookMainButtonStyle(fill: .white))
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 12)
            .frame(height: 32)
            .onNookFrame()
        }
        .padding(.horizontal, NookFrame.inset)
        .padding(.bottom, 14)
        .frame(width: size.width, height: size.height)
        .background(Color.black.ignoresSafeArea())
    }
}

enum UpdateHighlightsLayout {
    static func size(in available: CGSize) -> CGSize {
        CGSize(width: min(600, max(1, available.width - 32)),
               height: min(480, max(1, available.height - 32)))
    }

    static func artworkHeight(in size: CGSize) -> CGFloat {
        min(220, max(80, size.height - 260))
    }
}
