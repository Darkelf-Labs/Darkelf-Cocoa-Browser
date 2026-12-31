import AppKit
import Foundation
import WebKit
import SwiftUI
import LocalAuthentication
import Security

enum Assets {
    static func path(_ name:String) -> URL {
        Bundle.main.resourceURL!.appendingPathComponent("CocoaData").appendingPathComponent(name)
    }
    static func text(_ name:String) throws -> String {
        try String(contentsOf:path(name),encoding:.utf8)
    }
    static func image(_ name:String) -> NSImage {
        NSImage(contentsOf:path(name)) ?? NSImage(size:NSSize(width:32,height:32))
    }
}
enum Panel:String, CaseIterable, Identifiable {
    case menu = "Darkelf Menu"
    case bookmarks = "Bookmarks", sentinel = "MiniAI Sentinel", privacy = "Privacy & Security"
    case downloads = "Downloads", appearance = "Appearance", shortcuts = "Shortcuts", about = "About"
    case wipe = "End private session"
    var id:String { rawValue }
    var icon:String {
        switch self {
        case .menu:return "line.3.horizontal"
        case .bookmarks:return "book"
        case .sentinel:return "waveform.path.ecg"
        case .privacy:return "shield.lefthalf.filled"
        case .downloads:return "arrow.down.circle"
        case .appearance:return "paintpalette"
        case .shortcuts:return "keyboard"
        case .about:return "info.circle"
        case .wipe:return "trash"
        }
    }
}

@MainActor final class Page: Identifiable {
    let id = UUID()
    let web:WKWebView
    let identity:CocoaIdentity
    var observations = [NSKeyValueObservation]()
    var firstParty = ""
    var favicon:NSImage?
    var label:String { web.title ?? web.url?.host ?? "Home" }
    init(_ web:WKWebView,_ identity:CocoaIdentity) {
        self.web = web
        self.identity = identity
    }
    func dispose() {
        observations.removeAll()
        web.stopLoading()
        web.navigationDelegate = nil
        web.uiDelegate = nil
        web.configuration.userContentController.removeScriptMessageHandler(forName:"darkelfLinkPreview")
        web.configuration.userContentController.removeAllUserScripts()
        web.removeFromSuperview()
    }
}
@MainActor final class Preview: NSObject, WKScriptMessageHandler {
    weak var browser:Browser?
    func userContentController(_ userContentController:WKUserContentController,didReceive message:WKScriptMessage) {
        guard let b = browser, message.webView === b.page?.web, let link = message.body as? String else { return }
        b.preview = String(link.prefix(350))
    }
}

