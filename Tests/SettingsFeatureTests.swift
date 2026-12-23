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

enum SettingsFeatureTests {
    enum CommandDispatchHost {
        enum CommandLine { static var arguments: [String] = [] }
        enum SettingsBackup {
            static var commands: [SettingsBackupSupport.Command] = []
            static func runCommandAndExit(_ command: SettingsBackupSupport.Command) {
                commands.append(command)
            }
        }
    }

    /// Boundaries of the production command closures and the island view.
    enum SearchCommands {
        static let router = SettingsRouter()

        static func openSettings(at destination: FeatureSettingsDestination, targetFeature: AppFeature?,
                                 sidebarFeature: AppFeature?) {
            router.request(destination, targetFeature: targetFeature, sidebarFeature: sidebarFeature)
        }
    }

    final class IslandSettings {
        let router: SettingsRouter
        var tab = NotchSettingsTab.layout
        var selectedModule = NotchModule.controls

        init(router: SettingsRouter) { self.router = router }
    }

    private static func search(_ suite: TestSuite) {
        let domain = "vorss.tests.settings-search." + UUID().uuidString
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        defaults.setPersistentDomain([
            DefaultsKey.notchIdleContent: NotchIdleContent.battery.rawValue,
            DefaultsKey.notchLowBatteryTint: true, DefaultsKey.notchLowBatteryEarly: true,
            DefaultsKey.notchLyricsEnabled: true, DefaultsKey.notchShelf: true,
            DefaultsKey.notchClipboardWindow: true, DefaultsKey.monitorAlertDisk: true,
            DefaultsKey.monitorAlertBattery: true, DefaultsKey.monitorAlertBatteryTemperature: true,
        ], forName: domain)

        func state(battery: Bool = true, keyboardLight: Bool = true) -> SettingsSearchState {
            SettingsSearchState(defaults: defaults, hardware: .init(
                battery: battery, notchedDisplay: true, plainDisplay: false,
                keyboardLight: keyboardLight, bluetoothSleep: true, brightnessOSD: true))
        }
        let dockOff = state()
        defaults.set(true, forKey: DefaultsKey.dockPreviewEnabled)
        let dockOn = state()
        defaults.removeObject(forKey: DefaultsKey.dockPreviewEnabled)
        for (language, strings) in LocalizationTests.languages {
        }
        for (language, strings) in LocalizationTests.languages {
            for query in [strings.zoomSection, strings.pinchZoom] {
            }
        }
        for (language, strings) in LocalizationTests.languages {
            let destination = ScreenCaptureTool.scrolling.settingsDestination
            let search = SettingsSearchSupport.scrollingScreenshotItem(language: language)
            suite.expect(search.destination == destination && search.destination.hasValidSectionAnchor
                    && SettingsSearchSupport.matches(query: search.title, title: search.title)
                    && SettingsSearchSupport.route(for: search, isAvailable: { _ in false })
                        .targetFeature == .screenshot,
                         "scrolling screenshot search opens its own tool or its installation page")
            suite.expect(GlobalShortcutRole.captureRoles(in:
                GlobalShortcutRole.availableRoles(isAvailable: { $0 == .screenshot }))
                    .contains(.screenshotScrolling)
                    && ScreenCaptureTool.scrolling.settingsTitle(strings, language: language) == search.title,
                         "Keyboard shortcuts includes scrolling screenshot among installed capture tools")
            let qrSearch = SettingsSearchSupport.qrScanItem(strings)
            suite.expect(qrSearch.destination == ScreenCaptureTool.qr.settingsDestination
                    && qrSearch.destination.hasValidSectionAnchor
                    && qrSearch.title == ScreenCaptureTool.qr.settingsTitle(strings, language: language)
                    && SettingsSearchSupport.route(for: qrSearch, isAvailable: { _ in false })
                        .targetFeature == .screenOCR,
                         "QR scan search opens its own tool or the screen text installation page")
            let captureSearchItems = SettingsDirectory.searchItems(strings, language: language,
                                                                   state: state())
            for query in ["OCR", "recognize text", "copy text", strings.ocrShowCopyConfirmationToggle] {
                let opensCopyText = SettingsSearchSupport.groupedMatchingItems(
                    query: query, items: captureSearchItems, isAvailable: { _ in true })
                    .flatMap(\.suggestions)
                    .contains { suggestion in
                        SettingsSearchSupport.route(for: suggestion, isAvailable: { _ in true })
                            .destination == AppFeature.screenOCR.settingsDestination
                    }
                suite.expect(opensCopyText,
                             "searching \"\(query)\" opens Copy text from screen in \(language.rawValue)")
            }
            let hiddenConfirmation = SettingsSearchSupport.groupedMatchingItems(
                query: strings.ocrShowCopyConfirmationToggle, items: captureSearchItems,
                isAvailable: { $0 != .screenOCR })
            suite.expect(hiddenConfirmation.flatMap(\.suggestions).allSatisfy {
                $0.title != strings.ocrShowCopyConfirmationToggle
            }, "the confirmation setting is hidden without screen OCR in \(language.rawValue)")
        }
        let captureRouter = SettingsRouter()
        captureRouter.request(ScreenCaptureTool.screenshot.settingsDestination)
        captureRouter.request(ScreenCaptureTool.scrolling.settingsDestination)
        captureRouter.goBack()
        suite.expect(captureRouter.destination == ScreenCaptureTool.screenshot.settingsDestination,
                     "Back returns from scrolling screenshot to Screenshot")
        captureRouter.goForward()
        suite.expect(captureRouter.destination == ScreenCaptureTool.scrolling.settingsDestination,
                     "Forward restores scrolling screenshot and its sidebar selection")
        func directory(battery: Bool) -> [SettingsSearchItem] {
            SettingsDirectory.searchItems(.enUS, language: .enUS, state: state(battery: battery))
        }
        let alerts = FeatureStrings.monitorAlerts(.enUS)
        for query in ["storage", "low storage", "free space", "warn"] {
            let groups = SettingsSearchSupport.groupedMatchingItems(
                query: query, items: directory(battery: true), isAvailable: { _ in true })
            let monitor = groups.first { $0.id == .monitor }
            suite.expect(monitor?.suggestions.contains {
                [alerts.disk, alerts.diskThreshold, alerts.section].contains($0.title)
            } == true, "searching \"\(query)\" offers the Monitor disk space alert")
        }
        suite.expect(SettingsSearchSupport.groupedMatchingItems(
            query: "storage", items: directory(battery: true), isAvailable: { $0 != .monitorDisk })
            .first { $0.id == .monitor }?.suggestions.contains { $0.title == alerts.disk } != true,
                     "the disk alert is not offered while disk monitoring is off")
        // The pages a search opens when it offers `label`. Another page can
        // show a row of the same name, such as the island's own shortcut.
        func pages(of label: String, query: String? = nil, battery: Bool = true,
                   without missing: Set<AppFeature> = []) -> Set<SettingsPage> {
            let isAvailable = { (feature: AppFeature) in !missing.contains(feature) }
            return Set(SettingsSearchSupport.groupedMatchingItems(
                query: query ?? label, items: directory(battery: battery), isAvailable: isAvailable)
                .flatMap(\.suggestions).filter { $0.title == label }
                .map { SettingsSearchSupport.route(for: $0, isAvailable: isAvailable).destination.page })
        }
        let editor = FeatureStrings.notchEditor(.enUS)
        suite.expect(pages(of: editor.closeOnPointerExit) == [.notch] && pages(of: editor.closeTime).isEmpty,
                     "click mode offers the pointer-exit switch before a close time is selected")
        defaults.set(true, forKey: DefaultsKey.notchCloseOnPointerExit)
        suite.expect(pages(of: editor.closeTime) == [.notch], "enabling pointer-exit closing offers its delay")
        defaults.set(true, forKey: DefaultsKey.notchOpenOnHover)
        suite.expect(pages(of: editor.closeOnPointerExit).isEmpty && pages(of: editor.closeTime).isEmpty,
                     "hover mode hides click-only options even with the preference saved")
        defaults.removeObject(forKey: DefaultsKey.notchCloseOnPointerExit)
        defaults.removeObject(forKey: DefaultsKey.notchOpenOnHover)

        let music = FeatureStrings.notchMusicExtras(.enUS)
        let notch = FeatureStrings.notch(.enUS)
        let lowBattery = NotchLowBatteryStrings.localized(.enUS)
        let captureTools: Set<AppFeature> = [.screenshot, .screenRecorder, .screenOCR, .colorPicker]
        // Each label is offered on its page with the `shownWithout` features
        // off, and hidden once `hiddenWithout` goes too or the Mac has no battery.
        suite.expect(pages(of: Strings.enUS.keepAwakeMouseJiggle, query: "jiggle").contains(.energy),
                     "searching \"jiggle\" offers the Keep Awake pointer movement")
        suite.expect(pages(of: Strings.enUS.monitorIntervalLabel, query: "interval").contains(.monitor),
                     "searching \"interval\" offers the Monitor update interval")
        func verify(_ label: String, query: String? = nil, opens destination: FeatureSettingsDestination,
                    commandID: String, shown: Bool = true, without missing: Set<AppFeature> = [],
                    language: AppLanguage = .enUS) {
            let strings = Strings.localized(language)
            let items = SettingsDirectory.searchItems(strings, language: language, state: state())
            let query = query ?? label

            var actions = [CommandBarEntry(id: "action.openSettings", title: "Open Settings",
                                           subtitle: "", icon: .symbol("gearshape"), run: { _ in
                SearchCommands.router.request(FeatureSettingsDestination(.general))
            })]
        }

        let monitor = FeatureSettingsDestination(.monitor)
        let displays = FeatureStrings.brightness(.enUS)
        for (enabled, speakers) in [(false, true), (true, false), (true, true)] {
            defaults.set(enabled, forKey: DefaultsKey.brightnessControlEnabled)
            defaults.set(speakers, forKey: DefaultsKey.displayVolumeEnabled)
            verify(displays.volumeToggle, opens: AppFeature.brightness.settingsDestination,
                   commandID: "settings.feature.brightness", shown: enabled)
            verify(displays.volumeKeysToggle, opens: AppFeature.brightness.settingsDestination,
                   commandID: "settings.feature.brightness", shown: enabled && speakers)
        }
        let activity = FeatureSettingsDestination(notch: .activity)
        for key in [DefaultsKey.notchVolume, DefaultsKey.notchBrightness, DefaultsKey.notchKeyboardLight] {
            defaults.set(false, forKey: key)
        }
        verify(notch.levelBelow, opens: activity, commandID: "settings.notch.activity", shown: false)
        defaults.set(true, forKey: DefaultsKey.notchVolume)
        verify(notch.levelBelow, opens: activity, commandID: "settings.notch.activity")
        verify(notch.levelBelow, opens: activity, commandID: "settings.notch.activity", shown: false, without: [.mixer])
        defaults.set(false, forKey: DefaultsKey.notchVolume)
        defaults.set(true, forKey: DefaultsKey.notchBrightness)
        for enabled in [false, true] {
            defaults.set(enabled, forKey: DefaultsKey.brightnessControlEnabled)
            verify(notch.levelBelow, opens: activity, commandID: "settings.notch.activity", shown: enabled)
        }
        verify(notch.levelBelow, opens: activity, commandID: "settings.notch.activity", shown: false, without: [.brightness])
        defaults.set(false, forKey: DefaultsKey.notchBrightness)
        defaults.set(true, forKey: DefaultsKey.notchKeyboardLight)
        for supported in [false, true] {
            let items = SettingsDirectory.searchItems(.enUS, language: .enUS, state: state(keyboardLight: supported))
            let matches = SettingsSearchSupport.groupedMatchingItems(query: notch.levelBelow, items: items, isAvailable: { _ in true })
                .flatMap(\.suggestions).filter { $0.title == notch.levelBelow }
            suite.expect(matches.count == (supported ? 1 : 0), "the keyboard light alone offers level placement only on supported hardware")
        }
        verify(notch.levelBelow, opens: activity, commandID: "settings.notch.activity", shown: false, without: [.brightness])

        let colors = FeatureStrings.menuBarAppearance(.enUS)
        for bars in [false, true, false] {
            defaults.set(bars ? "bars" : "values", forKey: DefaultsKey.menuBarMetricAppearance)
            verify(colors.normalColor, opens: monitor, commandID: "settings.monitor", shown: bars)
            verify(Strings.enUS.monitorCombineTemperatures, opens: monitor, commandID: "settings.monitor", shown: !bars)
        }
        for separate in [false, true, false] {
            defaults.set(separate, forKey: DefaultsKey.menuBarSeparateMetrics)
            verify(Strings.enUS.monitorMenuBarReadingClicks, opens: monitor, commandID: "settings.monitor", shown: !separate)
        }

        let monitorAlerts = FeatureSettingsDestination(.monitor, sectionAnchor: .monitorAlerts)
        let alertID = "settings.setting.monitorAlerts"
        verify(alerts.disk, query: "ssd", opens: monitorAlerts, commandID: alertID)
        verify(alerts.disk, query: "ssd", opens: monitorAlerts, commandID: alertID, shown: false, without: [.monitorDisk])
        verify(alerts.diskThreshold, opens: monitorAlerts, commandID: alertID)
        defaults.set(false, forKey: DefaultsKey.monitorAlertDisk)
        verify(alerts.diskThreshold, opens: monitorAlerts, commandID: alertID, shown: false)
        verify(alerts.disk, opens: monitorAlerts, commandID: alertID)

        for enabled in [false, true, false] {
            defaults.set(enabled, forKey: DefaultsKey.notchRestingGlass)
            for label in [notch.restingGlassTransparency, notch.restingGlassFrost] {
                verify(label, opens: FeatureSettingsDestination(notch: .layout), commandID: "settings.notch.layout", shown: enabled)
            }
        }
        let musicDestination = FeatureSettingsDestination(notch: .module(.music))
        verify(music.online, opens: musicDestination, commandID: "settings.feature.notchLyrics")
        defaults.set(false, forKey: DefaultsKey.notchLyricsEnabled)
        verify(music.online, opens: musicDestination, commandID: "settings.feature.notchLyrics", shown: false)
        verify(music.enableLyrics, opens: musicDestination, commandID: "settings.notch.content.music", without: [.notchLyrics])
        for language in [AppLanguage.ptBR, .enUS] {
            let lead = FeatureStrings.notchCalendar(language).countdownLead
            let destination = FeatureSettingsDestination(notch: .module(.calendar))
            verify(lead, opens: destination, commandID: "settings.feature.notchCalendar", language: language)
            verify(lead, opens: destination, commandID: "settings.feature.notchCalendar", shown: false,
                   without: [.notchCalendar], language: language)
        }
        verify(Strings.enUS.hotkeyToggle, opens: FeatureSettingsDestination(.general), commandID: "action.openSettings")
        verify(Strings.enUS.hotkeyToggle, opens: FeatureSettingsDestination(.general), commandID: "action.openSettings",
               shown: false, without: [.keepAwake])
        suite.expect(pages(of: Strings.enUS.hotkeyToggle) == [.general],
                     "the Keep Awake switch in General does not lead to Shortcuts")
        let speakers = FeatureStrings.brightness(.enUS)
        defaults.set(true, forKey: DefaultsKey.brightnessControlEnabled)
        defaults.set(true, forKey: DefaultsKey.displayVolumeEnabled)
        for enabled in [false, true, false] {
            defaults.set(enabled, forKey: DefaultsKey.displayVolumeKeysEnabled)
            for label in [speakers.speakersStep, speakers.speakersMinimum, speakers.speakersMaximum] {
                suite.expect(pages(of: label).contains(.energy) == enabled,
                             "speaker key settings are searchable while the controls are visible")
            }
        }
        let keys = FeatureStrings.brightness(.enUS).keyboardBrightnessShortcuts
        let keyDestination = FeatureSettingsDestination(.shortcuts, sectionAnchor: .keyboardBrightnessShortcuts)
        verify(keys, opens: keyDestination, commandID: "settings.setting.keyboardBrightnessShortcuts")
        verify(keys, opens: keyDestination, commandID: "settings.setting.keyboardBrightnessShortcuts",
               shown: false, without: [.brightness])
        suite.expect(pages(of: keys, without: [.brightness]).isEmpty,
                     "a missing utility has a Features row but its shortcut control has none")
    }

