import Darwin
import SwiftUI
import AppKit
import QuartzCore
import WebKit


// Native AppKit accent synchronization.
@MainActor
private enum NativeAccent {
    static func sync(_ color: Color) {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB)
        else { return }

        let palette: [(Int, CGFloat, CGFloat, CGFloat)] = [
            (0, 1.00, 0.23, 0.19),
            (1, 1.00, 0.58, 0.00),
            (2, 1.00, 0.80, 0.00),
            (3, 0.20, 0.78, 0.35),
            (4, 0.00, 0.48, 1.00),
            (5, 0.69, 0.32, 0.87),
            (6, 1.00, 0.18, 0.33)
        ]

        func distance(_ item: (Int, CGFloat, CGFloat, CGFloat)) -> CGFloat {
            let r = rgb.redComponent - item.1
            let g = rgb.greenComponent - item.2
            let b = rgb.blueComponent - item.3
            return r*r + g*g + b*b
        }

        let value = palette.min {
            distance($0) < distance($1)
        }?.0 ?? 3

        UserDefaults.standard.set(value, forKey: "AppleAccentColor")
        UserDefaults.standard.synchronize()
        print("[NativeAccent] Selected macOS accent:", value)
        refresh()
    }

    static func refresh() {
        DistributedNotificationCenter.default().post(
            name: Notification.Name("AppleColorPreferencesChangedNotification"),
            object: nil
        )


    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: "AppleAccentColor")
        refresh()
    }
}

@main
@MainActor
final class DarkelfApp:NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let browser = Browser()
    private var host:NSWindow?
    static func main() {
        if CommandLine.arguments.contains("--verify-pq") {
            let data = try? Data(contentsOf: Assets.path("Vectors.json"))
            let ok = data.map { CocoaIdentity.vectors($0, extended:true) } ?? false
            print(ok ? "PASS Cocoa PQ reference checks" : "FAIL Cocoa PQ reference checks")
            Darwin.exit(ok ? 0 : 1)
        }
        let app = NSApplication.shared
        let delegate = DarkelfApp()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification:Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        NativeAccent.sync(browser.tint)
        browser.installMenu()
        let window = NSWindow(contentRect:NSMakeRect(0,0,1240,820),
            styleMask:[.titled,.closable,.miniaturizable,.resizable], backing:.buffered,defer:false)
        host = window
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.title = "Darkelf Cocoa"
        window.contentMinSize = NSSize(width:440,height:300)
        browser.styleWindow(window)
        window.contentView = NSHostingView(rootView:BrowserRoot(browser:browser))
        window.center()
        browser.start()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
    }
    func applicationDidResignActive(_ notification:Notification) { browser.dismissPopup() }
    func windowDidMiniaturize(_ notification:Notification) { browser.lock() }
    func windowWillClose(_ notification:Notification) { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification:Notification) {
        browser.wipe(reopen:false)
        NativeAccent.clear()
    }
}

private struct BrowserRoot:View {
    @ObservedObject var browser:Browser
    var body:some View {
        Shell(b:browser).frame(minWidth:440,minHeight:300)
            .environmentObject(browser).preferredColorScheme(.dark).tint(browser.tint)
            .onChange(of: browser.accent) { _, _ in
                NativeAccent.sync(browser.tint)
                DispatchQueue.main.async {
                    browser.installMenu()
                }
            }
    }
}

extension Notification.Name { static let focusLocation = Notification.Name("DarkelfLocation") }
extension Browser {
    func arrange(_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ height:CGFloat) {
        guard let window, !window.styleMask.contains(.fullScreen), let frame = window.screen?.visibleFrame else { return }
        let w = min(frame.width,max(440,frame.width*width)), h = min(frame.height,max(300,frame.height*height))
        window.setFrame(NSRect(x:min(frame.maxX-w,frame.minX+x*frame.width),y:min(frame.maxY-h,frame.minY+y*frame.height),width:w,height:h),display:true,animate:true)
    }
}

@MainActor
final class DarkelfContextWebView: WKWebView {
    weak var browser: Browser?

    override func rightMouseDown(with event: NSEvent) {
        browser?.openNativeContext(event, editing: false)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        browser?.openNativeContext(event, editing: false)
        return nil
    }
}

struct WebSurface:NSViewRepresentable {
    let web:WKWebView
    func makeNSView(context:Context)->WKWebView { web }
    func updateNSView(_ nsView:WKWebView,context:Context) {}
}

