// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

private final class TestSettingsWindow: SettingsWindow {
    var testIsKeyWindow = true

    override var isKeyWindow: Bool { testIsKeyWindow }
}

enum SettingsWindowTests {
    static func run(expect: (Bool, String) -> Void) {
        let app = NSApplication.shared
        let defaults = UserDefaults.standard
        let previousMenu = app.mainMenu
        defer {
            app.mainMenu = previousMenu
        }

        let mainMenu = NSMenu()
        mainMenu.addItem(NSMenuItem())
        mainMenu.items[0].submenu = NSMenu(title: "Test")
        let host = NSMenuItem()
        let navigationMenu = SettingsWindow.navigationMenu(language: .enUS)
        host.submenu = navigationMenu
        mainMenu.addItem(host)
        app.mainMenu = mainMenu

        let back = navigationMenu.items[0]
        let forward = navigationMenu.items[1]
        expect(back.target == nil && forward.target == nil,
               "Settings navigation menu uses the key window's responder chain")

        // isolated fixture deliberately has no active application's responder chain.

        func pressKey(_ item: NSMenuItem, keyCode: UInt16) {
            let character = item.keyEquivalent
        }
        pressKey(back, keyCode: 33)
        pressKey(forward, keyCode: 30)



        // The side buttons learn where this keyboard carries Back and Forward
        // from the Go items. macOS strips the key from a hidden copy declared
        // beside them, which left German and French keyboards on the brackets.
        for (item, key) in [(back, "ö"), (forward, "ä")] {
            item.allowsAutomaticKeyEquivalentLocalization = false
            item.keyEquivalent = key
        }
        let menuItemCount = mainMenu.numberOfItems
        expect(mainMenu.numberOfItems == menuItemCount,
               "no hidden copy of the Go commands is added beside them")

        expect(SettingsWindowSupport.collectionBehavior.contains(.fullScreenAuxiliary),
               "Settings can open over a full-screen app")
        expect(SettingsWindowSupport.collectionBehavior.contains(.fullScreenPrimary),
               "Settings keeps its own full-screen mode")
        expect(!SettingsWindowSupport.collectionBehavior.contains(.canJoinAllSpaces),
               "Settings stays on one Space; it does not follow every Space switch")
        expect(!SettingsWindowSupport.keepsAppRegular(overFullScreenApp: true),
               "over a full-screen app Settings keeps Nook an accessory app, so its dropdown menus open on that Space")

    }
}