struct Prompt {
    var host:String
    var message:String
    var input:String?
    var reply:(String?)->Void
}
@MainActor final class Browser:NSObject,ObservableObject,WKNavigationDelegate,WKUIDelegate,WKDownloadDelegate {
    @Published var pages = [Page]()
    @Published var active:UUID?
    @Published var address = ""
    @Published var preview = ""
    @Published var bookmarks = [URL]()
    @Published var barVisible = false
    @Published var panel:Panel?
    @Published var prompt:Prompt?
    @Published var input = ""
    @Published var status = "Loading Cocoa resources…"
    @Published var banner = ""
    @Published var accent = 0
    @Published var backdrop = 0
    @Published var findVisible = false
    @Published var query = ""
    @Published var javascript = true
    @Published var monitor = Monitor()
    @Published var locked = UserDefaults.standard.bool(forKey:"browserLock")
    @Published var lockEnabled = UserDefaults.standard.bool(forKey:"browserLock")
    @Published var secureStatus = ""
    @Published var lists = [WKContentRuleList]()
    @Published var filterStatus = "Built-in list"
    @Published var updating = false
    @Published var subscribed = UserDefaults.standard.bool(forKey:"easylist")
    @Published var transfers = [ObjectIdentifier:String]()
    @Published var completed = [URL]()
    @Published var requestIsolation = false
    @Published var report = "Waiting for reference tests"
    var profiles:Profiles!
    private var homeHTML = ""
    private var trackers = [String]()
    private var payloads = [String:String]()
    private var salt = CocoaIdentity.salt()
    private var extra:WKContentRuleList?
    private var pending = [ObjectIdentifier:WKDownload]()
    private var destinations = [ObjectIdentifier:URL]()
    private var downloadHashes = [URL:[UInt8]]()
    private var watchers = [Any]()
    private var idleTimer:Timer?
    private var started = false
    private var generation = 0
    weak var window:NSWindow?
    weak var addressMarker:NSView?
    var popup:NSPanel?
    @Published var aboutVisible = false
    var darkMenu:NSMenu?
    var page:Page? { pages.first { $0.id == active } }
    var ready:Bool { lists.count == 2 && status.isEmpty }
    var tint:Color {
        guard let profiles else { return .green }
        let c = profiles.colors[accent]
        return Color(red:Double(c[0])/255,green:Double(c[1])/255,blue:Double(c[2])/255)
    }
    func start() {
        guard !started else { return }
        started = true
        URLCache.shared = URLCache(memoryCapacity:16777216,diskCapacity:0,diskPath:nil)
        let watcher = NSEvent.addLocalMonitorForEvents(matching:[.keyDown,.leftMouseDown,.rightMouseDown,.scrollWheel,.mouseMoved]) { [weak self] event in
            return MainActor.assumeIsolated {
                guard let self else { return event }
                self.activity()
                return self.handleMenuEvent(event) ? nil : event
            }
        }
        if let watcher { watchers.append(watcher) }
        activity()
        do {
            profiles = try JSONDecoder().decode(Profiles.self,from:Data(contentsOf:Assets.path("Profiles.json")))
            trackers = try JSONDecoder().decode([String].self,from:Data(contentsOf:Assets.path("Sentinel.json")))
            homeHTML = try Assets.text("Home.html")
            for name in ["Preview","Canvas","Screen","Defense","OneTap","HSTS","Referrer","Connect","Cleanup","Cosmetic"] {
                payloads[name] = try Assets.text(name+".js")
            }
            let data = try Data(contentsOf:Assets.path("Vectors.json"))
            guard CocoaIdentity.vectors(data,extended:false) else { status = "PQ compatibility check failed. Browsing paused."; return }
            report = "Initial Cocoa reference checks passed"
            compile("Rules") { [weak self] in
                self?.compile("Sentry") { [weak self] in
                    guard let self else { return }
                    self.status = ""
                    self.newTab()
                    if self.subscribed { self.restoreSubscription() }
                }
            }
        } catch { status = error.localizedDescription }
    }
    func testVectors() {
        report = "Checking rotation…"
        Task {
            let ok = await Task.detached(priority:.userInitiated) {
                guard let data = try? Data(contentsOf:Assets.path("Vectors.json")) else { return false }
                return CocoaIdentity.vectors(data,extended:true)
            }.value
            report = ok ? "11 checkpoints passed across 2,502 events" : "Reference mismatch"
        }
    }
    private func compile(_ name:String, then:@escaping ()->Void) {
        status = "Preparing " + name + "…"
        do {
            let json = try Assets.text(name+".json")
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier:"DarkelfMac."+name,encodedContentRuleList:json) { [weak self] list,error in
                guard let self else { return }
                guard let list else { self.status = error?.localizedDescription ?? "Unable to compile " + name; return }
                self.lists.append(list)
                then()
            }
        } catch { status = error.localizedDescription }
    }
    private func configuration(_ identity:CocoaIdentity) -> WKWebViewConfiguration {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .nonPersistent()
        cfg.defaultWebpagePreferences.allowsContentJavaScript = javascript
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = false
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let controller = WKUserContentController()
        let preview = Preview()
        preview.browser = self
        controller.add(preview,name:"darkelfLinkPreview")
        for rule in lists { controller.add(rule) }
        if let extra { controller.add(extra) }
        func inject(_ source:String,_ time:WKUserScriptInjectionTime,_ main:Bool = false) {
            controller.addUserScript(WKUserScript(source:source,injectionTime:time,forMainFrameOnly:main))
        }
        inject(payloads["Preview"]!, .atDocumentEnd)
        // Desktop compatibility: derived material only, never native roots or session salts.
        inject("window.__darkelf_pq_seed_hex = \"\(identity.canvas)\";",.atDocumentStart)
        for name in ["Canvas","Screen","Defense","OneTap"] { inject(payloads[name]!, .atDocumentStart,name == "OneTap") }
        for name in ["HSTS","Referrer","Connect","Cleanup","Cosmetic"] { inject(payloads[name]!, .atDocumentEnd) }
        cfg.userContentController = controller
        return cfg
    }
    func newTab(_ url:URL? = nil) {
        guard ready else { return }
        let identity = CocoaIdentity()
        _ = identity.bucket
        let view = DarkelfContextWebView(
            frame:.zero,
            configuration:configuration(identity)
        )
        view.browser = self
        let tab = Page(view,identity)
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsBackForwardNavigationGestures = true
        tab.observations = [
            view.observe(\.title,options:[.new]) { [weak self] _,_ in DispatchQueue.main.async { self?.objectWillChange.send() } },
            view.observe(\.estimatedProgress,options:[.new]) { [weak self] _,_ in DispatchQueue.main.async { self?.objectWillChange.send() } },
            view.observe(\.isLoading,options:[.new]) { [weak self] _,_ in DispatchQueue.main.async { self?.objectWillChange.send() } },
            view.observe(\.url,options:[.new]) { [weak self] web,_ in DispatchQueue.main.async {
                if let self, web === self.page?.web { self.syncAddress() }
            }}
        ]
        pages.append(tab)
        select(tab)
        if let url { load(url) } else { home() }
    }
    func select(_ tab:Page) {
        active = tab.id
        preview = ""
        banner = ""
        findVisible = false
        syncAddress()
    }
    func syncAddress() {
        address = page?.web.url?.scheme == "https" ? page?.web.url?.absoluteString ?? "" : ""
    }
    func close(_ tab:Page) {
        guard let index = pages.firstIndex(where:{$0 === tab}) else { return }
        tab.dispose()
        pages.remove(at:index)
        if pages.isEmpty { newTab() }
        else if tab.id == active { select(pages[min(index,pages.count-1)]) }
    }
    func cycle(_ step:Int) {
        guard let i = pages.firstIndex(where:{$0.id == active}) else { return }
        select(pages[(i+step+pages.count)%pages.count])
    }

    func reloadPage() {
        guard ready, !locked, let tab = page else { return }

        banner = ""
        preview = ""

        let url = tab.web.url?.absoluteString ?? ""

        if url.isEmpty || url == "about:blank" {
            renderHome(tab)
        } else {
            tab.web.reload()
        }
    }

    func home() {
        guard let page else { return }
        address = ""
        renderHome(page)
    }
    private func renderHome(_ tab:Page) {
        guard let profiles else { return }
        let c = profiles.colors[accent]
        let css = profiles.css[backdrop].replacingOccurrences(of:"@R",with:String(c[0])).replacingOccurrences(of:"@G",with:String(c[1])).replacingOccurrences(of:"@B",with:String(c[2]))
        let text = homeHTML.replacingOccurrences(of:"#34C759",with:String(format:"#%02X%02X%02X",c[0],c[1],c[2]))
            .replacingOccurrences(of:"rgba(52,199,89,",with:"rgba(\(c[0]),\(c[1]),\(c[2]),")
            .replacingOccurrences(of:"</style>",with:"body{background:\(css)}@media(prefers-reduced-motion:reduce){*{animation:none!important}}</style>")
        tab.web.loadHTMLString(text,baseURL:nil)
    }
    func theme(_ color:Int?,_ style:Int?) {
        if let color { accent = color }
        if let style { backdrop = style }
        for tab in pages where tab.web.url?.absoluteString == "about:blank" && !tab.web.isLoading {
            renderHome(tab)
        }
    }
    func navigate() {
        let value = address.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        if value.contains("://") || (value.contains(".") && !value.contains(" ")) {
            guard var parts = URLComponents(string:value.contains("://") ? value : "https://"+value),
                  let scheme = parts.scheme?.lowercased(), ["http","https"].contains(scheme), parts.host != nil, parts.user == nil else { banner = "Enter an HTTPS address without credentials."; return }
            if scheme == "http" { monitor.upgrades += 1 }
            parts.scheme = "https"
            if let url = parts.url { load(url) }
        } else {
            var q = URLComponents(string:"https://lite.duckduckgo.com/lite/")!
            q.queryItems = [URLQueryItem(name:"q",value:value)]
            if let url = q.url { load(url) }
        }
    }
    func load(_ url:URL) {
        guard !locked, url.scheme == "https" else { return }
        banner = ""
        page?.web.load(URLRequest(url:url))
    }
    func show(_ next:Panel) { panel = panel == next ? nil : next }
    func toggleBookmark() {
        guard let url = page?.web.url,url.scheme == "https" else { return }
        if bookmarks.contains(url) { bookmarks.removeAll { $0 == url } } else { bookmarks.append(url) }
    }
    func zoom(_ step:CGFloat) {
        guard let web = page?.web else { return }
        web.pageZoom = step == 0 ? 1 : min(3,max(0.5,web.pageZoom+step))
        objectWillChange.send()
    }
    func closeFind() {
        findVisible = false; query = ""; banner = ""
        page?.web.find("",configuration:WKFindConfiguration()) { _ in }
    }
    func search(_ backwards:Bool = false) {
        guard !query.isEmpty else { banner = ""; return }
        let cfg = WKFindConfiguration()
        cfg.backwards = backwards
        cfg.wraps = true
        page?.web.find(query,configuration:cfg) { [weak self] result in self?.banner = result.matchFound ? "" : "No match" }
    }
    func toggleJavaScript() {
        javascript.toggle()
        for tab in pages {
            if tab.web.url?.scheme == "https" { tab.web.reload() }
        }
    }
    func activity() {
        guard lockEnabled && !locked else { return }
        if let timer = idleTimer { timer.fireDate = Date().addingTimeInterval(600); return }
        idleTimer = Timer.scheduledTimer(withTimeInterval:600,repeats:false) { [weak self] _ in
            DispatchQueue.main.async { self?.idleTimer = nil; self?.lock() }
        }
    }
    func lock() {
        guard lockEnabled else { return }
        window?.makeFirstResponder(nil)
        respond(nil)
        dismissPopup(); aboutVisible = false
        locked = true
        preview = ""
        secureStatus = ""
    }
    func authenticate(change:Bool) {
        LAContext().evaluatePolicy(.deviceOwnerAuthentication,localizedReason:change ? "Change Darkelf browser lock" : "Unlock Darkelf Cocoa") { [weak self] granted,error in
            DispatchQueue.main.async {
                guard let self else { return }
                if granted {
                    if change {
                        self.lockEnabled.toggle()
                        UserDefaults.standard.set(self.lockEnabled,forKey:"browserLock")
                    }
                    self.locked = false
                    self.activity()
                    self.secureStatus = ""
                } else { self.secureStatus = error?.localizedDescription ?? "Authentication cancelled" }
            }
        }
    }
    func wipe(reopen:Bool = true) {
        dismissPopup(); aboutVisible = false
        generation += 1
        respond(nil)
        for tab in pages { tab.dispose() }
        pages.removeAll()
        active = nil
        for task in Array(pending.values) { task.cancel { _ in } }
        pending.removeAll()
        destinations.removeAll()
        transfers.removeAll()
        completed.removeAll()
        downloadHashes.removeAll()
        bookmarks.removeAll()
        monitor = Monitor()
        salt = CocoaIdentity.salt()
        address = ""; preview = ""; query = ""; input = ""; banner = ""
        accent = 0; backdrop = 0; panel = nil
        if reopen { newTab() }
    }
    func respond(_ answer:String?) {
        let action = prompt?.reply
        prompt = nil
        input = ""
        action?(answer)
    }

    func webView(_ webView:WKWebView, decidePolicyFor action:WKNavigationAction, preferences:WKWebpagePreferences, decisionHandler:@escaping (WKNavigationActionPolicy,WKWebpagePreferences)->Void) {
        func finish(_ policy:WKNavigationActionPolicy) { decisionHandler(policy,preferences) }
        guard let tab = pages.first(where:{$0.web === webView}), let url = action.request.url else { finish(.cancel); return }
        let scheme = url.scheme?.lowercased() ?? ""
        let host = (url.host ?? "").lowercased().trimmingCharacters(in:CharacterSet(charactersIn:"."))
        let main = action.targetFrame?.isMainFrame == true
        if url.absoluteString == "about:blank" { finish(.allow); return }
        preferences.allowsContentJavaScript = javascript
        if !main && ["data","blob","about"].contains(scheme) { finish(.allow); return }
        guard !locked, url.user == nil, !host.isEmpty else { finish(.cancel); return }
        if scheme == "http", action.request.httpMethod == "GET", var parts = URLComponents(url:url,resolvingAgainstBaseURL:false) {
            parts.scheme = "https"
            finish(.cancel)
            if main, let upgraded = parts.url { monitor.upgrades += 1; webView.load(URLRequest(url:upgraded)) }
            return
        }
        guard scheme == "https" else { finish(.cancel); return }
        if monitor.remaining > 0 { finish(.cancel); banner = "Sentinel paused navigation. Open MiniAI for details."; return }
        let blocked = ["doubleclick.net","google-analytics.com","googlesyndication.com","facebook.net","googletagmanager.com"]
        if trackers.contains(where:{ host == $0 || host.hasSuffix("."+$0) }) { monitor.trackerHints += 1 }
        if blocked.contains(where:{host == $0 || host.hasSuffix("."+$0)}) {
            monitor.blocked += 1
            if main { banner = "Blocked " + host; syncAddress() }
            finish(.cancel)
            return
        }
        if action.targetFrame == nil {
            finish(.cancel)
            if action.navigationType == .linkActivated { newTab(url) }
            return
        }
        if main && requestIsolation && !tab.firstParty.isEmpty && tab.firstParty != host && action.request.httpMethod == "GET" {
            finish(.cancel)
            if pages.count < 32 { newTab(url) } else { banner = "Close a tab to continue." }
            return
        }
        if main && tab.firstParty.isEmpty { tab.firstParty = host }
        tab.identity.inspect(url,firstParty:tab.firstParty,salt:salt)
        monitor.observe(tab.identity.fingerprint)
        monitor.inspect(url,profiles:profiles)
        if monitor.remaining > 0 { finish(.cancel); banner = "Sentinel paused navigation for 120 seconds."; return }
        if action.shouldPerformDownload && action.navigationType == .linkActivated { finish(.download); return }
        finish(.allow)
    }
    func webView(_ webView:WKWebView,decidePolicyFor response:WKNavigationResponse,decisionHandler:@escaping (WKNavigationResponsePolicy)->Void) {
        let attachment = (response.response as? HTTPURLResponse)?.value(forHTTPHeaderField:"Content-Disposition")?.lowercased().contains("attachment") == true
        if response.isForMainFrame && (attachment || !response.canShowMIMEType) {
            decisionHandler(!locked && webView === page?.web && response.response.url?.scheme == "https" ? .download : .cancel)
        } else { decisionHandler(.allow) }
    }
    func webView(_ webView:WKWebView,didReceive challenge:URLAuthenticationChallenge,completionHandler:@escaping (URLSession.AuthChallengeDisposition,URLCredential?)->Void) {
        defer { completionHandler(.performDefaultHandling,nil) }
        let space = challenge.protectionSpace
        guard space.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = space.serverTrust,
              let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate], let cert = chain.first else { return }
        let fingerprint = CocoaIdentity.digest(Array(SecCertificateCopyData(cert) as Data))
        if let old = monitor.certificates[space.host], old != fingerprint { monitor.changes += 1 }
        monitor.certificates[space.host] = fingerprint
    }
    func webView(_ webView:WKWebView,didStartProvisionalNavigation navigation:WKNavigation!) {
        pages.first { $0.web === webView }?.favicon = nil
        objectWillChange.send()
    }
    func webView(_ webView:WKWebView,didFinish navigation:WKNavigation!) {
        if webView === page?.web { syncAddress(); objectWillChange.send() }
        guard let tab = pages.first(where:{ $0.web === webView }), let url = webView.url,
              url.scheme == "https" || url.scheme == "http" else { return }
        let script = """
        const links = Array.from(document.querySelectorAll('link[rel~="icon"]')).map(x => x.href);
        links.push(new URL('/favicon.ico', location.href).href);
        for (const link of links) {
            try {
                const u = new URL(link, location.href);
                if (u.origin !== location.origin) continue;
                const r = await fetch(u.href, {credentials:'omit', referrerPolicy:'no-referrer', redirect:'error', cache:'no-store'});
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
    func webView(_ webView:WKWebView,didFailProvisionalNavigation navigation:WKNavigation!,withError error:Error) {
        if webView === page?.web && (error as NSError).code != NSURLErrorCancelled {
            syncAddress()
            banner = error.localizedDescription
        }
    }
    func webView(_ webView:WKWebView,didFail navigation:WKNavigation!,withError error:Error) {
        self.webView(webView,didFailProvisionalNavigation:navigation,withError:error)
    }
    func webViewWebContentProcessDidTerminate(_ webView:WKWebView) {
        if webView === page?.web { banner = "WebKit stopped. Reload to resume." }
    }
    func webView(_ webView:WKWebView, requestMediaCapturePermissionFor origin:WKSecurityOrigin, initiatedByFrame frame:WKFrameInfo,type:WKMediaCaptureType,decisionHandler:@escaping (WKPermissionDecision)->Void) { decisionHandler(.deny) }
    private func ask(_ web:WKWebView,_ frame:WKFrameInfo,_ text:String,_ value:String?,_ reply:@escaping (String?)->Void) {
        guard web === page?.web, prompt == nil, !locked else { reply(nil); return }
        input = value ?? ""
        prompt = Prompt(host:frame.securityOrigin.host,message:String(text.prefix(800)),input:value,reply:reply)
    }
    func webView(_ webView:WKWebView,runJavaScriptAlertPanelWithMessage message:String,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping ()->Void) {
        ask(webView,frame,message,nil) { _ in completionHandler() }
    }
    func webView(_ webView:WKWebView,runJavaScriptConfirmPanelWithMessage message:String,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping (Bool)->Void) {
        ask(webView,frame,message,nil) { completionHandler($0 != nil) }
    }
    func webView(_ webView:WKWebView,runJavaScriptTextInputPanelWithPrompt prompt:String,defaultText:String?,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping (String?)->Void) {
        ask(webView,frame,prompt,defaultText ?? "",completionHandler)
    }
    func webView(_ webView:WKWebView,navigationResponse:WKNavigationResponse,didBecome download:WKDownload) { download.delegate = self }
    func webView(_ webView:WKWebView,navigationAction:WKNavigationAction,didBecome download:WKDownload) { download.delegate = self }
    func download(_ download:WKDownload,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,decisionHandler:@escaping (WKDownload.RedirectPolicy)->Void) {
        decisionHandler(request.url?.scheme == "https" && request.url?.user == nil ? .allow : .cancel)
    }
    func download(_ download:WKDownload, decideDestinationUsing response:URLResponse,suggestedFilename:String,completionHandler:@escaping (URL?)->Void) {
        guard !locked, let window, response.url?.scheme == "https",window.attachedSheet == nil else { completionHandler(nil); return }
        let save = NSSavePanel()
        save.nameFieldStringValue = (suggestedFilename as NSString).lastPathComponent
        save.message = "Saved files remain on disk after your private session ends."
        let session = generation
        save.beginSheetModal(for:window) { [weak self] result in
            guard let self, self.generation == session, !self.locked, result == .OK,let url = save.url else { completionHandler(nil); return }
            guard !FileManager.default.fileExists(atPath:url.path) else {
                self.banner = "Choose a new filename to keep the existing file."
                completionHandler(nil); return
            }
            let id = ObjectIdentifier(download)
            self.pending[id] = download
            self.transfers[id] = url.lastPathComponent
            self.destinations[id] = url
            self.panel = .downloads
            completionHandler(url)
        }
    }
    func cancel(_ id:ObjectIdentifier) {
        pending.removeValue(forKey:id)?.cancel { _ in }
        transfers[id] = nil
        destinations[id] = nil
    }
    func downloadDidFinish(_ download:WKDownload) {
        let key = ObjectIdentifier(download)
        pending[key] = nil; transfers[key] = nil
        if let file = destinations.removeValue(forKey:key) {
            completed.append(file)
            hashFile(file,verify:false)
        }
    }
    func hashFile(_ url:URL,verify:Bool) {
        let session = generation
        Task {
            let digest = await Task.detached(priority:.utility) { () -> [UInt8]? in
                guard let data = try? Data(contentsOf:url,options:.mappedIfSafe) else { return nil }
                return CocoaIdentity.digestFile(data)
            }.value
            guard generation == session else { return }
            guard let digest else { banner = "File unavailable"; return }
            if verify {
                guard let old = downloadHashes[url] else { banner = "Initial checksum not ready"; return }
                banner = digest == old ? "File matches session checksum" : "File has changed"
            } else { downloadHashes[url] = digest }
        }
    }
    func download(_ download:WKDownload,didFailWithError error:Error,resumeData:Data?) {
        let key = ObjectIdentifier(download)
        if transfers[key] != nil { banner = error.localizedDescription }
        pending[key] = nil; transfers[key] = nil; destinations[key] = nil
    }
    func snapshot() {
        let session = generation
        page?.web.takeSnapshot(with:nil) { [weak self] image,_ in
            guard let self,self.generation == session,!self.locked,let window = self.window,
                  let image,let data = image.tiffRepresentation,let bitmap = NSBitmapImageRep(data:data),
                  let png = bitmap.representation(using:.png,properties:[:]) else { return }
            let save = NSSavePanel()
            save.nameFieldStringValue = "Darkelf.png"
            save.beginSheetModal(for:window) { result in
                guard self.generation == session,!self.locked,result == .OK,let url = save.url else { return }
                do { try png.write(to:url,options:.atomic) } catch { self.banner = error.localizedDescription }
            }
        }
    }
    func subscription(_ enable:Bool) {
        guard !updating else { return }
        subscribed = enable
        UserDefaults.standard.set(enable,forKey:"easylist")
        if enable { refreshFilters() }
        else {
            replaceFilter(nil,0)
            UserDefaults.standard.removeObject(forKey:"filterDate")
            WKContentRuleListStore.default().removeContentRuleList(forIdentifier:"CocoaExtra") { _ in }
        }
    }
    private func replaceFilter(_ next: WKContentRuleList?, _ n:Int) {
        for page in pages {
            let controller = page.web.configuration.userContentController
            if let old = extra { controller.remove(old) }
            if let next { controller.add(next) }
        }
        extra = next
        filterStatus = next == nil ? "Built-in rules only" : "EasyList • \(n) rules"
    }
    private func restoreSubscription() {
        guard subscribed else { return }
        updating = true
        WKContentRuleListStore.default().lookUpContentRuleList(forIdentifier:"CocoaExtra") { [weak self] list,_ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.updating = false
                if let list { self.replaceFilter(list,UserDefaults.standard.integer(forKey:"filterCount")) }
                let stamp = UserDefaults.standard.double(forKey:"filterDate")
                if list == nil || Date().timeIntervalSince1970 - stamp >= 604800 { self.refreshFilters() }
            }
        }
    }
    private func refreshFilters() {
        guard !updating, subscribed else { return }
        updating = true
        filterStatus = "Fetching list…"
        let url = URL(string:"https://easylist-downloads.adblockplus.org/easylist.txt")!
        let session = URLSession(configuration:.ephemeral)
        session.dataTask(with:url) { [weak self] data,response,_ in
            defer { session.finishTasksAndInvalidate() }
            var parsed: (String,Int)?
            if let data, data.count < 20000000, response?.url?.scheme == "https", response?.url?.host == url.host,
               (response as? HTTPURLResponse)?.statusCode == 200, let text = String(data:data,encoding:.utf8) {
                parsed = Subscription.parse(text)
            }
            let result = parsed
            DispatchQueue.main.async {
                guard let self else { return }
                guard let (json,n) = result else {
                    self.updating = false
                    self.filterStatus = "Update failed. Previous rules retained."
                    return
                }
                self.filterStatus = "Compiling…"
                WKContentRuleListStore.default().compileContentRuleList(forIdentifier:"CocoaExtra",encodedContentRuleList:json) { [weak self] list,_ in
                    DispatchQueue.main.async {
                        guard let self else { return }
                        self.updating = false
                        guard let list else { self.filterStatus = "Compilation failed. Previous rules retained."; return }
                        self.replaceFilter(list,n)
                        UserDefaults.standard.set(n,forKey:"filterCount")
                        UserDefaults.standard.set(Date().timeIntervalSince1970,forKey:"filterDate")
                    }
                }
            }
        }.resume()
    }

}
