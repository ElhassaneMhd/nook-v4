// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

/// The header's keep-open pin: an outline while the island closes on its
/// own, filled while it stays open.
enum NotchPinControl {
    static func symbol(pinned: Bool) -> String { pinned ? "pin.fill" : "pin" }
}
