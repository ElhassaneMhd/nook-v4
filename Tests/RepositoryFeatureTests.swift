// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Combine
import CoreAudio
import CoreGraphics
import Darwin
import Foundation
import ImageIO
import VMStatisticsCompat

enum RepositoryFeatureTests {
    /// Run the production `result` and `copy` of the manual cleaner in
    /// Settings and in the menu panel, with a cleaner whose rules the test
    /// changes, recording what reaches the clipboard.
    final class URLCleanerManualCleaner {
        var copied: [String] = []
        func copy(_ urlString: String) { copied.append(urlString) }
    }
    protocol URLCleanerManualSurface: AnyObject {
        var cleaner: URLCleanerManualCleaner { get }
        var input: String { get set }
        func copy()
    }

    private struct SourceRead: Sendable {
        let path: String
        let source: String?
        let lines: [String]
        let error: String?
    }

    private final class SourceReadCollector: @unchecked Sendable {
        private let lock = NSLock()
        private var reads: [SourceRead] = []

        func append(contentsOf batch: [SourceRead]) {
            lock.withLock { reads.append(contentsOf: batch) }
        }

        func sortedReads() -> [SourceRead] {
            lock.withLock { reads.sorted { $0.path < $1.path } }
        }
    }

    /// Runs the production `pollPasteboard` against a pasteboard the test
    /// fills, recording what would be written back.
    enum URLCleanerPollHost {
        typealias Kind = AppKit.NSPasteboard.PasteboardType
        final class Pasteboard {
            static let general = Pasteboard()
            var changeCount = 1
            var types: [Kind]? = []
            var items = 1
            var text = ""
            var html = ""
            var copiedDuringRead = false
            var source: String?
            var onRead: ((Kind) -> Void)?
            var metadata: Data?
            var pasteboardItems: [Int]? { Array(repeating: 0, count: items) }
            func string(forType type: Kind) -> String? {
                if copiedDuringRead { changeCount += 1 }
                onRead?(type)
                return type == .string ? text : type == .html ? html : type == .source ? source : nil
            }
            func data(forType type: Kind) -> Data? {
                onRead?(type)
                return metadata
            }
        }
        typealias NSPasteboard = Pasteboard
        final class PollToken { var isCancelled = false }
        struct PollResult {
            let changeCount: Int
        }
        static let urlType = Kind(rawValue: "public.url")
        static var written: [String] = []
        static var writtenSources: [String?] = []
        static var writtenRemote: [Bool] = []
        static func writeToPasteboard(_ urlString: String, source: String? = nil, remote: Bool = false,
                                     linkMetadata: Data? = nil) -> Int {
            written.append(urlString)
            writtenSources.append(source)
            writtenRemote.append(remote)
            return 0
        }
    }

    private struct RepositorySnapshot {
        let swiftPaths: [String]
        let swiftSources: [String: String]
        let swiftLines: [String: [String]]
        let enumerationError: String?
        let readTimedOut: Bool
        let unreadablePaths: [String]
        let emptyPaths: [String]

        init(fileManager: FileManager = .default) {
            let paths: [String]
            var traversalError: String?
            do {
                paths = Array(Set(try fileManager.subpathsOfDirectory(atPath: "Sources")
                    .filter { $0.hasSuffix(".swift") }
                    .map { "Sources/" + $0 })).sorted()
            } catch {
                paths = []
                traversalError = String(describing: error)
            }

            let workerCount = min(paths.count, max(1, min(8, ProcessInfo.processInfo.activeProcessorCount)))
            let collector = SourceReadCollector()
            let queue = OperationQueue()
            queue.name = "RepositorySnapshot.SourceReads"
            queue.qualityOfService = .userInitiated
            queue.maxConcurrentOperationCount = max(1, workerCount)
            let readGroup = DispatchGroup()
            let operations: [Operation] = (0..<workerCount).map { workerIndex in
                readGroup.enter()
                return BlockOperation {
                    defer { readGroup.leave() }
                    var batch: [SourceRead] = []
                    batch.reserveCapacity((paths.count + workerCount - 1) / workerCount)
                    for index in stride(from: workerIndex, to: paths.count, by: workerCount) {
                        let path = paths[index]
                        do {
                            let source = try String(contentsOfFile: path, encoding: .utf8)
                            batch.append(SourceRead(path: path, source: source,
                                                   lines: source.components(separatedBy: "\n"),
                                                   error: nil))
                        } catch {
                            batch.append(SourceRead(path: path, source: nil, lines: [],
                                                   error: String(describing: error)))
                        }
                    }
                    collector.append(contentsOf: batch)
                }
            }
            queue.addOperations(operations, waitUntilFinished: false)
            let timedOut = readGroup.wait(timeout: .now() + 15) == .timedOut
            if timedOut { queue.cancelAllOperations() }

            let reads = collector.sortedReads()
            let sources = Dictionary(uniqueKeysWithValues: reads.compactMap { read in
                read.source.map { (read.path, $0) }
            })
            let lines = Dictionary(uniqueKeysWithValues: reads.compactMap { read in
                read.source.map { _ in (read.path, read.lines) }
            })

            swiftPaths = paths
            swiftSources = sources
            swiftLines = lines
            enumerationError = traversalError
            readTimedOut = timedOut
            unreadablePaths = reads.compactMap { read in
                read.error.map { "\(read.path): \($0)" }
            }
            emptyPaths = reads.compactMap { read in
                guard let source = read.source,
                      source.rangeOfCharacter(from: .whitespacesAndNewlines.inverted) == nil else { return nil }
                return read.path
            }
        }

        func source(at path: String) -> String {
            swiftSources[path] ?? ""
        }

        func lines(at path: String) -> [String] {
            swiftLines[path] ?? []
        }
    }

    /// Runs the production site creation, switch and name removal of the rules list
    /// against stored names the test reads back.
    final class URLCleanerSiteSwitchHost {
        var globalNames = ""
        var siteNames = ""
        var disabledNames = ""
        var siteDraft = ""
        var siteParameterDraft = ""
    }

