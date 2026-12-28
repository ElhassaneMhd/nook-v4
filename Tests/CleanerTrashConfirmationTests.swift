// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// The view's own `clean()` runs against a recorded cleaner. Emptying the
/// Trash is the cleaner's only permanent step, so it must ask first.
enum CleanerTrashConfirmationTests {
    struct Item { let category: CleanerSupport.Category; var include: Bool }
    final class Cleaner {
        var items: [Item] = []
        var cleaned = 0
        func cleanSelected(escalate: Bool) { cleaned += 1 }
    }
    final class QuickTogglesService {
        static let shared = QuickTogglesService()
        var answer = false
        var asked = 0
        func confirmEmptyTrash() -> Bool { asked += 1; return answer }
    }
    class Fixture { let cleaner = Cleaner() }

    static func run(_ suite: TestSuite) {
        let dialog = QuickTogglesService.shared
        for (trash, include, answer, asks, cleans) in [
            (true, true, false, 1, 0), (true, true, true, 1, 1),
            (true, false, false, 0, 1), (false, true, false, 0, 1),
        ] {
            let host = Host()
            dialog.asked = 0
            dialog.answer = answer
            host.cleaner.items = [Item(category: .caches, include: true)]
                + (trash ? [Item(category: .trash, include: include)] : [])
            host.clean()
            suite.expect(dialog.asked == asks && host.cleaner.cleaned == cleans,
                         "the Trash is emptied only after a yes: listed \(trash), picked \(include), answer \(answer)")
        }
    }
}
