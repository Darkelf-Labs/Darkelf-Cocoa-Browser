import AppKit
import Darwin
import QuartzCore
import SwiftUI
import WebKit

private struct MenuChoice {
    let title: String
    let symbol: String
    let shortcut: String
    let enabled: Bool
    init(_ title: String, _ symbol: String, _ shortcut: String, _ enabled: Bool) {
        self.title = title
        self.symbol = symbol
        self.shortcut = shortcut
        self.enabled = enabled
    }
}
extension Browser {
    var menuReady: Bool { ready && !locked && prompt == nil }
    func styleWindow(_ host: NSWindow) {
        window = host
        host.collectionBehavior.insert(.fullScreenPrimary)
        host.appearance = NSAppearance(named: .darkAqua)
        host.backgroundColor = .black
        host.titleVisibility = .hidden
        host.titlebarAppearsTransparent = true
        host.titlebarSeparatorStyle = .none
        host.tabbingMode = .disallowed
    }
    // The AppKit application owns this menu for the entire session.
    func installMenu() {
        let root = NSMenu(title: "Main Menu")
        let parent = NSMenuItem(title: "Darkelf Cocoa", action: nil, keyEquivalent: "")
        root.addItem(parent)
        let menu = NSMenu(title: "Darkelf Cocoa")
        parent.submenu = menu
        let titles = [
            "About Darkelf Cocoa", "License & Attribution", "Darkelf on Homebrew",
            "GitHub Repository", "Hide Darkelf Cocoa", "Hide Others", "Quit Darkelf Cocoa"
        ]
        let keys = ["", "", "", "", "h", "h", "q"]
        for index in titles.indices {
            if [1, 4, 6].contains(index) { menu.addItem(.separator()) }
            let item = NSMenuItem(
                title: titles[index], action: #selector(appCommand(_:)), keyEquivalent: keys[index])
            item.keyEquivalentModifierMask = index == 5 ? [.command, .option] : [.command]
            item.tag = index
            item.target = self
            item.view = DarkelfSystemMenuRow(
                item: item,
                accent: NSColor(tint)
            )
            menu.addItem(item)
        }
        darkMenu = root
        NSApp.mainMenu = root
    }
    @objc private func appCommand(_ item: NSMenuItem) {
        dismissPopup()
        if item.tag == 6 {
            NSApp.terminate(nil)
            return
        }
        guard menuReady else { return }
        let repo = "https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser"
        switch item.tag {
        case 0: openAbout()
        case 1: newTab(URL(string: repo + "/blob/main/LICENSE"))
        case 2: newTab(URL(string: "https://github.com/Darkelf-Labs/homebrew-tap"))
        case 3: newTab(URL(string: repo))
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
    func copyPage() {
        guard let url = page?.web.url else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
    }
    func pasteGo() {
        if let value = NSPasteboard.general.string(forType: .string) {
            window?.makeFirstResponder(nil)
            address = value
            navigate()
        }
    }
    func openNativeContext(_ event: NSEvent, editing: Bool) {
        guard popup == nil, menuReady else { return }
        guard let window, let web = page?.web, let screen = window.screen else { return }
        let rows = contextChoices(editing: editing, web: web)
        if editing && !addressEditing {
            NotificationCenter.default.post(name: .focusLocation, object: nil)
        }
        let point = window.convertPoint(toScreen: event.locationInWindow)
        let bounds = screen.visibleFrame.insetBy(dx: 4, dy: 4)
        let panelHeight = CGFloat(rows.count * 34 + 16)
        let originX = max(bounds.minX, min(point.x, bounds.maxX - 258))
        let originY = max(bounds.minY, min(point.y - panelHeight, bounds.maxY - panelHeight))
        let frame = NSRect(x: originX, y: originY, width: 258, height: panelHeight)
        let panel = makeContextPanel(frame: frame)
        let surface = makeContextSurface(height: panelHeight)
        let dark = makeContextBackground(surface: surface)
        let color = NSColor(tint)
        let choose: (Int) -> Void = { [weak self, weak web] index in
            guard let self else { return }
            self.dismissPopup()
            guard self.menuReady, let web, self.page?.web === web else { return }
            if editing {
                self.performEdit(index, window: window)
            } else {
                self.performPageAction(index, web: web)
            }
        }
        for (index, row) in rows.enumerated() {
            let button = NativeGlassRow(
                title: row.title,
                symbol: row.symbol,
                shortcut: row.shortcut,
                enabled: row.enabled,
                accent: color
            ) {
                choose(index)
            }

            button.frame = NSRect(
                x: 8,
                y: panelHeight - 8 - CGFloat(index + 1) * 34,
                width: 242,
                height: 34
            )

            dark.addSubview(button)
        }

        panel.contentView = surface
        panel.setFrame(frame, display: false)

        popup = panel

        // Single presentation operation.
        // No child-window attachment or SwiftUI hosting.
        panel.orderFrontRegardless()
    }

    private func contextChoices(editing: Bool, web: WKWebView) -> [MenuChoice] {
        return editing
            ? [
                MenuChoice("Cut", "scissors", "⌘X", true),
                MenuChoice("Copy", "doc.on.doc", "⌘C", true),
                MenuChoice("Paste", "doc.on.clipboard", "⌘V", true),
                MenuChoice("Paste and Go", "arrow.right.doc.on.clipboard", "⇧⌘V", true),
                MenuChoice("Select All", "selection.pin.in.out", "⌘A", true)
            ]
            : [
                MenuChoice("Back", "chevron.left", "⌘←", web.canGoBack),
                MenuChoice("Forward", "chevron.right", "⌘→", web.canGoForward),
                MenuChoice("Reload", "arrow.clockwise", "⌘R", true),
                MenuChoice("Copy Page URL", "link", "⇧⌘C", web.url != nil),
                MenuChoice("Copy Selection", "doc.on.doc", "⌘C", true),
                MenuChoice("Select All", "selection.pin.in.out", "⌘A", true),
                MenuChoice("Find in Page", "magnifyingglass", "⌘F", true)
            ]
    }
    private func makeContextPanel(frame: NSRect) -> NSPanel {

        let panel = NSPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.animationBehavior = .none
        panel.isReleasedWhenClosed = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = true
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.acceptsMouseMovedEvents = true

        return panel
    }
    private func makeContextSurface(height: CGFloat) -> NSVisualEffectView {
        let surface = NSVisualEffectView(
            frame: NSRect(x: 0, y: 0, width: 258, height: height)
        )

        surface.material = .hudWindow
        surface.blendingMode = .behindWindow
        surface.state = .active
        surface.wantsLayer = true
        surface.layer?.cornerRadius = 14
        surface.layer?.masksToBounds = true
        return surface
    }
    private func makeContextBackground(surface: NSVisualEffectView) -> NSView {

        let color = NSColor(tint)

        let dark = NSView(frame: surface.bounds)
        dark.wantsLayer = true
        dark.layer?.backgroundColor =
            NSColor.black.withAlphaComponent(0.80).cgColor
        dark.layer?.cornerRadius = 14
        dark.layer?.borderWidth = 1
        dark.layer?.borderColor =
            color.withAlphaComponent(0.48).cgColor

        surface.addSubview(dark)

        return dark
    }
    private func performEdit(_ index: Int, window: NSWindow) {
        if index == 3 {
            pasteGo()
            return
        }
        guard addressEditing, let editor = window.firstResponder as? NSTextView else { return }
        switch index {
        case 0: editor.cut(nil)
        case 1: editor.copy(nil)
        case 2: editor.pasteAsPlainText(nil)
        default: editor.selectAll(nil)
        }

    }
    private func performPageAction(_ index: Int, web: WKWebView) {
        switch index {
        case 0: web.goBack()
        case 1: web.goForward()
        case 2: reloadPage()
        case 3: copyPage()
        case 4: pageEdit(web, "copy:")
        case 5: pageEdit(web, "selectAll:")
        default: findVisible = true
        }
    }
    private func pageEdit(_ web: WKWebView, _ selector: String) {
        guard let host = web.window else { return }
        if let responder = host.firstResponder as? NSView,
            responder === web || responder.isDescendant(of: web) {
            NSApp.sendAction(NSSelectorFromString(selector), to: nil, from: nil)
        } else {
            host.makeFirstResponder(web)
            NSApp.sendAction(NSSelectorFromString(selector), to: nil, from: nil)
        }
    }
    private var addressEditing: Bool {
        guard let marker = addressMarker, let editor = window?.firstResponder as? NSTextView else {
            return false
        }
        return marker.convert(marker.bounds, to: nil).intersects(
            editor.convert(editor.bounds, to: nil))
    }
}
