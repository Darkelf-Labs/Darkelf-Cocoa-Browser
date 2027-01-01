import AppKit
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import WebKit

extension Browser {
    func select(_ tab: Page) {
        active = tab.id
        preview = ""
        banner = ""
        findVisible = false
        syncAddress()
    }
    func syncAddress() {
        address = page?.web.url?.scheme == "https" ? page?.web.url?.absoluteString ?? "" : ""
    }
    func close(_ tab: Page) {
        guard let index = pages.firstIndex(where: { $0 === tab }) else { return }
        tab.dispose()
        pages.remove(at: index)
        if pages.isEmpty {
            newTab()
        } else if tab.id == active {
            select(pages[min(index, pages.count - 1)])
        }
    }
    func cycle(_ step: Int) {
        guard let index = pages.firstIndex(where: { $0.id == active }) else { return }
        select(pages[(index + step + pages.count) % pages.count])
    }

    func navigate() {
        let value = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        if value.contains("://") || (value.contains(".") && !value.contains(" ")) {
            guard
                var parts = URLComponents(
                    string: value.contains("://") ? value : "https://" + value),
                let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme),
                parts.host != nil, parts.user == nil
            else {
                banner = "Enter an HTTPS address without credentials."
                return
            }
            if scheme == "http" { monitor.upgrades += 1 }
            parts.scheme = "https"
            if let url = parts.url { load(url) }
        } else {
            var searchURL = URLComponents(string: "https://lite.duckduckgo.com/lite/")!
            searchURL.queryItems = [URLQueryItem(name: "q", value: value)]
            if let url = searchURL.url { load(url) }
        }
    }
    func load(_ url: URL) {
        guard !locked, url.scheme == "https" else { return }
        banner = ""
        page?.web.load(URLRequest(url: url))
    }
    func show(_ next: Panel) { panel = panel == next ? nil : next }
    func toggleBookmark() {
        guard let url = page?.web.url, url.scheme == "https" else { return }
        if bookmarks.contains(url) {
            bookmarks.removeAll { $0 == url }
        } else {
            bookmarks.append(url)
        }
    }
    func zoom(_ step: CGFloat) {
        guard let web = page?.web else { return }
        web.pageZoom = step == 0 ? 1 : min(3, max(0.5, web.pageZoom + step))
        objectWillChange.send()
    }
    func closeFind() {
        findVisible = false
        query = ""
        banner = ""
        page?.web.find("", configuration: WKFindConfiguration()) { _ in }
    }
    func search(_ backwards: Bool = false) {
        guard !query.isEmpty else {
            banner = ""
            return
        }
        let cfg = WKFindConfiguration()
        cfg.backwards = backwards
        cfg.wraps = true
        page?.web.find(query, configuration: cfg) { [weak self] result in
            self?.banner = result.matchFound ? "" : "No match"
        }
    }
    func toggleJavaScript() {
        javascript.toggle()
        for tab in pages where tab.web.url?.scheme == "https" {
            tab.web.reload()
        }
    }
}
