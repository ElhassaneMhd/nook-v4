// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import Combine
import WebKit

/// YouTube's own search results, laid out for a phone. Choosing a video plays
/// it in the Video page and leaves the results as they were.
final class NotchYouTubeResults: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    enum Event { case video(URL), link(URL), failed(String) }

    let webView: NotchWebView
    private let report: (Event) -> Void
    private var address: AnyCancellable?

    /// The click is taken before YouTube's page hears it, so the page never
    /// starts playing the video itself.
    private static let choosing = """
        window.addEventListener('click', event => {
          const link = event.composedPath().find(node => node.tagName === 'A' && node.href);
          if (!link || !/\\/(watch\\?|shorts\\/|live\\/)/.test(link.href)) return;
          event.preventDefault();
          event.stopImmediatePropagation();
          webkit.messageHandlers.chosen.postMessage(link.href);
        }, true);
        """

    init(report: @escaping (Event) -> Void) {
        self.report = report
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.mediaTypesRequiringUserActionForPlayback = .all
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        let content = configuration.userContentController
        content.addUserScript(WKUserScript(source: Self.choosing, injectionTime: .atDocumentStart,
                                           forMainFrameOnly: true, in: .defaultClient))
        webView = NotchWebView(frame: NSRect(x: 0, y: 0, width: 480, height: 400), configuration: configuration)
        super.init()
        content.add(self, contentWorld: .defaultClient, name: "chosen")
        webView.customUserAgent = NotchBrowserSupport.mobileUserAgent
        webView.navigationDelegate = self
        webView.uiDelegate = self
        // A video reached without a click on a link changes the address alone.
        address = webView.publisher(for: \.url).sink { [weak self] url in
            guard let self, let url, NotchYouTubeVideo(url) != nil else { return }
            DispatchQueue.main.async {
                self.webView.pauseAllMediaPlayback(completionHandler: nil)
                if self.webView.canGoBack { self.webView.goBack() }
                self.report(.video(url))
            }
        }
    }

    func search(_ url: URL) { webView.load(URLRequest(url: url)) }

    func close() {
        address = nil
        webView.configuration.userContentController.removeAllScriptMessageHandlers()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.stopLoading()
        webView.removeFromSuperview()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let url = (message.body as? String).flatMap(URL.init(string:)), NotchYouTubeVideo(url) != nil else { return }
        report(.video(url))
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, action.targetFrame?.isMainFrame != false else { decisionHandler(.allow); return }
        guard NotchBrowserSupport.isWeb(url) else { decisionHandler(url.scheme == "about" ? .allow : .cancel); return }
        // YouTube asks about cookies on pages of its own and Google's.
        let host = url.host?.lowercased() ?? ""
        if ["youtube.com", "google.com"].contains(where: { host == $0 || host.hasSuffix("." + $0) })
            || action.navigationType == .other {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
            report(.link(url))
        }
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url, NotchBrowserSupport.isWeb(url) {
            report(NotchYouTubeVideo(url) != nil ? .video(url) : .link(url))
        }
        return nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let error = error as NSError
        if error.code == NSURLErrorCancelled || error.domain == "WebKitErrorDomain" { return }
        report(.failed(error.localizedDescription))
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
}
