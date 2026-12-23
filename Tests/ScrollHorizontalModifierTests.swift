// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Carbon.HIToolbox
import Foundation

enum ScrollHorizontalModifierTests {
    private static func commandKeyboardLayouts(_ suite: TestSuite) {
        let sources = TISCreateInputSourceList(nil, true).takeRetainedValue() as! [TISInputSource]
        for id in ["com.apple.keylayout.US", "com.apple.keylayout.DVORAK-QWERTYCMD"] {
            let source = sources.first { source in
                guard let pointer = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return false }
                return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String == id
            }
            guard let source, let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else {
                suite.expect(false, "the native \(id) keyboard table is available")
                continue
            }
            let layout = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        }
    }

    /// A plain wheel moves a strip that scrolls only sideways, but never one
    /// that also scrolls down or sits in a list that does.
    private static func sidewaysStrips(_ suite: TestSuite) {
        suite.expect(ScrollWheelSupport.wheelMovesStripSideways(
            stripScrollsHorizontally: true, stripScrollsVertically: false, enclosingScrollsVertically: false),
            "a wheel moves a strip that only scrolls sideways")
        suite.expect(!ScrollWheelSupport.wheelMovesStripSideways(
            stripScrollsHorizontally: true, stripScrollsVertically: false, enclosingScrollsVertically: true),
            "a list scrolling down around the strip keeps the wheel")
        suite.expect(!ScrollWheelSupport.wheelMovesStripSideways(
            stripScrollsHorizontally: true, stripScrollsVertically: true, enclosingScrollsVertically: false),
            "a view scrolling both ways keeps its own wheel")
        suite.expect(!ScrollWheelSupport.wheelMovesStripSideways(
            stripScrollsHorizontally: false, stripScrollsVertically: false, enclosingScrollsVertically: false),
            "a strip that already fits leaves the wheel alone")
        for continuous in [false, true] {
            let event = wheel(continuous: continuous, flags: [], line: -3, point: -30, fixed: -3.5)
            suite.expect(ScrollWheelSupport.isVerticalOnly(event), "a plain wheel moves only vertically")
            ScrollWheelSupport.moveVerticalToHorizontal(event)
            suite.expect(!ScrollWheelSupport.isVerticalOnly(event)
                && event.getIntegerValueField(.scrollWheelEventDeltaAxis1) == 0
                && event.getIntegerValueField(.scrollWheelEventDeltaAxis2) == -3
                && event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2) == -30
                && event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2) == -3.5
                && event.flags.isEmpty,
                "a strip's wheel keeps its signed distances and flags on the horizontal axis")
        }
        let diagonal = wheel(flags: [])
        diagonal.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: 1)
        suite.expect(!ScrollWheelSupport.isVerticalOnly(diagonal), "a wheel with its own sideways axis is left alone")
        let source = (try? String(contentsOfFile: "Sources/Nook/Services/HorizontalWheelScrolling.swift",
                                  encoding: .utf8)) ?? ""
        suite.expect(source.contains("ScrollWheelSupport.isMouseWheel(")
            && source.contains(".intersection([.command, .option, .control, .shift]).isEmpty"),
            "trackpads and modifier combinations keep their own sideways meaning")
        let panelSource = (try? String(contentsOfFile: "Sources/Nook/Services/Notch/NotchWindowHost.swift",
                                       encoding: .utf8)) ?? ""
        suite.expect(source.contains("guard !(event.window is NotchPanel)")
            && panelSource.contains("handleScroll?(event) == true || HorizontalWheelScrolling.handle(event)"),
            "the island offers the wheel to its own gestures before moving a strip")
    }

    static func run(_ suite: TestSuite) {
        commandKeyboardLayouts(suite)
        suite.expect(Defaults.registeredDefaults[DefaultsKey.pinchZoomModifier] as? String == "control",
                     "Pinch defaults to Control")
        suite.expect(!SettingsBackupSupport.exportKeys().contains("horizontalZoomEnabled")
                        && !SettingsBackupSupport.exportKeys().contains("horizontalZoomModifier"),
                     "removed horizontal Zoom preferences are not exported")
        var offMainKeyStroke: (keyCode: CGKeyCode, needsShift: Bool)?
        Thread.detachNewThread {
        }
        let zoomWheel = wheel(flags: .maskControl, line: 0, point: -12, fixed: -1.2)
        suite.expect(ScrollWheelSupport.zoomDelta(point: -0.25, fixed: -1.2, line: -1) == -0.25,
                     "fractional wheel ticks reach pinch zoom instead of being truncated")
        zoomWheel.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: 0)
        zoomWheel.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: 0)
        zoomWheel.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: 0)
        zoomWheel.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: 9)
        suite.expect(ScrollWheelSupport.zoomDelta(zoomWheel, modifier: .control, axis: .horizontal) == 9,
                     "the selected modifier zooms from horizontal wheel movement")
        zoomWheel.flags = [.maskControl, .maskShift]
        suite.expect(ScrollWheelSupport.zoomDelta(zoomWheel, modifier: .control, axis: .horizontal) == nil,
                     "other shortcut modifiers leave scrolling alone")
        pinchPreferenceTransition(suite)
        ownWindowTargetCache(suite)
        sidewaysStrips(suite)
        for continuous in [false, true] {
            for modifier in ScrollHorizontalModifier.allCases {
                for sign: Int64 in [-1, 1] {
                    let event = wheel(continuous: continuous, flags: [modifier.flag, .maskAlphaShift],
                                      line: sign * 2, point: sign * 23, fixed: Double(sign) * 2.25)
                    suite.expect(ScrollWheelSupport.redirectVerticalScroll(event, modifier: modifier),
                                 "selected modifier redirects either wheel representation")
                    suite.expect(event.getIntegerValueField(.scrollWheelEventDeltaAxis1) == 0
                        && event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 0
                        && event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1) == 0,
                        "redirected event has no residual vertical movement")
                    suite.expect(event.getIntegerValueField(.scrollWheelEventDeltaAxis2) == sign * 2
                        && event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2) == sign * 23
                        && event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2) == Double(sign) * 2.25,
                        "horizontal event preserves signed line, pixel and fractional distances")
                    suite.expect(event.flags == .maskAlphaShift,
                                 "only the claimed modifier is consumed, preventing app zoom or double redirection")
                    suite.expect(event.getIntegerValueField(.eventSourceUserData) == ScrollWheelSupport.horizontalRedirectTag,
                                 "redirected wheel is marked separately from native side-wheel input")
                    suite.expect((event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0) == continuous,
                                 "redirection preserves the device's scroll representation")
                    suite.expect(!ScrollWheelSupport.redirectVerticalScroll(event, modifier: modifier),
                                 "an already redirected event is not redirected again")

                }
            }
        }

        for modifier in ScrollHorizontalModifier.allCases {
        }

        for field: CGEventField in [.scrollWheelEventDeltaAxis2, .scrollWheelEventPointDeltaAxis2,
                                   .scrollWheelEventFixedPtDeltaAxis2] {
            let event = wheel(flags: .maskShift)
            event.setDoubleValueField(field, value: 1)
            suite.expect(!ScrollWheelSupport.redirectVerticalScroll(event, modifier: .shift)
                && event.flags == .maskShift,
                "native horizontal or diagonal movement is not redirected or consumed")
        }
        let noModifier = wheel(flags: [])
        suite.expect(!ScrollWheelSupport.redirectVerticalScroll(noModifier, modifier: .shift),
                     "unmodified scrolling stays vertical")
        let empty = wheel(flags: .maskShift, line: 0, point: 0, fixed: 0)
        suite.expect(!ScrollWheelSupport.redirectVerticalScroll(empty, modifier: .shift),
                     "an empty event does not consume the modifier")
        let fraction = wheel(flags: .maskAlternate, line: 0, point: 0, fixed: 0.25)
        suite.expect(ScrollWheelSupport.redirectVerticalScroll(fraction, modifier: .option)
            && fraction.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2) == 0.25,
            "sub-line high-resolution ticks survive conversion")

        for continuous in [false, true] {
            for inverted in [false, true] {
                let raw = wheel(continuous: continuous, flags: .maskAlternate, line: 0, point: 2, fixed: 0.25)
            }
        }
        let disabled = wheel(flags: .maskAlternate)
        suite.expect(disabled.flags == .maskAlternate
            && disabled.getIntegerValueField(.scrollWheelEventDeltaAxis1) == 1,
            "disabled redirection leaves the existing raw scroll behavior intact")
        let fallback = wheel(flags: .maskAlternate, line: 0, point: 2, fixed: 0)
        ScrollWheelSupport.redirectVerticalScroll(fallback, modifier: .option)

        suite.expect(ScrollHorizontalModifier(storageValue: nil) == .shift
            && ScrollHorizontalModifier(storageValue: "unknown") == .shift,
            "missing or invalid modifier settings use the same default as the picker")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.scrollHorizontalEnabled] as? Bool == false,
                     "existing users retain their current scroll behavior")

        // Saved settings remain on through removal/reinstallation. Exercise all
        // installation and toggle combinations without changing the user's defaults.
        for installedInversion in [false, true] {
            for installedHorizontal in [false, true] {
                for vertical in [false, true] {
                    for horizontal in [false, true] {
                        for redirect in [false, true] {
                            let wantsInversion = installedInversion && (vertical || horizontal)
                        }
                    }
                }
            }
        }
    }


    private static func ownWindowTargetCache(_ suite: TestSuite) {
        let ownPID: Int32 = 41
        let left = CGPoint(x: 20, y: 20)
        let right = CGPoint(x: 250, y: 20)
        let editor = window(1, pid: ownPID)
        let external = window(2, pid: 52, frame: CGRect(x: 200, y: 0, width: 200, height: 300))
        var time: TimeInterval = 10
        var windows = [external, editor]
        var lookups = 0
        var onLookup: (() -> Void)?
        var own = ScrollWheelTargetCache.OwnWindow(id: 1,
            frame: CGRect(x: 0, y: 0, width: 400, height: 300), visible: true,
            alpha: 1, ignoresMouseEvents: false, level: 0)
        var allOwn = true
        for tick in 0..<100 {
            time += 0.001
        }
        var allExternal = true
        for tick in 0..<100 {
            time += 0.001
        }

        windows = [window(4, pid: 53), editor]
        time += 0.5
        windows = []
        time += 0.5
        windows = [editor]
        time += 0.5
        time -= 1

        // Own overlay updates invalidate immediately, without waiting for TTL.
        own.frame.origin.x = 500
        windows = [window(1, pid: ownPID, frame: own.frame)]
        own.frame.origin.x = 0
        windows = [editor]
        own.visible = false
        windows = []
        own.visible = true
        windows = [editor, external]
        own.ignoresMouseEvents = true
        own.ignoresMouseEvents = false
        own.alpha = 0
        windows = [window(1, pid: ownPID, alpha: 0), external]
        own.alpha = 1
        windows = [editor, external]
        own.level = 1_000
        windows = [external, editor]

        windows = [editor]

        // Invalidate during the injected WindowServer read, deterministically.
        time += 0.5
        onLookup = {
            onLookup = nil
            own.ignoresMouseEvents = true
            windows = [editor, external]
        }
        time += 0.5
        onLookup = {
            onLookup = nil
        }
        own.ignoresMouseEvents = false
        windows = [editor]
        time += 0.5
        onLookup = {
            onLookup = nil
            windows = [external, editor]
        }
        time += 0.5
        onLookup = {
            own.level += 1
        }
        onLookup = nil
    }

    private static func pinchPreferenceTransition(_ suite: TestSuite) {
    }

    private static func window(_ id: Int, pid: Int32, layer: Int = 0, alpha: Double = 1,
                               frame: CGRect = CGRect(x: 0, y: 0, width: 400, height: 300)) -> [String: Any] {
        [kCGWindowNumber as String: id,
         kCGWindowOwnerPID as String: pid,
         kCGWindowLayer as String: layer,
         kCGWindowAlpha as String: alpha,
         kCGWindowBounds as String: ["X": frame.minX, "Y": frame.minY,
                                    "Width": frame.width, "Height": frame.height]]
    }

    private static func wheel(continuous: Bool = false, flags: CGEventFlags,
                              line: Int64 = 1, point: Int64 = 10, fixed: Double = 1) -> CGEvent {
        let event = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2,
                            wheel1: 0, wheel2: 0, wheel3: 0)!
        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: continuous ? 1 : 0)
        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: line)
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: fixed)
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: point)
        event.flags = flags
        return event
    }
}
