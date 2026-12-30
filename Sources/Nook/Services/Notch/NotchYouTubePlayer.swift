// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import WebKit

/// YouTube's embedded player in a web view of its own, which keeps nothing
/// once it closes.
final class NotchYouTubePlayer: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    enum Event { case playing(Bool), refused, offline, link(URL) }

    let webView: NotchWebView
    private let report: (Event) -> Void

    init(_ video: NotchYouTubeVideo, report: @escaping (Event) -> Void) {
        self.report = report
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.mediaTypesRequiringUserActionForPlayback = []
        webView = NotchWebView(frame: NSRect(x: 0, y: 0, width: 480, height: 270), configuration: configuration)
        super.init()
        configuration.userContentController.add(self, name: "youtube")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.loadHTMLString(video.html, baseURL: NotchYouTubeVideo.origin)
    }

    func pause() { webView.evaluateJavaScript("player?.pauseVideo?.()", completionHandler: nil) }

    /// The message handler is held by the web view, so it has to be let go.
    func close() {
        webView.configuration.userContentController.removeAllScriptMessageHandlers()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.stopLoading()
        webView.loadHTMLString("", baseURL: nil)
        webView.removeFromSuperview()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [Any], body.count == 2,
              let kind = body[0] as? String, let value = body[1] as? Int else { return }
        switch kind {
        // Playing, or filling its buffer on the way there.
        case "state": report(.playing(value == 1 || value == 3))
        case "error": report(.refused)
        case "offline": report(.offline)
        default: break
        }
    }

    /// The player stays on its page; a link out of it goes to the browser.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, action.targetFrame?.isMainFrame != false,
              url.host != NotchYouTubeVideo.origin.host, url.scheme != "about" else { decisionHandler(.allow); return }
        decisionHandler(.cancel)
        if action.navigationType == .linkActivated, NotchBrowserSupport.isWeb(url) { report(.link(url)) }
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url, NotchBrowserSupport.isWeb(url) { report(.link(url)) }
        return nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { report(.offline) }
}
