// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import EventKit
import Foundation

/// Launch decisions for display recovery, the shelf anchor and Command Bar shortcuts.
enum StartupGatingTests {
    static func run(_ suite: TestSuite) {
        func source(_ path: String) -> String {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
                suite.expect(false, "\(path) is readable")
                return ""
            }
            return text
        }

        /// The single line carrying `needle`, so a check cannot pass on a word
        /// that happens to sit in another body of the same file.
        func line(in text: String, containing needle: String) -> String? {
            text.components(separatedBy: "\n").first { $0.contains(needle) }
        }

        // MARK: Display repair asked from the saved list

        suite.expect(!BrightnessSupport.hasDisplaysToRestore(stored: nil),
                     "no saved list asks for nothing")
        suite.expect(!BrightnessSupport.hasDisplaysToRestore(stored: []),
                     "an empty saved list asks for nothing")
        suite.expect(BrightnessSupport.hasDisplaysToRestore(stored: [1]),
                     "one saved display asks for the repair")
        suite.expect(!BrightnessSupport.hasDisplaysToRestore(stored: [0]),
                     "the null display id does not start a repair")
        suite.expect(BrightnessSupport.hasDisplaysToRestore(stored: [0, 7]),
                     "a null entry does not hide a valid saved display")
        suite.expect(!BrightnessSupport.hasDisplaysToRestore(stored: [-1]),
                     "a negative number is not a display")
        suite.expect(!BrightnessSupport.hasDisplaysToRestore(stored: [Int.max]),
                     "a number past a display id is not a display")

        let appDelegate = source("Sources/Nook/App/AppDelegate.swift")
        let launchStatements = appDelegate.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: "\n")
        let repair = """
            if BrightnessService.hasDisplaysToRestore {
            BrightnessService.shared.restoreDisplaysLeftOff()
            }
            """
        suite.expect(launchStatements.contains(repair),
                     "launch recovers a saved display even when brightness is uninstalled")

        // MARK: Shelf anchor registered without the service

        let shelfAnchorLine = line(in: appDelegate, containing: "statusItemFrameProvider =")
        suite.expect(shelfAnchorLine?.contains("ShelfService.statusItemFrameProvider =") == true,
                     "launch registers the shelf anchor on the type, got \(shelfAnchorLine ?? "nothing")")
        suite.expect(appDelegate.contains("ShelfService.shared.statusItemFrameProvider") == false,
                     "launch never reaches the shared shelf service for an anchor")

        let shelf = source("Sources/Nook/Services/Shelf/ShelfService.swift")
        suite.expect(shelf.contains("static var statusItemFrameProvider"),
                     "the anchor lives on the type, so assigning it builds nothing")
        let anchoredReads = shelf.components(separatedBy: "Self.statusItemFrameProvider?()").count - 1
        suite.expect(anchoredReads == 2, "both docked placements read the type anchor, got \(anchoredReads)")
        suite.expect(shelf.contains("statusItemFrameProvider?()") &&
                     shelf.components(separatedBy: "statusItemFrameProvider?()").count - 1 == anchoredReads,
                     "no placement still reads an instance anchor")

        // MARK: Command Bar drops rows without building a service

        let runtime = source("Sources/Nook/App/FeatureRuntime.swift")
        let hubChangeLine = line(in: runtime, containing: "CommandBarService.shared.noteHubChange()")
        suite.expect(hubChangeLine?.contains("AppFeature.commandBar.isAvailable") == true,
                     "a Command Bar that is not installed is not asked about hub changes, got \(hubChangeLine ?? "nothing")")

        let permissions = source("Sources/Nook/Core/Permissions.swift")
        suite.expect(permissions.contains("calendarReader.refresh") && !permissions.contains("EKEventStore.authorizationStatus"),
                     "creating Permissions and refreshing it both use the background calendar check")
        let agenda = source("Sources/Nook/Services/Notch/NotchCalendarService.swift")
        let service = agenda.components(separatedBy: "final class NotchCalendarService:").last ?? ""
        suite.expect(service.contains("await reader.hasFullAccess") && !service.contains("EKEventStore.authorizationStatus"),
                     "the agenda rechecks access before publishing events without asking EventKit on the main thread")
        testCalendarPermission(suite)
        NotchCalendarRestartTests.run(suite)
        testCommandBarShortcuts(suite)
    }

    private static func testCalendarPermission(_ suite: TestSuite) {
        let entered = DispatchSemaphore(value: 0)
        let resume = DispatchSemaphore(value: 0)
        var reads = 0
        let reader = CalendarPermissionReader {
            reads += 1
            suite.expect(!Thread.isMainThread, "calendar authorization never waits for EventKit on the main thread")
            if reads == 1 {
                entered.signal()
                _ = resume.wait(timeout: .now() + 2)
                return .denied
            }
            return .fullAccess
        }
        var received: [EKAuthorizationStatus] = []
        reader.refresh { received.append($0) }
        suite.expect(entered.wait(timeout: .now() + 2) == .success, "a calendar check runs while launch continues")
        for _ in 0..<4 { reader.refresh { received.append($0) } }
        reader.refresh { status in
            suite.expect(Thread.isMainThread, "the calendar permission is published on the main thread")
            received.append(status)
        }
        resume.signal()
        let deadline = Date(timeIntervalSinceNow: 2)
        while received.isEmpty, Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.005))
        }
        suite.expect(received == [.fullAccess] && reads == 2,
                     "refreshes during a stalled check publish only the latest authorization")
    }

    private static func testCommandBarShortcuts(_ suite: TestSuite) {
        defer {
        }
        let shortcut = GlobalShortcut(keyCode: 11, modifiers: [.option, .command])
        let emoji = CommandBarPreferences.emojiBrowserRowID
        let app = CommandBarRowShortcuts.appKey(bundleID: "com.apple.TextEdit", path: "/Applications/TextEdit.app")
        func bind(_ rows: [String: GlobalShortcut]) {
        }

        bind([:])
        bind([app: shortcut])
        bind([emoji: shortcut])
        bind([app: shortcut])
        bind([emoji: shortcut])

        bind([emoji: shortcut])
        bind([emoji: shortcut])

        bind([emoji: shortcut])

        let mainKey = DefaultsKey.commandBarShortcutEnabled
        bind([:])
        bind([:])

        bind([:])
        bind([:])
    }
}
