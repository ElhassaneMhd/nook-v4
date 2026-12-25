// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// The header keeps the island open from any page, not only once pinned.
enum NotchPinControlTests {
    static func run(_ suite: TestSuite) {
        suite.expect(NotchPinControl.symbol(pinned: true) == "pin.fill", "a kept-open island shows a filled pin")
        suite.expect(NotchPinControl.symbol(pinned: false) == "pin", "an island that closes on its own shows an outline pin")
        let source = (try? String(contentsOfFile: "Sources/Nook/UI/Notch/NotchView.swift", encoding: .utf8)) ?? ""
        suite.expect(source.contains("NotchPinControl.symbol(pinned: service.pinned)")
                        && !source.contains("if service.pinned {\n            NotchIconButton"),
                     "the header offers the pin on every page and toggles it")
    }
}
