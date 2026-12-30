// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import SwiftUI

/// The look Nook's windows share with the island: a black frame, one inset
/// panel, and the open place as a tab that runs into the panel.
enum NookFrame {
    static let radius: CGFloat = 17
    static let inset: CGFloat = 7
    static let tabHeight: CGFloat = 32

    static func style(_ scheme: ColorScheme) -> NotchStyle { scheme == .light ? .light : .dark }
    static func panel(_ scheme: ColorScheme) -> Color { Color(notch: style(scheme).panel) }

    /// The tab's color. What belongs to no room takes the frame's plain ink.
    static func accent(_ room: NotchRoom?, _ scheme: ColorScheme) -> Color {
        guard let room else { return scheme == .light ? Color(notch: NotchStyle.light.ink) : .white }
        return Color(notch: room.accent(style(scheme)))
    }

    /// Captures and recordings live in Keep, so their tools wear its color.
    static let capture = Color(notch: NotchRoom.keep.accent(.dark))
    static let captureNS = NSColor(capture)
    static let panelNS = NSColor(Color(notch: NotchStyle.dark.panel))
}

extension View {
    /// The rounded surface inside the black frame. Forms and lists on it drop
    /// their own background.
    func nookPanel() -> some View { modifier(NookPanelModifier()) }

    /// Controls that sit on the black frame, in either appearance.
    func onNookFrame() -> some View { environment(\.colorScheme, .dark).foregroundStyle(.white) }
}

private struct NookPanelModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: NookFrame.radius, style: .continuous)
        content
            .scrollContentBackground(.hidden)
            .background(NookFrame.panel(colorScheme), in: shape)
            .clipShape(shape)
    }
}

/// The open place's tab, drawn on the frame and joined to the panel under it.
struct NookTab<Label: View>: View {
    let room: NotchRoom?
    @ViewBuilder let label: Label
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(NookFrame.accent(room, colorScheme))
            .padding(.horizontal, 14)
            .frame(height: NookFrame.tabHeight)
            .background(NookFrame.panel(colorScheme),
                        in: UnevenRoundedRectangle(topLeadingRadius: 11, topTrailingRadius: 11, style: .continuous))
    }
}

/// An icon on the black frame. It brightens under the pointer, with no fill.
struct NookFrameButton: View {
    let symbol: String
    let title: String
    let action: () -> Void
    @State private var hovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(!isEnabled ? 0.25 : hovered ? 1 : 0.68))
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(NotchPointingHand())
        .onHover { hovered = $0 }
        .help(title)
        .accessibilityLabel(title)
    }
}

/// The one main action of a window: a filled pill whose text stays dark on
/// the pale room colors, where the system's own button would write in white.
struct NookMainButtonStyle: ButtonStyle {
    var fill: Color = NookFrame.capture
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 13)
            .frame(height: 28)
            .background(fill.opacity(configuration.isPressed ? 0.75 : 1), in: Capsule())
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Nook's own picture: the island open on a desk, one room at a time. It is
/// drawn, so it stays sharp, follows the language and ships no image file.
struct NookIslandArt: View {
    var animates = true
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let hold: TimeInterval = 2.4

    var body: some View {
        if animates && !reduceMotion {
            TimelineView(.periodic(from: .now, by: Self.hold)) { context in
                let step = Int(context.date.timeIntervalSinceReferenceDate / Self.hold)
                scene(NotchRoom.allCases[step % NotchRoom.allCases.count])
            }
        } else {
            scene(.now)
        }
    }

    private func scene(_ room: NotchRoom) -> some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.37, green: 0.36, blue: 0.96), Color(red: 0.93, green: 0.53, blue: 0.82),
                                    Color(red: 0.99, green: 0.80, blue: 0.56)],
                           startPoint: .bottomLeading, endPoint: .topTrailing)
            island(room)
        }
        .environment(\.colorScheme, .dark)
        .accessibilityHidden(true)
    }

    private func island(_ room: NotchRoom) -> some View {
        let names = FeatureStrings.notchRooms(l10n.language)
        let accent = NookFrame.accent(room, .dark)
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(NotchRoom.allCases) { item in
                    Text(names.title(item))
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(item == room ? accent : .white.opacity(0.66))
                        .frame(maxWidth: .infinity)
                        .frame(height: 26)
                        .background {
                            if item == room {
                                UnevenRoundedRectangle(topLeadingRadius: 9, topTrailingRadius: 9, style: .continuous)
                                    .fill(NookFrame.panel(.dark))
                            }
                        }
                }
            }
            .padding(.horizontal, 20)
            page(room, accent: accent)
                .frame(maxWidth: .infinity)
                .frame(height: 96)
                .background(NookFrame.panel(.dark), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 6)
                .padding(.bottom, 6)
        }
        .padding(.top, 5)
        .frame(width: 360)
        .background(.black, in: UnevenRoundedRectangle(bottomLeadingRadius: 20, bottomTrailingRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private func page(_ room: NotchRoom, accent: Color) -> some View {
        switch room {
        case .now:
            HStack(spacing: 16) {
                Text("10:24").font(.system(size: 34, weight: .semibold, design: .rounded)).monospacedDigit()
                VStack(alignment: .leading, spacing: 7) { line(accent, 104); line(.white.opacity(0.28), 78) }
            }
            .foregroundStyle(.white)
        case .keep:
            tiles(["doc.text", "photo", "link", "folder"], accent)
        case .play:
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(accent).frame(width: 54, height: 54)
                    .overlay { Image(systemName: "music.note").font(.system(size: 22, weight: .semibold)).foregroundStyle(.black) }
                VStack(alignment: .leading, spacing: 9) {
                    line(.white.opacity(0.85), 120)
                    line(.white.opacity(0.28), 84)
                    ZStack(alignment: .leading) { line(.white.opacity(0.16), 170); line(accent, 66) }
                }
            }
        case .desk:
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(.white.opacity(0.3), lineWidth: 1.5)
                        .frame(width: 78, height: 52)
                        .overlay(alignment: index == 1 ? .trailing : .leading) {
                            RoundedRectangle(cornerRadius: 5, style: .continuous).fill(accent)
                                .frame(width: index == 2 ? 72 : 35, height: 46).padding(3)
                        }
                }
            }
        case .mac:
            HStack(spacing: 20) {
                ForEach([0.34, 0.62, 0.48], id: \.self) { value in
                    Circle().stroke(.white.opacity(0.14), lineWidth: 6)
                        .overlay {
                            Circle().trim(from: 0, to: value)
                                .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 50, height: 50)
                }
            }
        }
    }

    private func line(_ color: Color, _ width: CGFloat) -> some View {
        Capsule().fill(color).frame(width: width, height: 7)
    }

    private func tiles(_ symbols: [String], _ accent: Color) -> some View {
        HStack(spacing: 12) {
            ForEach(Array(symbols.enumerated()), id: \.offset) { index, symbol in
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(index == 0 ? AnyShapeStyle(accent) : AnyShapeStyle(.white.opacity(0.10)))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Image(systemName: symbol).font(.system(size: 21, weight: .medium))
                            .foregroundStyle(index == 0 ? Color.black : Color.white.opacity(0.85))
                    }
            }
        }
    }
}

extension PanelSectionID {
    /// The room whose color the section's tab takes in the menu bar panel.
    var room: NotchRoom {
        switch self {
        case .mixer: return .play
        case .utilities: return .keep
        default: return .mac
        }
    }
}
