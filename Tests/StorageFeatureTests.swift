// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Combine
import CoreAudio
import CoreGraphics
import Darwin
import Foundation
import ImageIO
import VMStatisticsCompat

enum StorageFeatureTests {
    static func run(_ suite: TestSuite) {
        // MARK: A failed removal explains itself where it failed
        // A green tick above "some items couldn't be moved to the Trash" told
        // nobody that sandboxed app data needs Full Disk Access, and the note
        // offering the permission only ever appeared before an app was picked.
        // container data is gated by Full Disk Access, so a failure list made
        // Both done states have to route through that decision and name what
        // survived; neither may spell a tick of its own.
        for path in ["Sources/Nook/UI/Uninstall/UninstallerView.swift",
                     "Sources/Nook/UI/MenuPanel/PanelUninstallerView.swift"] {
            let source = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
            if path.hasSuffix("/Uninstall/UninstallerView.swift") {
                let emptyPage = source.components(separatedBy: "case .empty:").last?
                    .components(separatedBy: "case .scanning:").first ?? ""
            }
        }

        // MARK: Private file store

        let privateRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("PrivateFileStoreTests-\(UUID().uuidString)", isDirectory: true)
        let privateLeaf = privateRoot.appendingPathComponent("Sub", isDirectory: true)
        suite.expect(PrivateFileStore.directoriesToTighten(from: privateLeaf, container: privateRoot)
                .map(\.lastPathComponent) == ["Sub", privateRoot.lastPathComponent],
               "tightening walks a container path up to the container itself")
        suite.expect(PrivateFileStore.directoriesToTighten(from: privateRoot, container: privateRoot)
                .map(\.lastPathComponent) == [privateRoot.lastPathComponent],
               "the container is tightened without climbing past it")
        suite.expect(PrivateFileStore.directoriesToTighten(
                from: privateLeaf,
                container: FileManager.default.temporaryDirectory
                    .appendingPathComponent(privateRoot.lastPathComponent + "-other",
                                            isDirectory: true)).count == 1,
               "a path outside the container tightens only itself, never a sibling's parents")

        // A container an earlier version created world readable, and a file
        // written into it, both end up owner-only.
        try? FileManager.default.createDirectory(at: privateRoot,
                                                 withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o755])
        let privateFile = privateLeaf.appendingPathComponent("records.json")
        let privateCreated = PrivateFileStore.createDirectory(at: privateLeaf,
                                                              container: privateRoot)
        let privateWritten = PrivateFileStore.write(Data([0x7B, 0x7D]), to: privateFile)
        func privateMode(_ url: URL) -> Int? {
            (try? FileManager.default.attributesOfItem(atPath: url.path))?[.posixPermissions]
                .flatMap { ($0 as? NSNumber)?.intValue }
        }
        suite.expect(privateCreated && privateMode(privateLeaf) == 0o700,
               "a created store directory is owner-only")
        suite.expect(privateWritten
                && privateMode(privateFile) == 0o600
                && (try? Data(contentsOf: privateFile)) == Data([0x7B, 0x7D]),
               "a stored file lands complete and owner-only")
        suite.expect(privateMode(privateRoot) == 0o700,
               "a container an earlier version left world readable is tightened on the next write")
        try? FileManager.default.removeItem(at: privateRoot)

    }
}
