// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// How an app list names a program: its bundle identifier, or the path of a
/// program that has none. Kept from Nook's mouse exceptions.
enum MouseAppExceptionSupport {
    static func windows(from descriptions: [[String: Any]]) -> [Window] {
        descriptions.compactMap { info in
            guard let raw = info[kCGWindowBounds as String] as? [String: Any],
                  let x = (raw["X"] as? NSNumber)?.doubleValue,
                  let y = (raw["Y"] as? NSNumber)?.doubleValue,
                  let width = (raw["Width"] as? NSNumber)?.doubleValue,
                  let height = (raw["Height"] as? NSNumber)?.doubleValue,
                  let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue,
                  let pid = (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value
            else { return nil }
            return Window(frame: CGRect(x: x, y: y, width: width, height: height),
                          layer: layer,
                          alpha: (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1,
                          processID: pid,
                          number: (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value ?? 0)
        }
    }

    /// One on-screen window, reduced to what the decision needs.
    struct Window: Equatable {
        let frame: CGRect
        let layer: Int
        let alpha: Double
        let processID: Int32
        let number: CGWindowID

        init(frame: CGRect, layer: Int, alpha: Double = 1, processID: Int32, number: CGWindowID = 0) {
            self.frame = frame
            self.layer = layer
            self.alpha = alpha
            self.processID = processID
            self.number = number
        }
    }


    /// A program that is not packaged as an app can have no bundle identifier
    /// at all — the Java process a game launcher starts is the one people ask
    /// about (issue #1009) — so the path of the file being run stands in as
    /// its identity. A stored path is told apart from a bundle identifier by
    /// its leading slash, which a bundle identifier never has, so one list
    /// carries both kinds and everything already saved keeps its meaning.
    static func isExecutablePathIdentity(_ identity: String) -> Bool {
        identity.hasPrefix("/")
    }

    /// The one spelling a path identity is stored and matched by. The file
    /// sheet hands back the name the user browsed while a running program
    /// reports the name it was started under, and the same file reaches the
    /// two ends under different names whenever anything on the way is a link:
    /// measured on this Mac, the sheet answers /private/tmp/… where the
    /// running program answers /tmp/… for one file. Both ends resolve, so
    /// they meet. A relative path is nothing to resolve against and is no
    /// identity at all.
    static func executablePathIdentity(_ path: String?) -> String? {
        guard let path, isExecutablePathIdentity(path) else { return nil }
        return URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    }

    /// The one identity a running program is listed by when it is picked from
    /// the programs that are open: its bundle identifier when it has one, and
    /// the file being run when it does not. Matching asks `identities`, which
    /// also counts a listed path.
    static func identity(bundleID: String?, executablePath: @autoclosure () -> String?) -> String? {
        bundleID ?? executablePathIdentity(executablePath())
    }

    /// Everything a running program answers to on a list: its bundle
    /// identifier when it has one, and the file being run while a list names a
    /// program by its path. Java's launcher carries an Info.plist of its own,
    /// and a JVM reports its identifier once AWT registers the app, the same
    /// one for every Java program that runtime runs (measured on this Mac:
    /// net.java.openjdk.java for an AWT program on Temurin 25). A JVM started
    /// with -XstartOnFirstThread, as Minecraft 1.13 and later is on macOS,
    /// skips that registration and reports none. A runtime picked by its path
    /// (issue #1009) is told apart by that path alone. The path is not even
    /// looked at while no list names one: this runs under the event taps.
    static func identities(bundleID: String?,
                           executablePath: @autoclosure () -> String?,
                           readsPath: Bool) -> [String] {
        var identities = bundleID.map { [$0] } ?? []
        if readsPath, let path = executablePathIdentity(executablePath()) {
            identities.append(path)
        }
        return identities
    }

    /// What a picked file will be reported as once it runs, which is what the
    /// picker has to store. A file sheet can be walked into a bundle, and the
    /// binary at Contents/MacOS is reported by its bundle identifier rather
    /// than by its path, so storing the file there would match nothing.
    ///
    /// Only the bundle's OWN executable counts, which is the same rule the
    /// system applies: measured on this Mac, a bundle's main executable run
    /// straight from disk is reported as com.example.withid, while a runtime
    /// shipped deeper in that same bundle — the Java a game launcher starts
    /// (issue #1009) — is reported with no identifier at all and stays a path.
    /// Walking up to any enclosing .app when storing would file that Java
    /// under the launcher and break the case this all exists for — a rule
    /// about the picked identity only: the source scope walks up on purpose
    /// (sourceBundleIdentifiers), so a helper inherits the exception of the
    /// app it shipped inside.
    static func pickedIdentity(for url: URL) -> String? {
        // Pointed at the bundle: its identifier, or the binary it runs when
        // the Info.plist names none, which is what the system reports for it.
        if let bundle = Bundle(url: url) {
            return bundle.bundleIdentifier ?? executablePathIdentity(bundle.executableURL?.path)
        }
        // Walked inside one: only the bundle's own executable is reported by
        // the identifier, so anything deeper keeps its own path.
        let picked = executablePathIdentity(url.path)
        var candidate = url.deletingLastPathComponent()
        while candidate.path != "/" {
            if candidate.pathExtension.caseInsensitiveCompare("app") == .orderedSame,
               let bundle = Bundle(url: candidate),
               executablePathIdentity(bundle.executableURL?.path) == picked {
                return bundle.bundleIdentifier ?? picked
            }
            let parent = candidate.deletingLastPathComponent()
            guard parent != candidate else { break }
            candidate = parent
        }
        return picked
    }

}
