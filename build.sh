#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Vorssaint

# Builds Nook, assembles the .app bundle, signs it and (with --install)
# installs it into /Applications.
#
# The bundle is staged in a temporary directory outside ~/Documents: folders synced
# by File Provider gain xattrs (com.apple.provenance etc.) that invalidate codesign.
set -euo pipefail
cd "$(dirname "$0")"

# The icon catalog and the bundle are staged in temp dirs; sweep both however
# the script ends.
ICON_TMP=""
STAGE_TMP=""

cleanup() {
    [[ -n "$ICON_TMP" ]] && rm -rf "$ICON_TMP"
    [[ -n "$STAGE_TMP" ]] && rm -rf "$STAGE_TMP"
    return 0
}
trap cleanup EXIT
# zsh runs the EXIT trap when the script is hung up, but not when it is
# interrupted or terminated; route those through exit so a Ctrl-C partway
# into the build sweeps like any other ending.
trap 'exit 1' INT TERM HUP

# Flags: --dev builds the local-only "Nook (Developer)" variant (its own
# bundle id, so it coexists with the official app); --install puts it in /Applications.
DEV=0
INSTALL=0
TEST=0
TEST_ARGS=()
for arg in "$@"; do
    case "$arg" in
        --dev)     DEV=1 ;;
        --install) INSTALL=1 ;;
        --test)    TEST=1 ;;
        --test-suite=*) TEST=1; TEST_ARGS+=("--suite=${arg#*=}") ;;
        --list-tests) TEST=1; TEST_ARGS+=(--list) ;;
    esac
done

if (( DEV )); then
    APP_NAME="Nook (Developer)"
    EXECUTABLE="NookDeveloper"
    APP_BUNDLE_ID="com.elhassanemhd.Nook.dev"
    BUILD_VARIANT_FLAGS=(-D NOOK_DEVELOPMENT)
    APP_OPTIMIZATION_FLAGS=(-Onone)
    BUILD_CONFIGURATION="debug"
else
    APP_NAME="Nook"
    EXECUTABLE="Nook"
    APP_BUNDLE_ID="com.elhassanemhd.Nook"
    BUILD_VARIANT_FLAGS=()
    APP_OPTIMIZATION_FLAGS=(-O)
    BUILD_CONFIGURATION="release"
fi
FAN_HELPER_ID="$APP_BUNDLE_ID.fan-control"
# Now Playing is read through /usr/bin/perl loading this library; see
# Sources/NowPlayingAdapter. Staged under Contents/Frameworks, signed on its own.
NOW_PLAYING_ADAPTER_ID="$APP_BUNDLE_ID.now-playing"
NOW_PLAYING_ADAPTER="libNookNowPlaying.dylib"
TARGET="arm64-apple-macosx14.0"
ENTITLEMENTS="Resources/Nook.entitlements"
LEGACY_IDENTITY="Nook Signing"

developer_id_identity() {
    security find-identity -v -p codesigning 2>/dev/null \
        | grep 'Developer ID Application' \
        | head -1 \
        | sed -E 's/.*"(.*)".*/\1/' || true
}

# A find-identity listing also names certificates codesign then rejects (an
# expired one fails the build with errSecInternalComponent), and -v excludes
# every self-signed one; ask codesign itself with a throwaway copy of /bin/echo.
legacy_identity_installed() {
    local probe signed=1
    # A locked keychain still lists its identities but cannot sign with them,
    # and this one is locked after every reboot; unlock it before asking.
    security unlock-keychain -p nook-signing \
        "$HOME/Library/Keychains/nook-signing.keychain-db" 2>/dev/null || true
    probe="$(mktemp)"
    cp /bin/echo "$probe"
    /usr/bin/codesign --force --strip-disallowed-xattrs --sign "$LEGACY_IDENTITY" "$probe" \
        >/dev/null 2>&1 && signed=0
    rm -f "$probe"
    return $signed
}

# Any build that lands in /Applications needs a stable signature, not just the
# Developer one: macOS ties Accessibility and Screen Recording grants to the
# exact binary hash, so an ad-hoc rebuild orphans them while System Settings
# keeps showing them as granted, and no new prompt ever appears. A plain
# --install strands them under the released bundle id, on the app the user
# actually relies on. When no identity is installed, create the stable local one
# up front instead of falling through to ad-hoc — setup-signing.sh is free,
# offline and idempotent. Gating on the install rather than the variant keeps
# this off CI, where neither ci.yml nor release.yml passes --install.
if (( DEV || INSTALL )) && [[ -z "$(developer_id_identity)" ]] \
    && ! legacy_identity_installed; then
    echo "▸ No signing identity installed; creating the stable local one…"
    if ! ./Tools/setup-signing.sh; then
        echo "  ⚠ Tools/setup-signing.sh failed; signing ad-hoc instead." >&2
        echo "    Accessibility and Screen Recording grants will not survive rebuilds:" >&2
        echo "    System Settings will show them as granted while the app is not trusted." >&2
        echo "    After fixing the identity, clear the stale grant once with:" >&2
        echo "      tccutil reset Accessibility $APP_BUNDLE_ID" >&2
    fi
fi

codesign_with_timestamp_retry() {
    local attempt
    for attempt in 1 2 3; do
        if /usr/bin/codesign "$@"; then
            return 0
        fi
        if (( attempt < 3 )); then
            echo "  Developer ID signing failed; retrying ($((attempt + 1))/3)"
            sleep "$attempt"
        fi
    done
    return 1
}

write_swift_output_file_map() {
    local output_file="$1"
    local object_dir="$2"
    shift 2
    local source artifact

    {
        print -r -- "{"
        print -r -- "  \"\": {"
        print -r -- "    \"swift-dependencies\": \"$object_dir/master.swiftdeps\""
        print -r -- "  }"
        for source in "$@"; do
            artifact="${source//\//__}"
            artifact="${artifact%.swift}"
            print -r -- ","
            print -r -- "  \"$source\": {"
            print -r -- "    \"object\": \"$object_dir/$artifact.o\","
            print -r -- "    \"swift-dependencies\": \"$object_dir/$artifact.swiftdeps\""
            print -r -- "  }"
        done
        print -r -- "}"
    } > "$output_file"
}

sign_finder_new_file_extension() {
    local extension="$1/Contents/PlugIns/NookFinderNewFile.appex"
    local identity="$2"
    [[ -d "$extension" ]] || return 0
    local options=(--force --strip-disallowed-xattrs
        --entitlements "$extension/Contents/Resources/Signing.entitlements" --sign "$identity")
    if [[ "${3:-0}" == "1" ]]; then
        codesign_with_timestamp_retry "${options[@]}" --options runtime --timestamp "$extension"
    else
        /usr/bin/codesign "${options[@]}" "$extension"
    fi
    /usr/bin/codesign --verify --strict "$extension"
}

