// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Elhassane Mehdioui

import AppKit
import Combine
import WebKit

/// The island's web view scrolls its page, so a swipe over it never changes
/// the island's page.
final class NotchWebView: WKWebView, NotchOwnsScrolling {}

/// Owns the browser's web view. The island discards its pages as it closes,
/// so the page a person was reading lives here and is still there next time.
/// Logins and cookies go to Nook's own website data, never Safari's.
final class NotchBrowserService: NSObject, ObservableObject {
    static let shared = NotchBrowserService()

    @Published private(set) var url: URL?
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var isLoading = false
    @Published private(set) var progress = 0.0
    @Published private(set) var failure: String?
    /// The page is making sound, which keeps the island open.
    @Published private(set) var isPlaying = false

    private(set) var webView: NotchWebView?
    private var observations = Set<AnyCancellable>()
    /// Runs while the page is on screen.
    private var mediaTimer: Timer?
    private var lastHeard = Date.distantPast
    private var requested: URL?

    var offersBack: Bool {
        canGoBack || failure != nil && webView?.url.map(NotchBrowserSupport.isWeb) == true
    }

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: DefaultsKey.notchBrowserEnabled)
    }

    /// The page came on screen: bring back the last address, once.
    func pageAppeared() {
        if webView == nil, let last = UserDefaults.standard.string(forKey: DefaultsKey.notchBrowserLastURL),
           let url = URL(string: last), NotchBrowserSupport.isWeb(url) {
            load(url)
        }
        mediaTimer?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.readMedia() }
        timer.tolerance = 0.3
        RunLoop.main.add(timer, forMode: .common)
        mediaTimer = timer
    }

    /// Nothing on the bar would show or stop a page's sound, so it pauses.
    func pageDisappeared() {
        mediaTimer?.invalidate(); mediaTimer = nil
        lastHeard = .distantPast
        if isPlaying { isPlaying = false }
        webView?.pauseAllMediaPlayback(completionHandler: nil)
    }

    func go(to input: String) {
        guard let url = NotchBrowserSupport.url(for: input) else { return }
        load(url)
    }

    /// The YouTube video on the page, when the Video page can take it.
    var youTubeVideo: URL? {
        guard let url, NotchYouTubeVideo(url) != nil, NotchSupport.modules().contains(.video) else { return nil }
        return url
    }

    func playInVideo() {
        guard let video = youTubeVideo else { return }
        webView?.pauseAllMediaPlayback(completionHandler: nil)
        NotchVideoService.shared.open(video)
        NotchService.shared.open(.video, takeFocus: nil)
    }

    func goBack() {
        // The page before one that never arrived is still there, underneath.
        if failure != nil, let current = webView?.url, NotchBrowserSupport.isWeb(current) {
            failure = nil
            url = current
            return
        }
        failure = nil
        webView?.goBack()
    }
    func goForward() { failure = nil; webView?.goForward() }

    func reload() {
        if isLoading { webView?.stopLoading(); return }
        // A page that never arrived has nothing to reload.
        if failure != nil || webView?.url == nil, let target = requested ?? url { load(target) } else { webView?.reload() }
    }

    /// The page was switched off: let go of the site and its process.
    func stop() {
        mediaTimer?.invalidate(); mediaTimer = nil
        observations.removeAll()
        webView?.stopLoading()
        webView?.navigationDelegate = nil
        webView?.uiDelegate = nil
        webView?.removeFromSuperview()
        webView = nil
        requested = nil
        url = nil; failure = nil
        canGoBack = false; canGoForward = false; isLoading = false; isPlaying = false; progress = 0
    }

    func load(_ url: URL) {
        failure = nil
        requested = url
        self.url = url
        (webView ?? makeWebView()).load(URLRequest(url: url))
    }

    private func makeWebView() -> NotchWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        // In a world of its own, where a page can neither see nor call it.
        let content = configuration.userContentController
        content.add(self, contentWorld: .defaultClient, name: NotchBrowserSupport.audibleMessage)
        content.addUserScript(WKUserScript(source: NotchBrowserSupport.audibleMediaScript, injectionTime: .atDocumentStart,
                                           forMainFrameOnly: false, in: .defaultClient))
        configuration.mediaTypesRequiringUserActionForPlayback = .audio
        let view = NotchWebView(frame: NSRect(x: 0, y: 0, width: 400, height: 400), configuration: configuration)
        view.customUserAgent = NotchBrowserSupport.mobileUserAgent
        view.allowsBackForwardNavigationGestures = true
        view.navigationDelegate = self
        view.uiDelegate = self
        view.publisher(for: \.canGoBack).sink { [weak self] in self?.canGoBack = $0 }.store(in: &observations)
        view.publisher(for: \.canGoForward).sink { [weak self] in self?.canGoForward = $0 }.store(in: &observations)
        view.publisher(for: \.isLoading).sink { [weak self] in self?.isLoading = $0 }.store(in: &observations)
        view.publisher(for: \.estimatedProgress).sink { [weak self] in self?.progress = $0 }.store(in: &observations)
        view.publisher(for: \.url).sink { [weak self] in self?.moved(to: $0) }.store(in: &observations)
        webView = view
        return view
    }

    private func moved(to url: URL?) {
        guard let url, NotchBrowserSupport.isWeb(url) else { return }
        self.url = url
        UserDefaults.standard.set(url.absoluteString, forKey: DefaultsKey.notchBrowserLastURL)
    }

    private func readMedia() {
        let playing = Date().timeIntervalSince(lastHeard) < 2.5
        if isPlaying != playing { isPlaying = playing }
    }

    /// Gives a video file to the Video page, where that page is shown.
    private func handOff(_ url: URL) -> Bool {
        // Only for someone looking at the page: a site left behind a closed
        // island must not open it or start a sound.
        guard mediaTimer != nil, let webView, NotchSupport.modules().contains(.video) else { return false }
        // The site may send the video only to who signed in there.
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
            NotchVideoService.shared.open(url, cookies: cookies)
            NotchService.shared.open(.video, takeFocus: nil)
        }
        return true
    }

    private func failed(_ error: Error) {
        let error = error as NSError
        // Stopped by a person, replaced by another page, or handed elsewhere.
        if error.domain == NSURLErrorDomain, error.code == NSURLErrorCancelled { return }
        if error.domain == "WebKitErrorDomain", error.code == 102 || error.code == 204 { return }
        failure = error.localizedDescription
    }
}

extension NotchBrowserService: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard mediaTimer != nil else { return }
        lastHeard = Date()
        if !isPlaying { isPlaying = true }
    }
}

extension NotchBrowserService: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        let mainFrame = action.targetFrame?.isMainFrame ?? true
        // Pages may use blob: and about: inside themselves; only web addresses
        // take over the browser, so no page can launch another app.
        guard NotchBrowserSupport.isWeb(url) || !mainFrame || url.scheme == "about" else {
            decisionHandler(.cancel)
            return
        }
        if mainFrame { requested = url; failure = nil }
        decisionHandler(.allow)
    }

    /// The browser keeps no downloads: a file it cannot show stays where it is.
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if response.isForMainFrame, let url = response.response.url,
           NotchBrowserSupport.isVideo(mimeType: response.response.mimeType, url: url), handOff(url) {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(response.canShowMIMEType ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { failed(error) }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failed(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    /// There are no tabs, so a link meant for a new window opens here.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if action.targetFrame == nil, let url = action.request.url, NotchBrowserSupport.isWeb(url) {
            webView.load(action.request)
        }
        return nil
    }

    /// Nook's own camera and microphone access is for the island, not for sites.
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(.deny)
    }
}
