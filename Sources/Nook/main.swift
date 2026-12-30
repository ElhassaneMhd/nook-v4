// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

// Select backup mode before cleanup and diagnostic arguments can act. Invalid
// backup commands must leave files, input mappings and recovery journals alone.
if let command = SettingsBackupSupport.command(in: CommandLine.arguments) {
    SettingsBackup.runCommandAndExit(command)
}

SuperKeyMappingGuard.runIfRequestedAndExit()
Defaults.register()
let configuredFeatureKeys = SettingsBackup.applyConfigFileAtLaunch()
NotchControlItem.keyboardLightIsSupported = { BrightnessService.keyboardLightIsSupported }
MouseAccelerationGuard.runIfRequestedAndExit()
MouseAccelerationService.recoverPendingAtLaunch()

if CommandLine.arguments.contains("--selftest") {
    SelfTest.runAndExit()
}
if CommandLine.arguments.contains("--sensors") {
    SensorDump.runAndExit()
}
if CommandLine.arguments.contains("--uninstall") {
    Uninstaller.runAndExit()
}

#if NOOK_DEVELOPMENT
// A probe mode on its own would otherwise launch the whole app, and TCC kills
// that from a shell whose host app lacks a Bluetooth usage description. The
// commands above come first, so `--selftest` beside a probe mode runs the
// selftest, not the probe.
if CommandLine.arguments.contains(UpkeepRemovalProbe.flag) { UpkeepRemovalProbe.runAndExit() }
if let index = CommandLine.arguments.firstIndex(of: SitePicturesProbe.flag), CommandLine.arguments.indices.contains(index + 2) {
    SitePicturesProbe.runAndExit(folder: CommandLine.arguments[index + 1], samples: CommandLine.arguments[index + 2])
}
if let index = CommandLine.arguments.firstIndex(of: NotchRoomsProbe.flag), CommandLine.arguments.indices.contains(index + 1) {
    NotchRoomsProbe.runAndExit(folder: CommandLine.arguments[index + 1])
}
if let index = CommandLine.arguments.firstIndex(of: WindowPicturesProbe.flag), CommandLine.arguments.indices.contains(index + 1) {
    WindowPicturesProbe.runAndExit(folder: CommandLine.arguments[index + 1])
}
if NotchPresentationProbe.isRequested(by: CommandLine.arguments) {
    NotchPresentationProbe.runAndExit()
}
#endif

let app = NSApplication.shared
let delegate = AppDelegate()
delegate.configuredFeatureKeys = configuredFeatureKeys
app.delegate = delegate
app.run()
