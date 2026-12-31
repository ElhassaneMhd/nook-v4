// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Foundation
import Security

enum SigningTeamTests {
    static func run(_ suite: TestSuite) {
        suite.expect(SigningTeam.isTeam("AB12CD34EF"), "a ten character team is accepted")
        for bad in ["", "AB12CD34E", "ab12cd34ef", "AB12\" or 1", "ÀB12CD34E"] {
            suite.expect(!SigningTeam.isTeam(bad), "\(bad) is not a team")
        }
        suite.expect(SigningTeam.requirement(team: "AB12CD34EF", identifier: "com.example.app")
                        == "identifier \"com.example.app\" and anchor apple generic and certificate leaf[subject.OU] = \"AB12CD34EF\"",
                     "a signed copy asks for its own team")

        for (team, identifier) in [(nil, nil), (nil, "com.apple.ls"), ("not a team", "com.apple.ls")] as [(String?, String?)] {
            let text = SigningTeam.requirement(team: team, identifier: identifier)
            var requirement: SecRequirement?
            var code: SecStaticCode?
            suite.expect(SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess,
                         "macOS understands the requirement: \(text)")
            _ = SecStaticCodeCreateWithPath(URL(fileURLWithPath: "/bin/ls") as CFURL, [], &code)
            guard let code, let requirement else { suite.expect(false, "a signed program to check"); continue }
            suite.expect(SecStaticCodeCheckValidity(code, [], nil) == errSecSuccess
                            && SecStaticCodeCheckValidity(code, [], requirement) != errSecSuccess,
                         "a copy without a team trusts no other program")
        }

        let sources = ["Sources/Nook/Services/Update/UpdateInstallerSupport.swift",
                       "Sources/Nook/Services/FanControl/FanControlXPC.swift"]
        for path in sources {
            let text = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
            suite.expect(text.contains("SigningTeam.") && text.range(of: #"\"[A-Z0-9]{10}\""#, options: .regularExpression) == nil,
                         "\(path) names no fixed team")
        }
    }
}
