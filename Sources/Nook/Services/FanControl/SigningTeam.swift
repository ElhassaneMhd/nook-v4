// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation
import Security

/// The Apple developer team that signed the running copy of Nook.
///
/// Helpers and updates are trusted only when the same team signed them. A copy
/// without a team can prove nothing about who made another program, so it
/// trusts none.
enum SigningTeam {
    static let current: String? = {
        var running: SecCode?
        var stored: SecStaticCode?
        var information: CFDictionary?
        guard SecCodeCopySelf([], &running) == errSecSuccess, let running,
              SecCodeCopyStaticCode(running, [], &stored) == errSecSuccess, let stored,
              SecCodeCopySigningInformation(stored, SecCSFlags(rawValue: kSecCSSigningInformation),
                                            &information) == errSecSuccess,
              let details = information as? [String: Any],
              let team = details[kSecCodeInfoTeamIdentifier as String] as? String else { return nil }
        return isTeam(team) ? team : nil
    }()

    static func isTeam(_ value: String) -> Bool {
        value.utf8.count == 10 && value.utf8.allSatisfy { (48...57).contains($0) || (65...90).contains($0) }
    }

    /// The code requirement another program must meet. Without a team it names
    /// a certificate that cannot exist, so nothing meets it.
    static func requirement(team: String?, identifier: String? = nil) -> String {
        let signer: String
        if let team, isTeam(team) {
            signer = "anchor apple generic and certificate leaf[subject.OU] = \"\(team)\""
        } else {
            signer = "certificate leaf = H\"\(String(repeating: "0", count: 40))\""
        }
        guard let identifier else { return signer }
        return "identifier \"\(identifier)\" and \(signer)"
    }
}
