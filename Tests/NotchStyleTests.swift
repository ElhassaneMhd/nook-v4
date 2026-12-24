// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

enum NotchStyleTests {
    static func run(_ suite: TestSuite) {
        suite.expect(NotchStyle.allCases == [.dark, .light, .blossom, .glass],
                     "the picker offers Dark, Light, Blossom and Glass in that order")
        suite.expect(NotchStyle.sanitized(nil) == .dark && NotchStyle.sanitized("Comic") == .dark
                        && NotchStyle.sanitized("") == .dark,
                     "a missing or unknown style opens as Dark")
        suite.expect(NotchStyle.sanitized("blossom") == .blossom && NotchStyle.sanitized("glass") == .glass,
                     "a saved style is read back")
        suite.expect(NotchStyle.light.isLight && NotchStyle.blossom.isLight
                        && !NotchStyle.dark.isLight && !NotchStyle.glass.isLight,
                     "Light and Blossom draw dark text on a pale island, Dark and Glass keep white text")
        suite.expect(NotchStyle.dark.paintsSurface == false && NotchStyle.glass.paintsSurface == false
                        && NotchStyle.light.paintsSurface && NotchStyle.blossom.paintsSurface,
                     "only the pale styles paint the open island; Dark keeps its black")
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
        suite.expect(NotchStyle.blossom.barAccent != NotchRGB(1, 1, 1) && NotchStyle.glass.barAccent != NotchRGB(1, 1, 1),
                     "Blossom and Glass tint their bar icons")
        let pink = NotchStyle.blossom.surface
        suite.expect(max(pink.red, pink.green, pink.blue) - min(pink.red, pink.green, pink.blue) >= 0.18,
                     "Blossom's island is clearly pink, not a white with a hint of pink")
        suite.expect(NotchStyle.glass.glassDimming.map { $0 >= 0.3 && $0 <= 0.5 } == true,
                     "Glass dims its open glass lightly, so the desktop shows through, yet keeps white text legible")
        suite.expect(NotchStyle.dark.glassDimming == nil && NotchStyle.light.glassDimming == nil
                        && NotchStyle.blossom.glassDimming == nil,
                     "only Glass replaces the dark glass gradient")
        suite.expectClose(NotchRGB.contrast(NotchRGB(1, 1, 1), NotchRGB(0, 0, 0)), 21, "white on black is 21:1", tol: 0.01)
    }
}
