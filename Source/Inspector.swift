import AppKit
import SwiftUI
import WebKit

struct Inspector: View {
    @ObservedObject var browser: Browser
    let section: Panel
    @State private var filter = ""
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if section == .menu {
                    Image(nsImage: Assets.image("darkelf-mark.png")).renderingMode(.template)
                        .resizable().scaledToFit().frame(width: 21, height: 21).foregroundStyle(
                            browser.tint)
                } else {
                    Tool("chevron.left", "Back to menu") { browser.panel = .menu }
                }
                Text(section.rawValue).font(.title3.bold())
                Spacer()
                Tool("xmark", "Close panel") { browser.panel = nil }
            }.padding(16)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch section {
                    case .menu: menuContent
                    case .privacy: privacy
                    case .appearance: appearance
                    case .sentinel: sentinel
                    case .bookmarks: bookmarks
                    case .downloads: downloads
                    case .about: about
                    case .shortcuts: shortcuts
                    case .wipe: wipe
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
            }
            Divider()
            HStack(spacing: 2) {
                ForEach(Panel.allCases.filter { $0 != .menu }) { item in
                    Tool(item.icon, item.rawValue, item == section) { browser.show(item) }
                }
            }.padding(10)
        }
        .background(Color.black.opacity(0.82))
        .background(.ultraThinMaterial)
        .overlay(alignment: .leading) {
            Rectangle().fill(browser.tint.opacity(0.26)).frame(width: 1).allowsHitTesting(false)
        }
    }
    @ViewBuilder private var menuContent: some View {
        heading("Page")
        if let url = browser.page?.web.url, url.scheme == "https" {
            let saved = browser.bookmarks.contains(url)
            action(
                saved ? "Remove bookmark" : "Bookmark this page",
                saved ? "bookmark.fill" : "bookmark"
            ) { browser.toggleBookmark() }
        }
        action("Find on page", "magnifyingglass") {
            browser.findVisible = true
            browser.panel = nil
        }
        action("Save visible page", "camera") { browser.snapshot() }
        heading("Window")
        HStack {
            Tool("rectangle.lefthalf.filled", "Left half") { browser.arrange(0, 0, 0.5, 1) }
            Tool("rectangle.righthalf.filled", "Right half") { browser.arrange(0.5, 0, 0.5, 1) }
            Tool("rectangle.tophalf.filled", "Top half") { browser.arrange(0, 0.5, 1, 0.5) }
            Tool("rectangle.bottomhalf.filled", "Bottom half") { browser.arrange(0, 0, 1, 0.5) }
            Tool("arrow.up.left.and.arrow.down.right", "Fill screen") {
                browser.arrange(0, 0, 1, 1)
            }
        }
        action("Maximize window", "arrow.up.left.and.arrow.down.right") {
            browser.panel = nil
            browser.arrange(0, 0, 1, 1)
        }
        action("Toggle full screen", "rectangle.expand.vertical") {
            browser.panel = nil
            browser.window?.toggleFullScreen(nil)
        }
        heading("Browser")
        ForEach(Panel.allCases.filter { $0 != .menu && $0 != .wipe }) { item in
            action(item.rawValue, item.icon) { browser.panel = item }
        }
        Divider()
        action(Panel.wipe.rawValue, Panel.wipe.icon) { browser.panel = .wipe }
    }
    private func heading(_ value: String) -> some View {
        Text(value.uppercased()).tracking(1.3).font(.caption.bold()).foregroundStyle(.secondary)
            .padding(.top, 7)
    }
    private func metric(_ key: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(key).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.body.monospacedDigit().weight(.medium)).multilineTextAlignment(
                .trailing)
        }.padding(11).background(Color.black.opacity(0.50), in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10).strokeBorder(Color.white.opacity(0.09))
                    .allowsHitTesting(false))
    }
    private func action(_ text: String, _ symbol: String, _ perform: @escaping () -> Void)
        -> some View {
        PanelAction(title: text, symbol: symbol, tint: browser.tint, perform: perform)
    }
    @ViewBuilder private var privacy: some View {
        heading("Browsing")
        metric("Storage", "Temporary per tab")
        metric("Media capture", "Denied")
        Toggle(
            "Page JavaScript",
            isOn: Binding(get: { browser.javascript }, set: { _ in browser.toggleJavaScript() }))
        Text("Changing JavaScript reloads open websites.").font(.caption).foregroundStyle(
            .secondary)
        Toggle("New tab on host change", isOn: $browser.requestIsolation)
        Text("Applies to main-frame GET requests. Sign-in redirects may be affected.").font(
            .caption
        ).foregroundStyle(.secondary)
        heading("Content filtering")
        metric("Built-in entries", "310 + 2 Sentry")
        Text("Cocoa compatibility exceptions apply to DW, media sites and verification frames.")
            .foregroundStyle(.secondary)
        Toggle(
            "EasyList • supported rules",
            isOn: Binding(get: { browser.subscribed }, set: { browser.subscription($0) })
        ).disabled(browser.updating)
        Text(browser.filterStatus).font(.caption)
        Text(
            "Opting in contacts EasyList. Checks weekly at launch. Reload existing pages after updating."
        ).font(.caption).foregroundStyle(.secondary)
        if browser.subscribed {
            action("Refresh now", "arrow.triangle.2.circlepath") { browser.subscription(true) }
                .disabled(browser.updating)
        }
        heading("Browser lock")
        Toggle(
            "Lock after 10 minutes or minimize",
            isOn: Binding(
                get: { browser.lockEnabled }, set: { _ in browser.authenticate(change: true) }))
        if browser.lockEnabled { action("Lock now", "lock") { browser.lock() } }
        if !browser.secureStatus.isEmpty { Text(browser.secureStatus).foregroundStyle(.secondary) }
        action("Save visible page as PNG", "camera") { browser.snapshot() }
    }
    @ViewBuilder private var sentinel: some View {
        let stats = browser.monitor
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            Label(
                stats.remaining > 0 ? "Paused • \(stats.remaining)s" : "Monitoring navigations",
                systemImage: "waveform.path.ecg"
            )
            .foregroundStyle(stats.remaining > 0 ? Color.orange : browser.tint).font(.headline)
        }
        heading("PQ identity • current tab")
        if let identity = browser.page?.identity {
            metric("Bucket", "\(identity.bucket) / 31")
            metric("Policy counter", "\(identity.counter)")
            metric("Root rotations", "\(identity.rotations)")
            metric("Repeated digests", "\(identity.repeats)")
            metric("Local metadata", identity.fingerprint.isEmpty ? "No tag" : "Tagged")
        }
        Text(browser.report).font(.caption).foregroundStyle(.secondary)
        action("Test Cocoa reference vectors", "checkmark.seal") { browser.testVectors() }
        heading("Session signals")
        metric("Unique PQ tags", "\(stats.distinct)")
        metric("Recent tag diversity", "\(stats.diversity)")
        metric("Tag risk signal", stats.risk)
        metric("Fingerprint URL hints", "\(stats.fingerprintHints)")
        metric("Tracker host matches", "\(stats.trackerHints)")
        metric("Login bursts", "\(stats.authBursts)")
        metric("Navigation events", "\(stats.events)")
        metric("Tracker denials", "\(stats.blocked)")
        metric("HTTP upgrades", "\(stats.upgrades)")
        metric("Certificate changes", "\(stats.changes)")
        metric("Static paths", "\(stats.staticHits)")
        metric("URL hints", "\(stats.hints)")
        metric("Unusual paths", "\(stats.suspicious)")
        metric("Traffic anomalies", "\(stats.bursts)")
        metric("Critical signals", "\(stats.critical)")
        Text(
            "Local indicators can give false positives. Counts exclude "
                + "subresource blocks inside WebKit. A changed certificate can reflect routine renewal."
        ).font(.caption).foregroundStyle(.secondary)
    }
}