// Cocoa assets/nav/menu.svg in a 24-point view box.
struct CocoaMenuGlyph:Shape {
    func path(in rect:CGRect) -> Path {
        var path = Path()
        for y:CGFloat in [7,12,17] {
            path.move(to:CGPoint(x:rect.minX + rect.width/6,y:rect.minY + rect.height*y/24))
            path.addLine(to:CGPoint(x:rect.maxX - rect.width/6,y:rect.minY + rect.height*y/24))
        }
        return path
    }
}

struct Tool:View {
    let name:String
    let hint:String
    let selected:Bool
    let run:()->Void
    @Environment(\.isEnabled) var enabled
    @EnvironmentObject private var browser:Browser
    @State private var hovering = false
    init(_ name:String,_ hint:String,_ selected:Bool = false, action:@escaping ()->Void) {
        self.name = name; self.hint = hint; self.selected = selected; run = action
    }
    var body:some View {
        Button(action:run) {
            Group {
                if name == "line.3.horizontal" {
                    CocoaMenuGlyph().stroke(style:StrokeStyle(lineWidth:2.2,lineCap:.round)).frame(width:24,height:24)
                } else {
                    Image(systemName:name).font(.system(size:15,weight:.medium))
                }
            }
                .frame(width:32,height:32).contentShape(Rectangle())
                .foregroundStyle(browser.tint.opacity(enabled ? 1 : 0.34))
                .background(RoundedRectangle(cornerRadius:9).fill(browser.tint.opacity(selected ? 0.16 : (hovering ? 0.10 : 0))))
        }.buttonStyle(.plain).help(hint).accessibilityLabel(hint).onHover { hovering = $0 }
    }
}

private struct TabClose:View {
    let tint:Color
    let close:()->Void
    @State private var hover = false
    var body:some View {
        Button(action:close) {
            Image(systemName:"xmark").font(.system(size:10,weight:.semibold))
                .foregroundStyle(hover ? Color.black : Color.primary)
                .frame(width:18,height:18)
                .background(hover ? tint : Color.clear,in:Circle())
                .frame(width:22,height:24).contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hover = $0 }
        .animation(.easeOut(duration:0.1),value:hover)
        .help("Close tab").accessibilityLabel("Close tab")
    }
}

