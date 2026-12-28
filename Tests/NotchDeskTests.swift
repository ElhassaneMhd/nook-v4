// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

enum NotchDeskTests {
    static func run(_ suite: TestSuite) {
        let name = "com.nook.tests.desk"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }

        let shown = NotchDesk.pages.flatMap(NotchDesk.features)
        let returning = AppFeature.everyCase.filter { [.windowsDock, .mouseKeyboard].contains($0.group) && $0 != .textSnippets }
        suite.expect(Set(shown) == Set(returning) && shown.count == 22,
                     "every window, Dock, mouse and keyboard feature has one row on Desk, found \(shown.count)")
        suite.expect(shown.allSatisfy { !$0.installedByDefault && !NotchDesk.isOn($0, in: defaults) },
                     "nothing on Desk is on until someone turns it on")
        suite.expect(AppFeature.heldBack.count == 22 && AppFeature.heldBack.isDisjoint(with: shown)
                     && AppFeature.heldBack.allSatisfy { !$0.installedByDefault },
                     "the later stages stay apart from Desk and start off")
        suite.expect(Set(AppFeature.everyCase).count == AppFeature.everyCase.count && AppFeature.everyCase.count == 81,
                     "the catalog lists every feature once")

        defaults.set(true, forKey: AppFeature.dockClick.availabilityKey)
        for key in AppFeature.dockClick.enabledKeys { defaults.set(false, forKey: key) }
        suite.expect(!NotchDesk.isOn(.dockClick, in: defaults), "installed with every switch off reads as off")
        defaults.set(true, forKey: AppFeature.dockClick.enabledKeys.last!)
        suite.expect(NotchDesk.isOn(.dockClick, in: defaults), "any of a feature's switches reads as on")
        defaults.set(true, forKey: AppFeature.windowLayout.availabilityKey)
        suite.expect(NotchDesk.isOn(.windowLayout, in: defaults), "a feature without a switch is on once installed")

        suite.expect(NotchDesk.missing(.windowLayout, accessibility: false, screenRecording: true, in: defaults) == .accessibility,
                     "a feature that is on names the permission it waits for")
        suite.expect(NotchDesk.missing(.windowLayout, accessibility: true, screenRecording: true, in: defaults) == nil,
                     "a granted permission is not asked for again")
        suite.expect(NotchDesk.missing(.middleClick, accessibility: false, screenRecording: false, in: defaults) == nil,
                     "a feature that is off asks for nothing")

        suite.expect(NotchDesk.columns(width: 700) == 2 && NotchDesk.columns(width: 420) == 1, "narrow pages use one column")
        suite.expect(NotchDesk.height(.dock, width: 700) == NotchDesk.rowHeight
                     && NotchDesk.height(.mouse, width: 420) > NotchDesk.height(.mouse, width: 700),
                     "a page is as tall as its rows")
        var spacious = NotchGeometry(screen: CGRect(x: 0, y: 0, width: 1512, height: 982), safeAreaTop: 32,
                                     cameraWidth: 210, layout: .spacious)
        spacious.showsRooms = true
        for page in NotchDesk.pages {
            suite.expect(NotchDesk.height(page, width: spacious.contentWidth) <= spacious.pageBudget,
                         "every row of \(page.rawValue) fits the spacious island, \(NotchDesk.height(page, width: spacious.contentWidth)) in \(spacious.pageBudget)")
        }
        suite.expect(NotchRoom.open(in: NotchSupport.modules(in: defaults)).contains(.desk), "Desk has its tab from the start")
        for language in AppLanguage.allCases {
            let text = FeatureStrings.notchDesk(language)
            suite.expect(![text.windows, text.dock, text.mouse, text.keyboard, text.caption].contains(""),
                         "Desk is named in \(language)")
        }
    }
}
