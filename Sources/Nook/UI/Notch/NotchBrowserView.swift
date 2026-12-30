// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import SwiftUI
import WebKit

/// The browser page: one row to get around, and the site below it.
struct NotchBrowserView: View {
    @ObservedObject private var browser = NotchBrowserService.shared
    @ObservedObject private var l10n = L10n.shared
    @State private var address = ""
    @FocusState private var editing: Bool
    private var text: NotchMediaPagesStrings { FeatureStrings.notchMediaPages(l10n.language) }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 2) {
                NotchIconButton(symbol: "chevron.backward", title: text.back, action: browser.goBack)
                    .disabled(!browser.offersBack)
                    .opacity(browser.offersBack ? 1 : 0.4)
                NotchIconButton(symbol: "chevron.forward", title: text.forward, action: browser.goForward)
                    .disabled(!browser.canGoForward)
                    .opacity(browser.canGoForward ? 1 : 0.4)
                field.padding(.horizontal, 4)
                if browser.youTubeVideo != nil {
                    NotchIconButton(symbol: "play.rectangle", title: FeatureStrings.notchYouTube(l10n.language).playInVideo,
                                    action: browser.playInVideo)
                }
                NotchIconButton(symbol: browser.isLoading ? "xmark" : "arrow.clockwise",
                                title: browser.isLoading ? l10n.s.uninstallerCancel : text.reload, action: browser.reload)
                    .disabled(browser.url == nil)
                    .opacity(browser.url == nil ? 0.4 : 1)
                    .keyboardShortcut("r")
            }
            page
        }
        .onAppear {
            browser.pageAppeared()
            address = browser.url?.absoluteString ?? ""
            if browser.url == nil { editing = true }
        }
        .onDisappear { browser.pageDisappeared() }
        // What is being typed is never replaced by a page moving on.
        .onChange(of: browser.url) { _, url in if !editing { address = url?.absoluteString ?? "" } }
        .onChange(of: editing) { _, editing in if !editing { address = browser.url?.absoluteString ?? address } }
    }

    private var field: some View {
        TextField(text.address, text: $address)
            .textFieldStyle(.plain)
            .font(.system(size: 12))
            .focused($editing)
            .onSubmit {
                let entry = address
                editing = false
                browser.go(to: entry)
            }
            .accessibilityLabel(text.address)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                if browser.isLoading {
                    GeometryReader { bar in
                        Capsule().fill(.tint).frame(width: bar.size.width * browser.progress, height: 2)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                    .padding(.horizontal, 9)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
    }

    @ViewBuilder private var page: some View {
        if let failure = browser.failure {
            NotchEmptyView(symbol: "wifi.exclamationmark", message: failure) {
                NotchPillButton(title: text.reload, prominent: true, action: browser.reload)
            }
        } else if browser.webView != nil {
            NotchWebPage(browser: browser)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            NotchEmptyView(symbol: "globe", message: text.browserCaption)
        }
    }
}

/// Holds the service's web view while the page is on screen. The view itself
/// outlives every holder.
private struct NotchWebPage: NSViewRepresentable {
    let browser: NotchBrowserService

    func makeNSView(context: Context) -> NSView {
        let holder = NSView()
        attach(to: holder)
        return holder
    }

    func updateNSView(_ holder: NSView, context: Context) {
        if browser.webView?.superview == nil { attach(to: holder) }
    }

    private func attach(to holder: NSView) {
        guard let web = browser.webView else { return }
        web.removeFromSuperview()
        web.frame = holder.bounds
        web.autoresizingMask = [.width, .height]
        holder.addSubview(web)
    }
}