struct Shell:View {
    @ObservedObject var b:Browser
    @State private var hoveredTab:UUID?
    @FocusState private var addressFocus:Bool
    private let base = Color.black
    var body:some View {
        ZStack {
            base.ignoresSafeArea()
            if b.locked { lockedView }
            else if !b.ready {
                VStack(spacing:16) {
                    logo
                    Text("Darkelf Cocoa").font(.title.bold())
                    Text(b.status).textSelection(.enabled).foregroundStyle(.secondary)
                }.padding(40)
            } else {
                VStack(spacing:0) {
                    toolbar
                    tabbar
                    loadingLine
                    if b.barVisible { bookmarkBar }
                    if !b.banner.isEmpty {
                        HStack { Text(b.banner).lineLimit(2); Spacer(); Tool("xmark","Dismiss") { b.banner = "" } }
                            .padding(.horizontal,15).background(Color.orange.opacity(0.15))
                    }
                    HStack(spacing:0) {
                        ZStack(alignment:.bottomLeading) {
                            if let page = b.page { WebSurface(web:page.web).id(page.id) }
                            if !b.preview.isEmpty {
                                Text(b.preview).lineLimit(1).truncationMode(.middle).padding(7)
                                    .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:7)).padding(8).allowsHitTesting(false)
                            }
                        }.frame(maxWidth:.infinity,maxHeight:.infinity)
                        .overlay(alignment:.topTrailing) { if b.findVisible { findBar.padding(10) } }
                        if let panel = b.panel {
                            Divider()
                            Inspector(b:b,section:panel).id(panel).frame(width:338)
                                .transition(.move(edge:.trailing))
                        }
                    }.animation(.easeOut(duration:0.18),value:b.panel)
                }.disabled(b.prompt != nil || b.aboutVisible)
                if b.aboutVisible && b.prompt == nil {
                    Color.black.opacity(0.28).ignoresSafeArea().onTapGesture { b.aboutVisible = false }
                    AboutCard(browser:b).transition(.opacity)
                }
                if let request = b.prompt {
                    HStack(spacing:0) {
                        Color.black.opacity(0.36).onTapGesture { b.respond(nil) }
                        VStack(alignment:.leading,spacing:18) {
                            Text("WEBSITE REQUEST").font(.caption.bold()).foregroundStyle(.secondary)
                            Text(request.host).font(.title2.bold())
                            ScrollView { Text(request.message).frame(maxWidth:.infinity,alignment:.leading) }
                            if request.input != nil { TextField("Response",text:$b.input) }
                            HStack { Button("Cancel") { b.respond(nil) }; Spacer(); Button("OK") { b.respond(b.input) }.buttonStyle(.borderedProminent) }
                        }.padding(24).frame(width:340).background(base)
                    }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for:.focusLocation)) { _ in
            addressFocus = true
            DispatchQueue.main.async { (b.window?.firstResponder as? NSTextView)?.selectAll(nil) }
        }
    }
    private var logo:some View {
        Image(nsImage:Assets.image("darkelf-mark.png")).renderingMode(.template).resizable().scaledToFit().foregroundStyle(b.tint).frame(width:86,height:86)
    }
    private var lockedView:some View {
        VStack(spacing:20) {
            logo
            Text("Browser locked").font(.title.bold())
            Text(b.secureStatus).foregroundStyle(.secondary)
            Button("Unlock with Touch ID or password") { b.authenticate(change:false) }.buttonStyle(.borderedProminent)
        }
    }
    private var shield:some View {
        Image(nsImage:Assets.image("darkelf-mark.png")).renderingMode(.template).resizable().scaledToFit().foregroundStyle(b.tint)
    }
    private func tabSurface(_ id:UUID) -> some View {
        let active = b.active == id
        let hover = hoveredTab == id
        let fill = active ? b.tint.opacity(0.16) : (hover ? b.tint.opacity(0.09) : Color(red:0.09,green:0.11,blue:0.13,opacity:0.95))
        let border = active ? b.tint.opacity(0.90) : (hover ? b.tint.opacity(0.42) : Color(red:0.17,green:0.19,blue:0.22))
        let shape = RoundedRectangle(cornerRadius:9)
        return shape.fill(fill).overlay(shape.strokeBorder(border,lineWidth:1))
    }
    private func tabButton(_ tab:Page, width:CGFloat) -> some View {
        HStack(spacing:3) {
            Button {
                var transaction = Transaction(animation:nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    b.select(tab)
                }
            } label:{
                HStack(spacing:7) {
                    if let icon = tab.favicon { Image(nsImage:icon).resizable().scaledToFit().frame(width:14,height:14) } else { shield.frame(width:14,height:14) }
                    Text(tab.label).lineLimit(1).truncationMode(.tail)
                    Spacer(minLength:0)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            TabClose(tint:b.tint) { b.close(tab) }
        }.padding(.leading,10).padding(.trailing,4).frame(width:width,height:33)
            .foregroundStyle(b.active == tab.id ? b.tint : Color.white.opacity(0.88))
            .background(tabSurface(tab.id))
            .contentShape(Rectangle())
            .onTapGesture {
                var transaction = Transaction(animation:nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    b.select(tab)
                }
            }
            .animation(nil,value:b.active)
            .onHover { inside in
                if inside { hoveredTab = tab.id }
                else if hoveredTab == tab.id { hoveredTab = nil }
            }.id(tab.id)
    }
    private var tabbar:some View {
        HStack(spacing:0) {
            GeometryReader { area in
                let count = max(1,b.pages.count)
                let width = min(CGFloat(200),max(CGFloat(130),((area.size.width - CGFloat(count-1))/CGFloat(count)).rounded(.down)))
                ScrollViewReader { proxy in
                    ScrollView(.horizontal,showsIndicators:false) {
                        HStack(spacing:1) {
                            ForEach(b.pages) { tab in
                                tabButton(tab,width:width)
                            }
                        }.frame(height:38)
                    }.onChange(of:b.active) { _,id in if let id { proxy.scrollTo(id) } }
                }
            }
            Tool("plus","New private tab") { b.newTab() }.frame(width:44)
        }.frame(height:38).background(Color.black)
    }
    private var loadingLine:some View {
        GeometryReader { area in
            if let web = b.page?.web, web.isLoading {
                let fraction = CGFloat(min(1.0,max(0.0,web.estimatedProgress)))
                Rectangle().fill(b.tint).frame(width:area.size.width * fraction,height:2)
                    .animation(.linear(duration:0.12),value:fraction)
            }
        }.frame(height:2).clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
    private var locationBar:some View {
        let url = b.page?.web.url
        let https = url?.scheme == "https"
        let saved = url.map { b.bookmarks.contains($0) } ?? false
        let showLock = https && b.page?.web.hasOnlySecureContent == true && b.page?.web.isLoading == false && b.address == url?.absoluteString
        return HStack(spacing:9) {
            Image(systemName:showLock ? "lock.fill" : "magnifyingglass")
                .font(.system(size:12,weight:.medium)).frame(width:15)
                .foregroundStyle(b.tint)
                .accessibilityLabel(showLock ? "HTTPS" : "Search or enter address")
            TextField("Search DuckDuckGo Lite or enter a website",text:$b.address)
                .background(AddressMarker(browser:b)).textFieldStyle(.plain).focused($addressFocus)
                .onSubmit { addressFocus = false; b.navigate() }
                .onExitCommand { b.syncAddress(); addressFocus = false }
            Tool(saved ? "bookmark.fill" : "bookmark",saved ? "Remove bookmark" : "Bookmark this page") {
                b.toggleBookmark()
            }.disabled(!https)
        }.padding(.leading,12).padding(.trailing,3).frame(height:35)
        .background(Color.white.opacity(0.045),in:RoundedRectangle(cornerRadius:11))
        .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(b.tint.opacity(addressFocus ? 1 : 0.36)).allowsHitTesting(false))
    }
    private var toolbar:some View {
        HStack(spacing:4) {
            Tool("chevron.left","Back") { b.page?.web.goBack() }.disabled(b.page?.web.canGoBack != true)
            Tool("chevron.right","Forward") { b.page?.web.goForward() }.disabled(b.page?.web.canGoForward != true)
            Tool(b.page?.web.isLoading == true ? "xmark":"arrow.clockwise","Stop or reload") {
                if b.page?.web.isLoading == true { b.page?.web.stopLoading() } else { b.reloadPage() }
            }
            locationBar.padding(.horizontal,6)
            Tool(Panel.menu.icon,"Darkelf menu",b.panel != nil) {
                b.panel = b.panel == .menu ? nil : .menu
            }
        }.padding(.horizontal,10).frame(height:44)
    }
    private var bookmarkBar:some View {
        ScrollView(.horizontal,showsIndicators:false) {
            HStack {
                ForEach(b.bookmarks,id:\.self) { url in
                    Button(url.host ?? url.absoluteString) { b.load(url) }.buttonStyle(.plain).help(url.absoluteString)
                }
            }.padding(.horizontal,16).padding(.bottom,8)
        }
    }
    private var findBar:some View {
        HStack(spacing:4) {
                Image(systemName:"magnifyingglass").foregroundStyle(b.tint).font(.system(size:13))
                FindInput(browser:b).frame(width:210,height:24)
                Tool("chevron.up","Previous match") { b.search(true) }
                Tool("chevron.down","Next match") { b.search() }
                Tool("xmark","Close find") { b.closeFind() }
            }.padding(.leading,10).padding(.trailing,4)
                .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:10))
                .background(Color.black.opacity(0.75),in:RoundedRectangle(cornerRadius:10))
                .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(b.tint.opacity(0.45),lineWidth:1))
        .fixedSize()
    }
}