    static func run(_ suite: TestSuite) {
        func expectEqual(_ actual: String, _ expected: String, _ label: String,
                         file: StaticString = #filePath, line: UInt = #line) {
            suite.expect(actual == expected, "\(label): got \(actual), expected \(expected)",
                         file: file, line: line)
        }
        let repository = RepositorySnapshot()
        suite.expect(repository.enumerationError == nil,
               "the Swift source corpus is enumerable: \(repository.enumerationError ?? "")")
        suite.expect(!repository.swiftPaths.isEmpty,
               "the Swift source corpus contains files")
        suite.expect(!repository.readTimedOut,
               "the Swift source corpus finishes reading inside its bounded deadline")
        suite.expect(repository.unreadablePaths.isEmpty,
               "every Swift source is readable: \(repository.unreadablePaths)")
        suite.expect(repository.emptyPaths.isEmpty,
               "no Swift source is empty: \(repository.emptyPaths)")
        let requiredSourcePaths = [
            "Sources/Nook/Services/CommandBar/CommandBarSupport.swift",
            "Sources/Nook/Services/Homebrew/HomebrewManager.swift",
            "Sources/Nook/Services/Metrics/DiskSampler.swift",
            "Sources/Nook/Services/QuickTools/RecentCaptureService.swift",
            "Sources/Nook/Services/QuickTools/RecentCaptureStore.swift",
            "Sources/Nook/Services/SelfUninstall.swift",
            "Sources/Nook/Services/Shelf/ShelfService.swift",
            "Sources/Nook/Services/URLCleanerService.swift",
            "Sources/Nook/Support/Uninstaller.swift",
            "Sources/Nook/UI/MenuPanel/PanelURLCleanerView.swift",
            "Sources/Nook/UI/Settings/URLCleanerSettings.swift",
            "Sources/Nook/UI/Theme.swift",
        ]
        let missingSourcePaths = requiredSourcePaths.filter {
            repository.swiftSources[$0] == nil
        }
        let buildScript = (try? String(contentsOfFile: "build.sh", encoding: .utf8)) ?? ""
        suite.expect(!buildScript.isEmpty, "build.sh is readable for repository contracts")

        // MARK: URL cleaning

        // A grouped Form keeps a label column even for an empty label, which
        // left every field on the right half of its row. The hint has to
        // travel as `prompt:` and the label has to be hidden for a field to
        // own its whole row.
        let urlCleanerSettingsSource = repository.source(
            at: "Sources/Nook/UI/Settings/URLCleanerSettings.swift")
        suite.expect(!urlCleanerSettingsSource.contains("TextField(l10n.s."),
               "no Clean URL field spends its row on a label instead of the field")
        suite.expect(urlCleanerSettingsSource.components(separatedBy: "TextField(").count
                == urlCleanerSettingsSource.components(separatedBy: ".labelsHidden()").count,
               "every Clean URL field hides its label so the field owns the row")

        // The manual result is worked out from the field, so editing the link
        // or the rules can never leave an older result for Copy to take.
        // The result reads the stored rules through the service, so each
        // surface has to observe every key they come from and read it where
        // the body works the result out. SwiftUI only redraws for a stored
        // value the last render read, so a rule changed in Settings beside
        // the open menu panel would leave the panel showing a link Copy no
        // longer takes.
        func memberText(_ lines: [String], _ prefix: String) -> String {
            lines.firstIndex { $0.hasPrefix(prefix) }.map { start in
                lines[start...].prefix { $0 != "    }" }.joined(separator: "\n")
            } ?? ""
        }
        let storedRules = memberText(repository.lines(at: "Sources/Nook/Services/URLCleanerService.swift"),
                                     "    private static var rules: URLCleaning.Rules {")
        let ruleKeys = storedRules.components(separatedBy: "DefaultsKey.").dropFirst()
            .map { rest in String(rest.prefix { $0.isLetter || $0.isNumber }) }
        for (surface, path) in [("Settings", "Sources/Nook/UI/Settings/URLCleanerSettings.swift"),
                                ("menu panel", "Sources/Nook/UI/MenuPanel/PanelURLCleanerView.swift")] {
            let lines = repository.lines(at: path)
            let reads = memberText(lines, "    private var result:") + "\n" + memberText(lines, "    private var rules:")
            let unobserved = ruleKeys.filter { key in
                guard let declaration = lines.first(where: { $0.contains("@AppStorage(DefaultsKey.\(key)) private var ") }),
                      let name = declaration.components(separatedBy: "private var ").last?
                        .prefix(while: { $0.isLetter || $0.isNumber }),
                      !name.isEmpty else { return true }
                // A value read, not an argument label of the same name.
                return reads.range(of: "(?<![\\w.])\(name)(?![\\w:])", options: .regularExpression) == nil
            }
        }

        // Rules are stored as a difference from the built-in tables, never as
        // a copy of them, so names a later version adds still reach someone
        // who has already edited their rules.
        let paddedLink = " https://example.com/?id=1 "

        let siteSwitch = URLCleanerSiteSwitchHost()
        siteSwitch.siteNames = "weibo.com|sudaref"
        siteSwitch.disabledNames = "youtube.com|si"
        let youtubeLink = "https://www.youtube.com/watch?v=a&si=x&feature=y"
        for site in ["weibo.com", "youtube.com"] {
        }
        for site in ["weibo.com", "youtube.com"] {
        }
        // A name deleted while its row is off goes from the switched off
        // names too, or adding it again later would bring it back off.
        siteSwitch.globalNames = "keep"
        let siteInputs: [(input: String, host: String, link: String)] = [
            ("shop.example.com", "shop.example.com", "https://shop.example.com/x"),
            ("shop.example.com:8080", "shop.example.com", "https://shop.example.com:8080/x"),
            ("https://shop.example.com:8080/x?ref=a#part", "shop.example.com",
             "https://shop.example.com:8080/x"),
            ("https://user@shop.example.com/x", "shop.example.com", "https://user@shop.example.com/x"),
            (" https://user:pass@WWW.Shop.Example.com:8080/x ", "shop.example.com",
             "https://user:pass@WWW.Shop.Example.com:8080/x"),
            ("https://192.0.2.1:8080/x", "192.0.2.1", "https://192.0.2.1:8080/x"),
            ("[::ffff:192.0.2.1]", "[::ffff:192.0.2.1]", "https://[::ffff:192.0.2.1]/x"),
            ("https://[::ffff:192.0.2.1]/x", "[::ffff:192.0.2.1]", "https://[::ffff:192.0.2.1]/x"),
            ("https://user:pass@[2001:db8::192.0.2.1]:8080/x", "[2001:db8::192.0.2.1]",
             "https://user:pass@[2001:db8::192.0.2.1]:8080/x"),
        ]
        for entry in siteInputs {
            let site = URLCleanerSiteSwitchHost()
            site.siteDraft = entry.input
            site.siteParameterDraft = " Ref "
            let link = entry.link + "?ref=campaign&id=42#section"
            let otherSite = "https://unrelated.example/?ref=campaign&id=42"
        }
        for invalidSite in ["not a host", ".example.com", "https://user@:8080/x", "example.com|ref"] {
            let site = URLCleanerSiteSwitchHost()
            site.siteDraft = invalidSite
            site.siteParameterDraft = "ref"
            suite.expect(site.siteNames.isEmpty && site.siteDraft == invalidSite,
                         "invalid site creation keeps its draft and stores no rule")
        }

        suite.expect([DefaultsKey.urlCleanerCustomParameters,
                DefaultsKey.urlCleanerSiteParameters,
                DefaultsKey.urlCleanerDisabledParameters].allSatisfy {
                    Defaults.registeredDefaults[$0] as? String == ""
                        && SettingsBackupSupport.exportKeys().contains($0)
                },
               "URL cleaner rules start empty and travel in Settings backups")

        // MARK: URL cleaning is a pure deletion

        // Cleaning a link is only allowed to take parameters out of it. The
        // query is therefore filtered while it is still percent-encoded and
        // the survivors are put back byte for byte. Decoding them and writing
        // them back through `queryItems` re-encodes with a much wider allowed
        // set, so the cleaner respells a value it was never asked to touch —
        // and on a link with nothing to remove it respells the whole query
        // and then reports a clean.
        let wrappedLink = "https://example.com/?redirect=https%3A%2F%2Fexample.org%2F%3Futm_source%3Dkeepme%26z%3D9&gclid=1"
        // A link with nothing to remove must come back identical, or the
        // clipboard poll replaces the user's copy with a different, wrong one
        // and the UI calls it a clean.
        let nothingToRemove = "https://example.com/url?q=https%3A%2F%2Fexample.com%2Fpage%3Fa%3D1%26utm_source%3Dnews&sa=U"
        for untouched in [
            "https://example.com/",
            "https://example.com/?",
            "https://example.com/path?a=1&a=2",
            "https://example.com/?q=a+b&r=%5B%5D&s=%20x",
            "https://user:pw@example.com:8443/p?id=1",
            "https://[::1]:8443/p?id=1",
        ] {
        }

        let unicodeURL = "https://éxample.com/cafe\u{0301}?x=%2f&q=é#re\u{0301}sume\u{0301}"
        let preservedURLCases = [
            ("https://example.com/p?x=%2f&q=é&utm_source=x", "https://example.com/p?x=%2f&q=é"),
            ("https://éxample.com/cafe\u{0301}?x=%2f&utm_source=x#re\u{0301}sume\u{0301}",
             "https://éxample.com/cafe\u{0301}?x=%2f#re\u{0301}sume\u{0301}"),
            ("https://example.com/p?utm_source=x&\u{0301}id=1", "https://example.com/p?\u{0301}id=1"),
            ("https://example.com/p?fbclid=\u{0301}x&id=1", "https://example.com/p?id=1"),
            ("https://example.com/p?\u{0301}id=1&utm_source=x", "https://example.com/p?\u{0301}id=1"),
            ("https://example.com/p?utm_source=x#\u{0301}keep?utm_medium=y", "https://example.com/p#\u{0301}keep?utm_medium=y"),
            ("https://example.com/p?utm_source=x#", "https://example.com/p#"),
            ("https://example.com/p?utm_source=x&", "https://example.com/p?"),
            ("https://example.com/p?&utm_source=x&&id=%26%3D%3F%23", "https://example.com/p?&&id=%26%3D%3F%23"),
            ("https://example.com/p#fragment?utm_source=x", "https://example.com/p#fragment?utm_source=x"),
        ]
        for (input, expected) in preservedURLCases {
        }
        for separator in ["\n", "\r\n", "\t", " ", "\u{00A0}"] {
        }


        // Automatic cleaning replaces the whole copy, so it only does so when
        // the copy is this one link and is still on the pasteboard.
        let pollLink = "https://x.com/a/status/1?s=20&t=x"
        let chromiumTypes = ["public.html", "Apple HTML pasteboard type", "public.utf8-plain-text",
                             "NSStringPboardType", "org.chromium.internal.source-rfh-token",
                             "org.chromium.source-url"]
        for (types, items, html, copiedDuringRead, expected, copy) in [
            (["public.utf8-plain-text"], 1, "", false, true, "a plain link"),
            (["public.utf8-plain-text"], 2, "", false, false, "two copied items"),
            (["public.utf8-plain-text"], 1, "", true, false, "a link another app replaced during the read"),
            (chromiumTypes, 1, "<meta charset='utf-8'><a href=\"\(pollLink.replacingOccurrences(of: "&", with: "&amp;"))\">"
                + "\(pollLink)</a>", false, true, "a Chromium app's link copy (#1643)"),
            (chromiumTypes, 1, "<meta charset='utf-8'><img src=\"\(pollLink)\">", false, false,
             "a picture's markup with its address as the text"),
            (chromiumTypes, 1, "<a href=\"\(pollLink)\">A post</a>", false, true, "a link under a title"),
            (chromiumTypes, 1, "<a href=\"https://example.com/\">\(pollLink)</a>", false, false,
             "a link pointing somewhere else"),
        ] {
            let pasteboard = URLCleanerPollHost.Pasteboard.general
            pasteboard.types = types.map(URLCleanerPollHost.Kind.init(rawValue:))
            pasteboard.items = items
            pasteboard.text = pollLink
            pasteboard.html = html
            pasteboard.copiedDuringRead = copiedDuringRead
            URLCleanerPollHost.written = []
        }
        // The app a copy names as its source stays named after the rewrite,
        // so the clipboard history does not credit the link to the app in front.
        do {
            let pasteboard = URLCleanerPollHost.Pasteboard.general
            pasteboard.types = ["public.utf8-plain-text", "org.nspasteboard.source"].map(URLCleanerPollHost.Kind.init(rawValue:))
            pasteboard.items = 1
            pasteboard.text = pollLink
            pasteboard.html = ""
            pasteboard.copiedDuringRead = false
            pasteboard.source = "com.example.writer"
            URLCleanerPollHost.written = []
            URLCleanerPollHost.writtenSources = []
            URLCleanerPollHost.writtenRemote = []
            pasteboard.source = nil
            pasteboard.types = ["public.utf8-plain-text", "com.apple.is-remote-clipboard"].map(URLCleanerPollHost.Kind.init(rawValue:))
            URLCleanerPollHost.written = []
            URLCleanerPollHost.writtenRemote = []
        }

        // A title over the same link, an href the browser resolved and a
        // head or text that is never shown all go with the rewrite. Shown
        // text beyond the link, or far more markup than a link copy needs,
        // stays.
        let escapedPollLink = pollLink.replacingOccurrences(of: "&", with: "&amp;")
        let unicodeLink = "https://example.com/wiki/北京?utm_source=x"
        let titledCopy = "<meta charset='utf-8'><a href=\"\(escapedPollLink)\">Example page title</a>"
        let encodedCopy = "<meta charset='utf-8'><a href=\"https://example.com/wiki/%E5%8C%97%E4%BA%AC?utm_source=x\">"
            + "\(unicodeLink)</a>"
        let documentCopy = "<!DOCTYPE HTML PUBLIC \"-//W3C//DTD HTML 4.0//EN\">\n<html><head>"
            + "<meta charset=\"utf-8\" /><title>Untitled</title><style type=\"text/css\">\n"
            + "p, li { white-space: pre-wrap; }\n</style></head><body style=\" font-family:sans-serif;\">\n"
            + "<!--StartFragment-->\(escapedPollLink)<!--EndFragment--></body></html>"
        let linkedDocumentCopy = "<html><head><meta http-equiv=Content-Type content=\"text/html; charset=utf-8\">"
            + "<link rel=File-List href=\"file:///tmp/clip_filelist.xml\"><style>p { margin: 0; }</style></head>"
            + "<body><p><a href=\"\(escapedPollLink)\">\(escapedPollLink)</a></p></body></html>"
        let oversizedCopy = "<meta charset='utf-8'><a href=\"\(escapedPollLink)\">\(escapedPollLink)</a>"
            + String(repeating: " ", count: 64 * 1024)
        let markupCases: [(text: String, html: String, expected: [String], copy: String)] = [
            (pollLink, titledCopy, ["https://x.com/a/status/1"],
             "an address bar copy that writes the link under the page title"),
            (unicodeLink, encodedCopy, ["https://example.com/wiki/北京"],
             "a selected non-ASCII link whose href the browser wrote percent-encoded"),
            ("https://example.com?utm_source=x",
             "<a href=\"https://example.com/?utm_source=x\">https://example.com?utm_source=x</a>",
             ["https://example.com"], "a link to a site's root whose href the browser wrote with a slash"),
            (pollLink, documentCopy, ["https://x.com/a/status/1"],
             "a rich-text document copy whose title and stylesheet are not shown"),
            (pollLink, "<meta charset='utf-8'><style>p { margin: 0; }</style><p>\(escapedPollLink)</p>",
             ["https://x.com/a/status/1"], "a fragment copy that carries its stylesheet"),
            (pollLink, linkedDocumentCopy, ["https://x.com/a/status/1"],
             "a document copy whose head links the document's own files"),
            (pollLink, "<meta charset='utf-8'><p>Read this: \(escapedPollLink)</p>", [],
             "formatted text that shows more than the link"),
            (pollLink, oversizedCopy, [], "a link copy with far more markup than one link needs"),
            ("https://example.com/Report?utm_source=x", "<a href='https://example.com/report?utm_source=x'>Report</a>", [],
             "an anchor whose case-sensitive path points to a different resource"),
            ("https://example.com/?id=ABC&utm_source=x", "<a href='https://example.com/?id=abc&amp;utm_source=x'>Report</a>", [],
             "an anchor whose case-sensitive query points to a different resource"),
            ("https://EXAMPLE.com/Report?utm_source=x", "<a href='https://example.com/Report?utm_source=x'>Report</a>",
             ["https://EXAMPLE.com/Report"], "an anchor whose host differs only in case"),
            (pollLink, "<a href = 'https://example.com/'>\(escapedPollLink)</a>", [],
             "an anchor with whitespace around its different destination"),
            (pollLink, "<a href=\(escapedPollLink)>A post</a>", ["https://x.com/a/status/1"],
             "a link under a title with an unquoted destination"),
            ("https://example.com/Report?utm_source=x", "<p>https://example.com/report?utm_source=x</p>", [],
             "formatted text that spells a case-sensitive path differently"),
        ]
        for markupCase in markupCases {
            let pasteboard = URLCleanerPollHost.Pasteboard.general
            pasteboard.types = chromiumTypes.map(URLCleanerPollHost.Kind.init(rawValue:))
            pasteboard.items = 1
            pasteboard.text = markupCase.text
            pasteboard.html = markupCase.html
            pasteboard.copiedDuringRead = false
            URLCleanerPollHost.written = []
        }

        // Delayed providers can answer after the cleaner was turned off or
        // another app copied. The final source read must not reopen that race.
        for scenario in ["copy during source", "cancel during source", "cancel during HTML",
                         "copy during metadata", "cancel during metadata"] {
            let pasteboard = URLCleanerPollHost.Pasteboard.general
            let token = URLCleanerPollHost.PollToken()
            pasteboard.items = 1
            pasteboard.text = pollLink
            pasteboard.html = titledCopy
            pasteboard.copiedDuringRead = false
            pasteboard.onRead = { kind in
                if scenario == "copy during source", kind == .source { pasteboard.changeCount += 1 }
                if scenario == "cancel during source", kind == .source { token.isCancelled = true }
                if scenario == "cancel during HTML", kind == .html { token.isCancelled = true }
            }
            URLCleanerPollHost.written = []
            pasteboard.onRead = nil
            suite.expect(URLCleanerPollHost.written.isEmpty,
                         "automatic cleaning preserves the clipboard after \(scenario)")
        }

        // The poll holds the queue every pasteboard feature shares, so markup
        // that never closes is read once rather than once per '<'.
        for (html, shape) in [(String(repeating: "<", count: 20_000), "unclosed tags"),
                              (String(repeating: "<style>", count: 6_000), "unclosed elements")] {
            let pasteboard = URLCleanerPollHost.Pasteboard.general
            pasteboard.types = chromiumTypes.map(URLCleanerPollHost.Kind.init(rawValue:))
            pasteboard.items = 1
            pasteboard.text = pollLink
            pasteboard.html = html
            pasteboard.copiedDuringRead = false
            URLCleanerPollHost.written = []
            let started = Date()
            let elapsed = Date().timeIntervalSince(started)
            suite.expect(elapsed < 0.25, "automatic cleaning reads a copy of \(shape) in one pass: \(elapsed) s")
        }

        // MARK: Homebrew command building and parsing

        let homebrewManagerSource = repository.source(
            at: "Sources/Nook/Services/Homebrew/HomebrewManager.swift")
        let homebrewRunStreaming = homebrewManagerSource.components(separatedBy: "func runStreaming(")
            .dropFirst().first?.components(separatedBy: "private func appendLog").first ?? ""


        let brewPath = "/opt/homebrew/bin/brew"

        // brew exits non-zero when it could not do all of a run, not only when it
        // did none of it, so the installed and outdated lists have to be re-read
        // after a failed operation too. Read from the source: the refresh happens
        // inside a completion closure that no unit test can drive.
        let managerSource = homebrewManagerSource
        let managerCode = managerSource
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        let refreshCalls = managerCode
            .components(separatedBy: "self.refreshInstalled(clearingError: false)").count - 1
        let guardedBannerClears = managerCode
            .components(separatedBy: "if clearingError { errorMessage = nil }").count - 1
        // The terminal handoff: a script the person's own terminal runs once in
        // their own shell, leaving nothing behind (issue #598).
        do {
            let folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("nook-terminal-script-\(UUID().uuidString)")
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            // A stand-in login shell that writes down the arguments it was given.
            let shell = folder.appendingPathComponent("shell")
            let received = folder.appendingPathComponent("received")
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: shell.path)
            let command = #"eval (/opt/homebrew/bin/brew shellenv fish); echo "it's $HOME" 'a\b'"#
            let arguments = (try? String(contentsOf: received, encoding: .utf8))?
                .split(separator: "\n", omittingEmptySubsequences: false).map(String.init) ?? []
            do {
                for shellPath in ["/bin/csh", "/bin/tcsh"] {
                    let output = folder.appendingPathComponent(URL(fileURLWithPath: shellPath).lastPathComponent)
                    let process = Process()
                    let input = Pipe()
                    process.standardInput = input
                    try process.run()
                    try input.fileHandleForWriting.close()
                    process.waitUntilExit()
                    suite.expect(process.terminationStatus == 0
                                 && (try? String(contentsOf: output, encoding: .utf8)) == "terminal handoff",
                                 "the production terminal script runs commands in \(shellPath)")
                }
            } catch {
            }
        }
        do {
            let originalLocale = MetricFormat.locale
            defer { MetricFormat.locale = originalLocale }
            // Run independently of both the Mac's region and other suites.
            for (region, thousands, millions) in [
                ("en_US_POSIX", "1.2K", "1.2M"),
                ("pt_BR", "1,2K", "1,2M"),
            ] {
                MetricFormat.locale = Locale(identifier: region)
            }
        }

