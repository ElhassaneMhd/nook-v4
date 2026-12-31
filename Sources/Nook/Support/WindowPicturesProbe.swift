// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

#if NOOK_DEVELOPMENT
import AVFoundation
import AppKit
import SwiftUI

/// Saves a picture of every window outside the island, each in an unseen
/// window: `Nook --window-pictures <folder>`. It works on a drawn capture and
/// a short drawn recording, never on the screen. Add `settings` at the end for
/// every settings page and the list of features the website shows.
enum WindowPicturesProbe {
    static let flag = "--window-pictures"

    static func runAndExit(folder: String) -> Never {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        Task { @MainActor in
            if CommandLine.arguments.last == "settings" {
                await settings(folder: folder)
                print("SETTINGS PICTURES OK")
                exit(0)
            }
            for section in PanelSectionID.allCases {
                UserDefaults.standard.set(section.rawValue, forKey: DefaultsKey.panelSectionOrder)
                await picture(MenuPanelView(), size: nil, dark: true, to: folder + "/panel-\(section.rawValue).png")
            }
            let dark = UserDefaults.standard.string(forKey: DefaultsKey.notchStyle) != "light"
            for step in 0..<4 {
                UserDefaults.standard.set(step, forKey: DefaultsKey.onboardingStep)
                await picture(OnboardingView(onFinish: {}), size: nil, dark: dark,
                              to: folder + "/welcome-\(step + 1).png")
            }
            await picture(UpdateHighlightsView(availableSize: CGSize(width: 1440, height: 900), onFinish: {}), size: nil,
                          dark: dark, to: folder + "/tour.png")
            // The monitor page asks for notifications, which only an app bundle may do.
            for page in [SettingsPage.general, .features, .notch, .screenshot, .about] {
                SettingsRouter.shared.page = page
                await picture(SettingsView(), size: CGSize(width: 960, height: 680), dark: dark,
                              to: folder + "/settings-\(page).png")
            }
            // A window that opens straight at a tool further down its page.
            if AppFeature.wallpaper.isAvailable {
                SettingsRouter.shared.request(AppFeature.wallpaper.settingsDestination)
                await picture(SettingsView(), size: CGSize(width: 960, height: 680), dark: dark, wait: 1.5,
                              to: folder + "/settings-at-wallpaper.png")
            }
            if let image = drawing(size: CGSize(width: 1400, height: 860), progress: 0.4) {
                let editor = ScreenshotEditorController(capture: .init(image: image, scale: 2, anchorRect: .zero))
                await picture(ScreenshotEditorView(model: editor.model, controller: editor),
                              size: CGSize(width: 980, height: 680), dark: true, to: folder + "/capture-editor.png")
            }
            let take = RecorderTakeStore.Take(id: UUID(), folder: URL(fileURLWithPath: folder + "/take"))
            try? FileManager.default.createDirectory(at: take.folder, withIntermediateDirectories: true)
            await record(to: take.videoURL)
            let recorder = RecorderEditorController(take: take)
            await picture(RecorderEditorView(model: RecorderEditorModel(take: take), controller: recorder),
                          size: CGSize(width: 1100, height: 680), dark: true, wait: 3, to: folder + "/recorder-editor.png")
            print("WINDOW PICTURES OK")
            exit(0)
        }
        app.run()
        exit(1)
    }

    @MainActor private static func settings(folder: String) async {
        let hub = FeatureStrings.hub(L10n.shared.language)
        let features = AppFeature.allCases.map { feature in
            ["id": feature.rawValue, "room": feature.room?.rawValue ?? "", "name": feature.hubTitle(L10n.shared.s, hub: hub),
             "text": feature.hubDescription(hub)]
        }
        try? JSONSerialization.data(withJSONObject: features, options: [.prettyPrinted, .sortedKeys])
            .write(to: URL(fileURLWithPath: folder + "/features.json"))
        // The monitor page asks for notifications, which only an app bundle may do.
        let pages: [SettingsPage] = [
            .general, .features, .notch, .notchMascot, .shortcuts, .advanced, .clipboard, .shelf, .textSnippets, .urlCleaner,
            .cutPaste, .screenshot, .media, .switcher, .dock, .windowLayout, .autoQuit, .quitProtection, .mouse, .keyDebounce,
            .superKey, .energy, .quickTools, .radialMenu, .commandBar, .cleaner, .uninstaller, .homebrew, .appUpdates,
            .killProcess, .portManager,
        ]
        for page in pages {
            SettingsRouter.shared.page = page
            await picture(SettingsView(), size: CGSize(width: 960, height: 680), dark: true, wait: 0.7,
                          access: true, to: folder + "/settings-\(page).png")
        }
    }

