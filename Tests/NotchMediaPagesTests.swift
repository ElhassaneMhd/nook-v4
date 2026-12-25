// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// Browser and Video join the island's pages like any other: their own keys,
/// their own switches, and words in every language.
enum NotchMediaPagesTests {
    static func run(_ suite: TestSuite) {
        suite.expect(NotchModule.allCases.contains(.browser) && NotchModule.allCases.contains(.video),
                     "the island offers Browser and Video pages")
        let keys = NotchModule.allCases.map(\.shortcutKey)
        suite.expect(Set(keys).count == keys.count, "every page keeps a shortcut key of its own")
        suite.expect(NotchModule.browser.shortcutKey == "e" && NotchModule.video.shortcutKey == "y",
                     "Browser opens with E and Video with Y")
        let name = "com.nook.tests.media-pages.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: name) else { return }
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(true, forKey: DefaultsKey.notchBrowserEnabled)
        defaults.set(true, forKey: DefaultsKey.notchVideoEnabled)
        let on = NotchSupport.modules(in: defaults)
        suite.expect(on.contains(.browser) && on.contains(.video), "switched-on pages are listed")
        defaults.set(false, forKey: DefaultsKey.notchBrowserEnabled)
        defaults.set(false, forKey: DefaultsKey.notchVideoEnabled)
        let off = NotchSupport.modules(in: defaults)
        suite.expect(!off.contains(.browser) && !off.contains(.video), "switched-off pages leave the island")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.notchBrowserEnabled] as? Bool == true
                        && Defaults.registeredDefaults[DefaultsKey.notchVideoEnabled] as? Bool == true,
                     "both pages start switched on")
        for language in AppLanguage.allCases {
            let text = FeatureStrings.notchMediaPages(language)
            let all = [text.browserTitle, text.browserCaption, text.videoTitle, text.videoCaption, text.address,
                       text.back, text.forward, text.reload, text.openVideo, text.dropVideo, text.stopVideo]
            suite.expect(all.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                         "Browser and Video read fully in \(language.rawValue)")
        }
    }
}
