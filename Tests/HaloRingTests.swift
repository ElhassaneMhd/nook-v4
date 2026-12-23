// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import CoreGraphics
import Foundation

enum HaloRingTests {
    static func run(_ suite: TestSuite) {
        let ring = HaloRingGeometry(count: 8, radius: 96, deadZone: 34, reach: 190)

        suite.expect(ring.index(at: CGVector(dx: 0, dy: 60)) == 0, "pointing up selects the top item")
        suite.expect(ring.index(at: CGVector(dx: 60, dy: 0)) == 2, "pointing right selects the item a quarter turn clockwise")
        suite.expect(ring.index(at: CGVector(dx: 0, dy: -60)) == 4, "pointing down selects the bottom item")
        suite.expect(ring.index(at: CGVector(dx: -60, dy: 0)) == 6, "pointing left selects the item three quarters round")
        suite.expect(ring.index(at: CGVector(dx: 45, dy: 45)) == 1, "the up-right diagonal selects the second item")
        suite.expect(ring.index(at: CGVector(dx: -45, dy: 45)) == 7, "the up-left diagonal selects the last item")

        let just = { (degrees: Double) -> CGVector in
            let r = degrees * .pi / 180
            return CGVector(dx: 80 * sin(r), dy: 80 * cos(r))
        }
        suite.expect(ring.index(at: just(22)) == 0 && ring.index(at: just(23)) == 1,
                     "each item owns the half step on either side of it")
        suite.expect(ring.index(at: just(-22)) == 0 && ring.index(at: just(-23)) == 7,
                     "the top item also owns the half step counterclockwise of it")

        suite.expect(ring.index(at: CGVector(dx: 0, dy: 20)) == nil, "the dead zone around the center selects nothing")
        suite.expect(ring.index(at: CGVector(dx: 0, dy: 34)) == 0, "the dead zone ends at its radius")
        suite.expect(ring.index(at: CGVector(dx: 0, dy: 191)) == nil, "pointing past the reach selects nothing")
        suite.expect(HaloRingGeometry(count: 0, radius: 96, deadZone: 34, reach: 190)
                        .index(at: CGVector(dx: 0, dy: 60)) == nil, "an empty ring selects nothing")
        suite.expect(HaloRingGeometry(count: 1, radius: 96, deadZone: 34, reach: 190)
                        .index(at: CGVector(dx: 0, dy: -60)) == 0, "a single item owns the whole ring")

        let five = HaloRingGeometry(count: 5, radius: 96, deadZone: 34, reach: 190)
        suite.expect(five.index(at: CGVector(dx: 60, dy: 20)) == 1 && five.index(at: CGVector(dx: -60, dy: 20)) == 4,
                     "five items split the ring into equal fifths")

        let top = ring.position(of: 0), right = ring.position(of: 2), bottom = ring.position(of: 4)
        suite.expectClose(top.x, 0, "the top item sits on the vertical axis", tol: 0.001)
        suite.expectClose(top.y, -96, "the top item sits one radius above the center in view space", tol: 0.001)
        suite.expectClose(right.x, 96, "the third item sits one radius right of the center", tol: 0.001)
        suite.expectClose(right.y, 0, "the third item sits on the horizontal axis", tol: 0.001)
        suite.expectClose(bottom.y, 96, "the fifth item sits one radius below the center in view space", tol: 0.001)
        suite.expectClose(ring.angle(of: 3), 135, "items step clockwise from the top in degrees")
        suite.expectClose(ring.sweep, 45, "eight items each own an eighth of the ring")

        suite.expect(HaloPress.isTap(0.12) && !HaloPress.isTap(0.45),
                     "a quick press keeps the ring open and a held press selects on release")

        let available = ["controls", "music", "clipboard", "files", "timer", "calendar", "scratchpad",
                         "agents", "captures", "camera", "downloads"]
        let defaults = ["music", "clipboard", "files", "timer", "calendar", "scratchpad", "agents", "captures"]
        suite.expect(HaloSupport.pick(stored: nil, available: available, defaults: defaults) == defaults,
                     "with nothing saved the ring shows the default pages")
        suite.expect(HaloSupport.pick(stored: nil, available: ["timer", "music"], defaults: defaults) == ["music", "timer"],
                     "default pages that the island hides are left off the ring")
        suite.expect(HaloSupport.pick(stored: "timer,music,timer,ghost", available: available, defaults: defaults)
                        == ["timer", "music"],
                     "saved pages keep their order, drop repeats and drop pages that no longer exist")
        suite.expect(HaloSupport.pick(stored: available.joined(separator: ","), available: available, defaults: defaults).count
                        == HaloSupport.maximumItems,
                     "the ring holds at most eight pages")
        suite.expect(HaloSupport.pick(stored: "ghost", available: available, defaults: defaults) == defaults,
                     "a saved list with no usable page falls back to the defaults")
        suite.expect(HaloSupport.pick(stored: "", available: ["controls", "camera"], defaults: defaults) == ["controls", "camera"],
                     "when no default page is available the ring shows the island's own pages")
    }
}
