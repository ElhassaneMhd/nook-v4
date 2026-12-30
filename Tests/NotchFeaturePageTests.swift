// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

enum NotchFeaturePageTests {
    static func run(_ suite: TestSuite) {
        let name = "com.nook.tests.desk"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }

        let shown = NotchFeaturePages.pages.flatMap(NotchFeaturePages.features)
        let returning = AppFeature.allCases.filter { !$0.installedByDefault && ![.fanControl, .notchMascot].contains($0) }
        suite.expect(Set(shown) == Set(returning) && shown.count == 44,
                     "every one of the 44 features has one row on one page, found \(shown.count)")
        let rooms = Dictionary(grouping: NotchFeaturePages.pages, by: \.room).mapValues { $0.flatMap(NotchFeaturePages.features).count }
        suite.expect(rooms == [.desk: 22, .keep: 7, .play: 3, .mac: 12], "each room holds its own features, found \(rooms)")
        suite.expect(shown.allSatisfy { !$0.installedByDefault && !NotchFeaturePages.isOn($0, in: defaults) },
                     "nothing on these pages is on until someone turns it on")
        suite.expect(NotchFeaturePages.tools.isSubset(of: NotchFeaturePages.features(.upkeep)), "only Upkeep holds tools to open")
        suite.expect(NotchFeaturePages.tools.allSatisfy { $0.enabledKeys.isEmpty }, "a tool is ready as soon as it is turned on")
        suite.expect(Set(AppFeature.allCases).count == AppFeature.allCases.count && AppFeature.allCases.count == 81,
                     "the catalog lists every feature once")

        defaults.set(true, forKey: AppFeature.dockClick.availabilityKey)
        for key in AppFeature.dockClick.enabledKeys { defaults.set(false, forKey: key) }
        suite.expect(!NotchFeaturePages.isOn(.dockClick, in: defaults), "installed with every switch off reads as off")
        defaults.set(true, forKey: AppFeature.dockClick.enabledKeys.last!)
        suite.expect(NotchFeaturePages.isOn(.dockClick, in: defaults), "any of a feature's switches reads as on")
        defaults.set(true, forKey: AppFeature.windowLayout.availabilityKey)
        suite.expect(NotchFeaturePages.isOn(.windowLayout, in: defaults), "a feature without a switch is on once installed")

        suite.expect(NotchFeaturePages.missing(.windowLayout, accessibility: false, screenRecording: true, in: defaults) == .accessibility,
                     "a feature that is on names the permission it waits for")
        suite.expect(NotchFeaturePages.missing(.windowLayout, accessibility: true, screenRecording: true, in: defaults) == nil,
                     "a granted permission is not asked for again")
        suite.expect(NotchFeaturePages.missing(.middleClick, accessibility: false, screenRecording: false, in: defaults) == nil,
                     "a feature that is off asks for nothing")

        // The click itself is checked by `Nook --rooms-pictures` in a development build.
        let rowSource = (try? String(contentsOfFile: "Sources/Nook/UI/Notch/NotchFeaturePageView.swift", encoding: .utf8)) ?? ""
        suite.expect(rowSource.contains("NotchFeatureRow(feature: feature, isOn: NotchFeaturePages.isOn(feature),")
                     && !rowSource.contains("var isOn: Bool { NotchFeaturePages"),
                     "a row is handed its state, so its switch redraws when a click changes it")
        suite.expect(NotchFeaturePages.columns(width: 700) == 2 && NotchFeaturePages.columns(width: 420) == 1, "narrow pages use one column")
        suite.expect(NotchFeaturePages.height(.dock, width: 700) == NotchFeaturePages.rowHeight
                     && NotchFeaturePages.height(.mouse, width: 420) > NotchFeaturePages.height(.mouse, width: 700),
                     "a page is as tall as its rows")
        var spacious = NotchGeometry(screen: CGRect(x: 0, y: 0, width: 1512, height: 982), safeAreaTop: 32,
                                     cameraWidth: 210, layout: .spacious)
        spacious.showsRooms = true
        for page in NotchFeaturePages.pages {
            suite.expect(NotchFeaturePages.height(page, width: spacious.contentWidth) <= spacious.pageBudget,
                         "every row of \(page.rawValue) fits the spacious island, \(NotchFeaturePages.height(page, width: spacious.contentWidth)) in \(spacious.pageBudget)")
        }
        suite.expect(NotchRoom.open(in: NotchSupport.modules(in: defaults)).contains(.desk), "Desk has its tab from the start")
        for language in AppLanguage.allCases {
            let text = FeatureStrings.notchFeaturePages(language)
            suite.expect(![text.windows, text.dock, text.mouse, text.keyboard, text.helpers, text.sound, text.display, text.upkeep, text.caption].contains(""),
                         "the pages are named in \(language)")
        }
    }
}
