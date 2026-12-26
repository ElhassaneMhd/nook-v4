// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import SwiftUI

/// The island's top row: a tab for each room on one side of the camera, and
/// search, keep-open and Settings on the other. It sits on the black frame
/// in every style, so its icons are white.
struct NotchRoomBar: View {
    @ObservedObject var service: NotchService
    let geometry: NotchGeometry
    let contentWidth: CGFloat
    let style: NotchStyle
    @ObservedObject private var l10n = L10n.shared

    private var text: NotchStrings { FeatureStrings.notch(l10n.language) }
    private var rooms: NotchRoomStrings { FeatureStrings.notchRooms(l10n.language) }
    private var side: CGFloat? {
        geometry.headerCameraGap > 0
            ? max(0, (contentWidth - geometry.headerCameraGap) / 2 - NotchBand.cameraClearance) : nil
    }

    var body: some View {
        HStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                tabs(titled: true)
                tabs(titled: false)
            }
            .frame(width: side, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .bottom)
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                NotchUpdateControl(action: service.showUpdate, compact: true)
                NotchIconButton(symbol: "magnifyingglass", title: rooms.search + "  ⌘K",
                                selected: service.showingSections, action: service.toggleSections)
                NotchIconButton(symbol: NotchPinControl.symbol(pinned: service.pinned),
                                title: service.pinned ? text.unpin : text.pin, selected: service.pinned) {
                    service.pinned.toggle()
                }
                NotchIconButton(symbol: "gearshape", title: l10n.s.menuSettings + "  ⌘,", action: service.openSettings)
            }
            .frame(width: side, alignment: .trailing)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 1)
        }
        .frame(height: geometry.headerRowHeight)
        .environment(\.colorScheme, .dark)
        .foregroundStyle(.white)
    }

    private func tabs(titled: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(NotchRoom.open(in: service.modules)) { room in
                NotchRoomTab(title: rooms.title(room), symbol: titled ? nil : room.symbol, room: room, style: style,
                             selected: service.openRoom == room) { service.open(room: room) }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .contain)
    }
}

/// One room's tab. Open, it takes the panel's color and runs into it.
private struct NotchRoomTab: View {
    let title: String
    let symbol: String?
    let room: NotchRoom
    let style: NotchStyle
    let selected: Bool
    let action: () -> Void
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Group {
                if let symbol { Image(systemName: symbol).frame(width: 14) } else { Text(title).lineLimit(1) }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(selected ? Color(notch: room.accent(style)) : .white.opacity(hovered ? 1 : 0.72))
            .padding(.horizontal, symbol == nil ? 11 : 9)
            .frame(height: 30)
            .background {
                if selected {
                    UnevenRoundedRectangle(topLeadingRadius: 11, topTrailingRadius: 11, style: .continuous)
                        .fill(NotchRoomPanel.fill(style))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(NotchPointingHand())
        .onHover { hovered = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hovered)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The names of the open room's pages, at the start of the row under the tabs.
struct NotchRoomPagePicker: View {
    @ObservedObject var service: NotchService
    let contentWidth: CGFloat
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        let pages = service.openRoom.pages(in: service.modules)
        let layout = NotchRoomPages.measured(pages, selected: service.selected, language: l10n.language, room: contentWidth)
        if layout.width > 0 {
            HStack(spacing: NotchRoomPages.spacing) {
                ForEach(pages) { page in
                    item(page, titled: layout.showsTitles || page == service.selected)
                }
            }
            .frame(width: layout.width, alignment: .leading)
            .accessibilityElement(children: .contain)
        }
    }

    private func item(_ page: NotchModule, titled: Bool) -> some View {
        let selected = page == service.selected
        let title = page.title(l10n.language)
        return Button { service.select(page) } label: {
            Group {
                if titled { Text(title).lineLimit(1).fixedSize() } else { Image(systemName: page.symbol) }
            }
            .font(Font(NotchRoomPages.font))
            .foregroundStyle(.primary.opacity(selected ? 1 : 0.62))
            .padding(.horizontal, titled ? NotchRoomPages.padding : 0)
            .frame(width: titled ? nil : NotchRoomPages.symbolWidth, height: 28)
            .background(.primary.opacity(selected ? 0.13 : 0), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(NotchButtonStyle(cornerRadius: 9, lifts: false, highlights: false))
        .modifier(NotchPointingHand())
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

extension NotchRoomPages {
    static let font = NSFont.systemFont(ofSize: 12.5, weight: .semibold)

    static func measured(_ pages: [NotchModule], selected: NotchModule, language: AppLanguage, room: CGFloat) -> NotchRoomPages {
        NotchRoomPages(titleWidths: pages.map { ceil(($0.title(language) as NSString).size(withAttributes: [.font: font]).width) },
                       selected: pages.firstIndex(of: selected) ?? 0, room: room)
    }
}

/// The surface under the tabs, a few points inside the black frame.
struct NotchRoomPanel: View {
    let geometry: NotchGeometry
    let style: NotchStyle

    static func fill(_ style: NotchStyle) -> Color {
        style.usesGlass ? .white.opacity(0.12) : Color(notch: style.panel)
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 17, style: .continuous)
            .fill(Self.fill(style))
            .padding(.horizontal, NotchLayout.shoulder + NotchLayout.roomPanelInset)
            .padding(.top, geometry.headerTopInset + geometry.headerRowHeight)
            .padding(.bottom, NotchLayout.roomPanelInset)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The pointing hand over the rooms' controls, on every supported macOS.
private struct NotchPointingHand: ViewModifier {
    func body(content: Content) -> some View {
        content.onContinuousHover { phase in
            switch phase {
            case .active: NSCursor.pointingHand.set()
            case .ended: NSCursor.arrow.set()
            }
        }
    }
}
