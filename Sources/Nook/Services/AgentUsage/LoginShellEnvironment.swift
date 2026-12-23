// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation

/// A Terminal window's environment, read from the person's login shell.
/// Adapted from Nook's Homebrew environment reader, which Nook does not ship.
enum LoginShellEnvironment {
    static let timeout: TimeInterval = 10

    /// Printed before the dump so the startup files' own output can be told from it.
    static let dumpMarker = "__NOOK_ENV_DUMP__"

    /// Set for both runs so a startup file can skip slow or interactive work.
    static let resolvingVariable = "NOOK_RESOLVING_ENVIRONMENT"

    static var currentShellPath: String {
        if let shell = getpwuid(getuid())?.pointee.pw_shell {
            return String(cString: shell)
        }
        return ProcessInfo.processInfo.environment["SHELL"] ?? ""
    }

    /// Every export a Terminal window's shell has. The interactive run reads
    /// `~/.zshrc` too; the plain login run is the fallback when it ends early.
    static func exports(shellPath: String = currentShellPath,
                        baseEnvironment: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        guard !shellPath.isEmpty else { return [:] }
        let environment = baseEnvironment.merging([resolvingVariable: "1"]) { _, resolving in resolving }
        for interactive in [true, false] {
            let arguments = (interactive ? ["-l", "-i"] : ["-l"])
                + ["-c", "printf %s \(dumpMarker); /usr/bin/env -0"]
            let result = BoundedProcessRunner.runInNewSession(shellPath, arguments,
                                                              timeout: timeout, maxOutputBytes: 1024 * 1024,
                                                              environment: environment)
            guard result.status == 0, !result.timedOut,
                  result.output.range(of: Data(dumpMarker.utf8)) != nil else { continue }
            return parse(nullSeparated: result.output)
        }
        return [:]
    }

    /// Everything up to the last marker is the startup files' own output.
    static func parse(nullSeparated data: Data) -> [String: String] {
        var environment: [String: String] = [:]
        var dump = data[...]
        if let marker = data.range(of: Data(dumpMarker.utf8), options: .backwards) {
            dump = data[marker.upperBound...]
        }
        for entry in dump.split(separator: 0) {
            guard let separator = entry.firstIndex(of: UInt8(ascii: "=")) else { continue }
            let name = String(decoding: entry[entry.startIndex..<separator], as: UTF8.self)
            guard name.range(of: "^[A-Za-z_][A-Za-z0-9_]*$", options: .regularExpression) != nil else { continue }
            environment[name] = String(decoding: entry[entry.index(after: separator)...], as: UTF8.self)
        }
        return environment
    }
}
