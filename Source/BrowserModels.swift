import AppKit
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import WebKit

enum Assets {
    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }

    static func path(_ name: String) -> URL {
        Bundle.main.resourceURL!.appendingPathComponent("CocoaData").appendingPathComponent(name)
    }
    static func text(_ name: String) throws -> String {
        try String(contentsOf: path(name), encoding: .utf8)
    }
    static func image(_ name: String) -> NSImage {
        NSImage(contentsOf: path(name)) ?? NSImage(size: NSSize(width: 32, height: 32))
    }
}
enum Panel: String, CaseIterable, Identifiable {
    case menu = "Darkelf Menu"
    case bookmarks = "Bookmarks"
    case sentinel = "MiniAI Sentinel"
    case privacy = "Privacy & Security"
    case downloads = "Downloads"
    case appearance = "Appearance"
    case shortcuts = "Shortcuts"
    case about = "About"
    case wipe = "End private session"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .menu: return "line.3.horizontal"
        case .bookmarks: return "book"
        case .sentinel: return "waveform.path.ecg"
        case .privacy: return "shield.lefthalf.filled"
        case .downloads: return "arrow.down.circle"
        case .appearance: return "paintpalette"
        case .shortcuts: return "keyboard"
        case .about: return "info.circle"
        case .wipe: return "trash"
        }
    }
}

@MainActor final class Page: Identifiable {
    let id = UUID()
    let web: WKWebView
    let identity: CocoaIdentity
    var observations = [NSKeyValueObservation]()
    var firstParty = ""
    var privacyNavigationID = UUID()
    var favicon: NSImage?
    var label: String { web.title ?? web.url?.host ?? "Home" }
    init(_ web: WKWebView, _ identity: CocoaIdentity) {
        self.web = web
        self.identity = identity
    }
    func dispose() {
        observations.removeAll()

        // Permanently suspend media in disposed tabs.
        web.setAllMediaPlaybackSuspended(true, completionHandler: nil)
        web.closeAllMediaPresentations(completionHandler: nil)
        web.stopLoading()

        // Remove the isolated SponsorBlock bridge.
        web.configuration.userContentController.removeScriptMessageHandler(
            forName: "segments",
            contentWorld: WKContentWorld.world(name: "DarkelfSponsor")
        )
        web.navigationDelegate = nil
        web.uiDelegate = nil
        web.configuration.userContentController.removeScriptMessageHandler(
            forName: "darkelfLinkPreview")
        web.configuration.userContentController.removeAllUserScripts()
        web.removeFromSuperview()
    }
}
@MainActor final class Preview: NSObject, WKScriptMessageHandler {
    weak var browser: Browser?
    func userContentController(
        _ userContentController: WKUserContentController, didReceive message: WKScriptMessage
    ) {
        guard let owner = browser, message.webView === owner.page?.web,
            let link = message.body as? String
        else { return }
        owner.preview = String(link.prefix(350))
    }
}

struct Prompt {
    var host: String
    var message: String
    var input: String?
    var reply: (String?) -> Void
}