private struct FindInput:NSViewRepresentable {
    let browser:Browser
    func makeCoordinator() -> Coordinator { Coordinator(browser) }
    func makeNSView(context:Context) -> NSTextField {
        let field = NSTextField(string:browser.query)
        field.placeholderString = "Find on page"
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize:13)
        field.textColor = .labelColor
        field.delegate = context.coordinator
        field.target = context.coordinator
        field.action = #selector(Coordinator.submit(_:))
        DispatchQueue.main.async { field.window?.makeFirstResponder(field) }
        return field
    }
    func updateNSView(_ field:NSTextField,context:Context) {
        if field.stringValue != browser.query { field.stringValue = browser.query }
    }
    final class Coordinator:NSObject,NSTextFieldDelegate {
        let browser:Browser
        init(_ browser:Browser) { self.browser = browser }
        func controlTextDidChange(_ notification:Notification) {
            if let field = notification.object as? NSTextField { browser.query = field.stringValue }
        }
        @objc func submit(_ sender:NSTextField) {
            Task { @MainActor [weak self] in
                self?.browser.search()
            }
        }
    }
}

struct AddressMarker:NSViewRepresentable {
    let browser:Browser
    func makeNSView(context:Context)->NSView {
        let marker = NSView()
        browser.addressMarker = marker
        return marker
    }
    func updateNSView(_ view:NSView,context:Context) { browser.addressMarker = view }
}