        // The login shell's exports reach brew through an allowlist (issue #1290).
        let envDump = Data(("HOME=/Users/test\0https_proxy=http://127.0.0.1:7890\0MULTI=a\nb\0"
                            + "EQUALS=x=y\0EMPTY=\0noequals\0Welcome back\nHOMEBREW_API_DOMAIN=https://mirror.example/api\0").utf8)
        // What a real `bash -i` does: "no job control in this shell" on the shared
        // pipe, with no NUL of its own, so the first variable rides in behind it.
        // A real zsh reading startup files from a scratch ZDOTDIR, so the user's own are never touched.
        let zdotdir = FileManager.default.temporaryDirectory
            .appendingPathComponent("nook-login-shell-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: zdotdir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: zdotdir) }
        // A multiplexer autostart that fails without a terminal and exits, or an exec into another shell.
        for takeover in ["multiplexer_autostart_failed_without_a_terminal=1; exit 0", "exec /bin/sh -c true"] {
        }

        let homebrewJSON = """
        {
          "formulae": [
            {
              "name": "sample-formula",
              "full_name": "sample-formula",
              "desc": "Sample formula",
              "homepage": "https://example.com/sample-formula",
              "versions": { "stable": "1.8.1" },
              "installed": [{ "version": "1.8.1" }]
            },
            {
              "name": "tapped-formula",
              "full_name": "example/tap/tapped-formula",
              "desc": "Formula from a third-party tap",
              "homepage": "https://example.com/tapped-formula",
              "versions": { "stable": "2.0.0" },
              "installed": [{ "version": "1.0.0" }]
            }
          ],
          "casks": [
            {
              "token": "sample-tool",
              "name": ["Sample Tool"],
              "desc": "Sample cask",
              "homepage": "https://example.com/sample-tool",
              "version": "1.108.1",
              "installed": "1.107.0"
            },
            {
              "token": "tapped-tool",
              "full_token": "example/tap/tapped-tool",
              "name": ["Tapped Tool"],
              "desc": "Cask from a third-party tap",
              "homepage": "https://example.com/tapped-tool",
              "version": "2.0.0",
              "installed": "1.0.0"
            }
          ]
        }
        """
        let noisyHomebrewOutput = """
        Warning: Skipping some beta metadata
        {"notice": "not package data"}
        \(homebrewJSON)
        Warning: A newer Homebrew beta changed an optional field
        """
        let outdatedJSON = """
        {
          "formulae": [
            {
              "name": "fmt",
              "installed_versions": ["12.1.0"],
              "current_version": "12.2.0",
              "pinned": false
            },
            {
              "name": "example/tap/tapped-formula",
              "installed_versions": ["1.0.0"],
              "current_version": "2.0.0",
              "pinned": false
            }
          ],
          "casks": [
            {
              "name": "sample-tool",
              "installed_versions": ["1.107.0"],
              "current_version": "1.108.1",
              "pinned": true
            },
            {
              "name": "tapped-tool",
              "installed_versions": ["1.0.0"],
              "current_version": "2.0.0",
              "pinned": false
            }
          ]
        }
        """
        let noisyOutdatedOutput = """
        Warning: Homebrew updated metadata
        {"notice": "not outdated data"}
        \(outdatedJSON)
        """
        let dependencyJSON = """
        {
          "formulae": [
            { "name": "app-a", "full_name": "app-a",
              "installed": [{ "version": "1", "installed_on_request": true,
                              "runtime_dependencies": [{ "full_name": "shared-lib" }, { "full_name": "deep-lib" }] }] },
            { "name": "app-b", "full_name": "example/tap/app-b",
              "installed": [{ "version": "1", "installed_on_request": true,
                              "runtime_dependencies": [{ "full_name": "shared-lib" }, { "full_name": "example/tap/tap-lib" }] }] },
            { "name": "shared-lib", "full_name": "shared-lib",
              "installed": [{ "version": "2", "installed_on_request": false,
                              "runtime_dependencies": [{ "full_name": "deep-lib" }] }] },
            { "name": "deep-lib", "full_name": "deep-lib",
              "installed": [{ "version": "3", "installed_on_request": false, "runtime_dependencies": [] }] },
            { "name": "tap-lib", "full_name": "example/tap/tap-lib",
              "installed": [{ "version": "4", "installed_on_request": false, "runtime_dependencies": [] }] },
            { "name": "cask-lib", "full_name": "cask-lib",
              "installed": [{ "version": "5", "installed_on_request": false, "runtime_dependencies": [] }] },
            { "name": "orphan-lib", "full_name": "orphan-lib",
              "installed": [{ "version": "6", "installed_on_request": false, "runtime_dependencies": [] }] }
          ],
          "casks": [
            { "token": "cask-app", "name": ["Cask App"], "installed": "1",
              "depends_on": { "formula": ["cask-lib"] } }
          ]
        }
        """
        suite.expect(Defaults.registeredDefaults[DefaultsKey.homebrewGroupDependencies] as? Bool == true
                     && SettingsBackupSupport.exportKeys().contains(DefaultsKey.homebrewGroupDependencies),
                     "Homebrew grouping remains the default and the alternative layout travels with settings backups")
        let analyticsJSON = """
        {
          "category": "formula_install_on_request",
          "formulae": {
            "sample-formula": [
              { "formula": "sample-formula", "count": "21,557" },
              { "formula": "sample-formula --HEAD", "count": "30" }
            ],
            "sample-filter": [
              { "formula": "sample-filter", "count": "42,001" }
            ]
          }
        }
        """

        // MARK: Repository-wide source contracts

        // Reading a file is not a drawing step. The watermark logo was being
        // decoded inside the preview's body, so every frame of an opacity
        // drag re-read it from disk; it is loaded once per chosen file now,
        // which is what a task is for.
        let uiPrefix = "Sources/Nook/UI/"
        let allUIFiles = repository.swiftPaths.filter { $0.hasPrefix(uiPrefix) }
        var decodingInBody: [String] = []
        for path in allUIFiles {
            let lines = repository.lines(at: path)
            for (index, line) in lines.enumerated() {
                let reads = line.contains("NSImage(contentsOfFile:")
                    || line.contains("Data(contentsOf:")
                guard reads else { continue }
                let around = lines[max(0, index - 6)...min(lines.count - 1, index + 2)]
                if !around.contains(where: { $0.contains(".task(") || $0.contains("func ")
                                             || $0.contains("Task {") }) {
                    decodingInBody.append("\(path):\(index + 1)")
                }
            }
        }
        suite.expect(decodingInBody.isEmpty,
               "a view reads a file once, never while drawing (\(decodingInBody.joined(separator: ", ")))")

        // An unpinned borderless Menu claims the free width of its row on
        // macOS 15 and starves whatever shares that row (issue #569), so the
        // rule is checked for every borderless menu in the app rather than for
        // the one this fix touches. Kill Process is the one deliberate
        // exception: its row controls take a shared minimum width so the Kill
        // button and the menu beside it line up down the list.
        let borderlessMenuException = "KillProcess/KillProcessView"
        var unpinnedBorderlessMenus: [String] = []
        let uiFiles = allUIFiles.filter { !$0.contains(" 2") }
        for path in uiFiles where !path.contains(borderlessMenuException) {
            let file = String(path.dropFirst(uiPrefix.count))
            let lines = repository.lines(at: path)
            for (index, line) in lines.enumerated()
            where line.contains(".menuStyle(.borderlessButton)") {
                // Read to the end of the menu's own modifier chain: the next
                // line that is neither a modifier nor a comment belongs to
                // something else.
                var pinned = false
                var cursor = index + 1
                while cursor < lines.count {
                    let text = lines[cursor].trimmingCharacters(in: .whitespaces)
                    guard text.hasPrefix(".") || text.hasPrefix("//") else { break }
                    if text.hasPrefix(".fixedSize()") { pinned = true; break }
                    cursor += 1
                }
                if !pinned { unpinnedBorderlessMenus.append("\(file):\(index + 1)") }
            }
        }
        suite.expect(!uiFiles.isEmpty && unpinnedBorderlessMenus.isEmpty,
               "every borderless menu keeps its own size, across \(uiFiles.count) "
               + "scanned files: \(unpinnedBorderlessMenus)")

        // `waitUntilAllOperationsAreFinished` has no deadline, and the window
        // walk that used it runs on the main thread while its operations run on
        // the shared dispatch pool. Once unrelated work had taken every worker
        // in that pool, not one operation started and the wait never returned,
        // taking the whole app with it (issue #971).
        let appPrefix = "Sources/Nook/"
        let appSources = repository.swiftPaths.filter {
            $0.hasPrefix(appPrefix) && !$0.contains(" 2")
        }
        var unboundedOperationWaits: [String] = []
        for path in appSources {
            let file = String(path.dropFirst(appPrefix.count))
            for (index, line) in repository.lines(at: path).enumerated()
            where line.contains("waitUntilAllOperationsAreFinished") {
                unboundedOperationWaits.append("\(file):\(index + 1)")
            }
        }
        suite.expect(!appSources.isEmpty && unboundedOperationWaits.isEmpty,
               "no operation queue is waited on without a deadline: \(unboundedOperationWaits)")

        // Asking an application element for its role switches a Chromium app's
        // renderers into full accessibility mode for the rest of the process's
        // life. Both scans report real line numbers, so comments are excluded
        // in the predicate rather than removed from the source.
        func isCommentLine(_ line: String) -> Bool {
            line.trimmingCharacters(in: .whitespaces).hasPrefix("//")
        }
        var applicationRoleReads: [String] = []
        for path in appSources {
            let file = String(path.dropFirst(appPrefix.count))
            let lines = repository.lines(at: path)
            var applicationElements: Set<String> = []
            for line in lines where line.contains("AXUIElementCreateApplication(") {
                let assigned = (line.components(separatedBy: "=").first ?? "")
                    .trimmingCharacters(in: .whitespaces)
                    .components(separatedBy: " ")
                guard assigned.count == 2, assigned[0] == "let" || assigned[0] == "var" else { continue }
                applicationElements.insert(assigned[1])
            }
            for (index, line) in lines.enumerated()
            where line.contains("kAXRoleAttribute")
                && !isCommentLine(line)
                && applicationElements.contains(where: { line.contains("(\($0), ") }) {
                applicationRoleReads.append("\(file):\(index + 1)")
            }
        }
        suite.expect(!appSources.isEmpty && applicationRoleReads.isEmpty,
               "no application element is ever asked for its role: \(applicationRoleReads)")

        // The snippet probe asks whatever app is in front while typing waits,
        // so its questions share one deadline, and a spent one stops them: a
        // zero timeout means the system default, which is seconds.
        let readerLines = repository.lines(at: appPrefix + "Services/SelectedTextReader.swift")
            .filter { !isCommentLine($0) }
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let focusedTextProbe = readerLines
            .drop(while: { !$0.hasPrefix("func text(in range: NSRange)") })
            .prefix(while: { !$0.hasPrefix("private static func limit(") })
        suite.expect(readerLines.contains("guard left > 0 else { return false }")
               && focusedTextProbe.filter { $0.contains("limit(") }.count == 5
               && focusedTextProbe.filter { $0.contains("copyElement(") || $0.contains("copyValue(")
                   || $0.contains("copyString(") }.count == 5
               && focusedTextProbe.contains("guard textLength <= wholeValueLimit,")
               && !focusedTextProbe.contains(where: {
                   $0.contains("kAXRoleAttribute") || $0.contains("AXUIElementSetMessagingTimeout")
               }),
               "the focused text probe asks every question within one deadline, never a role, and copies only a short value whole")

        // A walk up kAXParent reaches an application element without naming it,
        // so every such walk must stop before asking that parent for its role.
        var unguardedParentWalks: [String] = []
        for path in appSources {
            let file = String(path.dropFirst(appPrefix.count))
            let lines = repository.lines(at: path)
            for (index, line) in lines.enumerated()
            where line.contains("role(of: parent)") && !isCommentLine(line) {
                let guarded = lines[max(0, index - 3)..<index]
                    .contains { $0.contains("isApplicationElement(parent)") && !isCommentLine($0) }
                if !guarded { unguardedParentWalks.append("\(file):\(index + 1)") }
            }
        }
        suite.expect(!appSources.isEmpty && unguardedParentWalks.isEmpty,
               "a walk up the parent chain stops at the application element: \(unguardedParentWalks)")

        // Availability is only ever written by the runtime that gates it, so a
        // new install surface cannot walk around the hardware check.
        var availabilityWriters: Set<String> = []
        for path in repository.swiftPaths {
            let writes = repository.lines(at: path).contains {
                $0.contains(".set(") && $0.contains("availabilityKey")
            }
            if writes { availabilityWriters.insert((path as NSString).lastPathComponent) }
        }
        suite.expect(availabilityWriters == ["FeatureRuntime.swift",
                                       "FeaturePresets.swift",
                                       "Defaults.swift"],
               "feature availability is written only where the hardware gate runs, "
               + "found \(availabilityWriters.sorted())")

        // A saved shelf may only be read through the loader that distinguishes
        // an unreadable or partial store from a valid empty one.
        let rawShelfStoreDecoders = repository.swiftPaths.compactMap { path in
            repository.source(at: path).contains("decode([ShelfPersistedItem]")
                ? (path as NSString).lastPathComponent : nil
        }
        suite.expect(!repository.swiftPaths.isEmpty && rawShelfStoreDecoders.isEmpty,
               "the saved shelf is read only through ShelfPersistenceSupport.load, "
               + "found a bare decode in \(rawShelfStoreDecoders.sorted()) "
               + "across \(repository.swiftPaths.count) scanned files")

        var bareActivationYields: [String] = []
        for path in repository.swiftPaths
        where (path as NSString).lastPathComponent != "ActivationHandoff.swift"
            && repository.source(at: path).contains("yieldActivation") {
            bareActivationYields.append((path as NSString).lastPathComponent)
        }
        suite.expect(!repository.swiftPaths.isEmpty && bareActivationYields.isEmpty,
               "activation is yielded only through ActivationHandoff, "
               + "found a bare yield in \(bareActivationYields.sorted()) "
               + "across \(repository.swiftPaths.count) scanned files")

        // A synthesized paste presses the key that is ⌘V on the current
        // keyboard. The QWERTY V key is another shortcut on some layouts.
        var fixedPasteKeys: [String] = []
        for path in repository.swiftPaths
        where repository.lines(at: path).contains(where: {
            $0.contains("virtualKey:") && $0.contains("kVK_ANSI_V")
        }) {
            fixedPasteKeys.append((path as NSString).lastPathComponent)
        }
        suite.expect(!repository.swiftPaths.isEmpty && fixedPasteKeys.isEmpty,
               "a synthesized paste asks GlobalShortcut.pasteKeyCode for its key, "
               + "found the fixed QWERTY V key in \(fixedPasteKeys.sorted()) "
               + "across \(repository.swiftPaths.count) scanned files")

        // Dropping the last Swift reference does not deregister an event tap;
        // every literal tap creation needs a matching invalidation or removal.
        // A tap made through the relay is handed back through it.
        //
        // An active tap also holds each key and click it asked for until its
        // callback returns, so one served by the main run loop stops input in
        // every app whenever the main thread is busy. Only a tap that just
        // listens is served there.
        var tapOwnersWithoutInvalidate: [String] = []
        var activeTapsOnMainRunLoop: [String] = []
        var tapOwners = 0
        var relayedTapOwners = 0
        var mainRunLoopTapOwners = 0
        for path in appSources {
            let code = repository.lines(at: path)
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
                .joined(separator: "\n")
            let file = String(path.dropFirst(appPrefix.count))
            let relayed = code.components(separatedBy: "MainHandledTap.create(").count - 1
            if relayed > 0 {
                relayedTapOwners += 1
                let retired = code.components(separatedBy: "MainHandledTap.retire(").count - 1
                if retired < relayed {
                    tapOwnersWithoutInvalidate.append("\(file) (\(relayed) relayed taps, \(retired) retired)")
                }
            }
            let creations = code.components(separatedBy: "CGEvent.tapCreate(").dropFirst()
            let taps = creations.count
            guard taps > 0 else { continue }
            tapOwners += 1
            let invalidations = code.components(separatedBy: "CFMachPortInvalidate").count - 1
                + (code.components(separatedBy: "PointerTapRunLoop.remove(").count - 1)
            if invalidations < taps {
                tapOwnersWithoutInvalidate.append("\(file) (\(taps) taps, \(invalidations) invalidated)")
            }
            guard code.contains("CFRunLoopAddSource(CFRunLoopGetMain()") else { continue }
            mainRunLoopTapOwners += 1
            for creation in creations {
                let arguments = creation.components(separatedBy: "callback:").first ?? ""
                if !arguments.contains("options: .listenOnly")
                    && !arguments.contains("options: WindowDirectionalModifierTapSupport.options") {
                    activeTapsOnMainRunLoop.append(file)
                }
            }
        }
        suite.expect(tapOwners > 0 && relayedTapOwners > 0 && tapOwnersWithoutInvalidate.isEmpty,
               "every event tap owner invalidates its port on teardown, across "
               + "\(tapOwners) scanned owners and \(relayedTapOwners) relayed ones: "
               + "\(tapOwnersWithoutInvalidate)")

        // MARK: Localization source contracts

        // Visible localization source uses typographic apostrophes rather than
        // typewriter marks.
        let localizationSourcePaths = repository.swiftPaths.filter { path in
            let folder = (path as NSString).deletingLastPathComponent
            let name = (path as NSString).lastPathComponent
            return (folder == "Sources/Nook/Core"
                    || folder == "Sources/Nook/Core/Localizations")
                && (name.hasSuffix("Strings.swift") || name.hasPrefix("Strings+")
                    || name == "Localization.swift")
        }
        var typewriterMarks: [String] = []
        for path in localizationSourcePaths {
            for (index, line) in repository.lines(at: path).enumerated() {
                guard !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") else { continue }
                guard let opening = line.firstIndex(of: "\""),
                      let closing = line.lastIndex(of: "\""), opening < closing else { continue }
                if line[opening..<closing].contains("'") {
                    typewriterMarks.append("\(path):\(index + 1)")
                }
            }
        }
        suite.expect(typewriterMarks.isEmpty,
               "visible text curls its apostrophes (\(typewriterMarks.prefix(6).joined(separator: ", ")))")

        // French double punctuation and guillemets use non-breaking spaces.
        func frenchLines(_ path: String) -> ArraySlice<String> {
            let lines = repository.lines(at: path)
            guard !path.hasSuffix("Strings+French.swift") else { return lines[...] }
            guard let start = lines.firstIndex(where: {
                $0.trimmingCharacters(in: .whitespaces).hasPrefix("static let fr = ")
            }) else { return [][...] }
            let end = lines[(start + 1)...].firstIndex {
                $0.trimmingCharacters(in: .whitespaces).hasPrefix("static let ")
            } ?? lines.endIndex
            return lines[start..<end]
        }
        let frenchSources = repository.swiftPaths.filter { path in
            path == "Sources/Nook/Core/Localizations/Strings+French.swift"
                || ((path as NSString).deletingLastPathComponent == "Sources/Nook/Core"
                    && path.hasSuffix("Strings.swift"))
        }
        var breakingFrench: [String] = []
        for path in frenchSources {
            for line in frenchLines(path) {
                guard !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") else { continue }
                guard let opening = line.firstIndex(of: "\""),
                      let closing = line.lastIndex(of: "\""), opening < closing else { continue }
                let body = String(line[line.index(after: opening)..<closing])
                let breaks = [" ;", " :", " !", " ?", " \u{00BB}", "\u{00AB} "]
                if breaks.contains(where: { body.contains($0) }) {
                    breakingFrench.append((path as NSString).lastPathComponent)
                }
            }
        }
        suite.expect(breakingFrench.isEmpty,
               "French keeps its punctuation on the line it belongs to (\(Set(breakingFrench).sorted().prefix(4).joined(separator: ", ")))")

        let themeSource = repository.source(at: "Sources/Nook/UI/Theme.swift")
        let raisedReads = themeSource
            .components(separatedBy: "accessibilityDisplayShouldIncreaseContrast").count - 1
        suite.expect(raisedReads == 2,
               "both panel outlines answer raised contrast, and nothing else pretends to")

        // Every formatted decimal explicitly chooses its locale. Long calls
        // may put that locale on either of the next two lines.
        var regionlessDecimals: [String] = []
        for path in repository.swiftPaths {
            let lines = repository.lines(at: path)
            for (index, line) in lines.enumerated() {
                let statement = lines[index...min(index + 2, lines.count - 1)].joined()
                guard line.contains("String(format:"), !statement.contains("locale:") else { continue }
                let piece = line.components(separatedBy: "String(format:").dropFirst().first ?? ""
                let format = piece.components(separatedBy: "\"").dropFirst().first ?? ""
                if format.contains("f") && format.contains("%") {
                    regionlessDecimals.append("\(path):\(index + 1)")
                }
            }
        }
        suite.expect(regionlessDecimals.isEmpty,
               "a decimal on screen names its region (\(regionlessDecimals.joined(separator: ", ")))")

        // Purgeable space is queried only for writable volumes.
        let samplerCode = repository.lines(
            at: "Sources/Nook/Services/Metrics/DiskSampler.swift")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        suite.expect(!samplerCode.isEmpty, "the disk sampler reads back for its shape check")
        let bulkKeys = samplerCode.components(separatedBy: "let keys: Set<URLResourceKey>")
            .dropFirst().first?.components(separatedBy: "]").first ?? ""
        suite.expect(!bulkKeys.contains("volumeAvailableCapacityForImportantUsageKey")
                && bulkKeys.contains("volumeIsReadOnlyKey"),
               "the bulk volume fetch asks nothing that only a writable volume can answer")
        suite.expect(samplerCode.contains("guard !isReadOnly,"),
               "purgeable space is read only where there is something to purge")

        // Only localized fields that reach String(format:) need matching
        // placeholders in every language.
        var formatFields: Set<String> = []
        for path in repository.swiftPaths {
            for piece in repository.source(at: path).components(separatedBy: "String(format:").dropFirst() {
                let head = piece.prefix(120)
                guard let comma = head.firstIndex(of: ",") else { continue }
                let expression = head[head.startIndex..<comma]
                guard let dot = expression.lastIndex(of: ".") else { continue }
                let name = expression[expression.index(after: dot)...]
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty, name.allSatisfy({ $0.isLetter || $0.isNumber }) {
                    formatFields.insert(name)
                }
            }
        }
        suite.expect(formatFields.count > 10, "the format fields were found to compare (\(formatFields.count))")
        var mismatched: [String] = []
        for (language, strings) in LocalizationTests.languages where language != .enUS {
            let mine = Mirror(reflecting: strings).children
            let base = Mirror(reflecting: Strings.enUS).children
            for (left, right) in zip(base, mine) {
                guard let label = left.label, formatFields.contains(label),
                      let english = left.value as? String,
                      let other = right.value as? String else { continue }
                if TestFormat.parse(english) == nil
                    || TestFormat.parse(english)?.arguments != TestFormat.parse(other)?.arguments {
                    mismatched.append("\(label)/\(language.rawValue)")
                }
            }
        }
        suite.expect(mismatched.isEmpty,
               "every language fills a format the same way (\(mismatched.prefix(5).joined(separator: ", ")))")

        // Every literal SF Symbol name resolves on the test system.
        var symbolNames: Set<String> = []
        for path in repository.swiftPaths {
            for piece in repository.source(at: path).components(separatedBy: "systemName: \"").dropFirst() {
                guard let end = piece.firstIndex(of: "\"") else { continue }
                let name = String(piece[piece.startIndex..<end])
                if !name.isEmpty, !name.contains("\\") { symbolNames.insert(name) }
            }
        }
        suite.expect(symbolNames.count > 80, "the symbol names were found (\(symbolNames.count))")
        var missingSymbols: [String] = []
        for name in symbolNames.sorted()
        where NSImage(systemSymbolName: name, accessibilityDescription: nil) == nil {
            missingSymbols.append(name)
        }
        suite.expect(missingSymbols.isEmpty,
               "every symbol the app draws exists (\(missingSymbols.joined(separator: ", ")))")

        // Every literal resource name requested by Swift is shipped or staged
        // by the build.
        var namedResources: Set<String> = []
        for path in repository.swiftPaths {
            let text = repository.source(at: path)
            for marker in ["url(forResource: \"", "path(forResource: \"", "NSImage(named: \""] {
                for piece in text.components(separatedBy: marker).dropFirst() {
                    guard let end = piece.firstIndex(of: "\"") else { continue }
                    let name = String(piece[piece.startIndex..<end])
                    if !name.isEmpty, !name.contains("\\") { namedResources.insert(name) }
                }
            }
        }
        suite.expect(namedResources.count >= 5, "the named resources were found (\(namedResources.count))")
        var shippedNames: Set<String> = []
        for path in (try? FileManager.default.subpathsOfDirectory(atPath: "Resources")) ?? [] {
            let file = (path as NSString).lastPathComponent
            shippedNames.insert((file as NSString).deletingPathExtension)
            shippedNames.insert(file)
        }
        suite.expect(!buildScript.isEmpty, "the build script reads back for its resource names")
        for word in buildScript.components(separatedBy: CharacterSet(charactersIn: " \n\t\"'()")) {
            let file = (word as NSString).lastPathComponent
            guard !file.isEmpty else { continue }
            shippedNames.insert((file as NSString).deletingPathExtension)
            shippedNames.insert(file)
        }
        shippedNames.insert("CHANGELOG")
        let absentResources = namedResources.filter { !shippedNames.contains($0) }.sorted()
        suite.expect(absentResources.isEmpty,
               "every file the app asks for by name is in the bundle (\(absentResources.joined(separator: ", ")))")

        // Embedded Finder scripts are compiled only when they run, so verify
        // that every multiline tell/repeat block balances here.
        var unbalancedScripts: [String] = []
        for path in repository.swiftPaths {
            let text = repository.source(at: path)
            for chunk in text.components(separatedBy: "\"\"\"").enumerated()
            where chunk.offset % 2 == 1 && chunk.element.contains("tell application") {
                let body = chunk.element.components(separatedBy: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                func opens(_ word: String, closing: String, inline: (String) -> Bool) -> Bool {
                    let started = body.filter { $0.hasPrefix(word + " ") && !inline($0) }.count
                    let ended = body.filter { $0 == closing }.count
                    return started != ended
                }
                let name = (path as NSString).lastPathComponent
                if opens("tell", closing: "end tell", inline: { $0.contains(" to ") }) {
                    unbalancedScripts.append("\(name):tell")
                }
                if opens("repeat", closing: "end repeat", inline: { _ in false }) {
                    unbalancedScripts.append("\(name):repeat")
                }
            }
        }
        suite.expect(unbalancedScripts.isEmpty,
               "every embedded script closes what it opens (\(unbalancedScripts.joined(separator: ", ")))")

        // Absolute command-line tool paths embedded in Swift must exist.
        var toolPaths: Set<String> = []
        for path in repository.swiftPaths {
            for piece in repository.source(at: path).components(separatedBy: "\"/").dropFirst() {
                guard let end = piece.firstIndex(of: "\"") else { continue }
                let candidate = "/" + piece[piece.startIndex..<end]
                guard candidate.hasPrefix("/bin/") || candidate.hasPrefix("/usr/bin/")
                        || candidate.hasPrefix("/usr/sbin/") else { continue }
                guard !candidate.contains(" "), !candidate.contains("\\") else { continue }
                toolPaths.insert(candidate)
            }
        }
        suite.expect(toolPaths.count >= 15, "the system tools were found (\(toolPaths.count))")
        let missingTools = toolPaths.sorted().filter {
            !FileManager.default.fileExists(atPath: $0)
        }
        suite.expect(missingTools.isEmpty,
               "every system tool the app runs is where it expects (\(missingTools.joined(separator: ", ")))")

        // User-file stores delete only paths whose ownership is established in
        // the local scope immediately before removal.
        var ungardedDeletes: [String] = []
        let ownershipGuards = ["isShelfOwnedFile", "discardablePaths", "ownedPayloadURLs",
                               "isRegularFile", "tempDir", "legacyDir", "root", "uuidString",
                               "storeRoot", "contentsOfDirectory"]
        for path in ["Sources/Nook/Services/Shelf/ShelfService.swift",
                     "Sources/Nook/Services/QuickTools/RecentCaptureService.swift",
                     "Sources/Nook/Services/QuickTools/RecentCaptureStore.swift"] {
            let lines = repository.lines(at: path)
            suite.expect(!lines.isEmpty, "the store source reads back for its deletion check")
            for (index, line) in lines.enumerated() where line.contains("removeItem(at:") {
                let scope = lines[max(0, index - 10)...index].joined(separator: "\n")
                if !ownershipGuards.contains(where: scope.contains) {
                    ungardedDeletes.append("\((path as NSString).lastPathComponent):\(index + 1)")
                }
            }
        }
        suite.expect(ungardedDeletes.isEmpty,
               "a file is deleted only after the app checks it owns it (\(ungardedDeletes.joined(separator: ", ")))")

        // MARK: Result

        // MARK: Every temp dir build.sh stages in is swept when the script ends
        // `mktemp -d` lands outside the repo, so a dir the script does not
        // remove survives the run — a successful one as much as a failed one.
        // The sweep is therefore a trap, and a staging dir added later leaks on
        // every build until it is named in cleanup(). The names are read out of
        // the script so the two cannot drift apart.
        // The trap has to be installed before the first dir exists: a failure
        // between `mktemp -d` and a later `trap` leaks exactly as before.
        let sweepInstalled = buildScript.range(of: "trap cleanup EXIT")?.lowerBound
        let firstStaged = buildScript.range(of: "mktemp -d")?.lowerBound
        suite.expect(sweepInstalled != nil && firstStaged != nil && sweepInstalled! < firstStaged!,
               "build.sh installs the temp dir sweep before it stages the first dir")
        // zsh runs the EXIT trap on HUP but not on INT or TERM, so the signals
        // have to reach it through `exit` or Ctrl-C leaks the staged bundle.
        let signalsRouted = buildScript.range(of: "trap 'exit 1' INT TERM HUP")?.lowerBound
        suite.expect(signalsRouted != nil && firstStaged != nil && signalsRouted! < firstStaged!,
               "build.sh routes interrupts through the sweep before it stages the first dir")
        let cleanupBody = buildScript.components(separatedBy: "cleanup() {")
            .dropFirst().first?.components(separatedBy: "\n}").first ?? ""
        let stagedTempDirs = buildScript.components(separatedBy: "=\"$(mktemp -d)\"")
            .dropLast()
            .compactMap {
                $0.split(whereSeparator: { $0.isNewline || $0 == " " || $0 == "\t" })
                    .last.map(String.init)
            }
        suite.expect(!stagedTempDirs.isEmpty, "the staged temp dirs read back out of build.sh")
        // A dir reached through a path suffix — `X="$(mktemp -d)/name"` — puts
        // the parent in no variable at all, which is how the bundle staging dir
        // leaked. Every call has to be captured whole to be sweepable.
        suite.expect(buildScript.components(separatedBy: "mktemp -d").count - 1 == stagedTempDirs.count,
               "every mktemp -d in build.sh is a whole capture — no path suffix, no other spelling")
        for variable in Set(stagedTempDirs) {
            suite.expect(cleanupBody.contains("\"$\(variable)\""),
                   "temp dir \(variable) is swept by build.sh cleanup()")
            // The sweep runs under `set -u` before the dir is staged: an entry
            // whose variable is not empty first aborts cleanup() at that line,
            // leaving everything listed below it unswept and the exit status
            // untouched. The empty assignment is the third line of the pattern.
            // The leading newline keeps ICON_TMP off STAGE_ICON_TMP.
            let initialized = buildScript.range(of: "\n\(variable)=\"\"")?.lowerBound
            suite.expect(initialized != nil && sweepInstalled != nil && initialized! < sweepInstalled!,
                   "temp dir \(variable) is empty before the sweep is installed")
        }

        // MARK: An identity-less build that installs creates its stable signing identity
        // An ad-hoc signature changes hash on every build, so macOS orphans
        // Accessibility and Screen Recording grants on each rebuild while
        // System Settings keeps showing them as granted. build.sh therefore
        // routes identity-less installs through Tools/setup-signing.sh before
        // signing. The needle is the invocation at the start of a command
        // line: the ad-hoc fallback's advice string also names the script, and
        // must not satisfy this check.
        let runsSigningSetup = buildScript.components(separatedBy: "\n").contains {
            $0.range(of: #"^\s*(if\s+!?\s*)?\./Tools/setup-signing\.sh"#,
                     options: .regularExpression) != nil
        }
        suite.expect(runsSigningSetup,
               "an identity-less build that installs invokes Tools/setup-signing.sh itself")
        // The guard is on the install, not on the variant: a plain --install
        // replaces the bundle under the released id, so it strands the grants
        // on the app people actually use. CI never passes --install.
        let buildScriptCode = buildScript.components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }
        suite.expect(buildScriptCode.contains { $0.contains("(( DEV || INSTALL ))")
                                            && $0.contains("developer_id_identity") },
               "the signing setup guard covers every install, not only the Developer variant")
        // The setup script must run against the stock /usr/bin/openssl, which
        // is LibreSSL: it rejects OpenSSL 3's -legacy flag outright, and the
        // script once died on exactly that with its stderr discarded. The
        // portable spelling names the PBE algorithms instead of the flag.
        let signingSetup = (try? String(contentsOfFile: "Tools/setup-signing.sh",
                                         encoding: .utf8)) ?? ""
        suite.expect(!signingSetup.isEmpty, "the signing setup script reads back for its shape check")
        let signingSetupCode = signingSetup.components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }
            .joined(separator: "\n")
        suite.expect(!signingSetupCode.contains("-legacy"),
               "setup-signing.sh avoids the -legacy flag the stock LibreSSL openssl rejects")