extension Inspector {
    @ViewBuilder private var bookmarks: some View {
        Toggle("Show bookmarks bar", isOn: $browser.barVisible)
        action("Toggle current bookmark", "bookmark") { browser.toggleBookmark() }
        TextField("Filter saved URLs", text: $filter).textFieldStyle(.roundedBorder)
        if browser.bookmarks.isEmpty {
            Text("Bookmarks stay in this session. Press ⌘D on a website to add one.")
                .foregroundStyle(.secondary)
        }
        ForEach(
            browser.bookmarks.filter {
                filter.isEmpty || $0.absoluteString.localizedCaseInsensitiveContains(filter)
            }, id: \.self
        ) { url in
            HStack {
                Button {
                    browser.load(url)
                } label: {
                    VStack(alignment: .leading) {
                        Text(url.host ?? "Website").font(.headline)
                        Text(url.absoluteString).lineLimit(1).truncationMode(.middle)
                            .foregroundStyle(.secondary)
                    }
                }.buttonStyle(.plain)
                Spacer()
                Tool("trash", "Remove bookmark") { browser.bookmarks.removeAll { $0 == url } }
            }.padding(.vertical, 6)
        }
    }
    @ViewBuilder private var downloads: some View {
        Text("Saved files remain on disk. Checksums last for this session.").foregroundStyle(
            .secondary)
        if browser.transfers.isEmpty && browser.completed.isEmpty {
            metric("Downloads", "None this session")
        }
        ForEach(Array(browser.transfers.keys), id: \.self) { id in
            HStack {
                Text(browser.transfers[id] ?? "Download")
                Spacer()
                Tool("xmark", "Cancel") { browser.cancel(id) }
            }
        }
        ForEach(browser.completed, id: \.self) { url in
            HStack {
                Text(url.lastPathComponent).lineLimit(2)
                Spacer()
                Tool("checkmark.seal", "Compare with original hash") {
                    browser.hashFile(url, verify: true)
                }
                Tool("folder", "Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }
        }
    }
    @ViewBuilder private var appearance: some View {
        heading("Accent")
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 61))], spacing: 14) {
            ForEach(browser.profiles.names.indices, id: \.self) { index in
                let components = browser.profiles.colors[index]
                Button {
                    browser.theme(index, nil)
                } label: {
                    VStack {
                        Circle().fill(
                            Color(
                                red: Double(components[0]) / 255,
                                green: Double(components[1]) / 255,
                                blue: Double(components[2]) / 255)
                        )
                        .frame(width: 32, height: 32).overlay {
                            if browser.accent == index {
                                Image(systemName: "checkmark").foregroundStyle(.black)
                            }
                        }
                        Text(browser.profiles.names[index]).font(.caption)
                    }
                }.buttonStyle(.plain)
            }
        }
        heading("Homepage")
        ForEach(browser.profiles.backgrounds.indices, id: \.self) { index in
            action(
                browser.profiles.backgrounds[index],
                index == browser.backdrop ? "checkmark.circle.fill" : "circle"
            ) { browser.theme(nil, index) }
        }
        HStack {
            Tool("minus", "Zoom out") { browser.zoom(-0.1) }
            Button("Actual size") { browser.zoom(0) }
            Tool("plus", "Zoom in") { browser.zoom(0.1) }
        }
    }
}