    @MainActor private static func picture(_ view: some View, size: CGSize?, dark: Bool, wait: Double = 0.9,
                                           access: Bool = false,
                                           to path: String) async {
        let window = FarWindow(contentRect: CGRect(x: 0, y: 0, width: 960, height: 680),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentViewController = NSHostingController(rootView: view)
        window.ignoresMouseEvents = true
        if let size { window.setContentSize(size) }
        window.setFrameOrigin(CGPoint(x: -9000, y: -9000))
        window.orderFrontRegardless()
        try? await Task.sleep(for: .seconds(wait))
        if access { // The page reads the real permissions when it opens, so this comes after.
            Permissions.shared.showSampleAccess()
            try? await Task.sleep(for: .seconds(0.3))
        }
        guard let image = windowImage(window) else { print("no picture for \(path)"); window.close(); return }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
            .write(to: URL(fileURLWithPath: path))
        print("\((path as NSString).lastPathComponent) \(Int(window.frame.width))x\(Int(window.frame.height))")
        window.close()
    }

    /// Stays beyond every screen, where nobody sees it.
    private final class FarWindow: NSWindow {
        override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    }

    /// The window as the system draws it, glass and scrolling included. An app
    /// may read its own windows without the screen recording permission.
    private static func windowImage(_ window: NSWindow) -> CGImage? {
        typealias Create = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
        // Only this window, without its shadow.
        return unsafeBitCast(symbol, to: Create.self)(.null, 1 << 3, UInt32(window.windowNumber), 1)?.takeRetainedValue()
    }

    /// A made-up window on a soft gradient, standing in for a screen.
    private static func drawing(size: CGSize, progress: CGFloat) -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                                          | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        context.setFillColor(CGColor(srgbRed: 0.45, green: 0.55, blue: 0.86, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        let window = CGRect(origin: .zero, size: size).insetBy(dx: size.width * 0.12, dy: size.height * 0.12)
        context.addPath(CGPath(roundedRect: window, cornerWidth: 24, cornerHeight: 24, transform: nil))
        context.setFillColor(CGColor(gray: 0.98, alpha: 1))
        context.fillPath()
        for row in 0..<6 {
            context.setFillColor(CGColor(gray: row == 0 ? 0.35 : 0.82, alpha: 1))
            context.fill(CGRect(x: window.minX + 50, y: window.maxY - 90 - CGFloat(row) * 70,
                                width: window.width * (row % 2 == 0 ? 0.7 : 0.5), height: 22))
        }
        context.setFillColor(CGColor(srgbRed: 0.1, green: 0.5, blue: 0.45, alpha: 1))
        context.fillEllipse(in: CGRect(x: window.minX + window.width * progress, y: window.minY + 40, width: 60, height: 60))
        return context.makeImage()
    }

    private static func record(to url: URL) async {
        let size = CGSize(width: 1280, height: 800)
        guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mov) else { return }
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size.width, AVVideoHeightKey: size.height])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: size.width, kCVPixelBufferHeightKey as String: size.height])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<40 {
            guard let image = drawing(size: size, progress: CGFloat(frame) / 50),
                  let pool = adaptor.pixelBufferPool else { break }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { break }
            CIContext().render(CIImage(cgImage: image), to: buffer)
            while !input.isReadyForMoreMediaData { try? await Task.sleep(for: .milliseconds(5)) }
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
        }
        input.markAsFinished()
        await writer.finishWriting()
    }
}
#endif
