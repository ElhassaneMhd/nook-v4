// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

enum LocalizationTests {
    static let languages: [(AppLanguage, Strings)] = [
        (.enUS, .enUS), (.nl, .nl), (.ptBR, .ptBR), (.tr, .tr), (.ru, .ru), (.es, .es),
        (.sk, .sk), (.cs, .cs), (.de, .de), (.fr, .fr), (.it, .it), (.ja, .ja), (.ko, .ko), (.uk, .uk),
        (.zhHans, .zhHans), (.zhTW, .zhTW), (.zhHK, .zhHK), (.ca, .ca),
    ]

    static func fields(_ value: Any) -> [String: String] {
        Dictionary(uniqueKeysWithValues: Mirror(reflecting: value).children.compactMap {
            guard let name = $0.label, let text = $0.value as? String else { return nil }
            return (name, text)
        })
    }

    static func check(_ value: Any, against english: Any, name: String, suite: TestSuite) {
        let values = fields(value)
        let base = fields(english)
        suite.expect(!values.isEmpty && Set(values.keys) == Set(base.keys),
                     "\(name): translated fields match the English schema")
        let empty = values.filter { $0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.keys.sorted()
        suite.expect(empty.isEmpty, "\(name): missing text in \(empty.joined(separator: ", "))")
        let dashes = values.filter { $0.value.contains("\u{2014}") }.keys.sorted()
        suite.expect(dashes.isEmpty, "\(name): em-dash in \(dashes.joined(separator: ", "))")
        if name.hasSuffix("/nl") {
            suite.expect(values != base, "\(name): Dutch has its own translated catalog")
            for (field, text) in values {
                suite.expect(!text.contains("\"") && !text.contains("'")
                             && !text.contains("«") && !text.contains("»") && !text.contains("„"),
                             "\(name).\(field): Dutch uses curved quotation marks and apostrophes")
                // -tz(...) is literal snippet syntax, not an ellipsis.
                suite.expect(!text.replacingOccurrences(of: "-tz(...)", with: "").contains("..."),
                             "\(name).\(field): Dutch uses the ellipsis character")
            }
        }
        for (field, original) in base {
            let expected = TestFormat.parse(original)
            guard field.lowercased().contains("format") || expected?.arguments.isEmpty == false else { continue }
            let actual = values[field].flatMap(TestFormat.parse)
            suite.expect(expected != nil && actual?.arguments == expected?.arguments,
                         "\(name).\(field): format arguments retain their positions and types")
            if name.hasSuffix("/nl") || name.hasSuffix("/cs") || name.hasSuffix("/ca") {
                suite.expect(expected != nil && actual?.tokens == expected?.tokens,
                             "\(name).\(field): preserves exact format tokens in source order")
            }
        }
    }

    static func formattingChecks(_ suite: TestSuite) {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let late = utc.date(from: DateComponents(year: 2026, month: 9, day: 23, hour: 23, minute: 5))!
        func clock(_ language: AppLanguage, _ system: String) -> String {
            var style = Date.FormatStyle.dateTime.hour().minute().locale(language.formattingLocale(system: Locale(identifier: system)))
            style.timeZone = utc.timeZone
            return late.formatted(style)
        }
        suite.expect(clock(.enUS, "en_BR") == "23:05" && clock(.enUS, "en_US@hours=h23") == "23:05",
                     "English follows a 24-hour region or clock setting instead of its own 12-hour default")
        suite.expect(clock(.ptBR, "en_US").hasPrefix("11:05"), "a 12-hour system clock is kept in any app language")
        let month = late.formatted(Date.FormatStyle.dateTime.month(.wide)
            .locale(AppLanguage.ptBR.formattingLocale(system: Locale(identifier: "en_US"))))
        suite.expect(month == "setembro", "month and weekday names stay in the app's language")
        suite.expect(AppLanguage.enUS.formattingLocale(system: Locale(identifier: "de_DE")).firstDayOfWeek == .monday,
                     "the first day of the week follows the region")
    }

    static func dutchOutputChecks(_ suite: TestSuite) {
        let strings = Strings.localized(.nl)
        suite.expect(strings.menuZoom == "Vergroot/verklein",
                     "Dutch Window > Zoom should say Vergroot/verklein, got \(strings.menuZoom)")
        let uptime = "\(strings.systemUptime) \(MetricFormat.uptime(93_600))"
        suite.expect(uptime == "Bedrijfstijd 1d 2h" && strings.systemUptime == strings.monitorItemUptime,
                     "Dutch uptime labels an elapsed duration, got \(uptime)")
        suite.expect(strings.musicBlockTitle.contains("mediatoetsen") && strings.musicBlockTitle.contains("Muziek")
                     && strings.musicBlockCaption.contains("Toegankelijkheid")
                     && strings.musicBlockCaption.contains("draadloze")
                     && strings.musicBlockCaption.contains("knop") && strings.musicBlockCaption.contains("opzet"),
                     "Dutch Music blocking describes the key, permission and wireless headphone exceptions")
        let image = MediaImageConverterStrings.localized(.nl)
        suite.expect(image.saveInSubfolder.contains("Converted"),
                     "Dutch names the actual Converted folder, got \(image.saveInSubfolder)")
        let saved = String(format: image.savedBytesFormat, "2 MB")
        suite.expect(saved == "2 MB bespaard" && String(format: image.grewBytesFormat, "2 MB") == "2 MB groter",
                     "Dutch distinguishes space saved from an increase, got \(saved)")
        let devices = FeatureStrings.connectedDevices(.nl)
        suite.expect([0, 1, 2, 21].map(devices.formattedCount) == [
            "0 apparaten verbonden", "1 apparaat verbonden", "2 apparaten verbonden", "21 apparaten verbonden"
        ], "Dutch uses a singular device name only for one")
        let agents = FeatureStrings.notchAgents(.nl)
        suite.expect(agents.tokens("1") == "Tokens: 1" && agents.tokens("21") == "Tokens: 21",
                     "Dutch token counts work for single and multiple tokens")
        suite.expect(String(format: strings.homebrewPopularityFormat, "1", "30") == "Installaties: 1 in 30 dagen",
                     "Dutch Homebrew popularity can show a single install in the reporting period")
    }


    static func catalanChecks(_ suite: TestSuite) {
        let language = AppLanguage.systemLanguage(for: "ca-AD")
        let strings = Strings.localized(language)
        let navigation = SettingsNavigationStrings.localized(language)
        suite.expect(navigation.go == "Ves‑hi", "Catalan Go menu should say Ves‑hi, got \(navigation.go)")
        suite.expect(language.rawValue == "ca" && language.displayName == "Català"
                     && CommandBarSystemSettingsSupport.resourceFolder(for: language) == "ca",
                     "Catalan in Andorra selects Catalan labels and System Settings resources, got \(language.rawValue)")
        let region = Locale(identifier: "en_US")
        let locale = language.formattingLocale(system: region)
        var month = Date.FormatStyle.dateTime.month(.wide).locale(locale)
        month.timeZone = TimeZone(identifier: "UTC")!
        suite.expect(Date(timeIntervalSince1970: 0).formatted(month) == "gener"
                     && locale.hourCycle == region.hourCycle && locale.firstDayOfWeek == region.firstDayOfWeek,
                     "Catalan dates retain the system region's clock and start of week")
        suite.expect(SettingsSearchSupport.matches(query: "TECLES MULTIMEDIA", title: strings.musicBlockTitle)
                     && SettingsSearchSupport.matches(query: "metrica", title: strings.monitorMenuBarReadingClicks)
                     && !SettingsSearchSupport.matches(query: "metrica", title: strings.musicBlockTitle),
                     "Catalan search finds media keys and menu bar readings without accents")
        suite.expect(strings.musicBlockCaption.contains("Accessibilitat")
                     && strings.musicBlockCaption.contains("botó") && strings.musicBlockCaption.contains("poses"),
                     "Catalan explains access and both wireless headphone exceptions")
        let brightness = FeatureStrings.brightness(language)
        suite.expect(brightness.mutedVolumeDescription(percent: 35) == "Silenciat, 35%",
                     "Catalan describes both the monitor mute state and its volume")
        let alerts = FeatureStrings.monitorAlerts(language)
        suite.expect(String(format: alerts.diskBodyFormat, "SSD", "5") == "SSD té menys del 5\u{00A0}% d’espai lliure.",
                     "Catalan disk notices keep the volume name, value and a single percent sign")
        suite.expect(strings.pastePlainName == "Enganxa text pla"
                     && FeatureStrings.clipboard(language).title == "Porta-retalls",
                     "Clipboard History uses the existing Catalan plain text action")
        let recorder = FeatureStrings.recorder(language)
        let fast = RecorderSupport.sanitizedQuality("fast")
        let fps = RecorderSupport.exportFrameRate(captured: 60, quality: fast)
        let agents = FeatureStrings.notchAgents(language)
        suite.expect(agents.tokens("1") == "Segments: 1" && agents.tokens("21") == "Segments: 21"
                     && String(format: strings.homebrewPopularityFormat, "1", "30") == "Instal·lacions: 1 en 30 dies",
                     "Catalan handles one token and one install")
    }


    static func dutchChecks(_ suite: TestSuite) {
        dutchOutputChecks(suite)
        suite.expect(AppLanguage.nl.rawValue == "nl" && AppLanguage.nl.displayName == "Nederlands",
                     "Dutch is selectable by its native name and language tag")
        let recorder = FeatureStrings.recorder(.nl)
        let fast = RecorderSupport.sanitizedQuality("fast")
        let strings = Strings.localized(.nl)
        suite.expect(CommandBarSystemSettingsSupport.resourceFolder(for: .nl) == "nl"
                     && SettingsSearchSupport.matches(query: "MEDIATOETSEN", title: strings.musicBlockTitle)
                     && SettingsSearchSupport.matches(query: "meetwaarde", title: strings.monitorMenuBarReadingClicks)
                     && !SettingsSearchSupport.matches(query: "meetwaarde", title: strings.musicBlockTitle),
                     "Dutch search uses localized settings terms and distinguishes music from menu bar metrics")
    }


    static func run(_ suite: TestSuite) {
        formattingChecks(suite)
        catalanChecks(suite)
        dutchChecks(suite)
        suite.expect(Set(languages.map { $0.0 }) == Set(AppLanguage.allCases)
                     && languages.count == AppLanguage.allCases.count,
                     "the base strings cover each app language exactly once")
        suite.expect(!factories.isEmpty, "feature localization factories were discovered")
        func diskPickerText(_ strings: Strings) -> [String] {
            [strings.diskMenuBarStyleLabel, strings.diskMenuBarUsedPercentage,
             strings.diskMenuBarAvailableSpace, strings.diskMenuBarUsedSpace]
        }
        let diskEnglish = diskPickerText(.enUS)
        suite.expect(diskEnglish == ["Disk display", "Used percentage", "Available space", "Used space"],
                     "disk picker uses a dedicated label and complete option names")
        for (language, strings) in languages {
            if language != .cs {
                suite.expect(Strings.editMenuTitle(language) == strings.menuEdit,
                             "The Edit menu keeps its existing label in \(language.rawValue)")
            }
            suite.expect(!strings.zoomControlNote.isEmpty,
                         "Pinch Zoom explains screen-zoom overlap in \(language.rawValue)")
            if language != .enUS {
                suite.expect(strings.zoomControlNote != Strings.enUS.zoomControlNote,
                             "the Zoom warning is translated in \(language.rawValue)")
            }
            suite.expect(strings.diskMenuBarStyleLabel != FeatureStrings.menuBarAppearance(language).label,
                         "disk picker label is distinct from usage display in \(language.rawValue)")
            suite.expect(Set(diskPickerText(strings).dropFirst()).count == 3,
                         "disk picker options are distinct in \(language.rawValue)")
            if language != .enUS {
                suite.expect(zip(diskPickerText(strings), diskEnglish).allSatisfy { $0 != $1 },
                             "disk picker translates every field in \(language.rawValue)")
            }
            check(strings, against: Strings.enUS, name: "strings/\(language.rawValue)", suite: suite)
        }
    }
}

/// Compare argument identities, not sorted conversion letters: swapping %1$d
/// and %2$@ is unsafe even though the old sorted list looked unchanged.
struct TestFormat {
    let arguments: [Int: String]
    let conversions: [String]
    let tokens: [String]
    private static let token = try! NSRegularExpression(
        pattern: #"%(?:([1-9][0-9]*)\$)?[-+ #0']*[0-9]*(?:\.[0-9]+)?(hh|ll|[hljztLq])?([@diuoxXfFeEgGaAcCsSp])"#)

    static func parse(_ text: String) -> TestFormat? {
        let string = text as NSString
        var cursor = 0
        var nextArgument = 1
        var arguments: [Int: String] = [:]
        var conversions: [String] = []
        var tokens: [String] = []
        var usesPositions: Bool?
        while cursor < string.length {
            guard string.character(at: cursor) == 37 else { cursor += 1; continue }
            if cursor + 1 < string.length, string.character(at: cursor + 1) == 37 {
                tokens.append("%%")
                cursor += 2
                continue
            }
            guard let match = token.firstMatch(in: text, options: .anchored,
                range: NSRange(location: cursor, length: string.length - cursor)) else { return nil }
            func capture(_ index: Int) -> String {
                let range = match.range(at: index)
                return range.location == NSNotFound ? "" : string.substring(with: range)
            }
            let position = Int(capture(1))
            if !capture(1).isEmpty && position == nil { return nil }
            if let usesPositions, usesPositions != (position != nil) { return nil }
            usesPositions = position != nil
            let index = position ?? nextArgument
            let conversion = capture(2) + capture(3)
            if let previous = arguments[index], previous != conversion { return nil }
            arguments[index] = conversion
            conversions.append(conversion)
            tokens.append(string.substring(with: match.range))
            nextArgument += 1
            cursor = NSMaxRange(match.range)
        }
        return TestFormat(arguments: arguments, conversions: conversions, tokens: tokens)
    }
}