extension Inspector {
    @ViewBuilder private var shortcuts: some View {
        metric("Focus address", "⌘L")
        metric("New private tab", "⌘T")
        metric("Close tab", "⌘W")
        metric("Find in page", "⌘F")
        metric("Bookmark", "⌘D")
        metric("Toggle bookmarks bar", "⇧⌘B")
        metric("MiniAI Sentinel", "⌥⌘I")
        metric("Privacy", "⌘,")
        metric("Snapshot", "⇧⌘S")
        metric("Switch tabs", "⇧⌘[ / ]")
        metric("Zoom", "⌘− / ⌘=")
    }
    @ViewBuilder private var about: some View {
        Image(nsImage: Assets.image("darkelf-mark.png")).renderingMode(.template).resizable()
            .scaledToFit().foregroundStyle(browser.tint).frame(width: 88, height: 88)
        Text("Darkelf Cocoa").font(.title.bold())
        Text("Version 8.0.1 • Dr. Kevin Moore").foregroundStyle(.secondary)
        action("About Darkelf Cocoa", "info.circle") { browser.openAbout() }
        metric("Browser version", "Cocoa 8.0.1")
        metric("Engine", "Apple WebKit")
        metric("Host", "Swift / AppKit")
        Text(ProcessInfo.processInfo.operatingSystemVersionString)
        action("Darkelf website", "globe") {
            browser.newTab(URL(string: "https://darkelfbrowser.com"))
        }
        action("Original source", "chevron.left.forwardslash.chevron.right") {
            browser.newTab(URL(string: "https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser"))
        }
        Text(
            "Local PQ seeding does not change TLS. "
                + "Browser lock restricts access to the window. "
                + "Neither feature guarantees anonymity."
        ).foregroundStyle(.secondary)
    }
    @ViewBuilder private var wipe: some View {
        Text(
            "Close all tabs, release temporary web stores, cancel transfers "
                + "and clear bookmarks, session keys and counters. "
                + "Files already saved and persistent preferences remain."
        )
        Button("End session and start fresh", role: .destructive) { browser.wipe() }.buttonStyle(
            .borderedProminent
        ).tint(.red)
        Button("Keep browsing") { browser.panel = nil }
    }
}

private struct PanelAction: View {
    let title: String
    let symbol: String
    let tint: Color
    let perform: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: perform) {
            HStack {
                Image(systemName: symbol).frame(width: 18).foregroundStyle(tint)
                Text(title).foregroundStyle(hover ? tint : Color.primary)
                Spacer()
            }.padding(11).contentShape(Rectangle())
                .background(
                    hover ? tint.opacity(0.17) : Color.black.opacity(0.48),
                    in: RoundedRectangle(cornerRadius: 10)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10).strokeBorder(
                        tint.opacity(hover ? 0.85 : 0.23)
                    ).allowsHitTesting(false))
        }.buttonStyle(.plain).onHover { hover = $0 }
            .animation(.easeOut(duration: 0.1), value: hover)
    }
}