@MainActor
private final class NativeGlassRow: NSButton {
    private var accentColor: NSColor = .systemGreen
    private var hoverTracking: NSTrackingArea?
    private var callback: (() -> Void)?

    init(title: String, symbol: String, shortcut: String,
         enabled: Bool, accent: NSColor,
         action: @escaping () -> Void) {

        super.init(frame: .zero)

        accentColor = accent
        callback = action

        self.title = ""
        self.isBordered = false
        self.isEnabled = enabled
        self.wantsLayer = true
        self.layer?.cornerRadius = 8
        self.target = self
        self.action = #selector(invoke)

        let icon = NSImageView()
        icon.image = NSImage(
            systemSymbolName: symbol,
            accessibilityDescription: nil
        )
        icon.contentTintColor = accent
        icon.frame = NSRect(x:10,y:8,width:18,height:18)
        addSubview(icon)

        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize:13,weight:.medium)
        label.textColor = .white
        label.frame = NSRect(x:38,y:7,width:150,height:20)
        addSubview(label)

        let key = NSTextField(labelWithString: shortcut)
        key.font = .systemFont(ofSize:12)
        key.textColor = NSColor.white.withAlphaComponent(0.55)
        key.alignment = .right
        key.frame = NSRect(x:180,y:7,width:52,height:20)
        addSubview(key)

        alphaValue = enabled ? 1 : 0.42
        setAccessibilityLabel(title)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) unavailable")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let hoverTracking {
            removeTrackingArea(hoverTracking)
        }

        let tracking = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited,
                      .activeAlways,
                      .inVisibleRect],
            owner: self,
            userInfo: nil
        )

        addTrackingArea(tracking)
        hoverTracking = tracking
    }

    override func mouseEntered(with event: NSEvent) {
        guard isEnabled else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.backgroundColor =
            accentColor.withAlphaComponent(0.20).cgColor
        CATransaction.commit()
    }

    override func mouseExited(with event: NSEvent) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.backgroundColor = NSColor.clear.cgColor
        CATransaction.commit()
    }

    @objc private func invoke() {
        guard isEnabled else { return }
        callback?()
    }
}

private struct GlassChoice:View {
    let title:String
    let symbol:String
    let shortcut:String
    let enabled:Bool
    let tint:Color
    let perform:()->Void
    @State private var hover = false
    var body:some View {
        Button(action:perform) {
            HStack(spacing:10) {
                Image(systemName:symbol).frame(width:18).foregroundStyle(tint)
                Text(title).font(.system(size:13,weight:.medium))
                Spacer()
                Text(shortcut).font(.system(size:12)).foregroundStyle(.secondary)
            }.padding(.horizontal,10).frame(height:34)
            .background(tint.opacity(hover && enabled ? 0.19 : 0),in:RoundedRectangle(cornerRadius:8))
            .contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.42)
        .onHover { hover = $0 }
    }
}

private struct GlassList:View {
    let rows:[(String,String,String,Bool)]
    let tint:Color
    let choose:(Int)->Void
    var body:some View {
        VStack(spacing:0) {
            ForEach(rows.indices,id:\.self) { i in
                let row = rows[i]
                GlassChoice(title:row.0,symbol:row.1,shortcut:row.2,enabled:row.3,tint:tint) { choose(i) }
            }
        }.padding(8).frame(width:258)
        .background(Color.black.opacity(0.79))
        .clipShape(RoundedRectangle(cornerRadius:14))
        .overlay(RoundedRectangle(cornerRadius:14).strokeBorder(tint.opacity(0.48)))
        .preferredColorScheme(.dark)
    }
}

private struct AboutCard:View {
    @ObservedObject var browser:Browser
    var body:some View {
        VStack(spacing:14) {
            Image(nsImage:Assets.image("darkelf-mark.png")).renderingMode(.template).resizable().scaledToFit().foregroundStyle(browser.tint).frame(width:100,height:100)
            Text("Darkelf Cocoa").font(.largeTitle.bold()).foregroundStyle(browser.tint)
            Text("Version " + (Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "8.0.0"))
            Text("Private browsing for macOS").font(.headline)
            Text("Swift • AppKit • Apple WebKit").foregroundStyle(.secondary)
            Text("Developed by Dr. Kevin Moore").foregroundStyle(.secondary)
            Button("Close") { browser.aboutVisible = false }.keyboardShortcut(.cancelAction)
        }.frame(width:470,height:360)
        .background(Color.black.opacity(0.72),in:RoundedRectangle(cornerRadius:16))
        .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:16))
        .clipShape(RoundedRectangle(cornerRadius:16))
        .shadow(color:.black.opacity(0.65),radius:24,y:10)
        .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(browser.tint.opacity(0.65)).allowsHitTesting(false))
        .preferredColorScheme(.dark)
    }
}


