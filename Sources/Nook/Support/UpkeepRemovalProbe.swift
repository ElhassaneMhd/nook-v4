// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

#if NOOK_DEVELOPMENT
import AppKit

/// Lets the real cleaner and uninstaller remove files planted in a throwaway
/// home, and checks that their neighbors stay. It refuses to run anywhere else.
enum UpkeepRemovalProbe {
    static let flag = "--upkeep-removal"
    private static let marker = ".nook-throwaway-home"

    static func runAndExit() -> Never {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let files = FileManager.default
        guard files.fileExists(atPath: home.appendingPathComponent(marker).path),
              files.homeDirectoryForCurrentUser.standardizedFileURL == home.standardizedFileURL else {
            print("REFUSED: \(home.path) is not a throwaway home"); exit(2)
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            await clean(home)
            await uninstall(home)
            print("REMOVAL OK")
            exit(0)
        }
        app.run()
        exit(1)
    }

    @MainActor private static func clean(_ home: URL) async {
        let caches = home.appendingPathComponent("Library/Caches")
        let junk = plant(caches.appendingPathComponent("com.throwaway.junk/data"))
        let kept = plant(caches.appendingPathComponent("com.elhassanemhd.Nook/data"))
        let document = plant(home.appendingPathComponent("Documents/letter.txt"))
        let cleaner = JunkCleaner.shared
        cleaner.scan(attended: true)
        await wait("the cleaner's scan") { cleaner.phase == .results }
        let listed = Set(cleaner.items.map { $0.url.standardizedFileURL.path })
        check(listed.contains(junk.deletingLastPathComponent().standardizedFileURL.path), "the planted cache is listed first")
        check(!listed.contains(kept.deletingLastPathComponent().standardizedFileURL.path), "Nook's own cache is never listed")
        check(exists(junk), "a scan alone removes nothing")
        // Only the planted folder: this Mac's own finds are out of bounds.
        for item in cleaner.items { cleaner.setInclude(false, for: item.id) }
        for item in cleaner.items where item.url.lastPathComponent == "com.throwaway.junk" { cleaner.setInclude(true, for: item.id) }
        check(cleaner.items.filter(\.include).allSatisfy { inside(home, $0.url) } && cleaner.selectedCount > 0, "only planted files are picked")
        cleaner.cleanSelected(escalate: false)
        await wait("the cleaning") { if case .done = cleaner.phase { return true }; return false }
        guard case let .done(_, failed) = cleaner.phase else { exit(1) }
        check(failed == 0 && !exists(junk), "the planted cache is gone from its place")
        check(exists(kept) && exists(document), "everything else stays")
    }

    @MainActor private static func uninstall(_ home: URL) async {
        let library = home.appendingPathComponent("Library")
        let bundle = home.appendingPathComponent("Applications/Throwaway.app")
        plant(bundle.appendingPathComponent("Contents/MacOS/Throwaway"))
        let info = ["CFBundleIdentifier": "com.throwaway.sample", "CFBundleName": "Throwaway",
                    "CFBundleExecutable": "Throwaway", "CFBundlePackageType": "APPL"]
        (info as NSDictionary).write(to: bundle.appendingPathComponent("Contents/Info.plist"), atomically: true)
        let own = plant(library.appendingPathComponent("Caches/com.throwaway.sample/data"))
        let other = plant(library.appendingPathComponent("Caches/com.neighbor.other/data"))
        let uninstaller = AppUninstaller.shared
        check(uninstaller.select(appURL: bundle), "the planted app can be picked, \(String(describing: uninstaller.refusal))")
        await wait("the uninstaller's list") { uninstaller.phase == .results }
        check(exists(bundle) && exists(own), "listing alone removes nothing")
        check(uninstaller.items.allSatisfy { inside(home, $0.url) }, "it lists only this app's files, \(uninstaller.items.map(\.url.path))")
        check(uninstaller.items.contains { $0.url.lastPathComponent == "com.throwaway.sample" }, "its cache is listed")
        uninstaller.setAllIncluded(true)
        uninstaller.removeSelected()
        await wait("the removal") { if case .done = uninstaller.phase { return true }; return false }
        guard case let .done(_, failed) = uninstaller.phase else { exit(1) }
        check(failed.isEmpty && !exists(bundle) && !exists(own), "the app and its cache are gone from their places")
        check(exists(other), "another app's cache stays")
        check(!uninstaller.select(appURL: URL(fileURLWithPath: "/System/Applications/Calculator.app")), "a system app is refused")
    }

    @discardableResult private static func plant(_ url: URL) -> URL {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? Data(repeating: 1, count: 4096).write(to: url)
        return url
    }

    private static func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }
    private static func inside(_ home: URL, _ url: URL) -> Bool {
        url.standardizedFileURL.path.hasPrefix(home.standardizedFileURL.path + "/")
    }

    private static func check(_ passed: Bool, _ message: String) {
        print(passed ? "ok: \(message)" : "REMOVAL FAILED: \(message)")
        if !passed { exit(1) }
    }

    @MainActor private static func wait(_ what: String, until done: () -> Bool) async {
        for _ in 0..<300 where !done() { try? await Task.sleep(for: .milliseconds(100)) }
        check(done(), "\(what) finished")
    }
}
#endif
