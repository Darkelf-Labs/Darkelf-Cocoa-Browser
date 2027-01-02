import AppKit
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import WebKit
import DarkelfPrivacyCore

@MainActor
final class Browser: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate,
    WKDownloadDelegate {

    @Published var youtubeProtection = UserDefaults.standard.object(forKey: "dpcYTAds") as? Bool ?? true {
        didSet { UserDefaults.standard.set(youtubeProtection, forKey: "dpcYTAds") }
    }
    @Published var sponsorSkip = UserDefaults.standard.bool(forKey: "dpcSponsorSkip") {
        didSet { UserDefaults.standard.set(sponsorSkip, forKey: "dpcSponsorSkip") }
    }
    let privacyCoreVersion = "1.0.0-dev"

    @Published var privacyBusy = false
    @Published var privacySanitizedURLs = 0
    @Published var privacyMessage = ""
    @Published var privacyAutomatic =
        UserDefaults.standard.bool(forKey: "dpcAutomaticUpdates")

    var privacyInstalledRules: Int {
        guard let page else { return 0 }
        return privacyCore?.installedRules(
            for: page.web.configuration.userContentController
        ) ?? 0
    }

    var privacyActive: Bool {
        privacyInstalledRules > 0
    }

    var privacyLabel: String {
        if privacyBusy { return "Updating" }
        if privacyCore == nil { return "Unavailable" }
        return privacyActive ? "Active" : "Not active on this tab"
    }

    private(set) var privacyCore: DarkelfPrivacyController?

    @Published var pages = [Page]()
    @Published var active: UUID?
    @Published var address = ""
    @Published var preview = ""
    @Published var bookmarks = [URL]()
    @Published var barVisible = false
    @Published var panel: Panel?
    @Published var prompt: Prompt?
    @Published var input = ""
    @Published var status = "Loading Cocoa resources…"
    @Published var banner = ""
    @Published var accent = 0
    @Published var backdrop = 0
    @Published var findVisible = false
    @Published var query = ""
    @Published var javascript = true
    @Published var monitor = Monitor()
    @Published var locked = UserDefaults.standard.bool(forKey: "browserLock")
    @Published var lockEnabled = UserDefaults.standard.bool(forKey: "browserLock")
    @Published var secureStatus = ""
    @Published var lists = [WKContentRuleList]()
    @Published var filterStatus = "Built-in list"
    @Published var updating = false
    @Published var subscribed = UserDefaults.standard.bool(forKey: "easylist")
    @Published var transfers = [ObjectIdentifier: String]()
    @Published var completed = [URL]()
    @Published var requestIsolation = false
    @Published var report = "Waiting for reference tests"
    var profiles: Profiles!
    private var homeHTML = ""
    private var trackers = [String]()
    private var salt = CocoaIdentity.salt()
    var extra: WKContentRuleList?
    var pending = [ObjectIdentifier: WKDownload]()
    var destinations = [ObjectIdentifier: URL]()
    var downloadHashes = [URL: [UInt8]]()
    private var watchers = [Any]()
    private var idleTimer: Timer?
    private var started = false
    private let launchTime = ProcessInfo.processInfo.systemUptime
    private var pendingHome: UUID?
    private var presentedStartup = false

    func presentStartupWindow() {
        guard !presentedStartup, let window else { return }
        presentedStartup = true
        DispatchQueue.main.async {
            window.contentView?.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
    private var firstTab = true

    private func startupTime(_ phase: String) {
        let elapsed = ProcessInfo.processInfo.systemUptime - launchTime
        print("[Startup] " + phase + " " + String(Int(elapsed * 1000)) + " ms")
    }

    func finishStartup(_ web: WKWebView, _ phase: String) {
        guard let id = pendingHome, pages.contains(where: { $0.id == id && $0.web === web })
        else { return }
        pendingHome = nil
        startupTime(phase)
        presentStartupWindow()
    }
    private(set) var generation = 0
    weak var window: NSWindow?
    weak var addressMarker: NSView?
    var popup: NSPanel?
    @Published var aboutVisible = false
    var darkMenu: NSMenu?
    var page: Page? { pages.first { $0.id == active } }
    var ready: Bool { lists.count == 2 && status.isEmpty }
    var tint: Color {
        guard let profiles else { return .green }
        let components = profiles.colors[accent]
        return Color(
            red: Double(components[0]) / 255, green: Double(components[1]) / 255,
            blue: Double(components[2]) / 255)
    }

}

extension Browser {
    func start() {
        guard !started else { return }
        started = true
        var waitingForRules = false
        defer { if locked || !waitingForRules { presentStartupWindow() } }
        URLCache.shared = URLCache(memoryCapacity: 16_777_216, diskCapacity: 0, diskPath: nil)
        let watcher = NSEvent.addLocalMonitorForEvents(matching: [
            .keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel, .mouseMoved
        ]) { [weak self] event in
            return MainActor.assumeIsolated {
                guard let self else { return event }
                self.activity()
                return self.handleMenuEvent(event) ? nil : event
            }
        }
        if let watcher { watchers.append(watcher) }
        activity()
        do {
            profiles = try JSONDecoder().decode(
                Profiles.self, from: Data(contentsOf: Assets.path("Profiles.json")))
            trackers = try JSONDecoder().decode(
                [String].self, from: Data(contentsOf: Assets.path("Sentinel.json")))
            homeHTML = try Assets.text("Home.html")
            let data = try Data(contentsOf: Assets.path("Vectors.json"))
            guard CocoaIdentity.vectors(data, extended: false) else {
                status = "PQ compatibility check failed. Browsing paused."
                return
            }

            let privacyDirectory = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            ).appendingPathComponent(
                "DarkelfPrivacyCore",
                isDirectory: true
            )

            try FileManager.default.createDirectory(
                at: privacyDirectory,
                withIntermediateDirectories: true
            )

            let core = try DarkelfPrivacyController(
                directory: privacyDirectory
            )

            let easyList = try Assets.text(
                "PrivacyFilters/easylist.txt"
            )

            let easyPrivacy = try Assets.text(
                "PrivacyFilters/easyprivacy.txt"
            )

            try core.initialize(
                bundledFilters: easyList + "\n" + easyPrivacy
            )

            privacyCore = core

            if privacyAutomatic {
                Task { @MainActor in
                    await core.startAutomaticUpdates()
                }
            }

            let privacyStatus = core.status()

            print("===== DARKELF PRIVACY CORE =====")
            print("Ready: \(privacyStatus.ready)")
            print("Network rules: \(privacyStatus.networkRules)")
            print("Cosmetic rules: \(privacyStatus.cosmeticRules)")
            print("Total rules: \(privacyStatus.totalRules)")
            print("================================")

            report = "Initial Cocoa reference checks passed"
            startupTime("Privacy initialized")
            let completed: () -> Void = { [weak self] in
                guard let self, self.lists.count == 2 else { return }
                self.startupTime("Both rules ready")
                self.status = ""
                self.newTab()
            }
            waitingForRules = true
            status = "Preparing privacy filters…"
            compile("Rules", then: completed)
            compile("Sentry", then: completed)
        } catch { status = error.localizedDescription }
    }
    func testVectors() {
        report = "Checking rotation…"
        Task {
            let passed = await Task.detached(priority: .userInitiated) {
                guard let data = try? Data(contentsOf: Assets.path("Vectors.json")) else {
                    return false
                }
                return CocoaIdentity.vectors(data, extended: true)
            }.value
            report = passed ? "11 checkpoints passed across 2,502 events" : "Reference mismatch"
        }
    }
    private func compile(_ name: String, then: @escaping () -> Void) {
        do {
            let json = try Assets.text(name + ".json")
            WKContentRuleListStore.default().compileContentRuleList(
                forIdentifier: "DarkelfMac." + name, encodedContentRuleList: json
            ) { [weak self] list, error in
                guard let self else { return }
                guard let list else {
                    self.presentStartupWindow()
                    self.status = error?.localizedDescription ?? "Unable to compile " + name
                    return
                }
                self.lists.append(list)
                then()
            }
        } catch {
            status = error.localizedDescription
            presentStartupWindow()
        }
    }
    private func configuration(_ identity: CocoaIdentity) -> WKWebViewConfiguration {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .nonPersistent()
        cfg.defaultWebpagePreferences.allowsContentJavaScript = javascript
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = false
        cfg.preferences.isElementFullscreenEnabled = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let controller = WKUserContentController()
        let preview = Preview()
        preview.browser = self
        controller.add(preview, name: "darkelfLinkPreview")
        for rule in lists { controller.add(rule) }
        // Optional filtering is now handled by Privacy Core.
        func inject(_ source: String, _ time: WKUserScriptInjectionTime, _ main: Bool = false) {
            controller.addUserScript(
                WKUserScript(source: source, injectionTime: time, forMainFrameOnly: main))
        }
        if youtubeProtection {
            inject(WebScripts.YouTube, .atDocumentStart, true)
        }
        if sponsorSkip {
            let world = WKContentWorld.world(name: "DarkelfSponsor")
            controller.addScriptMessageHandler(DarkelfSegments(browser: self),
                contentWorld: world, name: "segments")
            controller.addUserScript(WKUserScript(source: WebScripts.SponsorBlock, injectionTime: .atDocumentEnd,
                forMainFrameOnly: true, in: world))
        }
        inject(WebScripts.Preview, .atDocumentEnd)
        // Desktop compatibility: derived material only, never native roots or session salts.
        inject("window.__darkelf_pq_seed_hex = \"\(identity.canvas)\";", .atDocumentStart)
        inject(WebScripts.Canvas, .atDocumentStart)
        inject(WebScripts.Screen, .atDocumentStart)
        inject(WebScripts.Defense, .atDocumentStart)
        inject(WebScripts.OneTap, .atDocumentStart, true)
        inject(WebScripts.HSTS, .atDocumentEnd)
        inject(WebScripts.Referrer, .atDocumentEnd)
        inject(WebScripts.Connect, .atDocumentEnd)
        inject(WebScripts.Cleanup, .atDocumentEnd)
        inject(WebScripts.Cosmetic, .atDocumentEnd)
        cfg.userContentController = controller
        return cfg
    }
    func newTab(_ url: URL? = nil) {
        guard ready else { return }
        let identity = CocoaIdentity()
        _ = identity.bucket
        let view = DarkelfContextWebView(
            frame: .zero,
            configuration: configuration(identity)
        )
        view.underPageBackgroundColor = .black
        view.browser = self
        let tab = Page(view, identity)
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsBackForwardNavigationGestures = true
        tab.observations = [
            view.observe(\.title, options: [.new]) { [weak self] _, _ in
                DispatchQueue.main.async { self?.objectWillChange.send() }
            },
            view.observe(\.estimatedProgress, options: [.new]) { [weak self] _, _ in
                DispatchQueue.main.async { self?.objectWillChange.send() }
            },
            view.observe(\.isLoading, options: [.new]) { [weak self] _, _ in
                DispatchQueue.main.async { self?.objectWillChange.send() }
            },
            view.observe(\.url, options: [.new]) { [weak self] web, _ in
                DispatchQueue.main.async {
                    if let self, web === self.page?.web { self.syncAddress() }
                }
            }
        ]
        if firstTab {
            firstTab = false
            if url == nil { pendingHome = tab.id }
        }
        pages.append(tab)
        select(tab)
        if let url { load(url) } else { home() }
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
    private func renderHome(_ tab: Page) {
        guard let profiles else { return }
        let components = profiles.colors[accent]
        let css = profiles.css[backdrop].replacingOccurrences(of: "@R", with: String(components[0]))
            .replacingOccurrences(of: "@G", with: String(components[1])).replacingOccurrences(
                of: "@B", with: String(components[2]))
        let text = homeHTML.replacingOccurrences(
            of: "#34C759",
            with: String(format: "#%02X%02X%02X", components[0], components[1], components[2])
        )
        .replacingOccurrences(
            of: "rgba(52,199,89,", with: "rgba(\(components[0]),\(components[1]),\(components[2]),"
        )
        .replacingOccurrences(
            of: "</style>",
            with:
                "body{background:\(css)}@media(prefers-reduced-motion:reduce){*{animation:none!important}}</style>"
        )
        if tab.id == pendingHome { startupTime("Home requested") }
        if tab.web.loadHTMLString(text, baseURL: nil) == nil {
            finishStartup(tab.web, "Home request failed")
            banner = "Could not open the homepage. Reload to retry."
        }
    }
    func theme(_ color: Int?, _ style: Int?) {
        if let color { accent = color }
        if let style { backdrop = style }
        for tab in pages where tab.web.url?.absoluteString == "about:blank" && !tab.web.isLoading {
            renderHome(tab)
        }
    }

}
extension Browser {
    func activity() {
        guard lockEnabled && !locked else { return }
        if let timer = idleTimer {
            timer.fireDate = Date().addingTimeInterval(600)
            return
        }
        idleTimer = Timer.scheduledTimer(withTimeInterval: 600, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
                self?.idleTimer = nil
                self?.lock()
            }
        }
    }
    func lock() {
        guard lockEnabled else { return }
        window?.makeFirstResponder(nil)
        respond(nil)
        dismissPopup()
        aboutVisible = false
        locked = true
        preview = ""
        secureStatus = ""
    }
    func authenticate(change: Bool) {
        LAContext().evaluatePolicy(
            .deviceOwnerAuthentication,
            localizedReason: change ? "Change Darkelf browser lock" : "Unlock Darkelf Cocoa"
        ) { [weak self] granted, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if granted {
                    if change {
                        self.lockEnabled.toggle()
                        UserDefaults.standard.set(self.lockEnabled, forKey: "browserLock")
                    }
                    self.locked = false
                    self.activity()
                    self.secureStatus = ""
                } else {
                    self.secureStatus = error?.localizedDescription ?? "Authentication cancelled"
                }
            }
        }
    }
    func wipe(reopen: Bool = true) {
        dismissPopup()
        aboutVisible = false
        generation += 1
        respond(nil)
        for tab in pages {
            privacyCore?.detach(
                from: tab.web.configuration.userContentController
            )
            tab.dispose()
        }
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
        privacySanitizedURLs = 0
        salt = CocoaIdentity.salt()
        address = ""
        preview = ""
        query = ""
        input = ""
        banner = ""
        accent = 0
        backdrop = 0
        panel = nil
        if reopen { newTab() }
    }
    func respond(_ answer: String?) {
        let action = prompt?.reply
        prompt = nil
        input = ""
        action?(answer)
    }

    func recordNavigation(_ tab: Page, url: URL) {
        tab.identity.inspect(url, firstParty: tab.firstParty, salt: salt)
        monitor.observe(tab.identity.fingerprint)
        monitor.inspect(url, profiles: profiles)
    }
    func recordTrackerHint(_ host: String) {
        if trackers.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
            monitor.trackerHints += 1
        }
    }

}