@MainActor
private final class DarkelfSystemMenuRow: NSView {

    private let caption: String
    private let shortcut: String
    private let accent: NSColor
    private weak var item: NSMenuItem?

    init(item: NSMenuItem, accent: NSColor) {
        self.item = item
        self.caption = item.title
        self.accent = accent

        if item.keyEquivalent.isEmpty {
            self.shortcut = ""
        } else {
            let option = item.keyEquivalentModifierMask.contains(.option)
            self.shortcut = (option ? "⌥⌘" : "⌘")
                + item.keyEquivalent.uppercased()
        }

        super.init(frame:NSRect(x:0,y:0,width:270,height:24))
        setAccessibilityLabel(caption)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) unavailable")
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let highlighted = item?.isHighlighted == true

        if highlighted {
            accent.setFill()
            NSBezierPath(
                roundedRect:bounds.insetBy(dx:4,dy:1),
                xRadius:5,
                yRadius:5
            ).fill()
        }

        let foreground: NSColor =
            highlighted ? .white : .labelColor

        let attributes: [NSAttributedString.Key:Any] = [
            .font: NSFont.systemFont(ofSize:13),
            .foregroundColor: foreground
        ]

        (caption as NSString).draw(
            at:NSPoint(x:14,y:4),
            withAttributes:attributes
        )

        let key = shortcut as NSString
        let size = key.size(withAttributes:attributes)

        key.draw(
            at:NSPoint(x:bounds.width-size.width-14,y:4),
            withAttributes:attributes
        )
    }

    override func mouseDown(with event: NSEvent) {
        guard let item,
              item.isEnabled,
              let menu = item.menu,
              let action = item.action else { return }

        menu.cancelTracking()
        NSApp.sendAction(action,to:item.target,from:item)
    }
}

