// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import SwiftUI

/// A color as three fractions from 0 to 1, kept free of SwiftUI so the
/// palette and its contrast can be checked in tests.
struct NotchRGB: Equatable {
    let red: Double, green: Double, blue: Double

    init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red; self.green = green; self.blue = blue
    }

    init(hex: UInt32) {
        self.init(Double(hex >> 16) / 255, Double((hex >> 8) & 255) / 255, Double(hex & 255) / 255)
    }

    /// Relative luminance, as WCAG defines it.
    var luminance: Double {
        func channel(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    /// The WCAG contrast ratio, from 1 to 21.
    static func contrast(_ a: NotchRGB, _ b: NotchRGB) -> Double {
        let (hi, lo) = (max(a.luminance, b.luminance), min(a.luminance, b.luminance))
        return (hi + 0.05) / (lo + 0.05)
    }
}

/// How the island looks. The collapsed bar and the camera strip stay black in
/// every style so the island always meets the housing; the style colors the
/// open island below the strip and the icons on the bar.
enum NotchStyle: String, CaseIterable, Identifiable {
    case dark, light, blossom, glass

    var id: String { rawValue }

    static let fallback: NotchStyle = .dark

    static func sanitized(_ raw: String?) -> NotchStyle {
        raw.flatMap(NotchStyle.init(rawValue:)) ?? fallback
    }

    /// Dark text on a pale island.
    var isLight: Bool { self == .light || self == .blossom }

    /// Whether the open island is painted in `surface` rather than left to
    /// its black or its glass.
    var paintsSurface: Bool { isLight }

    /// Whether the open island turns to glass.
    var usesGlass: Bool { self == .glass }

    /// The black laid evenly over Glass's open island below the camera strip,
    /// light enough for the desktop to show through and dark enough for
    /// white text. Other styles keep the island's own dark glass gradient.
    var glassDimming: Double? { self == .glass ? 0.38 : nil }

    var strip: NotchRGB { NotchRGB(0, 0, 0) }

    var barAccent: NotchRGB {
        switch self {
        case .dark, .light: return NotchRGB(1, 1, 1)
        case .blossom: return NotchRGB(hex: 0xFFACD0)
        case .glass: return NotchRGB(hex: 0xD6ECFF)
        }
    }

    var surface: NotchRGB {
        switch self {
        case .dark, .glass: return NotchRGB(0, 0, 0)
        case .light: return NotchRGB(hex: 0xF7F7F9)
        case .blossom: return NotchRGB(hex: 0xFFC7DF)
        }
    }

    var ink: NotchRGB {
        switch self {
        case .dark, .glass: return NotchRGB(1, 1, 1)
        case .light: return NotchRGB(hex: 0x1C1C1F)
        case .blossom: return NotchRGB(hex: 0x4A1530)
        }
    }

    var accent: NotchRGB {
        switch self {
        case .dark: return NotchRGB(hex: 0x7CA8FF)
        case .light: return NotchRGB(hex: 0x2F5BEA)
        case .blossom: return NotchRGB(hex: 0x9A1F5A)
        case .glass: return NotchRGB(hex: 0xB4DBFF)
        }
    }

    /// The SF Symbol on the style's button in Settings.
    var symbol: String {
        switch self {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        case .blossom: return "camera.macro"
        case .glass: return "drop.fill"
        }
    }

    static func current(in defaults: UserDefaults = .standard) -> NotchStyle {
        sanitized(defaults.string(forKey: DefaultsKey.notchStyle))
    }
}

extension Color {
    init(notch rgb: NotchRGB) { self.init(red: rgb.red, green: rgb.green, blue: rgb.blue) }

    /// Text on a pill filled with the primary color: black on the white pill
    /// of a dark island, white on the dark pill of a pale one.
    static let notchInverse = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .aqua ? .white : .black
    })
}
