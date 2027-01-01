import AppKit
import Darwin
import QuartzCore
import SwiftUI
import WebKit

struct Shell: View {
    @ObservedObject var browser: Browser
    @State private var hoveredTab: UUID?
    @FocusState private var addressFocus: Bool
    private let base = Color.black
    var body: some View {
        ZStack {
            base.ignoresSafeArea()
            if browser.locked {
                lockedView
            } else if !browser.ready {
                VStack(spacing: 16) {
                    logo
                    Text("Darkelf Cocoa").font(.title.bold())
                    Text(browser.status).textSelection(.enabled).foregroundStyle(.secondary)
                }.padding(40)
            } else {
                VStack(spacing: 0) {
                    toolbar
                    tabbar
                    loadingLine
                    if browser.barVisible { bookmarkBar }
                    if !browser.banner.isEmpty {
                        HStack {
                            Text(browser.banner).lineLimit(2)
                            Spacer()
                            Tool("xmark", "Dismiss") { browser.banner = "" }
                        }
                        .padding(.horizontal, 15).background(Color.orange.opacity(0.15))
                    }
                    HStack(spacing: 0) {
                        ZStack(alignment: .bottomLeading) {
                            if let page = browser.page { WebSurface(web: page.web).id(page.id) }
                            if !browser.preview.isEmpty {
                                Text(browser.preview).lineLimit(1).truncationMode(.middle).padding(
                                    7
                                )
                                .background(
                                    .ultraThinMaterial, in: RoundedRectangle(cornerRadius: 7)
                                ).padding(8).allowsHitTesting(false)
                            }
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                            .overlay(alignment: .topTrailing) {
                                if browser.findVisible { findBar.padding(10) }
                            }
                        if let panel = browser.panel {
                            Divider()
                            Inspector(browser: browser, section: panel).id(panel).frame(width: 338)
                                .transition(.move(edge: .trailing))
                        }
                    }.animation(.easeOut(duration: 0.18), value: browser.panel)
                }.disabled(browser.prompt != nil || browser.aboutVisible)
                if browser.aboutVisible && browser.prompt == nil {
                    Color.black.opacity(0.28).ignoresSafeArea().onTapGesture {
                        browser.aboutVisible = false
                    }
                    AboutCard(browser: browser).transition(.opacity)
                }
                if let request = browser.prompt {
                    HStack(spacing: 0) {
                        Color.black.opacity(0.36).onTapGesture { browser.respond(nil) }
                        VStack(alignment: .leading, spacing: 18) {
                            Text("WEBSITE REQUEST").font(.caption.bold()).foregroundStyle(
                                .secondary)
                            Text(request.host).font(.title2.bold())
                            ScrollView {
                                Text(request.message).frame(
                                    maxWidth: .infinity, alignment: .leading)
                            }
                            if request.input != nil { TextField("Response", text: $browser.input) }
                            HStack {
                                Button("Cancel") { browser.respond(nil) }
                                Spacer()
                                Button("OK") { browser.respond(browser.input) }.buttonStyle(
                                    .borderedProminent)
                            }
                        }.padding(24).frame(width: 340).background(base)
                    }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .focusLocation)) { _ in
            addressFocus = true
            DispatchQueue.main.async {
                (browser.window?.firstResponder as? NSTextView)?.selectAll(nil)
            }
        }
    }
    private var logo: some View {
        Image(nsImage: Assets.image("darkelf-mark.png")).renderingMode(.template).resizable()
            .scaledToFit().foregroundStyle(browser.tint).frame(width: 86, height: 86)
    }
    private var lockedView: some View {
        VStack(spacing: 20) {
            logo
            Text("Browser locked").font(.title.bold())
            Text(browser.secureStatus).foregroundStyle(.secondary)
            Button("Unlock with Touch ID or password") { browser.authenticate(change: false) }
                .buttonStyle(.borderedProminent)
        }
    }
}

extension Shell {
    private var shield: some View {
        Image(nsImage: Assets.image("darkelf-mark.png")).renderingMode(.template).resizable()
            .scaledToFit().foregroundStyle(browser.tint)
    }
    private func tabSurface(_ id: UUID) -> some View {
        let active = browser.active == id
        let hover = hoveredTab == id
        let fill =
            active
            ? browser.tint.opacity(0.16)
            : (hover
                ? browser.tint.opacity(0.09)
                : Color(red: 0.09, green: 0.11, blue: 0.13, opacity: 0.95))
        let border =
            active
            ? browser.tint.opacity(0.90)
            : (hover ? browser.tint.opacity(0.42) : Color(red: 0.17, green: 0.19, blue: 0.22))
        let shape = RoundedRectangle(cornerRadius: 9)
        return shape.fill(fill).overlay(shape.strokeBorder(border, lineWidth: 1))
    }
    private func tabButton(_ tab: Page, width: CGFloat) -> some View {
        HStack(spacing: 3) {
            Button {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    browser.select(tab)
                }
            } label: {
                HStack(spacing: 7) {
                    if let icon = tab.favicon {
                        Image(nsImage: icon).resizable().scaledToFit().frame(width: 14, height: 14)
                    } else {
                        shield.frame(width: 14, height: 14)
                    }
                    Text(tab.label).lineLimit(1).truncationMode(.tail)
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            TabClose(tint: browser.tint) { browser.close(tab) }
        }.padding(.leading, 10).padding(.trailing, 4).frame(width: width, height: 33)
            .foregroundStyle(browser.active == tab.id ? browser.tint : Color.white.opacity(0.88))
            .background(tabSurface(tab.id))
            .contentShape(Rectangle())
            .onTapGesture {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    browser.select(tab)
                }
            }
            .animation(nil, value: browser.active)
            .onHover { inside in
                if inside { hoveredTab = tab.id } else if hoveredTab == tab.id { hoveredTab = nil }
            }.id(tab.id)
    }
    private var tabbar: some View {
        HStack(spacing: 0) {
            GeometryReader { area in
                let count = max(1, browser.pages.count)
                let width = min(
                    CGFloat(200),
                    max(
                        CGFloat(130),
                        ((area.size.width - CGFloat(count - 1)) / CGFloat(count)).rounded(.down)))
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 1) {
                            ForEach(browser.pages) { tab in
                                tabButton(tab, width: width)
                            }
                        }.frame(height: 38)
                    }.onChange(of: browser.active) { _, id in if let id { proxy.scrollTo(id) } }
                }
            }
            Tool("plus", "New private tab") { browser.newTab() }.frame(width: 44)
        }.frame(height: 38).background(Color.black)
    }
    private var loadingLine: some View {
        GeometryReader { area in
            if let web = browser.page?.web, web.isLoading {
                let fraction = CGFloat(min(1.0, max(0.0, web.estimatedProgress)))
                Rectangle().fill(browser.tint).frame(width: area.size.width * fraction, height: 2)
                    .animation(.linear(duration: 0.12), value: fraction)
            }
        }.frame(height: 2).clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
    private var locationBar: some View {
        let url = browser.page?.web.url
        let https = url?.scheme == "https"
        let saved = url.map { browser.bookmarks.contains($0) } ?? false
        let showLock =
            https && browser.page?.web.hasOnlySecureContent == true
            && browser.page?.web.isLoading == false && browser.address == url?.absoluteString
        return HStack(spacing: 9) {
            Image(systemName: showLock ? "lock.fill" : "magnifyingglass")
                .font(.system(size: 12, weight: .medium)).frame(width: 15)
                .foregroundStyle(browser.tint)
                .accessibilityLabel(showLock ? "HTTPS" : "Search or enter address")
            TextField("Search DuckDuckGo Lite or enter a website", text: $browser.address)
                .background(AddressMarker(browser: browser)).textFieldStyle(.plain).focused(
                    $addressFocus
                )
                .onSubmit {
                    addressFocus = false
                    browser.navigate()
                }
                .onExitCommand {
                    browser.syncAddress()
                    addressFocus = false
                }
            PrivacyCoreShield(browser: browser)

            Tool(
                saved ? "bookmark.fill" : "bookmark",
                saved ? "Remove bookmark" : "Bookmark this page"
            ) {
                browser.toggleBookmark()
            }.disabled(!https)
        }.padding(.leading, 12).padding(.trailing, 3).frame(height: 35)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
            .overlay(
                RoundedRectangle(cornerRadius: 11).strokeBorder(
                    browser.tint.opacity(addressFocus ? 1 : 0.36)
                ).allowsHitTesting(false))
    }
    private var toolbar: some View {
        HStack(spacing: 4) {
            Tool("chevron.left", "Back") { browser.page?.web.goBack() }.disabled(
                browser.page?.web.canGoBack != true)
            Tool("chevron.right", "Forward") { browser.page?.web.goForward() }.disabled(
                browser.page?.web.canGoForward != true)
            Tool(
                browser.page?.web.isLoading == true ? "xmark" : "arrow.clockwise", "Stop or reload"
            ) {
                if browser.page?.web.isLoading == true {
                    browser.page?.web.stopLoading()
                } else {
                    browser.reloadPage()
                }
            }
            locationBar.padding(.horizontal, 6)
            Tool(Panel.menu.icon, "Darkelf menu", browser.panel != nil) {
                browser.panel = browser.panel == .menu ? nil : .menu
            }
        }.padding(.horizontal, 10).frame(height: 44)
    }
    private var bookmarkBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(browser.bookmarks, id: \.self) { url in
                    Button(url.host ?? url.absoluteString) { browser.load(url) }.buttonStyle(.plain)
                        .help(url.absoluteString)
                }
            }.padding(.horizontal, 16).padding(.bottom, 8)
        }
    }
    private var findBar: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass").foregroundStyle(browser.tint).font(
                .system(size: 13))
            FindInput(browser: browser).frame(width: 210, height: 24)
            Tool("chevron.up", "Previous match") { browser.search(true) }
            Tool("chevron.down", "Next match") { browser.search() }
            Tool("xmark", "Close find") { browser.closeFind() }
        }.padding(.leading, 10).padding(.trailing, 4)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            .background(Color.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10).strokeBorder(
                    browser.tint.opacity(0.45), lineWidth: 1)
            )
            .fixedSize()
    }
}
