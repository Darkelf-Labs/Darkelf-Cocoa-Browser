import AppKit
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import WebKit
import DarkelfPrivacyCore

extension Browser {
    private static let youtubeSafariUA: String = {
        let version = Bundle(path: "/Applications/Safari.app")?
            .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let parts = (version ?? "").split(separator: ".").prefix(2).compactMap { Int($0) }
        let token = parts.count == 2 ? parts.map { String($0) }.joined(separator: ".") : "26.5"
        return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15) AppleWebKit/605.1.15 "
            + "(KHTML, like Gecko) Version/\(token) Safari/605.1.15"
    }()

    func configureSiteAgent(_ web: WKWebView, for url: URL) {
        let youtube = url.scheme == "https" &&
            ["youtube.com", "www.youtube.com", "m.youtube.com"].contains(url.host?.lowercased() ?? "")
        let agent = youtube ? Self.youtubeSafariUA : nil
        if web.customUserAgent != agent { web.customUserAgent = agent }
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
        preferences: WKWebpagePreferences,
        decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        func finish(_ policy: WKNavigationActionPolicy) { decisionHandler(policy, preferences) }
        guard let tab = pages.first(where: { $0.web === webView }), let url = action.request.url
        else {
            finish(.cancel)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        let host = (url.host ?? "").lowercased().trimmingCharacters(
            in: CharacterSet(charactersIn: "."))
        let main = action.targetFrame?.isMainFrame == true
        if url.absoluteString == "about:blank" {
            if main { configureSiteAgent(webView, for: url) }
            finish(.allow)
            return
        }
        preferences.allowsContentJavaScript = javascript
        if !main && ["data", "blob", "about"].contains(scheme) {
            finish(.allow)
            return
        }
        guard !locked, url.user == nil, !host.isEmpty else {
            finish(.cancel)
            return
        }
        if scheme == "http", action.request.httpMethod == "GET",
            var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            parts.scheme = "https"
            finish(.cancel)
            if main, let upgraded = parts.url {
                monitor.upgrades += 1
                webView.load(URLRequest(url: upgraded))
            }
            return
        }
        guard scheme == "https" else {
            finish(.cancel)
            return
        }

        guard main, let core = privacyCore else {
            applyHostPolicy(
                action, tab: tab, url: url,
                host: host, finish: finish
            )
            return
        }

        Task { @MainActor in
            do {
                let controller = webView.configuration.userContentController

                _ = try await core.attach(
                    to: controller,
                    for: url
                )

                guard !self.locked,
                      self.pages.contains(where: { $0 === tab })
                else {
                    core.detach(from: controller)
                    finish(.cancel)
                    return
                }

                self.objectWillChange.send()

                self.applyHostPolicy(
                    action, tab: tab, url: url,
                    host: host, finish: finish
                )

            } catch {
                self.banner = "Privacy protection unavailable. Navigation cancelled."
                finish(.cancel)
            }
        }
    }
    private func applyHostPolicy(
        _ action: WKNavigationAction, tab: Page, url: URL, host: String,
        finish: (WKNavigationActionPolicy) -> Void
    ) {
        let main = action.targetFrame?.isMainFrame == true
        if monitor.remaining > 0 {
            finish(.cancel)
            banner = "Sentinel paused navigation. Open MiniAI for details."
            return
        }
        let blocked = [
            "doubleclick.net", "google-analytics.com", "googlesyndication.com", "facebook.net",
            "googletagmanager.com"
        ]
        recordTrackerHint(host)
        if blocked.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
            monitor.blocked += 1
            if main {
                banner = "Blocked " + host
                syncAddress()
            }
            finish(.cancel)
            return
        }
        if action.targetFrame == nil {
            finish(.cancel)
            if action.navigationType == .linkActivated { newTab(url) }
            return
        }
        if main && requestIsolation && !tab.firstParty.isEmpty && tab.firstParty != host
            && action.request.httpMethod == "GET" {
            finish(.cancel)
            if pages.count < 32 { newTab(url) } else { banner = "Close a tab to continue." }
            return
        }
        completeNavigation(action, tab: tab, url: url, host: host, finish: finish)
    }
    private func completeNavigation(
        _ action: WKNavigationAction, tab: Page, url: URL, host: String,
        finish: (WKNavigationActionPolicy) -> Void
    ) {
        let main = action.targetFrame?.isMainFrame == true
        if main && tab.firstParty.isEmpty { tab.firstParty = host }
        recordNavigation(tab, url: url)
        if monitor.remaining > 0 {
            finish(.cancel)
            banner = "Sentinel paused navigation for 120 seconds."
            return
        }
        if action.shouldPerformDownload && action.navigationType == .linkActivated {
            finish(.download)
            return
        }
        if main { configureSiteAgent(tab.web, for: url) }
        finish(.allow)
    }
    func webView(
        _ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        let attachment =
            (response.response as? HTTPURLResponse)?.value(
                forHTTPHeaderField: "Content-Disposition")?.lowercased().contains("attachment")
            == true
        if response.isForMainFrame && (attachment || !response.canShowMIMEType) {
            decisionHandler(
                !locked && webView === page?.web && response.response.url?.scheme == "https"
                    ? .download : .cancel)
        } else {
            decisionHandler(.allow)
        }
    }
    func webView(
        _ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        defer { completionHandler(.performDefaultHandling, nil) }
        let space = challenge.protectionSpace
        guard space.authenticationMethod == NSURLAuthenticationMethodServerTrust,
            let trust = space.serverTrust,
            let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
            let cert = chain.first
        else { return }
        let fingerprint = CocoaIdentity.digest(Array(SecCertificateCopyData(cert) as Data))
        if let old = monitor.certificates[space.host], old != fingerprint { monitor.changes += 1 }
        monitor.certificates[space.host] = fingerprint
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        pages.first { $0.web === webView }?.favicon = nil
        objectWillChange.send()
    }
    private static let faviconScript = """
        const links = Array.from(document.querySelectorAll('link[rel~="icon"]')).map(x => x.href);
        links.push(new URL('/favicon.ico', location.href).href);
        for (const link of links) {
            try {
                const u = new URL(link, location.href);
                if (u.origin !== location.origin) continue;
                const r = await fetch(u.href, {
                    credentials:'omit', referrerPolicy:'no-referrer', redirect:'error', cache:'no-store'});
                if (!r.ok) continue;
                const blob = await r.blob();
                if (blob.size > 262144) continue;
                const bitmap = await createImageBitmap(blob);
                const canvas = document.createElement('canvas');
                canvas.width = canvas.height = 32;
                canvas.getContext('2d').drawImage(bitmap,0,0,32,32);
                bitmap.close();
                return canvas.toDataURL('image/png');
            } catch (_) {}
        }
        return null;
        """

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishStartup(webView, "Home finished")
        if webView === page?.web {
            syncAddress()
            objectWillChange.send()
        }
        guard let tab = pages.first(where: { $0.web === webView }), let url = webView.url,
            url.scheme == "https" || url.scheme == "http"
        else { return }
        let script = Self.faviconScript
        Task { @MainActor [weak self, weak tab] in
            guard let self, let tab else { return }
            do {
                let value = try await webView.callAsyncJavaScript(
                    script,
                    arguments: [:],
                    in: nil,
                    contentWorld: .defaultClient
                )
                guard self.pages.contains(where: { $0 === tab }),
                    tab.web.url == url,
                    let encoded = value as? String,
                    let payload = encoded.split(separator: ",", maxSplits: 1).last,
                    let data = Data(base64Encoded: String(payload)),
                    let icon = NSImage(data: data)
                else { return }

                tab.favicon = icon
                self.objectWillChange.send()
            } catch {
                return
            }
        }
    }
    func webView(
        _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        finishStartup(webView, "Navigation stopped")
        if webView === page?.web && (error as NSError).code != NSURLErrorCancelled {
            syncAddress()
            banner = error.localizedDescription
        }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        self.webView(webView, didFailProvisionalNavigation: navigation, withError: error)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        finishStartup(webView, "WebKit stopped")
        if webView === page?.web { banner = "WebKit stopped. Reload to resume." }
    }

}

extension Browser {
    func webView(
        _ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) { decisionHandler(.deny) }
    private func ask(
        _ web: WKWebView, _ frame: WKFrameInfo, _ text: String, _ value: String?,
        _ reply: @escaping (String?) -> Void
    ) {
        guard web === page?.web, prompt == nil, !locked else {
            reply(nil)
            return
        }
        input = value ?? ""
        prompt = Prompt(
            host: frame.securityOrigin.host, message: String(text.prefix(800)), input: value,
            reply: reply)
    }
    func webView(
        _ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void
    ) {
        ask(webView, frame, message, nil) { _ in completionHandler() }
    }
    func webView(
        _ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void
    ) {
        ask(webView, frame, message, nil) { completionHandler($0 != nil) }
    }
    func webView(
        _ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?, initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        ask(webView, frame, prompt, defaultText ?? "", completionHandler)
    }
}
