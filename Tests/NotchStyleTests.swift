// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

enum NotchStyleTests {
    static func run(_ suite: TestSuite) {
        suite.expect(NotchStyle.allCases == [.dark, .light, .glass],
                     "the picker offers Dark, Light and Glass in that order")
        suite.expect(NotchStyle.sanitized(nil) == .dark && NotchStyle.sanitized("Comic") == .dark
                        && NotchStyle.sanitized("") == .dark,
                     "a missing or unknown style opens as Dark")
        suite.expect(NotchStyle.sanitized("light") == .light && NotchStyle.sanitized("glass") == .glass,
                     "a saved style is read back")
        suite.expect(NotchStyle.sanitized("blossom") == .dark,
                     "a saved Blossom, which was removed, opens as Dark")
        suite.expect(NotchStyle.light.isLight && !NotchStyle.dark.isLight && !NotchStyle.glass.isLight,
                     "Light draws dark text on a pale island, Dark and Glass keep white text")
        suite.expect(NotchStyle.dark.paintsSurface == false && NotchStyle.glass.paintsSurface == false
                        && NotchStyle.light.paintsSurface,
                     "only the pale style paints the open island; Dark keeps its black")
        for style in NotchStyle.allCases {
            suite.expect(style.strip == NotchRGB(0, 0, 0), "\(style) keeps the camera strip black")
            suite.expect(NotchRGB.contrast(style.barAccent, NotchRGB(0, 0, 0)) >= 4.5,
                         "\(style) bar icons stay legible on the black bar")
            if style.paintsSurface {
                suite.expect(NotchRGB.contrast(style.ink, style.surface) >= 7,
                             "\(style) text reads clearly on its island")
                suite.expect(NotchRGB.contrast(style.accent, style.surface) >= 4.5,
                             "\(style) accent stays legible on its island")
            }
        }
        suite.expect(NotchStyle.dark.barAccent == NotchRGB(1, 1, 1) && NotchStyle.light.barAccent == NotchRGB(1, 1, 1),
                     "Dark and Light use white bar icons")
        suite.expect(NotchStyle.glass.barAccent != NotchRGB(1, 1, 1),
                     "Glass tints its bar icons")
        suite.expectClose(NotchRGB.contrast(NotchRGB(1, 1, 1), NotchRGB(0, 0, 0)), 21, "white on black is 21:1", tol: 0.01)
    }
}