extension Browser {
    private var menuReady:Bool { ready && !locked && prompt == nil }
    func styleWindow(_ host:NSWindow) {
        window = host
        host.collectionBehavior.insert(.fullScreenPrimary)
        host.appearance = NSAppearance(named:.darkAqua)
        host.backgroundColor = .black
        host.titlebarAppearsTransparent = true
        host.titlebarSeparatorStyle = .none
        host.tabbingMode = .disallowed
    }
    // The AppKit application owns this menu for the entire session.
    func installMenu() {
        let root = NSMenu(title:"Main Menu")
        let parent = NSMenuItem(title:"Darkelf Cocoa",action:nil,keyEquivalent:"")
        root.addItem(parent)
        let menu = NSMenu(title:"Darkelf Cocoa")
        parent.submenu = menu
        let titles = ["About Darkelf Cocoa","License & Attribution","Darkelf on PyPI","GitHub Repository","Hide Darkelf Cocoa","Hide Others","Quit Darkelf Cocoa"]
        let keys = ["","","","","h","h","q"]
        for i in titles.indices {
            if [1,4,6].contains(i) { menu.addItem(.separator()) }
            let item = NSMenuItem(title:titles[i],action:#selector(appCommand(_:)),keyEquivalent:keys[i])
            item.keyEquivalentModifierMask = i == 5 ? [.command,.option] : [.command]
            item.tag = i
            item.target = self
            item.view = DarkelfSystemMenuRow(
                item:item,
                accent:NSColor(tint)
            )
            menu.addItem(item)
        }
        darkMenu = root
        NSApp.mainMenu = root
    }
    @objc private func appCommand(_ item:NSMenuItem) {
        dismissPopup()
        if item.tag == 6 { NSApp.terminate(nil); return }
        guard menuReady else { return }
        let repo = "https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser"
        switch item.tag {
        case 0: openAbout()
        case 1: newTab(URL(string:repo + "/blob/main/LICENSE"))
        case 2: newTab(URL(string:"https://pypi.org/project/darkelf-cocoa/"))
        case 3: newTab(URL(string:repo))
        case 4: NSApp.hide(nil)
        case 5: NSApp.hideOtherApplications(nil)
        default: break
        }
    }
    func openAbout() {
        guard menuReady else { return }
        dismissPopup()
        window?.makeFirstResponder(nil)
        panel = nil
        aboutVisible = true
    }
    func dismissPopup() {
        guard let popup else { return }
        self.popup = nil
        popup.orderOut(nil)
    }
    private func copyPage() {
        guard let url = page?.web.url else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString,forType:.string)
    }
    private func pasteGo() {
        if let value = NSPasteboard.general.string(forType:.string) {
            window?.makeFirstResponder(nil)
            address = value
            navigate()
        }
    }
    func openNativeContext(_ event:NSEvent, editing:Bool) {
        guard popup == nil, menuReady else { return }
        guard let window,let web = page?.web,let screen = window.screen else { return }
        let rows:[(String,String,String,Bool)] = editing ? [
            ("Cut","scissors","⌘X",true),("Copy","doc.on.doc","⌘C",true),
            ("Paste","doc.on.clipboard","⌘V",true),("Paste and Go","arrow.right.doc.on.clipboard","⇧⌘V",true),
            ("Select All","selection.pin.in.out","⌘A",true)
        ] : [
            ("Back","chevron.left","⌘←",web.canGoBack),("Forward","chevron.right","⌘→",web.canGoForward),
            ("Reload","arrow.clockwise","⌘R",true),("Copy Page URL","link","⇧⌘C",web.url != nil),
            ("Copy Selection","doc.on.doc","⌘C",true),("Select All","selection.pin.in.out","⌘A",true),
            ("Find in Page","magnifyingglass","⌘F",true)
        ]
        if editing && !addressEditing {
            NotificationCenter.default.post(name:.focusLocation,object:nil)
        }
        let point = window.convertPoint(toScreen:event.locationInWindow)
        let bounds = screen.visibleFrame.insetBy(dx:4,dy:4)
        let h = CGFloat(rows.count*34+16)
        let frame = NSMakeRect(max(bounds.minX,min(point.x,bounds.maxX-258)),max(bounds.minY,min(point.y-h,bounds.maxY-h)),258,h)

        let panel = NSPanel(
            contentRect:frame,
            styleMask:[.borderless,.nonactivatingPanel],
            backing:.buffered,
            defer:false
        )

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.animationBehavior = .none
        panel.isReleasedWhenClosed = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = true
        panel.appearance = NSAppearance(named:.darkAqua)
        panel.acceptsMouseMovedEvents = true

        let surface = NSVisualEffectView(
            frame:NSRect(x:0,y:0,width:258,height:h)
        )

        surface.material = .hudWindow
        surface.blendingMode = .behindWindow
        surface.state = .active
        surface.wantsLayer = true
        surface.layer?.cornerRadius = 14
        surface.layer?.masksToBounds = true

        let color = NSColor(tint)

        let dark = NSView(frame:surface.bounds)
        dark.wantsLayer = true
        dark.layer?.backgroundColor =
            NSColor.black.withAlphaComponent(0.80).cgColor
        dark.layer?.cornerRadius = 14
        dark.layer?.borderWidth = 1
        dark.layer?.borderColor =
            color.withAlphaComponent(0.48).cgColor

        surface.addSubview(dark)

        let choose: (Int) -> Void = { [weak self, weak web] index in
            guard let self else { return }
            self.dismissPopup()
            guard self.menuReady,let web,self.page?.web === web else { return }
            if editing {
                if index == 3 { self.pasteGo(); return }
                guard self.addressEditing,let editor = window.firstResponder as? NSTextView else { return }
                switch index {
                case 0: editor.cut(nil)
                case 1: editor.copy(nil)
                case 2: editor.pasteAsPlainText(nil)
                default: editor.selectAll(nil)
                }
                return
            }
            switch index {
            case 0: web.goBack()
            case 1: web.goForward()
            case 2: self.reloadPage()
            case 3: self.copyPage()
            case 4: self.pageEdit(web,"copy:")
            case 5: self.pageEdit(web,"selectAll:")
            default: self.findVisible = true
            }
        }

        for (index,row) in rows.enumerated() {
            let button = NativeGlassRow(
                title:row.0,
                symbol:row.1,
                shortcut:row.2,
                enabled:row.3,
                accent:color
            ) {
                choose(index)
            }

            button.frame = NSRect(
                x:8,
                y:h - 8 - CGFloat(index+1)*34,
                width:242,
                height:34
            )

            dark.addSubview(button)
        }

        panel.contentView = surface
        panel.setFrame(frame,display:false)

        popup = panel

        // Single presentation operation.
        // No child-window attachment or SwiftUI hosting.
        panel.orderFrontRegardless()
    }