finalize_installed_bundle_after_child() {
    local bundle="$1"
    local helper="$bundle/Contents/Library/LaunchServices/$FAN_HELPER_ID"
    local adapter="$bundle/Contents/Frameworks/$NOW_PLAYING_ADAPTER"
    local devid
    devid="$(developer_id_identity)"

    echo "▸ Finalizing installed signature…"
    sleep 3
    if [[ -n "$devid" ]]; then
        sign_finder_new_file_extension "$bundle" "$devid" 1
        [[ -f "$helper" ]] && codesign_with_timestamp_retry --force --strip-disallowed-xattrs \
            --options runtime --timestamp --identifier "$FAN_HELPER_ID" --sign "$devid" "$helper"
        [[ -f "$adapter" ]] && codesign_with_timestamp_retry --force --strip-disallowed-xattrs \
            --options runtime --timestamp --identifier "$NOW_PLAYING_ADAPTER_ID" --sign "$devid" "$adapter"
        codesign_with_timestamp_retry --force --strip-disallowed-xattrs --options runtime --timestamp \
            --entitlements "$bundle/Contents/Resources/Signing.entitlements" --sign "$devid" "$bundle"
    elif legacy_identity_installed; then
        sign_finder_new_file_extension "$bundle" "$LEGACY_IDENTITY"
        [[ -f "$helper" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --identifier "$FAN_HELPER_ID" --sign "$LEGACY_IDENTITY" "$helper"
        [[ -f "$adapter" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --identifier "$NOW_PLAYING_ADAPTER_ID" --sign "$LEGACY_IDENTITY" "$adapter"
        /usr/bin/codesign --force --strip-disallowed-xattrs --sign "$LEGACY_IDENTITY" "$bundle"
    else
        sign_finder_new_file_extension "$bundle" -
        [[ -f "$helper" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --identifier "$FAN_HELPER_ID" --sign - "$helper"
        [[ -f "$adapter" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --identifier "$NOW_PLAYING_ADAPTER_ID" --sign - "$adapter"
        /usr/bin/codesign --force --strip-disallowed-xattrs --sign - \
            --requirements "=designated => identifier \"$APP_BUNDLE_ID\"" "$bundle"
    fi
    [[ -f "$helper" ]] && /usr/bin/codesign --verify --strict "$helper"
    [[ -f "$adapter" ]] && /usr/bin/codesign --verify --strict "$adapter"
    /usr/bin/codesign --verify --deep --strict "$bundle"
    echo "✓ Signature ready: $bundle"
}

if (( INSTALL && ! TEST )) && [[ "${NOOK_INSTALL_CHILD:-0}" != "1" ]]; then
    NOOK_INSTALL_CHILD=1 "$0" "$@"
    child_status=$?
    if (( child_status != 0 )); then
        exit "$child_status"
    fi
    finalize_installed_bundle_after_child "/Applications/$APP_NAME.app"
    exit 0
fi

# Prefer the macOS 26 SDK when present: the 27 SDK turns SwiftUI property wrappers
# into macros (SwiftUIMacros plugin) that the Command Line Tools cannot load yet.
PINNED_SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk"
if [[ -n "${DEVELOPER_DIR:-}" ]]; then
    SDK="$(xcrun --show-sdk-path)"
elif [[ -d "$PINNED_SDK" ]]; then
    SDK="$PINNED_SDK"
else
    SDK="$(xcrun --show-sdk-path)"
fi
SDK_COMPAT_FLAGS=()
VM_STATISTICS_COMPAT_FLAGS=(-I Sources/VMStatisticsCompat)
HID_EVENT_SYSTEM_FLAGS=(-I Sources/HIDEventSystem)
CORE_AUDIO_TAP_FLAGS=(-I Sources/CoreAudioTapCompat)
GIF_CODEC_FLAGS=(-I Sources/RecorderGIFCodec)
GIF_CODEC_OBJECTS=(build/objects/recorder-gif-codec/RecorderGIFCodec.o
                   build/objects/recorder-gif-codec/cgif_raw.o)
if [[ "$SDK" == "$PINNED_SDK" ]]; then
    # Swift 6.4 can read the SDK 26 interfaces when given their compiler version.
    SDK_COMPAT_FLAGS=(-Xfrontend -interface-compiler-version -Xfrontend 6.3.2)
fi

# The defaults migrations under test need a real UserDefaults suite, and every
# suite leaves an empty plist in ~/Library/Preferences. The tests already clear
# the domains, but cfprefsd writes the emptied file back out around the time the
# process that owned it exits, so only a caller that outlives the run can remove
# them. `PreferenceNamespaceTests` scans every compiled Swift test file against
# these namespaces, which keeps this sweep complete without a second list.
discard_test_preferences() {
    local preferences="${1:-$HOME/Library/Preferences}" name attempt
    local survivors=0 quiet_passes=0
    # cfprefsd can recreate an emptied domain after the first removal. Require
    # two quiet checks, but keep a hard limit so persistent failures still fail CI.
    for attempt in {1..10}; do
        for name in "vorss.tests." "com.nook.tests."; do
            rm -f "$preferences"/$name*.plist(N)
        done
        rm -f "$preferences/metrics-tests.plist"
        sleep 0.2
        survivors=$(find "$preferences" -maxdepth 1 \
            \( -name "vorss.tests.*.plist" -o -name "com.nook.tests.*.plist" \
               -o -name "metrics-tests.plist" \) 2>/dev/null | wc -l | tr -d ' ')
        if [[ "$survivors" == "0" ]]; then
            quiet_passes=$((quiet_passes + 1))
            if (( quiet_passes == 2 )); then return 0; fi
        else
            quiet_passes=0
        fi
    done
    echo "✗ test preferences did not settle in $preferences ($survivors remaining)" >&2
    return 1
}

# Standalone automated tests: pure contracts plus isolated disk, subprocess,
# keyboard-data and media fixtures. No application windows or device capture.
mkdir -p build/objects/recorder-gif-codec
xcrun clang -O3 -std=c99 -target "$TARGET" -isysroot "$SDK" \
    -c Sources/RecorderGIFCodec/RecorderGIFCodec.c -o "$GIF_CODEC_OBJECTS[1]"
xcrun clang -O3 -std=c99 -target "$TARGET" -isysroot "$SDK" \
    -c Sources/RecorderGIFCodec/vendor/cgif/cgif_raw.c -o "$GIF_CODEC_OBJECTS[2]"

if (( TEST )); then
    python3 Tests/generate_sources.py
    TEST_OBJECT_DIR="build/objects/tests"
    mkdir -p "$TEST_OBJECT_DIR"
    TEST_SOURCES=(
        Sources/Nook/Services/Media/MediaSupport.swift
        Sources/Nook/Services/EventTapSupport.swift
        Sources/Nook/Services/MainThreadGate.swift
        Sources/Nook/Services/MainHandledTap.swift
        Sources/Nook/Services/EventTap.swift
        Sources/Nook/Core/QuitProtectionSupport.swift
        Sources/Nook/Core/QuitProtectionStrings.swift
        Sources/Nook/Core/CalendarPermissionReader.swift
        Sources/Nook/Core/Defaults.swift
        Sources/Nook/Core/DefaultsChangeObserver.swift
        Sources/Nook/Core/NotchStrings.swift
        Sources/Nook/Core/NotchTourStrings.swift
        Sources/Nook/Core/NotchEditorStrings.swift
        Sources/Nook/UI/Settings/NotchSettingsTabRow.swift
        Sources/Nook/Core/NotchActivityStrings.swift
        Sources/Nook/Services/Notch/NotchTimerSupport.swift
        Sources/Nook/Services/Notch/NotchAppFullscreen.swift
        Sources/Nook/Services/Notch/NotchTimerAlert.swift
        Sources/Nook/UI/Notch/NotchIslandAlert.swift
        Sources/Nook/Services/Notch/NotchAccessorySupport.swift
        Sources/Nook/Services/Notch/NotchAccessoryConnectionMonitor.swift
        Sources/Nook/Services/QuickTools/CameraPreviewSupport.swift
        Sources/Nook/Core/NotchMusicExtrasStrings.swift
        Sources/Nook/Core/NotchClipboardSizeStrings.swift
        Sources/Nook/Services/Notch/NotchLyricsSupport.swift
        Sources/Nook/Services/Notch/NotchQueueSupport.swift
        Sources/Nook/Services/Notch/NotchPreferredPlayer.swift
        Sources/Nook/Core/NotchFilesStrings.swift
        Sources/Nook/Core/NotchWatchStrings.swift
        Sources/Nook/Services/Notch/NotchWatchSupport.swift
        Sources/Nook/Core/NotchMascotStrings.swift
        Sources/Nook/Services/Notch/NotchMascotSupport.swift
        Sources/Nook/Services/CommandBar/CommandBarDropletMotion.swift
        Sources/Nook/Services/Notch/NotchFileToolsSupport.swift
        Sources/Nook/Services/Notch/NotchDownloadSupport.swift
        Sources/Nook/Services/Notch/NotchDownloadProgressObserver.swift
        Sources/Nook/Core/NotchCalendarStrings.swift
        Sources/Nook/Core/NotchNotificationStrings.swift
        Sources/Nook/Core/NotchGestureStrings.swift
        Sources/Nook/Core/NotchAgentStrings.swift
        Sources/Nook/Core/CodexAccountStrings.swift
        Sources/Nook/Core/ClaudeAccountStrings.swift
        Sources/Nook/Services/Notch/NotchAgentSupport.swift
        Sources/Nook/Core/NotchLockScreenStrings.swift
        Sources/Nook/Services/Notch/NotchLockScreenSupport.swift
        Sources/Nook/Services/AgentUsage/AgentUsageModels.swift
        Sources/Nook/Services/AgentUsage/AgentPricing.swift
        Sources/Nook/Services/AgentUsage/AgentLogObject.swift
        Sources/Nook/Services/AgentUsage/AgentLogParser.swift
        Sources/Nook/Services/AgentUsage/Harness/AgentHarnessReader.swift
        Sources/Nook/Services/AgentUsage/Harness/ClaudeReader.swift
        Sources/Nook/Services/AgentUsage/Harness/CodexReader.swift
        Sources/Nook/Services/AgentUsage/Harness/OpenCodeReader.swift
        Sources/Nook/Services/AgentUsage/Harness/CopilotReader.swift
        Sources/Nook/Services/AgentUsage/Harness/CursorReader.swift
        Sources/Nook/Services/AgentUsage/Harness/CursorTranscriptAccess.swift
        Sources/Nook/Services/AgentUsage/AgentUsageSummary.swift
        Sources/Nook/Services/AgentUsage/AgentUsageStore.swift
        Sources/Nook/Services/AgentUsage/AgentUsageArchive.swift
        Sources/Nook/Services/AgentUsage/AgentClaudeAppUsage.swift
        Sources/Nook/Services/AgentUsage/AgentCLIConversation.swift
        Sources/Nook/Services/AgentUsage/AgentClaudeServer.swift
        Sources/Nook/Services/AgentUsage/ClaudeAccountProfile.swift
        Sources/Nook/Services/AgentUsage/AgentCodexServer.swift
        Sources/Nook/Services/AgentUsage/CodexAccountLimits.swift
        Sources/Nook/Services/AgentUsage/CodexProfileLimitsService.swift
        Sources/Nook/Services/AgentUsage/AgentOpenCodeReader.swift
        Sources/Nook/Services/Notch/NotchGestureSupport.swift
        Sources/Nook/Services/Notch/NotchSectionPaging.swift
        Sources/Nook/Services/Notch/HaloRing.swift
        Sources/Nook/Services/Notch/NotchStyle.swift
        Sources/Nook/Services/Notch/NotchRoom.swift
        Sources/Nook/Services/Notch/NotchDesk.swift
        Sources/Nook/Core/NotchDeskStrings.swift
        Sources/Nook/Core/NotchRoomStrings.swift
        Sources/Nook/Services/Notch/NotchPinControl.swift
        Sources/Nook/Services/Notch/NotchBrowserSupport.swift
        Sources/Nook/Services/Notch/NotchVideoSupport.swift
        Sources/Nook/Services/Notch/NotchYouTubeVideo.swift
        Sources/Nook/Core/NotchYouTubeStrings.swift
        Sources/Nook/Core/HaloStrings.swift
        Sources/Nook/Core/NotchStyleStrings.swift
        Sources/Nook/Core/NotchMediaPagesStrings.swift
        Sources/Nook/Services/Notch/NotchSliderEditing.swift
        Sources/Nook/Services/Notch/NotchNotificationSupport.swift
        Sources/Nook/Services/Notch/NotchNotificationReaderCore.swift
        Sources/Nook/Services/Notch/NotchCalendarSupport.swift
        Sources/Nook/Services/Notch/NotchKeepAwakeSupport.swift
        Sources/Nook/Services/Notch/NotchSupport.swift
        Sources/Nook/Services/Notch/NotchMenuBarSpace.swift
        Sources/Nook/Services/Notch/NotchAudioLevelSupport.swift
        Sources/Nook/Services/Notch/NotchVolumeKeyGate.swift
        Sources/Nook/Services/Notch/NotchMusicSupport.swift
        Sources/Nook/UI/Notch/NotchDecorativeClock.swift
        Sources/Nook/Services/Notch/NotchBrowserArtworkSupport.swift
        Sources/Nook/UI/Notch/NotchEqualizerBars.swift
        Sources/Nook/UI/Notch/NotchScrollEdgeFade.swift
        Sources/Nook/UI/Notch/NotchAgentComponents.swift
        Sources/Nook/UI/Notch/NotchAgentAnimationView.swift
        Sources/Nook/UI/WindowVisibilityReader.swift
        Sources/Nook/Services/Notch/NotchMusicAutomationSupport.swift
        Sources/Nook/Services/Notch/NotchMusicAutomation.swift
        Sources/Nook/Services/Notch/NotchPlaybackSource.swift
        Sources/Nook/Services/Notch/NotchPlaybackCommand.swift
        Sources/Nook/Services/Notch/NotchMusicCommandWriter.swift
        Sources/Nook/Core/FeatureCatalog.swift
        Sources/Nook/Core/FeatureStages.swift
        Sources/Nook/Core/FeaturePresets.swift
        Sources/Nook/Core/FeatureHubStrings.swift
        Sources/Nook/Core/MixerScreenSharingStrings.swift
        Sources/Nook/Core/ShortcutSettingsStrings.swift
        Sources/Nook/Core/SwitcherShortcutStrings.swift
        Sources/Nook/Core/SettingsBackupSupport.swift
        Sources/Nook/Core/BackupStrings.swift
        Sources/Nook/Core/SnippetStrings.swift
        Sources/Nook/Core/AlertSoundStrings.swift
        Sources/Nook/Core/BrightnessStrings.swift
        Sources/Nook/Core/MediaImageStrings.swift
        Sources/Nook/Core/QuickToggleStrings.swift
        Sources/Nook/Core/ScreenshotStrings.swift
        Sources/Nook/Core/RecentCaptureStrings.swift
        Sources/Nook/Core/RecorderStrings.swift
        Sources/Nook/Core/RecorderShareStrings.swift
        Sources/Nook/Core/CameraPreviewStrings.swift
        Sources/Nook/Core/WallpaperStrings.swift
        Sources/Nook/Services/Wallpaper/WallpaperSupport.swift
        Sources/Nook/UI/MenuPanel/WallpaperThumbnailView.swift
        Sources/Nook/Core/ScratchpadStrings.swift
        Sources/Nook/Core/FinderRenameStrings.swift
        Sources/Nook/Core/FinderNewFileStrings.swift
        Sources/Nook/Core/FinderNewFileSupport.swift
        Sources/FinderNewFileExtension/FinderNewFileExtension.swift
        Sources/Nook/Services/Finder/FinderNewFileCreator.swift
        Sources/Nook/Core/CommandBarStrings.swift
        Sources/Nook/Core/FeedbackStrings.swift
        Sources/Nook/Core/RadialMenuStrings.swift
        Sources/Nook/Core/MenuBarAppearanceStrings.swift
        Sources/Nook/Core/AppAppearance.swift
        Sources/Nook/Core/AppearanceStrings.swift
        Sources/Nook/Core/GeneralSettingsStrings.swift
        Sources/Nook/Core/SettingsPageStrings.swift
        Sources/Nook/Core/BatteryTimeStrings.swift
        Sources/Nook/Core/CPUCoreStrings.swift
        Sources/Nook/Core/MonitorLayoutStrings.swift
        Sources/Nook/Core/KeepAwakeStrings.swift
        Sources/Nook/Core/BluetoothSleepStrings.swift
        Sources/Nook/Core/PermissionGuideStrings.swift
        Sources/Nook/Core/PermissionSupport.swift
        Sources/Nook/Core/FanControlStrings.swift
        Sources/Nook/Core/ConnectedDevicesStrings.swift
        Sources/Nook/Services/FanControl/FanControlSupport.swift
        Sources/Nook/Services/FanControl/FanControlResumeSupport.swift
        Sources/Nook/Services/Snippets/TextSnippetSupport.swift
        Sources/Nook/Services/RadialMenu/RadialMenuSupport.swift
        Sources/Nook/Services/QuickTools/ScratchpadSupport.swift
        Sources/Nook/Services/QuickTools/ScratchpadStore.swift
        Sources/Nook/Services/KillProcess/KillProcessSupport.swift
        Sources/Nook/Services/Recorder/RecorderSupport.swift
        Sources/Nook/Services/Recorder/RecorderSampleTiming.swift
        Sources/Nook/Services/Recorder/RecorderWriter.swift
        Sources/Nook/Services/Recorder/RecorderCaptureEngine.swift
        Sources/Nook/Core/RecorderExportStrings.swift
        Sources/Nook/Core/RecorderExportFormatStrings.swift
        Sources/Nook/Services/Recorder/RecorderComposer.swift
        Sources/Nook/Services/Recorder/RecorderComposerPlan.swift
        Sources/Nook/Services/Recorder/RecorderCursorSprite.swift
        Sources/Nook/Services/Recorder/RecorderTextRenderer.swift
        Sources/Nook/Services/Recorder/RecorderImageRenderer.swift
        Sources/Nook/Services/Recorder/RecorderExporter.swift
        Sources/Nook/Services/Recorder/RecorderGIFClipboard.swift
        Sources/Nook/Services/Recorder/RecorderGIFWriter.swift
        Sources/Nook/Services/Recorder/RecorderFastGIFWriter.swift
        Sources/Nook/Services/Recorder/RecorderGIFWorkspace.swift
        Sources/Nook/Services/Recorder/RecorderComposition.swift
        Sources/Nook/Services/Recorder/RecordingSharingSupport.swift
        Sources/Nook/Services/PrivateFileStore.swift
        Sources/Nook/Services/Recorder/RecorderTakeStore.swift
        Sources/Nook/Services/Recorder/RecorderPresetImageStore.swift
        Sources/Nook/Services/Recorder/RecorderMotion.swift
        Sources/Nook/Services/Recorder/RecorderPointerTrack.swift
        Sources/Nook/Services/Recorder/RecorderTypingTrack.swift
        Sources/Nook/Services/Recorder/RecorderTimeline.swift
        Sources/Nook/Services/Recorder/RecorderTextOverlay.swift
        Sources/Nook/Services/Recorder/RecorderImageOverlay.swift
        Sources/Nook/Services/Recorder/RecorderBlurRegion.swift
        Sources/Nook/Services/Recorder/RecorderEditDocument.swift
        Sources/Nook/Core/AppInfo.swift
        Sources/Nook/Core/GlobalShortcut.swift
        Sources/Nook/Core/SymbolicHotKeys.swift
        Sources/Nook/Services/SystemShortcutTakeoverSupport.swift
        Sources/Nook/Core/Localization.swift
        Sources/Nook/Core/Localizations/Strings+*.swift
        Sources/Nook/Core/FeatureStrings.swift
        Sources/Nook/Core/KillProcessStrings.swift
        Sources/Nook/Core/PortManagerStrings.swift
        Sources/Nook/Core/WhatsAppDownloadStrings.swift
        Sources/Nook/Core/WhatsAppOrganizerStrings.swift
        Sources/Nook/Core/ReleaseNotes.swift
        Sources/Nook/Core/ReleaseDigest.swift
        Sources/Nook/Core/ReleaseChangeAliases.swift
        Sources/Nook/Core/WhatsNewStrings.swift
        Sources/Nook/Core/URLCleaning.swift
        Sources/Nook/Services/URLCleanerLinkMetadata.swift
        Sources/Nook/Services/GeneralPasteboardAccess.swift
        Sources/Nook/Services/Clipboard/ClipboardHistoryWrite.swift
        Sources/Nook/Services/Audio/AirPlayRouteManager.swift
        Sources/Nook/Services/Audio/MixerRoutingSupport.swift
        Sources/Nook/Services/Audio/MusicLaunchSupport.swift
        Sources/Nook/Services/Bluetooth/BluetoothSleepSupport.swift
        Sources/Nook/UI/MenuPanel/MixerPercentNativeTextField.swift
        Sources/Nook/UI/MenuPanel/MixerAppDragSource.swift
        Sources/Nook/Services/Audio/BoostLimiter.swift
        Sources/Nook/Services/Audio/MixerRender.swift
        Sources/Nook/Services/Audio/PreciseVolumeRollerSupport.swift
        Sources/Nook/Services/DockPreview/DockPreviewSupport.swift
        Sources/Nook/Services/DockPreview/DockAutohideHold.swift
        Sources/Nook/Services/SpacesOrder/SpacesOrderHold.swift
        Sources/Nook/Services/Homebrew/HomebrewSupport.swift
        Sources/Nook/Services/Homebrew/HomebrewEnvironment.swift
        Sources/Nook/Services/Homebrew/HomebrewManager.swift
        Sources/Nook/UI/MenuPanel/PanelHomebrewFilterPicker.swift
        Sources/Nook/UI/HomebrewOperationStatusView.swift
        Sources/Nook/Services/AppUpdates/AppUpdatesSupport.swift
        Sources/Nook/Services/AppUpdates/AppUpdateFeedSupport.swift
        Sources/Nook/Core/AppUpdateStrings.swift
        Sources/Nook/Core/DiskImageInstallerStrings.swift
        Sources/Nook/Services/DiskImageInstaller/DiskImageInstallerSupport.swift
        Sources/Nook/UI/NonModalAlert.swift
        Sources/Nook/Services/Clipboard/ClipboardHistorySupport.swift
        Sources/Nook/Services/ThumbnailCache.swift
        Sources/Nook/Core/ColorValue.swift
        Sources/Nook/Services/Clipboard/ClipboardAutoClearSupport.swift
        Sources/Nook/Services/AutoQuit/AutoQuitSupport.swift
        Sources/Nook/Core/AutoQuitDockAppsStrings.swift
        Sources/Nook/Services/Shelf/ShelfSupport.swift
        Sources/Nook/Services/Shelf/ShelfFilePromiseTransfer.swift
        Sources/Nook/Core/ShelfPromiseDeliveryStrings.swift
        Sources/Nook/Services/Finder/FinderRenameSupport.swift
        Sources/Nook/Services/Update/UpdateInstallerSupport.swift
        Sources/Nook/Services/Update/UpdateServiceSupport.swift
        Sources/Nook/Services/InstalledApps.swift
        Sources/Nook/Services/LaunchAtLoginSupport.swift
        Sources/Nook/UI/Settings/SettingsSearchSupport.swift
        Sources/Nook/UI/Settings/SettingsSidebarSupport.swift
        Sources/Nook/UI/Settings/FeatureVisibilitySupport.swift
        Sources/Nook/UI/Onboarding/WhatsNewSupport.swift
        Sources/Nook/UI/Settings/SettingsWindow.swift
        Sources/Nook/Core/SettingsNavigationStrings.swift
        Sources/Nook/App/MenuBarSpacingSupport.swift
        Sources/Nook/App/MenuBarAllowanceSupport.swift
        Sources/Nook/App/ReopenRequestSupport.swift
        Sources/Nook/App/StatusItemAnchorSupport.swift
        Sources/Nook/Services/DockClick/DockClickSupport.swift
        Sources/Nook/Services/Finder/CutPasteProgressSupport.swift
        Sources/Nook/Services/Finder/CutPastePrivilegeSupport.swift
        Sources/Nook/Services/Finder/FinderCutPasteKeySupport.swift
        Sources/Nook/Services/Finder/FinderPasteImageSupport.swift
        Sources/Nook/Services/MiddleClick/MiddleClickSupport.swift
        Sources/Nook/Services/MouseNavigation/MouseNavigationSupport.swift
        Sources/Nook/Services/MouseNavigation/MouseNavigationKeys.swift
        Sources/Nook/Services/MouseButtons/MouseButtonShortcutSupport.swift
        Sources/Nook/Services/MouseButtons/MouseSpacesGestureSupport.swift
        Sources/Nook/Services/MouseClickDebounce/MouseClickDebounceSupport.swift
        Sources/Nook/Services/MouseExceptions/MouseAppExceptionSupport.swift
        Sources/Nook/Services/MouseExceptions/MouseAppExceptions.swift
        Sources/Nook/Services/WindowServerSupport.swift
        Sources/Nook/Services/WindowMaximizerSupport.swift
        Sources/Nook/Core/MouseButtonStrings.swift
        Sources/Nook/Core/MouseClickDebounceStrings.swift
        Sources/Nook/Core/MouseExceptionStrings.swift
        Sources/Nook/Core/ClipboardIgnoredAppsStrings.swift
        Sources/Nook/Core/ClipboardRetentionStrings.swift
        Sources/Nook/Core/WindowLayoutIgnoredAppsStrings.swift
        Sources/Nook/Services/WindowLayout/WindowLayoutIgnoredApps.swift
        Sources/Nook/Core/WindowPreviewExclusionStrings.swift
        Sources/Nook/Core/WindowMaximizerExclusionStrings.swift
        Sources/Nook/Core/DiskExclusionStrings.swift
        Sources/Nook/Core/SwitcherAppRulesStrings.swift
        Sources/Nook/Services/QuickTools/QuickToolsSupport.swift
        Sources/Nook/Services/CommandBar/CommandBarSupport.swift
        Sources/Nook/Services/CommandBar/CommandBarPreferences.swift
        Sources/Nook/Services/CommandBar/CommandBarUnitCatalog.swift
        Sources/Nook/Services/CommandBar/CommandBarExpressions.swift
        Sources/Nook/Services/CommandBar/CommandBarCalculator.swift
        Sources/Nook/Services/CommandBar/CommandBarColors.swift
        Sources/Nook/Services/CommandBar/CommandBarEmoji.swift
        Sources/Nook/Services/CommandBar/CommandBarLinks.swift
        Sources/Nook/Services/CommandBar/CommandBarDates.swift
        Sources/Nook/Services/CommandBar/CommandBarRowShortcuts.swift
        Sources/Nook/Services/CommandBar/CommandBarSystemSettingsSupport.swift
        Sources/Nook/Services/CommandBar/CommandBarFileSearchSupport.swift
        Sources/Nook/Services/CommandBar/CommandBarQueryMemory.swift
        Sources/Nook/Services/SpotlightNamesSupport.swift
        Sources/Nook/Services/QuickTools/MicMuteSupport.swift
        Sources/Nook/Services/QuickTools/QuickTogglesSupport.swift
        Sources/Nook/Services/QuickTools/ScreenshotCapturePolicy.swift
        Sources/Nook/Services/QuickTools/ScreenshotSupport.swift
        Sources/Nook/Services/QuickTools/ScreenshotCanvasSupport.swift
        Sources/Nook/Services/QuickTools/ScreenshotImageImport.swift
        Sources/Nook/Services/Media/MediaImageProcessing.swift
        Sources/Nook/Services/QuickTools/ScreenshotImageFile.swift
        Sources/Nook/UI/Settings/ScreenCaptureToolPicker.swift
        Sources/Nook/UI/Settings/MonitorToken.swift
        Sources/Nook/Services/QuickTools/ScreenshotRenderer.swift
        Sources/Nook/Services/QuickTools/ScreenshotImageLayerRendering.swift
        Sources/Nook/Services/QuickTools/RecentCaptureStore.swift
        Sources/Nook/Services/QuickTools/ScreenshotSharingSupport.swift
        Sources/Nook/Services/QuickTools/WindowActivationPolicy.swift
        Sources/Nook/Services/KeyboardDebounce/KeyboardDebounceSupport.swift
        Sources/Nook/Services/SuperKey/SuperKeySupport.swift
        Sources/Nook/Services/SuperKey/SuperKeyMappingGuard.swift
        Sources/Nook/Core/SuperKeyStrings.swift
        Sources/Nook/Core/InputSourceSelection.swift
        Sources/Nook/Services/SessionActivity.swift
        Sources/Nook/Services/SessionActivitySupport.swift
        Sources/Nook/Services/EventTimestamp.swift
        Sources/Nook/Services/OwnKeyEvent.swift
        Sources/Nook/Services/ScrollWheelSupport.swift
        Sources/Nook/Services/HorizontalWheelScrolling.swift
        Sources/Nook/UI/DragSelectionWheel.swift
        Sources/Nook/Services/SmoothScrollSupport.swift
        Sources/Nook/Services/MouseAcceleration/MouseAccelerationSupport.swift
        Sources/Nook/Services/FocusFollowsMouse/FocusFollowsMouseSupport.swift
        Sources/Nook/Services/AssistiveKeyboard.swift
        Sources/Nook/Services/Switcher/SwitcherModels.swift
        Sources/Nook/Services/Switcher/WindowServerCaptureQueue.swift
        Sources/Nook/Services/Switcher/SwitcherSupport.swift
        Sources/Nook/Services/Switcher/SwitcherExclusiveFullscreenWatch.swift
        Sources/Nook/Services/Switcher/SpaceHopSupport.swift
        Sources/Nook/Services/Switcher/WindowUseOrder.swift
        Sources/Nook/Services/Switcher/SwitcherFocusBurst.swift
        Sources/Nook/Services/Switcher/WindowEnumeratorAccessibilityPrefetch.swift
        Sources/Nook/Services/Metrics/MetricFormat.swift
        Sources/Nook/Services/Metrics/VMStatisticsDecoder.swift
        Sources/Nook/Services/KeepAwakeAutomationSupport.swift
        Sources/Nook/Services/SudoersSupport.swift
        Sources/Nook/Services/Metrics/BatteryTimeSupport.swift
        Sources/Nook/Services/Metrics/BatteryPowerSupport.swift
        Sources/Nook/Services/BoundedProcessRunner.swift
        Sources/Nook/Services/DetachedProcess.swift
        Sources/Nook/Services/ShellSupport.swift
        Sources/Nook/Services/PortManager/PortManagerSupport.swift
        Sources/Nook/Services/Metrics/NetworkProcessSupport.swift
        Sources/Nook/Services/Metrics/NetworkSampler.swift
        Sources/Nook/Services/Metrics/NetworkAddressService.swift
        Sources/Nook/Services/Metrics/SpeedTest.swift
        Sources/Nook/Services/Metrics/PeripheralBatterySampler.swift
        Sources/Nook/Services/Metrics/PeripheralBatterySupport.swift
        Sources/Nook/Services/Metrics/DiskSupport.swift
        Sources/Nook/Services/Metrics/MonitorSamplingPolicy.swift
        Sources/Nook/Services/Metrics/USBDeviceSampler.swift
        Sources/Nook/Services/Metrics/CPUCoreSampler.swift
        Sources/Nook/Services/Metrics/MaxCapacityProbe.swift
        Sources/Nook/Services/Metrics/TemperatureSensorSelector.swift
        Sources/Nook/Services/Metrics/SustainedAlertGate.swift
        Sources/Nook/Services/WindowLayout/WindowLayoutSupport.swift
        Sources/Nook/Services/WindowLayout/WindowStageManagerSupport.swift
        Sources/Nook/Core/WindowStageManagerStrings.swift
        Sources/Nook/Core/WindowEdgeSnapRestoreStrings.swift
        Sources/Nook/Services/WindowLayout/WindowGestureSupport.swift
        Sources/Nook/Core/WindowDirectionalStrings.swift
        Sources/Nook/Core/PointerDisplayStrings.swift
        Sources/Nook/Core/GraphScaleStrings.swift
        Sources/Nook/Core/NotchLowBatteryStrings.swift
        Sources/Nook/Services/CleaningMode/CleaningUnlockCounter.swift
        Sources/Nook/Services/CleaningMode/CleaningMouseReleaseGate.swift
        Sources/Nook/Services/Display/ExtraBrightnessSupport.swift
        Sources/Nook/Services/Display/BrightnessSupport.swift
        Sources/Nook/Services/Display/MonitorVolumeKeySettings.swift
        Sources/Nook/Services/Display/LidDimmingSupport.swift
        Sources/Nook/Services/Cleaner/CleanerSupport.swift
        Sources/Nook/Services/Cleaner/CleanerPolicy.swift
        Sources/Nook/Services/Cleaner/CleanerSchedule.swift
        Sources/Nook/Services/Uninstall/UninstallerSupport.swift
        Sources/Nook/Services/ManagedDownloads/WhatsAppDownloadSupport.swift
        Sources/Nook/Core/SecureInputSupport.swift
        Tests/*.swift
        build/generated-tests/*.swift
    )
    TEST_OUTPUT_FILE_MAP="$TEST_OBJECT_DIR/output-file-map.json"
    write_swift_output_file_map "$TEST_OUTPUT_FILE_MAP" "$TEST_OBJECT_DIR" "${TEST_SOURCES[@]}"
    echo "▸ Building & running tests against $(basename "$SDK")…"
    swiftc -Onone -incremental -enable-batch-mode -j "$(sysctl -n hw.logicalcpu)" \
        -module-name NookTests -D NOOK_ALL_FEATURES -output-file-map "$TEST_OUTPUT_FILE_MAP" \
        -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" \
        "${VM_STATISTICS_COMPAT_FLAGS[@]}" "${HID_EVENT_SYSTEM_FLAGS[@]}" \
        "${CORE_AUDIO_TAP_FLAGS[@]}" "${GIF_CODEC_FLAGS[@]}" \
        "${TEST_SOURCES[@]}" "${GIF_CODEC_OBJECTS[@]}" -o build/metrics-tests
    test_status=0
    ./build/metrics-tests "${TEST_ARGS[@]}" || test_status=$?
    if (( ${#TEST_ARGS} == 0 )); then
        ./Tests/PreferenceCleanupTests.sh || test_status=1
        ./Tests/UninstallSpacesTests.sh || test_status=1
        ./Tests/FinderExtensionUninstallTests.sh || test_status=1
        ./Tests/DeveloperInstallIsolationTests.sh || test_status=1
    fi
    discard_test_preferences || test_status=1
    exit $test_status
fi

echo "▸ Compiling ($BUILD_CONFIGURATION) against $(basename "$SDK")…"
APP_SOURCES=(Sources/Nook/**/*.swift)
if (( ! DEV )); then
    # A release starts from an empty build directory, so nothing an earlier
    # build left behind (an old icon catalog, a staged bundle) can reach it.
    # Only the compiler's incremental records stay: they rebuild whatever
    # changed since, and a fresh checkout has none.
    find build -mindepth 1 -maxdepth 1 ! -name objects -exec rm -rf {} + 2>/dev/null || true
fi
APP_OBJECT_DIR="build/objects/$EXECUTABLE"
mkdir -p build "$APP_OBJECT_DIR"
APP_OUTPUT_FILE_MAP="$APP_OBJECT_DIR/output-file-map.json"
write_swift_output_file_map "$APP_OUTPUT_FILE_MAP" "$APP_OBJECT_DIR" "${APP_SOURCES[@]}"
# Without -j the driver compiles one file at a time, and without batch mode
# each file's compiler parses the whole module again: a clean release took a
# quarter of an hour. Batches share that work and run on every core, and the
# optimization stays per file, as before.
swiftc "${APP_OPTIMIZATION_FLAGS[@]}" -incremental -enable-batch-mode -j "$(sysctl -n hw.logicalcpu)" \
    -output-file-map "$APP_OUTPUT_FILE_MAP" \
    -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" "${VM_STATISTICS_COMPAT_FLAGS[@]}" "${HID_EVENT_SYSTEM_FLAGS[@]}" \
    "${CORE_AUDIO_TAP_FLAGS[@]}" "${GIF_CODEC_FLAGS[@]}" \
    "${BUILD_VARIANT_FLAGS[@]}" \
    "${APP_SOURCES[@]}" "${GIF_CODEC_OBJECTS[@]}" -o "build/$EXECUTABLE"
xcrun dyld_info -imports "build/$EXECUTABLE" | awk -f Tests/AudioTapImports.awk

# Its stage in docs/ROOMS.md has not come, so the app ships without it.
FINDER_NEW_FILE_READY=0
if (( FINDER_NEW_FILE_READY )); then
echo "▸ Compiling Finder New File extension…"
swiftc -O -parse-as-library -application-extension -emit-executable \
    -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" "${BUILD_VARIANT_FLAGS[@]}" \
    Sources/FinderNewFileExtension/FinderNewFileExtension.swift \
    Sources/Nook/Core/FinderNewFileSupport.swift \
    Sources/Nook/Core/FinderNewFileStrings.swift \
    -framework AppKit -framework FinderSync -Xlinker -e -Xlinker _NSExtensionMain \
    -o build/NookFinderNewFile
fi

echo "▸ Compiling protected fan helper…"
swiftc -O -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" "${BUILD_VARIANT_FLAGS[@]}" \
    Sources/Nook/Services/FanControl/FanControlSupport.swift \
    Sources/Nook/Services/FanControl/FanControlXPC.swift \
    Sources/Nook/Services/SystemMonitor/SMCClient.swift \
    Sources/Nook/Services/Metrics/TemperatureSensorSelector.swift \
    Sources/Nook/Services/FanControl/FanControlHardware.swift \
    Sources/FanControlHelper/main.swift \
    -o "build/$FAN_HELPER_ID"
"build/$FAN_HELPER_ID" --selftest

echo "▸ Compiling Now Playing adapter…"
swiftc -O -target "$TARGET" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" -emit-library \
    -module-name NookNowPlaying \
    Sources/NowPlayingAdapter/NowPlayingAdapter.swift \
    Sources/NowPlayingAdapter/NowPlayingQueue.swift \
    Sources/NowPlayingAdapter/NowPlayingSelection.swift \
    Sources/Nook/Services/Notch/NotchPlaybackSource.swift \
    Sources/Nook/Services/Notch/NotchPlaybackCommand.swift \
    -o "build/$NOW_PLAYING_ADAPTER"

echo "▸ Generating app icon…"
# Use the same pinned SDK as the app build: the default MacOSX.sdk may be 27,
# whose Command Line Tools copy is missing Foundation headers MakeIcon needs.
swift -sdk "$SDK" Tools/MakeIcon.swift build/AppIcon.iconset
xattr -c -r build/AppIcon.iconset build/AppIcon.icns build/MenuBarIcon.png build/MenuBarIcon@2x.png build/BrandMark.png 2>/dev/null || true
ACTOOL_BIN="$(xcrun --find actool 2>/dev/null || true)"
ICON_TMP="$(mktemp -d)"
ADAPTIVE_SKIP=""
if [[ ! -d Resources/Brand/AppIcon.icon ]]; then
    ADAPTIVE_SKIP="no adaptive icon source"
elif [[ -z "$ACTOOL_BIN" ]]; then
    ADAPTIVE_SKIP="actool not found (adaptive icons need Xcode 26+)"
else
    echo "▸ Compiling adaptive icon catalog…"
    # actool crashes on File Provider-synced paths, so compile a local copy.
    ditto "Resources/Brand/AppIcon.icon" "$ICON_TMP/AppIcon.icon"
    # Xcode 27 beta actool requires the --compile target directory to already exist.
    mkdir -p "$ICON_TMP/catalog"
    if "$ACTOOL_BIN" "$ICON_TMP/AppIcon.icon" \
            --compile "$ICON_TMP/catalog" \
            --app-icon AppIcon \
            --platform macosx \
            --target-device mac \
            --minimum-deployment-target 14.0 \
            --enable-on-demand-resources NO \
            --output-partial-info-plist "$ICON_TMP/partial-info.plist" \
            >"$ICON_TMP/actool.log" 2>&1 && [[ -s "$ICON_TMP/catalog/Assets.car" ]]; then
        mv "$ICON_TMP/catalog/Assets.car" build/Assets.car
    else
        ADAPTIVE_SKIP="actool could not compile the catalog"
    fi
fi
if [[ -n "$ADAPTIVE_SKIP" ]]; then
    cp "$ICON_TMP/actool.log" build/actool-failure.log 2>/dev/null || true
    echo "  adaptive icon skipped: $ADAPTIVE_SKIP (Dock falls back to AppIcon.icns)"
fi
echo "▸ Assembling and signing bundle…"
STAGE_TMP="$(mktemp -d)"
STAGE="$STAGE_TMP/$APP_NAME.app"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources" \
    "$STAGE/Contents/Library/LaunchDaemons" "$STAGE/Contents/Library/LaunchServices"
cp "build/$EXECUTABLE" "$STAGE/Contents/MacOS/$EXECUTABLE"
cp "build/$FAN_HELPER_ID" "$STAGE/Contents/Library/LaunchServices/$FAN_HELPER_ID"
mkdir -p "$STAGE/Contents/Frameworks"
cp "build/$NOW_PLAYING_ADAPTER" "$STAGE/Contents/Frameworks/$NOW_PLAYING_ADAPTER"
cp Resources/now-playing.pl "$STAGE/Contents/Resources/now-playing.pl"
cp Resources/agent-prices.json "$STAGE/Contents/Resources/agent-prices.json"
cp Resources/com.elhassanemhd.Nook.fan-control.plist \
    "$STAGE/Contents/Library/LaunchDaemons/$FAN_HELPER_ID.plist"
cp Resources/Info.plist "$STAGE/Contents/Info.plist"
FINDER_EXTENSION="$STAGE/Contents/PlugIns/NookFinderNewFile.appex"
if (( FINDER_NEW_FILE_READY )); then
mkdir -p "$FINDER_EXTENSION/Contents/MacOS" "$FINDER_EXTENSION/Contents/Resources"
cp build/NookFinderNewFile "$FINDER_EXTENSION/Contents/MacOS/"
cp Resources/FinderNewFileExtension/Info.plist "$FINDER_EXTENSION/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $APP_BUNDLE_ID.finder-new-file" "$FINDER_EXTENSION/Contents/Info.plist"
for lproj in Resources/FinderNewFileExtension/*.lproj(N); do
    cp -R "$lproj" "$FINDER_EXTENSION/Contents/Resources/"
done
cp -R Resources/FinderNewFileTemplates "$STAGE/Contents/Resources/"
fi
cp CHANGELOG.md "$STAGE/Contents/Resources/CHANGELOG.md"
for lproj in Resources/*.lproj(N); do
    cp -R "$lproj" "$STAGE/Contents/Resources/"
done
if (( DEV )); then
    # A distinct identity so the Developer build installs and runs next to the
    # official app, with its own permissions, preferences and login item.
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $APP_BUNDLE_ID" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleURLTypes:0:CFBundleURLName $APP_BUNDLE_ID.finder-new-file" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleURLTypes:0:CFBundleURLSchemes:0 nook-dev-new-file" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleName $APP_NAME" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $APP_NAME" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $EXECUTABLE" "$STAGE/Contents/Info.plist"
    FAN_PLIST="$STAGE/Contents/Library/LaunchDaemons/$FAN_HELPER_ID.plist"
    /usr/libexec/PlistBuddy -c "Set :Label $FAN_HELPER_ID" "$FAN_PLIST"
    /usr/libexec/PlistBuddy -c "Set :BundleProgram Contents/Library/LaunchServices/$FAN_HELPER_ID" "$FAN_PLIST"
    /usr/libexec/PlistBuddy -c "Delete :MachServices:com.elhassanemhd.Nook.fan-control" "$FAN_PLIST"
    /usr/libexec/PlistBuddy -c "Add :MachServices:$FAN_HELPER_ID bool true" "$FAN_PLIST"
    # Stamp the source commit + build time so the running dev app shows (in About)
    # exactly which code it was compiled from. Lets you verify it matches HEAD before
    # testing, instead of unknowingly running a stale build. Dev-only; never shipped.
    SHA="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
    [[ -n "$(git status --porcelain 2>/dev/null)" ]] && SHA="$SHA-dirty"
    /usr/libexec/PlistBuddy -c "Add :NookBuildCommit string '$SHA · $(date '+%Y-%m-%d %H:%M')'" "$STAGE/Contents/Info.plist"
    echo "  stamped dev build: $SHA"
fi
FAN_HELPER_VERSION="$(
    export LC_ALL=C
    /usr/bin/shasum -a 256 \
        "$STAGE/Contents/Library/LaunchServices/$FAN_HELPER_ID" \
        "$STAGE/Contents/Library/LaunchDaemons/$FAN_HELPER_ID.plist" \
        | /usr/bin/awk '{print $1}' | /usr/bin/shasum -a 256 \
        | /usr/bin/awk '{print $1}'
)"
/usr/libexec/PlistBuddy -c "Add :NookFanControlHelperVersion string '$FAN_HELPER_VERSION'" \
    "$STAGE/Contents/Info.plist"
printf 'APPL????' > "$STAGE/Contents/PkgInfo"
cp build/AppIcon.icns "$STAGE/Contents/Resources/AppIcon.icns"
cp Sources/RecorderGIFCodec/vendor/cgif/LICENSE "$STAGE/Contents/Resources/cgif-LICENSE.txt"
cp build/MenuBarIcon.png build/MenuBarIcon@2x.png build/BrandMark.png "$STAGE/Contents/Resources/"
if [[ -f build/Assets.car ]]; then
    cp build/Assets.car "$STAGE/Contents/Resources/Assets.car"
fi
if [[ -d Resources/Gifs ]]; then
    mkdir -p "$STAGE/Contents/Resources/Gifs"
    cp Resources/Gifs/*.gif "$STAGE/Contents/Resources/Gifs/"
fi
if ! cmp -s Resources/Gifs/highlights-notch.gif "$STAGE/Contents/Resources/Gifs/highlights-notch.gif"; then
    echo "Dynamic Island tour GIF is missing or differs from the bundled copy" >&2
    exit 1
fi
if [[ -d Resources/Images ]]; then
    mkdir -p "$STAGE/Contents/Resources/Images"
    cp Resources/Images/* "$STAGE/Contents/Resources/Images/"
fi
xattr -c -r "$STAGE" 2>/dev/null || true

# Signing, in order of preference:
#   1. Developer ID Application — the real, Apple-issued identity used for
#      notarized releases. Signed with the hardened runtime (required for
#      notarization), the app's entitlements and a secure timestamp. Gives a
#      stable, team-based designated requirement, so permissions persist across
#      updates AND Gatekeeper shows no "unverified developer" warning.
#   2. "Nook Signing" — the legacy stable self-signed identity, kept
#      as a fallback so contributors without a Developer ID still get a constant
#      designated requirement across their local builds.
#   3. Ad-hoc — fresh clone with no identity at all.
DEVID="$(developer_id_identity)"
# Both builds use the same read-only domain for menu presentation; only
# the bundle identifier differs. File requests are authenticated separately.
cp "$ENTITLEMENTS" "$STAGE/Contents/Resources/Signing.entitlements"
FINDER_MENU_ENTITLEMENTS="$FINDER_EXTENSION/Contents/Resources/Signing.entitlements"
if (( FINDER_NEW_FILE_READY )); then
cp Resources/FinderNewFileExtension/Entitlements.plist "$FINDER_MENU_ENTITLEMENTS"
/usr/libexec/PlistBuddy -c 'Add :com.apple.security.temporary-exception.shared-preference.read-only array' "$FINDER_MENU_ENTITLEMENTS"
/usr/libexec/PlistBuddy -c "Add :com.apple.security.temporary-exception.shared-preference.read-only:0 string $APP_BUNDLE_ID.finder-new-file-menu" "$FINDER_MENU_ENTITLEMENTS"
fi
codesign_app() {
    local target="$1"
    if [[ -n "$DEVID" ]]; then
        sign_finder_new_file_extension "$target" "$DEVID" 1
        codesign_with_timestamp_retry --force --strip-disallowed-xattrs --options runtime --timestamp \
            --entitlements "$target/Contents/Resources/Signing.entitlements" --sign "$DEVID" "$target"
    elif legacy_identity_installed; then
        sign_finder_new_file_extension "$target" "$LEGACY_IDENTITY"
        codesign --force --strip-disallowed-xattrs --sign "$LEGACY_IDENTITY" "$target"
    else
        sign_finder_new_file_extension "$target" -
        codesign --force --strip-disallowed-xattrs --sign - \
            --requirements "=designated => identifier \"$APP_BUNDLE_ID\"" "$target"
    fi
}

codesign_fan_helper() {
    local target="$1"
    if [[ -n "$DEVID" ]]; then
        codesign_with_timestamp_retry --force --strip-disallowed-xattrs --options runtime --timestamp \
            --identifier "$FAN_HELPER_ID" --sign "$DEVID" "$target"
    elif legacy_identity_installed; then
        codesign --force --strip-disallowed-xattrs --identifier "$FAN_HELPER_ID" \
            --sign "$LEGACY_IDENTITY" "$target"
    else
        codesign --force --strip-disallowed-xattrs --identifier "$FAN_HELPER_ID" --sign - "$target"
    fi
}

codesign_now_playing_adapter() {
    local target="$1"
    if [[ -n "$DEVID" ]]; then
        codesign_with_timestamp_retry --force --strip-disallowed-xattrs --options runtime --timestamp \
            --identifier "$NOW_PLAYING_ADAPTER_ID" --sign "$DEVID" "$target"
    elif legacy_identity_installed; then
        codesign --force --strip-disallowed-xattrs --identifier "$NOW_PLAYING_ADAPTER_ID" \
            --sign "$LEGACY_IDENTITY" "$target"
    else
        codesign --force --strip-disallowed-xattrs --identifier "$NOW_PLAYING_ADAPTER_ID" --sign - "$target"
    fi
}

sign_bundle() {
    local bundle="$1"
    local executable="$bundle/Contents/MacOS/$EXECUTABLE"
    local helper="$bundle/Contents/Library/LaunchServices/$FAN_HELPER_ID"
    local adapter="$bundle/Contents/Frameworks/$NOW_PLAYING_ADAPTER"

    if [[ -n "$DEVID" ]]; then
        echo "  signing with Developer ID (hardened runtime): $DEVID"
    elif legacy_identity_installed; then
        echo "  signing with legacy self-signed identity: $LEGACY_IDENTITY"
    else
        echo "  signing ad-hoc (no identity installed — run Tools/setup-signing.sh)"
    fi
    [[ -f "$helper" ]] && codesign_fan_helper "$helper"
    [[ -f "$adapter" ]] && codesign_now_playing_adapter "$adapter"
    codesign_app "$bundle"

    # If local filesystem metadata invalidates the first signature, sign once
    # more. The installed Developer bundle is signed again after the final copy.
    if ! codesign --verify --deep --strict "$bundle" >/dev/null 2>&1; then
        echo "  re-signing after filesystem metadata settled"
        xattr -c -r "$bundle" 2>/dev/null || true
        [[ -f "$helper" ]] && codesign_fan_helper "$helper"
        [[ -f "$adapter" ]] && codesign_now_playing_adapter "$adapter"
        codesign_app "$bundle"
    fi
    [[ -f "$executable" ]] && codesign --verify --strict "$executable"
    [[ -f "$helper" ]] && codesign --verify --strict "$helper"
    [[ -f "$adapter" ]] && codesign --verify --strict "$adapter"
    codesign --verify --deep --strict "$bundle"
}

sign_installed_bundle() {
    local bundle="$1"
    wait_for_install_metadata "$bundle"
    sign_bundle "$bundle"
}

sign_bundle "$STAGE"

process_is_running() {
    local proc="$1"
    if (( ${#proc} > 15 )); then
        pgrep -f "/Contents/MacOS/$proc" >/dev/null 2>&1
    else
        pgrep -x "$proc" >/dev/null 2>&1
    fi
}

stop_process() {
    local proc="$1"
    if (( ${#proc} > 15 )); then
        pkill -f "/Contents/MacOS/$proc" 2>/dev/null || true
    else
        pkill -x "$proc" 2>/dev/null || true
    fi
    for _ in {1..50}; do
        if ! process_is_running "$proc"; then
            return 0
        fi
        sleep 0.1
    done
    echo "✗ $proc is still running — quit it and retry" >&2
    return 1
}

wait_for_install_metadata() {
    local bundle="$1"
    local missing
    for _ in {1..50}; do
        missing=0
        while IFS= read -r file; do
            if ! xattr -p com.apple.provenance "$file" >/dev/null 2>&1; then
                missing=1
                break
            fi
        done < <(find "$bundle/Contents" -type f ! -path "*/_CodeSignature/*")
        if (( missing == 0 )); then
            return 0
        fi
        sleep 0.1
    done
}

# Installed development builds only need the copy in /Applications. Retaining
# another app in each checkout pollutes application search with stale builds.
if (( DEV )); then
    for old_bundle in "build/stage/$APP_NAME.app" "build/stage.noindex/$APP_NAME.app"; do
        if [[ -d "$old_bundle" ]]; then
            /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
                -u "$PWD/$old_bundle" >/dev/null 2>&1 || true
            rm -rf "$old_bundle"
        fi
    done
fi

if (( !DEV || !INSTALL )); then
    STAGE_DIRECTORY="build/stage"
    (( DEV )) && STAGE_DIRECTORY="build/stage.noindex"
    mkdir -p "$STAGE_DIRECTORY"
    BUILD_STAGE="$STAGE_DIRECTORY/$APP_NAME.app"
    rm -rf "$BUILD_STAGE"
    ditto --noextattr --noqtn "$STAGE" "$BUILD_STAGE"
    xattr -c -r "$BUILD_STAGE" 2>/dev/null || true
    if ! codesign --verify --deep --strict "$BUILD_STAGE" >/dev/null 2>&1; then
        if xattr -lr "$BUILD_STAGE" 2>/dev/null | grep -Eq 'com\.apple\.(FinderInfo|ResourceFork|provenance|fileprovider)'; then
            echo "  staging copy has local filesystem metadata; temp bundle was verified"
        else
            codesign --verify --deep --strict "$BUILD_STAGE"
        fi
    fi
    echo "✓ Bundle ready: $BUILD_STAGE"
fi

if (( INSTALL )); then
    echo "▸ Installing into /Applications…"
    stop_process "$EXECUTABLE"
    INSTALL_DEST="/Applications/$APP_NAME.app"
    rm -rf "$INSTALL_DEST"
    ditto --noextattr --noqtn "$STAGE" "$INSTALL_DEST"
    sign_installed_bundle "$INSTALL_DEST"
    echo "✓ Installed: $INSTALL_DEST"
fi