    static func run(_ suite: TestSuite) {
        search(suite)
        let isCodeLine: (String) -> Bool = {
            !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//")
        }
        let profileOptions = MediaImageOptions(
            quality: 0.8,
            maxDimension: 1400,
            format: .png,
            stripMetadata: false,
            resizeMode: .exact(width: 900, height: 600, mode: .fit),
            watermark: MediaImageWatermark(kind: .text, text: "Sample", opacity: 0.5),
            renamePattern: MediaImageRenamePattern("{name}-{index}"))
        // MARK: Settings backup

        suite.expect(SettingsBackupSupport.command(in: ["Nook", "--export-settings", "out.plist"])
                == .export(path: "out.plist")
                && SettingsBackupSupport.command(in: ["Nook", "--import-settings", "./-in.plist"])
                == .import(path: "./-in.plist"),
               "the backup flags take the file that follows them")
        suite.expect(SettingsBackupSupport.command(in: ["Nook", "--import-settings"])
                == .missingFile(flag: "--import-settings")
                && SettingsBackupSupport.command(in: ["Nook", "--export-settings", "--selftest"])
                == .missingFile(flag: "--export-settings"),
               "a backup flag without a file is reported rather than treated as one")
        suite.expect(SettingsBackupSupport.command(in: ["Nook"]) == nil
                && SettingsBackupSupport.command(in: ["Nook", "--selftest"]) == nil,
               "a normal launch is not a backup command")

        for flags in [
            ["--import-settings", "--export-settings", "backup.plist"],
            ["--export-settings", "--import-settings", "backup.plist"],
            ["--export-settings", "one.plist", "--export-settings", "two.plist"],
        ] {
            suite.expect(SettingsBackupSupport.command(in: ["Nook"] + flags) == .conflictingFlags,
                         "conflicting or repeated backup flags cannot choose an operation")
        }
        for arguments in [
            ["Nook", "--export-settings", "--uninstall"],
            ["Nook", "--export-settings", "--mouse-acceleration-cleanup"],
            ["Nook", "--export-settings", "--super-key-mapping-cleanup", "capsLock"],
            ["Nook", "--selftest", "--import-settings"],
            ["Nook", "--import-settings", "--export-settings", "backup.plist"],
            ["Nook", "--export-settings", "backup.plist"],
        ] {
            CommandDispatchHost.CommandLine.arguments = arguments
            CommandDispatchHost.SettingsBackup.commands = []
        }
        CommandDispatchHost.CommandLine.arguments = ["Nook", "--super-key-mapping-cleanup", "capsLock"]
        CommandDispatchHost.SettingsBackup.commands = []
        suite.expect(CommandDispatchHost.SettingsBackup.commands.isEmpty,
                     "a real cleanup invocation remains on its normal startup path")
        let startup = (try? String(contentsOfFile: "Sources/Nook/main.swift", encoding: .utf8)) ?? ""
        let backupDispatch = startup.range(of: "if let command = SettingsBackupSupport.command(")

        for reserved in [false, true] {
            let backup = SettingsBackupSupport.payload(appVersion: "test") { key in
                key == DefaultsKey.windowReserveStageManagerSpace ? reserved : nil
            }
            suite.expect(SettingsBackupSupport.sanitizedSettings(from: backup)?[
                DefaultsKey.windowReserveStageManagerSpace] as? Bool == reserved,
                "Stage Manager reservation survives a settings backup round trip")
        }
        let marginBackup = SettingsBackupSupport.payload(appVersion: "test") { key in
            key == DefaultsKey.windowLayoutMarginPercent ? 12.0 : nil
        }
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: marginBackup)?[
            DefaultsKey.windowLayoutMarginPercent] as? Double == 12,
            "custom maximize margin survives a settings backup round trip")
        var islandSettings: [String: Any]?
        let preIslandBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: 1,
            SettingsBackupSupport.appVersionKey: "3.3.5",
            SettingsBackupSupport.settingsKey: [DefaultsKey.switcherEnabled: true],
        ]
        let preIslandSettings = SettingsBackupSupport.sanitizedSettings(from: preIslandBackup) ?? [:]
        let oldKeysToClear = SettingsBackupSupport.keysToClear(whenImporting: preIslandSettings)
        let replacementOptOut = SettingsBackupSupport.payload(appVersion: "test") { key in
            key == DefaultsKey.musicBlockPlayReplacement ? false : nil
        }
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: replacementOptOut)?[
                    DefaultsKey.musicBlockPlayReplacement] as? Bool == false,
               "restoring a backup preserves the choice to open the replacement without playing")
        let retiredDisplayBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: SettingsBackupSupport.formatVersion,
            SettingsBackupSupport.settingsKey: [DefaultsKey.notchDisplay: "chosen"],
        ]
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: retiredDisplayBackup)?[DefaultsKey.notchDisplay] as? String
                    == NotchDisplay.automatic.rawValue,
               "a backup with a display mode this version does not offer restores the automatic choice")
        let mainDisplayBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: SettingsBackupSupport.formatVersion,
            SettingsBackupSupport.settingsKey: [DefaultsKey.notchDisplay: NotchDisplay.main.rawValue],
        ]
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: mainDisplayBackup)?[DefaultsKey.notchDisplay] as? String
                    == NotchDisplay.main.rawValue,
               "a backup keeps the main display choice")
        let pointerDisplayBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: SettingsBackupSupport.formatVersion,
            SettingsBackupSupport.settingsKey: [DefaultsKey.notchDisplay: NotchDisplay.pointer.rawValue],
        ]
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: pointerDisplayBackup)?[DefaultsKey.notchDisplay] as? String
                    == NotchDisplay.pointer.rawValue,
               "a backup keeps the choice to follow the pointer, which belongs to no single Mac")
        let allDisplaysBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: SettingsBackupSupport.formatVersion,
            SettingsBackupSupport.settingsKey: [DefaultsKey.notchDisplay: NotchDisplay.all.rawValue],
        ]
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: allDisplaysBackup)?[DefaultsKey.notchDisplay] as? String
                    == NotchDisplay.all.rawValue,
               "a backup keeps the choice of every display")
        let newFileBackup = SettingsBackupSupport.payload(appVersion: "test") { key in
            switch key {
            default: return nil
            }
        }
        let newFileRestored = SettingsBackupSupport.sanitizedSettings(from: newFileBackup) ?? [:]
        for value in [false, true] {
            let backup = SettingsBackupSupport.payload(appVersion: "test") { key in
                key == DefaultsKey.clipboardHistoryShowSourceAppIcons ? value : nil
            }
            suite.expect(SettingsBackupSupport.sanitizedSettings(from: backup)?[
                DefaultsKey.clipboardHistoryShowSourceAppIcons] as? Bool == value,
                "the list source app icons choice survives a settings backup round trip: \(value)")
        }
        for language in AppLanguage.allCases {
            if language != .enUS {
            }
        }
        suite.expect(Defaults.registeredDefaults[DefaultsKey.fanControlResume] as? Bool == false,
               "resuming fan control after a restart or sleep is opt-in")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.displaysSwitchedOff] == nil,
               "a display switched off is a repair note for this machine, not a setting")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.displaysSwitchedOffFingerprints] == nil,
               "saved display identities stay in machine recovery state, not registered preferences")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.startupDidNotFinish] == nil,
               "a start that did not finish is a note for this machine, not a setting")

        // A stored shortcut is text on disk and can arrive edited or through
        // an imported settings file, so the number is checked before it ever
        // reaches an API that takes a narrower type.
        suite.expect(GlobalShortcut(storageValue: "command:-1") == nil,
               "a negative key code never becomes a shortcut")
        suite.expect(GlobalShortcut(storageValue: "command:99999999") == nil,
               "a key code past the end of the range never becomes a shortcut")
        suite.expect(GlobalShortcut(storageValue: "command:\(Int64.min)") == nil,
               "the smallest possible number never becomes a shortcut")
        suite.expect(!GlobalShortcut(keyCode: -1, modifiers: [.command]).isValid
                && !GlobalShortcut(keyCode: 70000, modifiers: [.command]).isValid,
               "a shortcut built with a number out of range is not valid")
        suite.expect(GlobalShortcut(keyCode: -1, modifiers: [.command]).carbonKeyCode == 0,
               "a number out of range converts to nothing instead of trapping")
        suite.expect(GlobalShortcut(storageValue: "control+option+command:40") != nil,
               "an ordinary stored shortcut still reads back")
        let backupPayload = SettingsBackupSupport.payload(appVersion: "test") { key in
            key == DefaultsKey.switcherEnabled ? true : nil
        }
        suite.expect(backupPayload[SettingsBackupSupport.formatVersionKey] as? Int
                == SettingsBackupSupport.formatVersion,
               "backup envelope carries the format version")
        let roundTrip = SettingsBackupSupport.sanitizedSettings(from: backupPayload)
        suite.expect(roundTrip?[DefaultsKey.switcherEnabled] as? Bool == true,
               "a backup round-trips its settings")
        let autoQuitBackup = SettingsBackupSupport.payload(appVersion: "test") { key in
            switch key {
            case DefaultsKey.autoQuitEnabled: return true
            case DefaultsKey.autoQuitExceptions: return ["com.example.keep-running"]
            case DefaultsKey.autoQuitDockApps: return ["com.example.menu-bar"]
            default: return nil
            }
        }
        var restoredAutoQuitSettings: [String: Any]?
        if let data = try? PropertyListSerialization.data(fromPropertyList: autoQuitBackup,
                                                          format: .xml, options: 0),
           let parsed = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
           let payload = parsed as? [String: Any] {
            restoredAutoQuitSettings = SettingsBackupSupport.sanitizedSettings(from: payload)
        }
        suite.expect(restoredAutoQuitSettings?[DefaultsKey.autoQuitEnabled] as? Bool == true
                && restoredAutoQuitSettings?[DefaultsKey.autoQuitExceptions] as? [String]
                    == ["com.example.keep-running"]
                && restoredAutoQuitSettings?[DefaultsKey.autoQuitDockApps] as? [String]
                    == ["com.example.menu-bar"],
               "the exported plist preserves explicit menu bar opt-ins independently of keep-running exceptions")
        let oldAutoQuitBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: 1,
            SettingsBackupSupport.appVersionKey: "3.4.2",
            SettingsBackupSupport.settingsKey: [
                DefaultsKey.autoQuitEnabled: true,
                DefaultsKey.autoQuitExceptions: ["com.example.keep-running"],
            ] as [String: Any],
        ]
        let oldAutoQuitSettings = SettingsBackupSupport.sanitizedSettings(from: oldAutoQuitBackup)
        suite.expect(oldAutoQuitSettings != nil
                && oldAutoQuitSettings?[DefaultsKey.autoQuitDockApps] == nil
                && SettingsBackupSupport.keysToClear(whenImporting: oldAutoQuitSettings ?? [:])
                    .contains(DefaultsKey.autoQuitDockApps)
                && Defaults.registeredDefaults[DefaultsKey.autoQuitDockApps] as? [String] == [],
               "restoring an older backup clears prior menu bar opt-ins and falls back to an empty list")
        suite.expect(oldAutoQuitSettings?[DefaultsKey.autoQuitExceptions] as? [String]
                == ["com.example.keep-running"],
               "restoring an older backup does not reinterpret keep-running exceptions as quit opt-ins")
        let malformedDockAppLists: [Any] = ["com.example.menu-bar", [1], ["com.example.menu-bar": true]]
        for malformedDockApps in malformedDockAppLists {
            let malformed = SettingsBackupSupport.sanitizedSettings(from: [
                SettingsBackupSupport.formatVersionKey: 1,
                SettingsBackupSupport.settingsKey: [DefaultsKey.autoQuitDockApps: malformedDockApps],
            ])
            suite.expect(malformed?[DefaultsKey.autoQuitDockApps] == nil,
                   "a menu bar opt-in list with the wrong shape is dropped on import")
        }
        var logoProfileOptions = profileOptions
        logoProfileOptions.watermark = MediaImageWatermark(kind: .textAndLogo,
                                                           text: "Portable",
                                                           logoPath: "/Users/private/Brand.png")
        let logoProfilesRaw = String(data: try! JSONEncoder().encode([
            MediaImageProfile(id: "logo", name: "Logo", options: logoProfileOptions),
        ]), encoding: .utf8)!
        let portableMediaBackup = SettingsBackupSupport.payload(appVersion: "test") { key in
            switch key {
            case DefaultsKey.mediaImageWatermarkLogoPath: return "/Users/private/Brand.png"
            case DefaultsKey.mediaImageWatermarkKind: return MediaImageWatermarkKind.textAndLogo.rawValue
            case DefaultsKey.mediaImageWatermarkText: return "Portable"
            case DefaultsKey.mediaImageProfiles: return logoProfilesRaw
            default: return nil
            }
        }
        let portableMediaSettings = SettingsBackupSupport.sanitizedSettings(from: portableMediaBackup)
        let portableProfiles = (portableMediaSettings?[DefaultsKey.mediaImageProfiles] as? String)
            .flatMap { $0.data(using: .utf8) }
            .flatMap { try? JSONDecoder().decode([MediaImageProfile].self, from: $0) }
        suite.expect(portableMediaSettings?[DefaultsKey.mediaImageWatermarkLogoPath] == nil
               && portableMediaSettings?[DefaultsKey.mediaImageWatermarkKind] as? String
                    == MediaImageWatermarkKind.text.rawValue
               && portableProfiles?.first?.options.watermark.logoPath.isEmpty == true
               && portableProfiles?.first?.options.watermark.kind == .text,
               "media backups remove local logo paths while preserving portable watermark text")
        // A mouse exception list holds bundle ids and, since issue #1009, the
        // resolved path of a program that has none. The path carries the short
        // username and names nothing on another Mac, and `valueLooksRight`
        // cannot see it: ["com.apple.Safari", "/Users/.../java"] is a perfectly
        // good [String]. Driven from allCases, so a scope that renames its key
        // or two scopes that come to share one stay covered.
        let localJavaPath = "/Users/tester/Library/Application Support/RuntimeLauncher"
            + "/java/jre-legacy/zulu-8.jre/Contents/Home/bin/java"
        let windowLayoutKey = DefaultsKey.windowLayoutIgnoredApps
        for apps in [["com.apple.Safari", localJavaPath], [localJavaPath],
                     ["com.apple.Safari", "com.apple.Terminal"], []] {
            let expected = apps.filter { $0 != localJavaPath }
            let backup = SettingsBackupSupport.payload(appVersion: "test") { key in
                key == windowLayoutKey ? apps : nil
            }
            suite.expect((backup[SettingsBackupSupport.settingsKey] as? [String: Any])?[
                        windowLayoutKey] as? [String] == expected,
                   "window layout exports bundle IDs only, keeping an emptied list")
            let imported = SettingsBackupSupport.sanitizedSettings(from: [
                SettingsBackupSupport.formatVersionKey: SettingsBackupSupport.formatVersion,
                SettingsBackupSupport.settingsKey: [windowLayoutKey: apps],
            ])
            suite.expect(imported?[windowLayoutKey] as? [String] == expected,
                   "window layout rejects executable paths from incoming backups")
        }
        for restoredApps: [String]? in [["com.apple.Safari"], [], nil] {
            let restored = SettingsBackupSupport.restoredExceptionList(
                restored: restoredApps ?? [], carried: [localJavaPath])
            suite.expect(restored == (restoredApps ?? []) + [localJavaPath],
                   "window layout preserves local paths for populated, empty and missing backup lists")
            suite.expect(SettingsBackupSupport.restoredExceptionList(
                restored: restored, carried: [localJavaPath]) == restored,
                   "repeated window layout restores do not duplicate local paths")
        }
        suite.expect(Set(SettingsBackupSupport.thumbnailPauseListKeys)
                == [DefaultsKey.windowPreviewExcludedApps, DefaultsKey.switcherPreviewExcludedApps],
               "both thumbnail pause lists are treated as holding machine-local paths")
        for key in SettingsBackupSupport.thumbnailPauseListKeys {
            let backup = SettingsBackupSupport.payload(appVersion: "test") { requested in
                requested == key ? ["com.apple.Safari", localJavaPath] : nil
            }
            let imported = SettingsBackupSupport.sanitizedSettings(from: [
                SettingsBackupSupport.formatVersionKey: SettingsBackupSupport.formatVersion,
                SettingsBackupSupport.settingsKey: [key: ["com.apple.Safari", localJavaPath]],
            ])
            suite.expect((backup[SettingsBackupSupport.settingsKey] as? [String: Any])?[key] as? [String]
                    == ["com.apple.Safari"] && imported?[key] as? [String] == ["com.apple.Safari"],
                   "\(key) exports and imports bundle IDs only, never this Mac's paths")
        }
        let mixedExceptionBackup = SettingsBackupSupport.payload(appVersion: "test") { key in
        }
        let exportedExceptions = mixedExceptionBackup[SettingsBackupSupport.settingsKey] as? [String: Any]
        // The complement, so the filter cannot be mutated into dropping the
        // whole list and stay green.
        let bundleOnlyBackup = SettingsBackupSupport.payload(appVersion: "test") { key in
        }
        // Filtering the export is only half the job: applying a backup clears
        // every exported key before writing the file's values, and the file no
        // longer carries the path half -- so a restore would delete those
        // entries, including on the Mac the backup came from. The two halves
        // of carrying them across are pure, so they are asserted directly.
        suite.expect(SettingsBackupSupport.pathIdentities(
                    in: ["com.apple.Safari", localJavaPath, "com.apple.Terminal"]) == [localJavaPath],
               "only the machine-local paths are carried across a settings restore")
        suite.expect(SettingsBackupSupport.restoredExceptionList(
                    restored: ["com.apple.Safari"], carried: [localJavaPath])
                    == ["com.apple.Safari", localJavaPath],
               "a restore puts the machine-local entries back beside the restored bundle ids")
        suite.expect(SettingsBackupSupport.restoredExceptionList(
                    restored: ["com.apple.Safari", localJavaPath], carried: [localJavaPath])
                    == ["com.apple.Safari", localJavaPath],
               "applying the same backup twice does not double a carried path")
        // SettingsBackup.swift is not in the test binary, and the fix is an
        // ORDER: capture before the clear, put back after the write. Either
        // one moved leaves the code present and the entries still deleted.
        // Strip comments before asserting: "X appears before Y" would otherwise
        // be satisfied by a doc comment mentioning either.
        let backupServiceLines = ((try? String(
            contentsOfFile: "Sources/Nook/Services/SettingsBackup.swift",
            encoding: .utf8)) ?? "").components(separatedBy: "\n")
        let clearAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("defaults.removeObject(forKey: key)")
        }
        let windowLayoutCaptureAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("let windowLayoutPaths = SettingsBackupSupport.pathIdentities(")
        }
        let windowLayoutPutBackAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("carried: windowLayoutPaths), forKey: DefaultsKey.windowLayoutIgnoredApps)")
        }
        let putBackAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("SettingsBackupSupport.restoredExceptionList(")
        }
        let writeAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("defaults.set(value, forKey: key)")
        }
        suite.expect(windowLayoutCaptureAt != nil && windowLayoutPutBackAt != nil
                && clearAt != nil && writeAt != nil
                && windowLayoutCaptureAt! < clearAt! && writeAt! < windowLayoutPutBackAt!,
               "window layout paths are captured before clearing and restored after backup values")
        let thumbnailCaptureAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("SettingsBackupSupport.thumbnailPauseListKeys")
        }
        suite.expect(thumbnailCaptureAt != nil && clearAt != nil && thumbnailCaptureAt! < clearAt!,
               "the thumbnail pause lists' machine-local entries are read before a restore clears them")
        suite.expect(SettingsBackupSupport.sharedSwitcherPauseList(in: [
                    DefaultsKey.windowPreviewExcludedApps: ["com.apple.Safari"]]) == ["com.apple.Safari"]
                && SettingsBackupSupport.sharedSwitcherPauseList(in: [
                    DefaultsKey.windowPreviewExcludedApps: ["com.apple.Safari"],
                    DefaultsKey.switcherPreviewExcludedApps: [String]()]) == nil,
               "a backup from before the switcher kept its own paused apps gives it Dock Preview's list")
        let sharedPauseAt = backupServiceLines.firstIndex {
            isCodeLine($0) && $0.contains("SettingsBackupSupport.sharedSwitcherPauseList(")
        }
        suite.expect([sharedPauseAt, writeAt, putBackAt].allSatisfy { $0 != nil }
                && writeAt! < sharedPauseAt! && sharedPauseAt! < putBackAt!,
               "a restore copies an old backup's shared paused apps before this Mac's paths go back")
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: [SettingsBackupSupport.settingsKey: [String: Any]()]) == nil,
               "a file without the version envelope is rejected")
        let stringVersionBackup: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: "1",
            SettingsBackupSupport.settingsKey: [
                DefaultsKey.smoothScrollStep: 60,
            ] as [String: Any],
        ]
        suite.expect(SettingsBackupSupport.sanitizedSettings(from: stringVersionBackup)?[DefaultsKey.smoothScrollStep] as? Int == 60,
               "a backup with a string-encoded format version restores correctly")

        // MARK: Settings file (issue #497)
        SettingsFileTests.run(suite)
        let configHome = URL(fileURLWithPath: "/Users/someone", isDirectory: true)
        let configPath: ([String: String], Bool) -> String = {
            SettingsBackupSupport.configFileURL(environment: $0, home: configHome, isDeveloperBuild: $1).path
        }
        suite.expect(configPath([:], false) == "/Users/someone/.config/nook/settings.plist",
               "without XDG_CONFIG_HOME the settings file lives in ~/.config")
        suite.expect(configPath(["XDG_CONFIG_HOME": "/Users/someone/dotfiles"], false)
                == "/Users/someone/dotfiles/nook/settings.plist",
               "an absolute XDG_CONFIG_HOME holds the settings file")
        suite.expect(configPath(["XDG_CONFIG_HOME": ""], false) == configPath([:], false)
                && configPath(["XDG_CONFIG_HOME": "dotfiles"], false) == configPath([:], false),
               "an empty or relative XDG_CONFIG_HOME is ignored, as the XDG spec asks")
        suite.expect(configPath([:], true) == "/Users/someone/.config/nook-dev/settings.plist",
               "the Developer build never reads the official app's settings file")
        let binary = "/Applications/Nook.app/Contents/MacOS/Nook"
        suite.expect(SettingsBackupSupport.appliesConfigFile(arguments: [binary])
                && SettingsBackupSupport.appliesConfigFile(arguments: [binary, "-NSDocumentRevisionsDebugMode", "YES"]),
               "a plain launch applies the settings file")
        let localLogo: [String: Any] = [
            DefaultsKey.mediaImageWatermarkKind: MediaImageWatermarkKind.logo.rawValue,
        ]
        suite.expect(SettingsBackupSupport.keepingLocalMediaLogos(
                    [DefaultsKey.mediaImageWatermarkKind: MediaImageWatermarkKind.off.rawValue],
                    local: localLogo)[DefaultsKey.mediaImageWatermarkKind] as? String
                == MediaImageWatermarkKind.logo.rawValue,
               "a file exported on this Mac keeps its local logo watermark")
        suite.expect(SettingsBackupSupport.keepingLocalMediaLogos(
                    [DefaultsKey.mediaImageWatermarkKind: MediaImageWatermarkKind.text.rawValue],
                    local: localLogo)[DefaultsKey.mediaImageWatermarkKind] as? String
                == MediaImageWatermarkKind.text.rawValue,
               "a watermark the file chose itself still wins over the local logo")
        // A backup file can be edited by hand, and a value of the wrong shape
        // would reach code that trusts its own settings.
        let wrongShapes: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: 1,
            SettingsBackupSupport.settingsKey: [
                DefaultsKey.smoothScrollEnabled: "yes please",
                DefaultsKey.monitorInterval: "soon",
                DefaultsKey.smoothScrollStep: 60,
                DefaultsKey.switcherAppRules: "not a rule dictionary",
            ] as [String: Any],
        ]
        let shapeChecked = SettingsBackupSupport.sanitizedSettings(from: wrongShapes)
        suite.expect(shapeChecked?[DefaultsKey.smoothScrollEnabled] == nil,
               "text where a switch belongs is dropped on import")
        suite.expect(shapeChecked?[DefaultsKey.monitorInterval] == nil,
               "text where a number belongs is dropped on import")
        suite.expect(shapeChecked?[DefaultsKey.switcherAppRules] == nil,
               "text where a per-app rule dictionary belongs is dropped on import")
        suite.expect(shapeChecked?[DefaultsKey.smoothScrollStep] as? Int == 60,
               "a value of the right shape still restores")
        let bridgedInput: [String: Any] = [
            SettingsBackupSupport.formatVersionKey: 1,
            SettingsBackupSupport.settingsKey: [
                DefaultsKey.switcherEnabled: 1,
                DefaultsKey.monitorInterval: true,
                DefaultsKey.dockPreviewBackgroundOpacity: true,
                DefaultsKey.smoothScrollStep: 60,
                DefaultsKey.scratchpadBackgroundOpacity: 0.5,
                DefaultsKey.smoothScrollExceptions: [1],
                DefaultsKey.autoQuitExceptions: ["com.example.editor"],
                DefaultsKey.switcherAppRules: ["com.example.editor": 1],
                DefaultsKey.mouseButtonShortcuts: ["4": "command:0"],
            ] as [String: Any],
        ]
        var bridgedSettings: [String: Any]?
        if let data = try? PropertyListSerialization.data(fromPropertyList: bridgedInput,
                                                          format: .binary,
                                                          options: 0),
           let parsed = try? PropertyListSerialization.propertyList(from: data,
                                                                     options: [],
                                                                     format: nil),
           let payload = parsed as? [String: Any] {
            bridgedSettings = SettingsBackupSupport.sanitizedSettings(from: payload)
        }
        suite.expect(bridgedSettings?[DefaultsKey.switcherEnabled] == nil
                && bridgedSettings?[DefaultsKey.monitorInterval] == nil
                && bridgedSettings?[DefaultsKey.dockPreviewBackgroundOpacity] == nil,
               "property-list numbers and booleans do not cross scalar setting types")
        suite.expect(bridgedSettings?[DefaultsKey.smoothScrollExceptions] == nil
                && bridgedSettings?[DefaultsKey.switcherAppRules] == nil,
               "wrong collection element types are dropped on import")
        suite.expect(bridgedSettings?[DefaultsKey.smoothScrollStep] as? Int == 60
                && bridgedSettings?[DefaultsKey.scratchpadBackgroundOpacity] as? Double == 0.5
                && bridgedSettings?[DefaultsKey.autoQuitExceptions] as? [String]
                    == ["com.example.editor"]
                && bridgedSettings?[DefaultsKey.mouseButtonShortcuts] as? [String: String]
                    == ["4": "command:0"],
               "property-list values of the declared scalar and collection types still restore")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.preciseVolumeRollerEnabled] as? Bool == false,
               "precise volume roller is opt-in")

    }
}
