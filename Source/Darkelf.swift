import AppKit
import Darwin
import QuartzCore
import SwiftUI
import WebKit

// Native AppKit accent synchronization.
@MainActor
private enum NativeAccent {
    static func sync(_ color: Color) {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB)
        else { return }

        struct Swatch {
            let code: Int
            let red, green, blue: CGFloat
        }
        let palette: [Swatch] = [
            Swatch(code: 0, red: 1.00, green: 0.23, blue: 0.19),
            Swatch(code: 1, red: 1.00, green: 0.58, blue: 0.00),
            Swatch(code: 2, red: 1.00, green: 0.80, blue: 0.00),
            Swatch(code: 3, red: 0.20, green: 0.78, blue: 0.35),
            Swatch(code: 4, red: 0.00, green: 0.48, blue: 1.00),
            Swatch(code: 5, red: 0.69, green: 0.32, blue: 0.87),
            Swatch(code: 6, red: 1.00, green: 0.18, blue: 0.33)
        ]

        func distance(_ item: Swatch) -> CGFloat {
            let redDelta = rgb.redComponent - item.red
            let greenDelta = rgb.greenComponent - item.green
            let blueDelta = rgb.blueComponent - item.blue
            return redDelta * redDelta + greenDelta * greenDelta + blueDelta * blueDelta
        }

        let value =
            palette.min {
                distance($0) < distance($1)
            }?.code ?? 3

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
final class DarkelfApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let browser = Browser()
    private var host: NSWindow?
    static func main() {
        if CommandLine.arguments.contains("--verify-pq") {
            let data = try? Data(contentsOf: Assets.path("Vectors.json"))
            let passed = data.map { CocoaIdentity.vectors($0, extended: true) } ?? false
            print(passed ? "PASS Cocoa PQ reference checks" : "FAIL Cocoa PQ reference checks")
            Darwin.exit(passed ? 0 : 1)
        }
        let app = NSApplication.shared
        let delegate = DarkelfApp()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        NativeAccent.sync(browser.tint)
        browser.installMenu()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1240, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered,
            defer: false)
        host = window
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.title = "Darkelf Cocoa"
        window.contentMinSize = NSSize(width: 440, height: 300)
        browser.styleWindow(window)
        window.contentView = NSHostingView(rootView: BrowserRoot(browser: browser))
        window.center()
        window.isOpaque = true
        browser.start()
        // A failed resource load or a slow WebKit process must never strand a hidden window.
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.browser.presentStartupWindow()
        }
    }
    func applicationDidResignActive(_ notification: Notification) { browser.dismissPopup() }
    func windowDidMiniaturize(_ notification: Notification) { browser.lock() }
    func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        browser.wipe(reopen: false)
        NativeAccent.clear()
    }
}

private struct BrowserRoot: View {
    @ObservedObject var browser: Browser
    var body: some View {
        Shell(browser: browser).frame(minWidth: 440, minHeight: 300)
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
    func arrange(_ horizontal: CGFloat, _ vertical: CGFloat, _ width: CGFloat, _ height: CGFloat) {
        guard let window, !window.styleMask.contains(.fullScreen),
            let frame = window.screen?.visibleFrame
        else { return }
        let targetWidth = min(frame.width, max(440, frame.width * width))
        let targetHeight = min(frame.height, max(300, frame.height * height))
        window.setFrame(
            NSRect(
                x: min(frame.maxX - targetWidth, frame.minX + horizontal * frame.width),
                y: min(frame.maxY - targetHeight, frame.minY + vertical * frame.height),
                width: targetWidth, height: targetHeight), display: true, animate: true)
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
