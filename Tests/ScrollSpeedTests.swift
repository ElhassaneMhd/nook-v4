// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// Modifier-held mouse scroll speed (issue #521): preferences, shortcut
/// matching and catalog contracts. Both wheel taps have separate routing tests.
enum ScrollSpeedTests {
    static func run(_ suite: TestSuite) {
        suite.expect(ScrollWheelSupport.sanitizedSpeedMultiplier(0)
                        == ScrollWheelSupport.defaultSpeedMultiplier
                        && ScrollWheelSupport.sanitizedSpeedMultiplier(1) == 2
                        && ScrollWheelSupport.sanitizedSpeedMultiplier(3) == 3
                        && ScrollWheelSupport.sanitizedSpeedMultiplier(15) == 15
                        && ScrollWheelSupport.sanitizedSpeedMultiplier(16) == 15,
                     "speed multipliers clamp to 2…15 with a default of 3")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.scrollSpeedEnabled] as? Bool == false
                && Defaults.registeredDefaults[DefaultsKey.scrollSpeedModifier] as? String
                    == ScrollHorizontalModifier.option.rawValue
                && Defaults.registeredDefaults[DefaultsKey.scrollSpeedMultiplier] as? Int
                    == ScrollWheelSupport.defaultSpeedMultiplier,
                     "scroll speed ships off with Option and a 3× multiplier")
        suite.expect(SettingsBackupSupport.exportKeys().isSuperset(of: [
            DefaultsKey.scrollSpeedEnabled, DefaultsKey.scrollSpeedModifier,
            DefaultsKey.scrollSpeedMultiplier, DefaultsKey.scrollSpeedExceptions,
        ]), "backup and restore include every scroll-speed setting")




        var exceptionChecks = 0, windowChecks = 0
        func excepted() -> Bool { exceptionChecks += 1; return false }
        func ownWindow() -> Bool { windowChecks += 1; return false }
        let vertical = wheel(flags: .maskAlternate)
        let invalidKeys: [String?] = [nil, "unknown"]
        for stored in invalidKeys {
        }

        let runtime = (try? String(contentsOfFile: "Sources/Nook/App/FeatureRuntime.swift",
                                   encoding: .utf8)) ?? ""
    }

    private static func wheel(flags: CGEventFlags, line: Int64 = 1,
                              point: Int64 = 10, fixed: Double = 1) -> CGEvent {
        let event = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2,
                            wheel1: 0, wheel2: 0, wheel3: 0)!
        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: line)
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: fixed)
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: point)
        event.flags = flags
        return event
    }
}
