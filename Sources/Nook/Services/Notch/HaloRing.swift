// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import CoreGraphics
import Foundation

/// Where things sit on the Halo ring. Items start at the top and step
/// clockwise; each one owns the slice of the ring centered on it.
struct HaloRingGeometry {
    let count: Int
    /// The orbit the item orbs sit on.
    let radius: CGFloat
    /// Pointing closer to the center than this selects nothing, so a ring that
    /// opens under the pointer starts with no choice made.
    let deadZone: CGFloat
    /// Pointing farther out than this selects nothing either.
    let reach: CGFloat

    /// Degrees of ring each item owns.
    var sweep: Double { count > 0 ? 360 / Double(count) : 0 }

    /// The item an offset from the center points at, in AppKit axes (y up).
    func index(at offset: CGVector) -> Int? {
        guard count > 0 else { return nil }
        let distance = hypot(offset.dx, offset.dy)
        guard distance >= deadZone, distance <= reach else { return nil }
        var degrees = atan2(Double(offset.dx), Double(offset.dy)) * 180 / .pi
        if degrees < 0 { degrees += 360 }
        return Int((degrees / sweep).rounded()) % count
    }

    /// Degrees clockwise from the top.
    func angle(of index: Int) -> Double { sweep * Double(index) }

    /// The item's center relative to the ring's center, in view axes (y down).
    func position(of index: Int) -> CGPoint {
        let radians = angle(of: index) * .pi / 180
        return CGPoint(x: radius * CGFloat(sin(radians)), y: -radius * CGFloat(cos(radians)))
    }
}

/// A quick press leaves the ring open to click; a held press picks the item
/// under the pointer when the keys come up.
enum HaloPress {
    static let tapLimit: TimeInterval = 0.3

    static func isTap(_ held: TimeInterval) -> Bool { held < tapLimit }
}

enum HaloSupport {
    static let maximumItems = 8

    /// The island pages on the ring, by raw value: the saved choice in order,
    /// without repeats or pages the island no longer shows. Nothing saved, or
    /// nothing usable, means the defaults, and failing those the island's own
    /// first pages, so the ring is never empty while the island has a page.
    static func pick(stored: String?, available: [String], defaults: [String]) -> [String] {
        let allowed = Set(available)
        func usable(_ values: [String]) -> [String] {
            var seen = Set<String>()
            return Array(values.filter { allowed.contains($0) && seen.insert($0).inserted }.prefix(maximumItems))
        }
        if let stored {
            let saved = usable(stored.split(separator: ",").map(String.init))
            if !saved.isEmpty { return saved }
        }
        let fallback = usable(defaults)
        return fallback.isEmpty ? Array(available.prefix(maximumItems)) : fallback
    }
}