        // MARK: The stable identity is judged by whether codesign can sign with it
        // A find-identity listing names certificates codesign then rejects, and
        // -v excludes every self-signed one, so neither spelling may decide.
        for (script, code, identity) in [("build.sh", buildScriptCode, "$LEGACY_IDENTITY"),
                                         ("Tools/setup-signing.sh", signingSetupCode.components(separatedBy: "\n"),
                                          "$IDENTITY")] {
            suite.expect(!code.contains { $0.contains("find-identity") && $0.contains(identity) },
                   "\(script) never decides the stable identity by a find-identity listing")
            suite.expect(code.contains { $0.contains("cp /bin/echo") }
                    && code.contains { $0.contains("--sign \"\(identity)\" \"$probe\"") },
                   "\(script) asks codesign to sign a throwaway copy of /bin/echo with the stable identity")
        }

        // MARK: Uninstallation paths stay aligned across SelfUninstall and Tools/uninstall.sh
        let selfUninstallSource = repository.source(
            at: "Sources/Nook/Services/SelfUninstall.swift")
        let uninstallScriptSource = (try? String(contentsOfFile: "Tools/uninstall.sh",
                                                encoding: .utf8)) ?? ""
        suite.expect(!selfUninstallSource.isEmpty && !uninstallScriptSource.isEmpty,
               "uninstall sources read back for uninstallation alignment check")
        let queryHabitSupportSource = repository.source(
            at: "Sources/Nook/Services/CommandBar/CommandBarSupport.swift")
        let queryHabitServiceSource = repository.source(
            at: "Sources/Nook/Services/CommandBar/CommandBarService.swift")
        suite.expect(!queryHabitSupportSource.isEmpty
                && !queryHabitServiceSource.isEmpty
                && !queryHabitSupportSource.contains("SecItem")
                && !queryHabitSupportSource.contains("import Security")
                && !selfUninstallSource.contains("removeInstallationKey")
                && !uninstallScriptSource.contains("delete-generic-password")
                && queryHabitServiceSource.contains("DefaultsKey.commandBarQueryHabits"),
               "query learning persists locally without Keychain access")
        let requiredSubpaths = ["Library/Application Support", "Library/Caches", "Library/HTTPStorages"]
        for subpath in requiredSubpaths {
            suite.expect(selfUninstallSource.contains(subpath) && uninstallScriptSource.contains(subpath),
                   "both in-app and script uninstall sweep \(subpath)")
        }
        suite.expect(uninstallScriptSource.contains("Library/Preferences/ByHost"),
               "script uninstall sweeps ByHost preferences")
        // zsh passes a plain string to a command as one word, so the script
        // keeps the closed-lid rule names in an array. They must be the files
        // the app looks for, under the current name and every earlier one.
        func sudoersRuleFiles(_ text: String) -> Set<String> {
            Set(text.components(separatedBy: CharacterSet(charactersIn: " \n\t\"(),"))
                .filter { $0.hasPrefix("/etc/sudoers.d/") })
        }
        let appRuleFiles = sudoersRuleFiles(
            repository.source(at: "Sources/Nook/Services/ShellSupport.swift"))
        let scriptRuleFiles = sudoersRuleFiles(uninstallScriptSource.components(separatedBy: "\n")
            .first { $0.hasPrefix("RULES=(") } ?? "")
        suite.expect(!appRuleFiles.isEmpty && scriptRuleFiles == appRuleFiles,
               "script uninstall looks for the same closed-lid rule files as the app: \(scriptRuleFiles.sorted())")
        // Restoring sleep used to be fired and forgotten at both exits. A
        // failure there leaves `pmset disablesleep 1` set system-wide, and
        // removal deletes the flag that launch-time recovery reads before it
        // reads the setting, so nothing repairs it afterwards — a reinstall
        // included.
        let uninstallerSource = repository.source(
            at: "Sources/Nook/Support/Uninstaller.swift")
        suite.expect(!uninstallerSource.isEmpty,
               "uninstaller entry point reads back for the sleep restore check")
        suite.expect(!selfUninstallSource.contains("_ = Sudoers.pmsetDisableSleep")
                && !uninstallerSource.contains("_ = Sudoers.pmsetDisableSleep"),
               "neither uninstall path discards the result of restoring sleep")
        suite.expect(selfUninstallSource.contains("guard restoreSleepBeforeRemoval() else")
                && selfUninstallSource.contains("guard detachFromSystem() else")
                && selfUninstallSource.contains("restoreSleepBeforeRemoval() -> Bool")
                && selfUninstallSource.contains("guard detachFanControl() else")
                && selfUninstallSource.contains("FanControlService.restoreAndUnregisterForRemoval()")
                && selfUninstallSource.contains("adminPromptRecover")
                && selfUninstallSource.contains("verification.status == 0"),
               "in-app uninstall aborts unless fans and normal sleep are restored before removal")
        suite.expect(uninstallScriptSource.contains("SleepDisabled"),
               "script uninstall reads the sleep setting back for itself")
        suite.expect(uninstallScriptSource.contains("spaces_read_domain \"$BUNDLE\"")
                && uninstallScriptSource.contains("spaces_recovery_value \"$spaces_snapshot\" \(DefaultsKey.spacesOrderRestore)")
                && uninstallScriptSource.contains("spaces_recovery_value \"$spaces_snapshot\" \(DefaultsKey.spacesOrderRestartPending)")
                && uninstallScriptSource.contains("spaces_read_domain com.apple.dock")
                && uninstallScriptSource.contains("spaces_stuck == 0")
                && uninstallScriptSource.contains("spaces_unloaded == 0")
                && uninstallScriptSource.contains("spaces_unknown == 0")
                && !uninstallScriptSource.contains("defaults write com.apple.dock")
                && !uninstallScriptSource.contains("killall"),
               "script uninstall reads Space rearranging back for itself and never changes it")
        let brightnessSource = repository.source(
            at: "Sources/Nook/Services/Display/BrightnessService.swift")
        let brightnessTapMethod = brightnessSource
            .components(separatedBy: "    func suspendInputTaps()").dropFirst().first?
            .components(separatedBy: "    private func installFunctionKeyTap").first ?? ""
        let brightnessTapCode = brightnessTapMethod.components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        let quitProtectionSource = repository.source(
            at: "Sources/Nook/Services/QuitProtection/QuitProtectionService.swift")

