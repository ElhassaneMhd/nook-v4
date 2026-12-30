// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// A page or a directly selectable tool in the flat Settings sidebar.
struct SettingsSidebarItem: Identifiable {
    enum ID: Hashable {
        case page(SettingsPage)
        case feature(AppFeature)
        case setting(SettingsSectionAnchor)
    }

    let id: ID
    let destination: FeatureSettingsDestination
    let title: String
    let icon: String
}

/// A stable category in the sidebar; its title follows the selected language.
struct SettingsSidebarSection: Identifiable {
    let id: Int
    let title: String
    let items: [SettingsSidebarItem]
    var room: NotchRoom?
}

/// Builds one row per tool, even when several tools share one Settings card.
enum SettingsSidebarSupport {
    static func items(page: SettingsPage, title: String, icon: String,
                      preferredFeatures: [AppFeature], includePage: Bool,
                      isAvailable: (AppFeature) -> Bool,
                      featureTitle: (AppFeature) -> String) -> [SettingsSidebarItem] {
        guard FeatureVisibilitySupport.isPageVisible(page, isAvailable: isAvailable) else { return [] }
        let pageItem = SettingsSidebarItem(id: .page(page),
                                           destination: FeatureSettingsDestination(page),
                                           title: title, icon: icon)
        var rows = includePage ? [pageItem] : []
        var seenFeatures: Set<AppFeature> = []
        for feature in preferredFeatures + AppFeature.allCases {
            guard seenFeatures.insert(feature).inserted else { continue }
            let destination = feature.settingsDestination
            guard destination.page == page, destination.sectionAnchor != nil,
                  isAvailable(feature) else { continue }
            rows.append(SettingsSidebarItem(id: .feature(feature),
                                            destination: destination,
                                            title: featureTitle(feature),
                                            icon: feature.symbolName))
        }
        if rows.isEmpty { rows.append(pageItem) }
        return rows
    }

    /// Scrolling capture shares screenshot ownership but has its own destination.
    static func screenshotRows(_ rows: [SettingsSidebarItem], language: AppLanguage)
        -> [SettingsSidebarItem] {
        guard let index = rows.firstIndex(where: { $0.id == .feature(.screenshot) }) else {
            return rows
        }
        var result = rows
        result.insert(SettingsSidebarItem(
            id: .setting(.screenshotScrolling),
            destination: ScreenCaptureTool.scrolling.settingsDestination,
            title: FeatureStrings.screenshot(language).scrollingCaptureTitle,
            icon: ScreenCaptureTool.scrolling.systemImageName), at: index + 1)
        return result
    }

    /// The room a row belongs to: its tool's own, or that of the first tool on
    /// its page. General pages and the island's own page have none.
    static func room(of item: SettingsSidebarItem) -> NotchRoom? {
        switch item.id {
        case .feature(let feature): return feature.room
        case .setting(.keyboardBrightnessShortcuts): return .mac
        case .setting(.screenshotScrolling): return .keep
        case .setting: return nil
        case .page(let page):
            switch page {
            case .general, .features, .notch, .notchMascot, .shortcuts, .advanced, .about, .releaseNotes, .support:
                return nil
            default: return AppFeature.allCases.first { $0.settingsDestination.page == page }?.room
            }
        }
    }

    /// The sidebar in the island's own order: Nook, the five rooms, then the
    /// app's housekeeping. No row is dropped, and an empty room stays away.
    static func roomSections(_ rows: [SettingsSidebarItem], essentials: String, app: String,
                             title: (NotchRoom) -> String) -> [SettingsSidebarSection] {
        let housekeeping: Set<SettingsSidebarItem.ID> = [
            .page(.shortcuts), .page(.advanced), .page(.about), .page(.releaseNotes), .page(.support),
        ]
        let homeless = rows.filter { room(of: $0) == nil }
        let sections = [SettingsSidebarSection(id: 0, title: essentials,
                                               items: homeless.filter { !housekeeping.contains($0.id) })]
            + NotchRoom.allCases.enumerated().map { index, room in
                SettingsSidebarSection(id: index + 1, title: title(room),
                                       items: rows.filter { self.room(of: $0) == room }, room: room)
            }
            + [SettingsSidebarSection(id: 6, title: app, items: homeless.filter { housekeeping.contains($0.id) })]
        return sections.filter { !$0.items.isEmpty }
    }

    static func selection(for destination: FeatureSettingsDestination,
                          in items: [SettingsSidebarItem],
                          preferredID: SettingsSidebarItem.ID? = nil)
        -> SettingsSidebarItem.ID? {
        if let preferredID,
           items.contains(where: { $0.id == preferredID && $0.destination == destination }) {
            return preferredID
        }
        if destination.sectionAnchor != nil,
           let tool = items.first(where: { $0.destination == destination }) {
            return tool.id
        }
        if items.contains(where: { $0.id == .page(destination.page) }) {
            return .page(destination.page)
        }
        return items.first(where: { $0.destination.page == destination.page })?.id
    }
}