// Isolated-world bridge. Accept a four-hex-character prefix, never a caller-supplied URL.
private final class DarkelfNoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

@MainActor private final class DarkelfSegments: NSObject, WKScriptMessageHandlerWithReply {
    weak var browser: Browser?
    private var last = Date.distantPast
    private let session: URLSession
    init(browser: Browser) {
        self.browser = browser
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpShouldSetCookies = false
        cfg.httpCookieStorage = nil
        cfg.urlCredentialStorage = nil
        cfg.urlCache = nil
        cfg.timeoutIntervalForResource = 8
        session = URLSession(configuration: cfg, delegate: DarkelfNoRedirect(), delegateQueue: nil)
        super.init()
    }
    deinit { session.invalidateAndCancel() }

    func userContentController(_ controller: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping (Any?, String?) -> Void) {
        let origin = message.frameInfo.securityOrigin
        guard let browser, browser.sponsorSkip, browser.javascript, !browser.locked,
            message.frameInfo.isMainFrame, origin.protocol == "https",
            ["youtube.com", "www.youtube.com", "m.youtube.com"].contains(origin.host),
            origin.port == 0 || origin.port == 443,
            let prefix = message.body as? String, prefix.utf8.count == 4,
            prefix.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
            Date().timeIntervalSince(last) > 1,
            let url = URL(string: "https://sponsor.ajay.app/api/skipSegments/" + prefix +
                "?categories=%5B%22sponsor%22%5D&actionTypes=%5B%22skip%22%5D")
        else { replyHandler("[]", nil); return }
        last = Date()
        Task { @MainActor in
            var result = "[]"
            defer { replyHandler(result, nil) }
            do {
                guard let data = try await Self.read(session, url) else { return }
                guard browser.sponsorSkip, !browser.locked else { return }
                result = String(data: data, encoding: .utf8) ?? "[]"
            } catch { return }
        }
    }

    private nonisolated static func read(_ session: URLSession, _ url: URL) async throws -> Data? {
        let (bytes, response) = try await session.bytes(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
            response.expectedContentLength <= 2097152 else { return nil }
        var data = Data()
        for try await byte in bytes {
            guard data.count < 2097152 else { return nil }
            data.append(byte)
        }
        return data
    }
}