        // MARK: Secure input

        // The session records the app that was active when secure input
        // turned on, not the process holding it, and Settings makes
        // Nook that app.
        let secureInputOwnPid: pid_t = 77
        suite.expect(SecureInputSupport.holder(isEnabled: false,
                                         read: .noHolder,
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in nil },
                                         isProcessAlive: { _ in true }) == .off,
               "secure input off with no recorded app is off")
        var secureInputNameLookups = 0
        let secureInputOffWithPid = SecureInputSupport.holder(
            isEnabled: false,
            read: .holder(4242),
            ownPid: secureInputOwnPid,
            runningApp: { pid in
                secureInputNameLookups += 1
                return ("SomeBrowser", pid)
            },
            isProcessAlive: { _ in true })
        suite.expect(secureInputOffWithPid == .off,
               "secure input off stays off even with a pid still recorded")
        suite.expect(SecureInputSupport.holder(isEnabled: false,
                                         read: .unavailable,
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in nil },
                                         isProcessAlive: { _ in true }) == .off,
               "secure input off stays off when the session cannot be read")
        suite.expect(secureInputNameLookups == 0,
               "the name lookup is skipped when secure input is off")

        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(999),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { pid in
                                             pid == 999 ? ("SomeBrowser", 4242) : nil
                                         },
                                         isProcessAlive: { _ in true })
                   == .app(name: "SomeBrowser", pid: 4242),
               "a helper pid is attributed to the app responsible for it")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(4242),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in nil },
                                         isProcessAlive: { _ in true }) == .unknown,
               "a running process that is no regular app is never sent to log out")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(4242),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in nil },
                                         isProcessAlive: { _ in false }) == .unattributed,
               "once the recorded app has quit, a new login session is the fallback")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .noHolder,
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in nil },
                                         isProcessAlive: { _ in true }) == .unattributed,
               "secure input on with no recorded app is unattributed")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(0),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { pid in ("SomeBrowser", pid) },
                                         isProcessAlive: { _ in true }) == .unattributed,
               "a zero pid is not an attribution")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(4242),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { pid in ("", pid) },
                                         isProcessAlive: { _ in false }) == .unattributed,
               "an empty app name is not an attribution")

        var secureInputOwnLivenessChecks = 0
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(secureInputOwnPid),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { pid in ("Nook", pid) },
                                         isProcessAlive: { _ in
                                             secureInputOwnLivenessChecks += 1
                                             return true
                                         }) == .unknown,
               "Nook recorded as the active app is never named as holding secure input")
        suite.expect(secureInputOwnLivenessChecks == 0,
               "naming Nook is refused before any liveness check")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(5555),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in ("Nook", secureInputOwnPid) },
                                         isProcessAlive: { _ in true }) == .unknown,
               "a recorded helper owned by Nook is not named either")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(secureInputOwnPid),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { _ in nil },
                                         isProcessAlive: { _ in true }) == .unknown,
               "Nook recorded while it is not a regular app is never sent to log out")
        suite.expect(SecureInputSupport.holder(isEnabled: true,
                                         read: .holder(4242),
                                         ownPid: secureInputOwnPid,
                                         runningApp: { pid in ("Nook", pid) },
                                         isProcessAlive: { _ in true })
                   == .app(name: "Nook", pid: 4242),
               "another copy of the app is told apart from this one by pid, not by name")
        // The rule above protects the row only if the monitor passes this
        // process, and the harness does not compile `SecureInputMonitor`.
        let secureInputMonitorCode = ((try? String(
            contentsOfFile: "Sources/Nook/Core/SecureInputMonitor.swift", encoding: .utf8)) ?? "")
            .components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        suite.expect(secureInputMonitorCode.contains("ownPid: getpid(),"),
               "the secure input monitor passes its own pid, so the row never names Nook")

        var secureInputUnavailableLookups = 0
        var secureInputUnavailableLivenessChecks = 0
        let secureInputUnavailable = SecureInputSupport.holder(
            isEnabled: true,
            read: .unavailable,
            ownPid: secureInputOwnPid,
            runningApp: { pid in
                secureInputUnavailableLookups += 1
                return ("SomeBrowser", pid)
            },
            isProcessAlive: { _ in
                secureInputUnavailableLivenessChecks += 1
                return true
            })
        suite.expect(secureInputUnavailable == .unknown,
               "a session that cannot be read reports an unknown holder")
        suite.expect(secureInputUnavailableLookups == 0 && secureInputUnavailableLivenessChecks == 0,
               "a session that cannot be read costs no name lookup and no liveness check")

        suite.expect(!SecureInputSupport.shouldPoll(observingSurfaceCount: 0, windowIsOpen: true),
               "secure input keeps no timer without a visible surface")
        suite.expect(SecureInputSupport.shouldPoll(observingSurfaceCount: 1, windowIsOpen: true)
                   && SecureInputSupport.shouldPoll(observingSurfaceCount: 3, windowIsOpen: true),
               "a visible surface polls secure input while the window is open")
        suite.expect(SecureInputSupport.shouldPoll(observingSurfaceCount: 1, windowIsOpen: true)
                   == SecureInputSupport.shouldPoll(observingSurfaceCount: 2, windowIsOpen: true),
               "repeating a demand does not change whether secure input polls")
        suite.expect(!SecureInputSupport.shouldPoll(observingSurfaceCount: 1, windowIsOpen: false),
               "a demand left over from before the window closed does not poll on its own")
        suite.expect(!SecureInputSupport.shouldPoll(observingSurfaceCount: 0, windowIsOpen: false),
               "neither gate alone is enough")

    }
}
