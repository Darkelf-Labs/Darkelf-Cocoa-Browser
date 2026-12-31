import SwiftUI
import AppKit
import WebKit

struct Inspector:View {
    @ObservedObject var b:Browser
    let section:Panel
    @State private var filter = ""
    var body:some View {
        VStack(spacing:0) {
            HStack {
                if section == .menu {
                    Image(nsImage:Assets.image("darkelf-mark.png")).renderingMode(.template).resizable().scaledToFit().frame(width:21,height:21).foregroundStyle(b.tint)
                } else {
                    Tool("chevron.left","Back to menu") { b.panel = .menu }
                }
                Text(section.rawValue).font(.title3.bold())
                Spacer()
                Tool("xmark","Close panel") { b.panel = nil }
            }.padding(16)
            Divider()
            ScrollView {
                VStack(alignment:.leading,spacing:12) {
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
                }.frame(maxWidth:.infinity,alignment:.leading).padding(18)
            }
            Divider()
            HStack(spacing:2) {
                ForEach(Panel.allCases.filter { $0 != .menu }) { item in
                    Tool(item.icon,item.rawValue,item == section) { b.show(item) }
                }
            }.padding(10)
        }
        .background(Color.black.opacity(0.82))
        .background(.ultraThinMaterial)
        .overlay(alignment:.leading) {
            Rectangle().fill(b.tint.opacity(0.26)).frame(width:1).allowsHitTesting(false)
        }
    }
    @ViewBuilder private var menuContent:some View {
        heading("Page")
        if let url = b.page?.web.url, url.scheme == "https" {
            let saved = b.bookmarks.contains(url)
            action(saved ? "Remove bookmark" : "Bookmark this page",saved ? "bookmark.fill" : "bookmark") { b.toggleBookmark() }
        }
        action("Find on page","magnifyingglass") { b.findVisible = true; b.panel = nil }
        action("Save visible page","camera") { b.snapshot() }
        heading("Window")
        HStack {
            Tool("rectangle.lefthalf.filled","Left half") { b.arrange(0,0,0.5,1) }
            Tool("rectangle.righthalf.filled","Right half") { b.arrange(0.5,0,0.5,1) }
            Tool("rectangle.tophalf.filled","Top half") { b.arrange(0,0.5,1,0.5) }
            Tool("rectangle.bottomhalf.filled","Bottom half") { b.arrange(0,0,1,0.5) }
            Tool("arrow.up.left.and.arrow.down.right","Fill screen") { b.arrange(0,0,1,1) }
        }
        action("Maximize window","arrow.up.left.and.arrow.down.right") { b.panel = nil; b.arrange(0,0,1,1) }
        action("Toggle full screen","rectangle.expand.vertical") { b.panel = nil; b.window?.toggleFullScreen(nil) }
        heading("Browser")
        ForEach(Panel.allCases.filter { $0 != .menu && $0 != .wipe }) { item in
            action(item.rawValue,item.icon) { b.panel = item }
        }
        Divider()
        action(Panel.wipe.rawValue,Panel.wipe.icon) { b.panel = .wipe }
    }
    private func heading(_ value:String) -> some View {
        Text(value.uppercased()).tracking(1.3).font(.caption.bold()).foregroundStyle(.secondary).padding(.top,7)
    }
    private func metric(_ key:String,_ value:String) -> some View {
        HStack(alignment:.firstTextBaseline) {
            Text(key).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.body.monospacedDigit().weight(.medium)).multilineTextAlignment(.trailing)
        }.padding(11).background(Color.black.opacity(0.50),in:RoundedRectangle(cornerRadius:10)).overlay(RoundedRectangle(cornerRadius:10).strokeBorder(Color.white.opacity(0.09)).allowsHitTesting(false))
    }
    private func action(_ text:String,_ symbol:String,_ perform:@escaping ()->Void) -> some View {
        PanelAction(title:text,symbol:symbol,tint:b.tint,perform:perform)
    }
    @ViewBuilder private var privacy:some View {
        heading("Browsing")
        metric("Storage","Temporary per tab")
        metric("Media capture","Denied")
        Toggle("Page JavaScript",isOn:Binding(get:{ b.javascript },set:{ _ in b.toggleJavaScript() }))
        Text("Changing JavaScript reloads open websites.").font(.caption).foregroundStyle(.secondary)
        Toggle("New tab on host change",isOn:$b.requestIsolation)
        Text("Applies to main-frame GET requests. Sign-in redirects may be affected.").font(.caption).foregroundStyle(.secondary)
        heading("Content filtering")
        metric("Built-in entries","310 + 2 Sentry")
        Text("Cocoa compatibility exceptions apply to DW, media sites and verification frames.").foregroundStyle(.secondary)
        Toggle("EasyList • supported rules",isOn:Binding(get:{b.subscribed},set:{b.subscription($0)})).disabled(b.updating)
        Text(b.filterStatus).font(.caption)
        Text("Opting in contacts EasyList. Checks weekly at launch. Reload existing pages after updating.").font(.caption).foregroundStyle(.secondary)
        if b.subscribed { action("Refresh now","arrow.triangle.2.circlepath") { b.subscription(true) }.disabled(b.updating) }
        heading("Browser lock")
        Toggle("Lock after 10 minutes or minimize",isOn:Binding(get:{b.lockEnabled},set:{ _ in b.authenticate(change:true) }))
        if b.lockEnabled { action("Lock now","lock") { b.lock() } }
        if !b.secureStatus.isEmpty { Text(b.secureStatus).foregroundStyle(.secondary) }
        action("Save visible page as PNG","camera") { b.snapshot() }
    }
    @ViewBuilder private var sentinel:some View {
        let m = b.monitor
        TimelineView(.periodic(from:.now,by:1)) { _ in
            Label(m.remaining > 0 ? "Paused • \(m.remaining)s" : "Monitoring navigations",systemImage:"waveform.path.ecg")
                .foregroundStyle(m.remaining > 0 ? Color.orange : b.tint).font(.headline)
        }
        heading("PQ identity • current tab")
        if let identity = b.page?.identity {
            metric("Bucket","\(identity.bucket) / 31")
            metric("Policy counter","\(identity.counter)")
            metric("Root rotations","\(identity.rotations)")
            metric("Repeated digests","\(identity.repeats)")
            metric("Local metadata",identity.fingerprint.isEmpty ? "No tag" : "Tagged")
        }
        Text(b.report).font(.caption).foregroundStyle(.secondary)
        action("Test Cocoa reference vectors","checkmark.seal") { b.testVectors() }
        heading("Session signals")
        metric("Unique PQ tags","\(m.distinct)")
        metric("Recent tag diversity","\(m.diversity)")
        metric("Tag risk signal",m.risk)
        metric("Fingerprint URL hints","\(m.fingerprintHints)")
        metric("Tracker host matches","\(m.trackerHints)")
        metric("Login bursts","\(m.authBursts)")
        metric("Navigation events","\(m.events)")
        metric("Tracker denials","\(m.blocked)")
        metric("HTTP upgrades","\(m.upgrades)")
        metric("Certificate changes","\(m.changes)")
        metric("Static paths","\(m.staticHits)")
        metric("URL hints","\(m.hints)")
        metric("Unusual paths","\(m.suspicious)")
        metric("Traffic anomalies","\(m.bursts)")
        metric("Critical signals","\(m.critical)")
        Text("Local indicators can give false positives. Counts exclude subresource blocks inside WebKit. A changed certificate can reflect routine renewal.").font(.caption).foregroundStyle(.secondary)
    }
    @ViewBuilder private var bookmarks:some View {
        Toggle("Show bookmarks bar",isOn:$b.barVisible)
        action("Toggle current bookmark","bookmark") { b.toggleBookmark() }
        TextField("Filter saved URLs",text:$filter).textFieldStyle(.roundedBorder)
        if b.bookmarks.isEmpty { Text("Bookmarks stay in this session. Press ⌘D on a website to add one.").foregroundStyle(.secondary) }
        ForEach(b.bookmarks.filter { filter.isEmpty || $0.absoluteString.localizedCaseInsensitiveContains(filter) },id:\.self) { url in
            HStack {
                Button { b.load(url) } label:{
                    VStack(alignment:.leading) {
                        Text(url.host ?? "Website").font(.headline)
                        Text(url.absoluteString).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                    }
                }.buttonStyle(.plain)
                Spacer()
                Tool("trash","Remove bookmark") { b.bookmarks.removeAll { $0 == url } }
            }.padding(.vertical,6)
        }
    }
    @ViewBuilder private var downloads:some View {
        Text("Your files stay on disk after the session ends. Checksums are kept only for this session.").foregroundStyle(.secondary)
        if b.transfers.isEmpty && b.completed.isEmpty { metric("Downloads","None this session") }
        ForEach(Array(b.transfers.keys),id:\.self) { id in
            HStack { Text(b.transfers[id] ?? "Download");Spacer();Tool("xmark","Cancel") { b.cancel(id) } }
        }
        ForEach(b.completed,id:\.self) { url in
            HStack {
                Text(url.lastPathComponent).lineLimit(2)
                Spacer()
                Tool("checkmark.seal","Compare with original hash") { b.hashFile(url,verify:true) }
                Tool("folder","Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            }
        }
    }
    @ViewBuilder private var appearance:some View {
        heading("Accent")
        LazyVGrid(columns:[GridItem(.adaptive(minimum:61))],spacing:14) {
            ForEach(b.profiles.names.indices,id:\.self) { i in
                let c = b.profiles.colors[i]
                Button { b.theme(i,nil) } label:{
                    VStack {
                        Circle().fill(Color(red:Double(c[0])/255,green:Double(c[1])/255,blue:Double(c[2])/255))
                            .frame(width:32,height:32).overlay { if b.accent == i { Image(systemName:"checkmark").foregroundStyle(.black) } }
                        Text(b.profiles.names[i]).font(.caption)
                    }
                }.buttonStyle(.plain)
            }
        }
        heading("Homepage")
        ForEach(b.profiles.backgrounds.indices,id:\.self) { i in
            action(b.profiles.backgrounds[i],i == b.backdrop ? "checkmark.circle.fill":"circle") { b.theme(nil,i) }
        }
        HStack {
            Tool("minus","Zoom out") { b.zoom(-0.1) }
            Button("Actual size") { b.zoom(0) }
            Tool("plus","Zoom in") { b.zoom(0.1) }
        }
    }
    @ViewBuilder private var shortcuts:some View {
        metric("Focus address","⌘L")
        metric("New private tab","⌘T")
        metric("Close tab","⌘W")
        metric("Find in page","⌘F")
        metric("Bookmark","⌘D")
        metric("Toggle bookmarks bar","⇧⌘B")
        metric("MiniAI Sentinel","⌥⌘I")
        metric("Privacy","⌘,")
        metric("Snapshot","⇧⌘S")
        metric("Switch tabs","⇧⌘[ / ]")
        metric("Zoom","⌘− / ⌘=")
    }
    @ViewBuilder private var about:some View {
        Image(nsImage:Assets.image("darkelf-mark.png")).renderingMode(.template).resizable().scaledToFit().foregroundStyle(b.tint).frame(width:88,height:88)
        Text("Darkelf Cocoa").font(.title.bold())
        Text("Version 8.0.0 • Dr. Kevin Moore").foregroundStyle(.secondary)
        action("About Darkelf Cocoa","info.circle") { b.openAbout() }
        metric("Browser version","Cocoa 8.0.0")
        metric("Engine","Apple WebKit")
        metric("Host","Swift / AppKit")
        Text(ProcessInfo.processInfo.operatingSystemVersionString)
        action("Darkelf website","globe") { b.newTab(URL(string:"https://darkelfbrowser.com")) }
        action("Original source","chevron.left.forwardslash.chevron.right") { b.newTab(URL(string:"https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser")) }
        Text("Local PQ seeding does not change TLS. Browser lock restricts access to the window. Neither feature guarantees anonymity.").foregroundStyle(.secondary)
    }
    @ViewBuilder private var wipe:some View {
        Text("Close all tabs, release temporary web stores, cancel transfers and clear bookmarks, session keys and counters. Files already saved and persistent preferences remain.")
        Button("End session and start fresh",role:.destructive) { b.wipe() }.buttonStyle(.borderedProminent).tint(.red)
        Button("Keep browsing") { b.panel = nil }
    }
}

private struct PanelAction:View {
    let title:String
    let symbol:String
    let tint:Color
    let perform:()->Void
    @State private var hover = false
    var body:some View {
        Button(action:perform) {
            HStack {
                Image(systemName:symbol).frame(width:18).foregroundStyle(tint)
                Text(title).foregroundStyle(hover ? tint : Color.primary)
                Spacer()
            }.padding(11).contentShape(Rectangle())
            .background(hover ? tint.opacity(0.17) : Color.black.opacity(0.48),in:RoundedRectangle(cornerRadius:10))
            .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(tint.opacity(hover ? 0.85 : 0.23)).allowsHitTesting(false))
        }.buttonStyle(.plain).onHover { hover = $0 }
        .animation(.easeOut(duration:0.1),value:hover)
    }
}