    private func pageEdit(_ web:WKWebView,_ selector:String) {
        guard let host = web.window else { return }
        if let responder = host.firstResponder as? NSView, responder === web || responder.isDescendant(of:web) {
            NSApp.sendAction(NSSelectorFromString(selector),to:nil,from:nil)
        } else {
            host.makeFirstResponder(web)
            NSApp.sendAction(NSSelectorFromString(selector),to:nil,from:nil)
        }
    }
    private var addressEditing:Bool {
        guard let marker = addressMarker, let editor = window?.firstResponder as? NSTextView else { return false }
        return marker.convert(marker.bounds,to:nil).intersects(editor.convert(editor.bounds,to:nil))
    }
    func handleMenuEvent(_ event:NSEvent)->Bool {
        if let popup {
            let repeatedRightClick =
                event.type == .rightMouseDown ||
                (event.type == .leftMouseDown &&
                 event.modifierFlags.contains(.control))

            if repeatedRightClick {
                return true
            }

            if event.window === popup && event.type != .keyDown {
                return false
            }
            if event.type == .leftMouseDown ||
               event.type == .keyDown {
                dismissPopup()
                if event.type == .keyDown && event.keyCode == 53 { return true }
            }
        }
        guard let window,event.window === window else { return false }
        if event.type == .keyDown && event.keyCode == 53 {
            if aboutVisible { aboutVisible = false; return true }
            if findVisible { closeFind(); return true }
        }
        let flags = event.modifierFlags.intersection([.command,.control,.option,.shift])
        let right = event.type == .rightMouseDown || (event.type == .leftMouseDown && flags.contains(.control))
        if right && menuReady {
            let point = event.locationInWindow
            if let marker = addressMarker,marker.convert(marker.bounds,to:nil).insetBy(dx:-10,dy:-6).contains(point) {
                openNativeContext(event,editing:true)
                return true
            }
            if let web = page?.web,web.window === window,web.convert(web.bounds,to:nil).contains(point) {
                if event.type == .rightMouseDown {
                    return false
                }
                openNativeContext(event,editing:false)
                return true
            }
        }
        guard event.type == .keyDown,flags.contains(.command) else { return false }
        if flags == .command && event.charactersIgnoringModifiers?.lowercased() == "q" { NSApp.terminate(nil); return true }
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
        if flags == .command {
            let edit = ["x":"cut:","c":"copy:","v":"paste:","a":"selectAll:","z":"undo:"]
            if let selector = edit[key], !locked {
                return NSApp.sendAction(NSSelectorFromString(selector),to:nil,from:nil)
            }
        }
        if flags == [.command,.shift] && key == "z" && !locked {
            return NSApp.sendAction(NSSelectorFromString("redo:"),to:nil,from:nil)
        }
        guard menuReady else { return false }
        if flags == [.command,.control] && key == "f" { window.toggleFullScreen(nil); return true }
        if flags == [.command,.option] && key == "i" { show(.sentinel); return true }
        if flags == [.command,.shift] {
            switch key {
            case "c": copyPage()
            case "v": pasteGo()
            case "b": barVisible.toggle()
            case "s": snapshot()
            case "]","}": cycle(1)
            case "[","{": cycle(-1)
            case "+": zoom(0.1)
            default: if event.keyCode == 51 { show(.wipe) } else { return false }
            }
            return true
        }
        guard flags == .command else { return false }
        switch key {
        case "t": newTab()
        case "w": if let page { close(page) }
        case "l": NotificationCenter.default.post(name:.focusLocation,object:nil)
        case "[": page?.web.goBack()
        case "]": page?.web.goForward()
        case "r": reloadPage()
        case "f": findVisible = true
        case "d": toggleBookmark()
        case "=","+": zoom(0.1)
        case "-": zoom(-0.1)
        case "0": zoom(0)
        case ",": show(.privacy)
        default:
            guard !(window.firstResponder is NSTextView) else { return false }
            if event.keyCode == 123 { page?.web.goBack() }
            else if event.keyCode == 124 { page?.web.goForward() }
            else { return false }
        }
        return true
    }
}
