import AppKit
import Darwin
import QuartzCore
import SwiftUI
import WebKit

struct WebSurface: NSViewRepresentable {
    let web: WKWebView
    func makeNSView(context: Context) -> WKWebView { web }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

// Cocoa assets/nav/menu.svg in a 24-point view box.
struct CocoaMenuGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for level: CGFloat in [7, 12, 17] {
            path.move(
                to: CGPoint(x: rect.minX + rect.width / 6, y: rect.minY + rect.height * level / 24))
            path.addLine(
                to: CGPoint(x: rect.maxX - rect.width / 6, y: rect.minY + rect.height * level / 24))
        }
        return path
    }
}

struct Tool: View {
    let name: String
    let hint: String
    let selected: Bool
    let run: () -> Void
    @Environment(\.isEnabled) var enabled
    @EnvironmentObject private var browser: Browser
    @State private var hovering = false
    init(_ name: String, _ hint: String, _ selected: Bool = false, action: @escaping () -> Void) {
        self.name = name
        self.hint = hint
        self.selected = selected
        run = action
    }
    var body: some View {
        Button(action: run) {
            Group {
                if name == "line.3.horizontal" {
                    CocoaMenuGlyph().stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        .frame(width: 24, height: 24)
                } else {
                    Image(systemName: name).font(.system(size: 15, weight: .medium))
                }
            }
            .frame(width: 32, height: 32).contentShape(Rectangle())
            .foregroundStyle(browser.tint.opacity(enabled ? 1 : 0.34))
            .background(
                RoundedRectangle(cornerRadius: 9).fill(
                    browser.tint.opacity(selected ? 0.16 : (hovering ? 0.10 : 0))))
        }.buttonStyle(.plain).help(hint).accessibilityLabel(hint).onHover { hovering = $0 }
    }
}

struct TabClose: View {
    let tint: Color
    let close: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: close) {
            Image(systemName: "xmark").font(.system(size: 10, weight: .semibold))
                .foregroundStyle(hover ? Color.black : Color.primary)
                .frame(width: 18, height: 18)
                .background(hover ? tint : Color.clear, in: Circle())
                .frame(width: 22, height: 24).contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hover = $0 }
            .animation(.easeOut(duration: 0.1), value: hover)
            .help("Close tab").accessibilityLabel("Close tab")
    }
}

struct FindInput: NSViewRepresentable {
    let browser: Browser
    func makeCoordinator() -> Coordinator { Coordinator(browser) }
    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(string: browser.query)
        field.placeholderString = "Find on page"
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 13)
        field.textColor = .labelColor
        field.delegate = context.coordinator
        field.target = context.coordinator
        field.action = #selector(Coordinator.submit(_:))
        DispatchQueue.main.async { field.window?.makeFirstResponder(field) }
        return field
    }
    func updateNSView(_ field: NSTextField, context: Context) {
        if field.stringValue != browser.query { field.stringValue = browser.query }
    }
    final class Coordinator: NSObject, NSTextFieldDelegate {
        let browser: Browser
        init(_ browser: Browser) { self.browser = browser }
        func controlTextDidChange(_ notification: Notification) {
            if let field = notification.object as? NSTextField { browser.query = field.stringValue }
        }
        @objc func submit(_ sender: NSTextField) {
            Task { @MainActor [weak self] in
                self?.browser.search()
            }
        }
    }
}

struct AddressMarker: NSViewRepresentable {
    let browser: Browser
    func makeNSView(context: Context) -> NSView {
        let marker = NSView()
        browser.addressMarker = marker
        return marker
    }
    func updateNSView(_ view: NSView, context: Context) { browser.addressMarker = view }
}

struct AboutCard: View {
    @ObservedObject var browser: Browser
    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: Assets.image("darkelf-mark.png")).renderingMode(.template).resizable()
                .scaledToFit().foregroundStyle(browser.tint).frame(width: 100, height: 100)
            Text("Darkelf Cocoa").font(.largeTitle.bold()).foregroundStyle(browser.tint)
            Text("Version " + Assets.appVersion)
            Text("Private browsing for macOS").font(.headline)
            Text("Swift • AppKit • Apple WebKit").foregroundStyle(.secondary)

            Label("Darkelf Privacy Core", systemImage: "shield.checkered")
                .font(.headline)
                .foregroundStyle(browser.tint)

            Text("Privacy Core " + browser.privacyCoreVersion)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(browser.privacyCore?.status().ready == true
                 ? "Native privacy database ready"
                 : "Privacy database unavailable")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Developed by Dr. Kevin Moore").foregroundStyle(.secondary)
            Button("Close") { browser.aboutVisible = false }.keyboardShortcut(.cancelAction)
        }.frame(width: 470, height: 450)
            .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.65), radius: 24, y: 10)
            .overlay(
                RoundedRectangle(cornerRadius: 12).strokeBorder(browser.tint.opacity(0.65))
                    .allowsHitTesting(false)
            )
            .preferredColorScheme(.dark)
    }
}

struct PrivacyCoreShield: View {

    @ObservedObject var browser: Browser
    @State private var visible = false
    @State private var hovering = false

    var body: some View {
        Button {
            visible.toggle()
        } label: {
            Image(systemName: browser.privacyActive
                  ? "checkmark.shield.fill"
                  : "shield")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(
                    browser.privacyActive ? Color.green : Color.gray
                )
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.green.opacity(hovering ? 0.14 : 0))
                )
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help("Darkelf Privacy Core: " + browser.privacyLabel)
        .accessibilityLabel("Darkelf Privacy Core")
        .popover(isPresented: $visible, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Darkelf Privacy Core", systemImage: "shield.checkered")
                    .font(.headline)
                    .foregroundStyle(browser.tint)
                if let host = browser.page?.web.url?.host, !host.isEmpty {
                    Text(host)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(host)
                    Text(browser.privacyLabel)
                        .foregroundStyle(browser.privacyActive ? Color.green : Color.secondary)
                    HStack {
                        Text("Installed rules")
                        Spacer()
                        Text(browser.privacyInstalledRules.formatted()).monospacedDigit()
                    }
                    .font(.caption)
                    Button(browser.privacyActive ? "Disable for this site" : "Enable for this site") {
                        browser.changePrivacySite(!browser.privacyActive)
                    }
                    .disabled(browser.privacyBusy || browser.privacyCore == nil)
                } else {
                    Text("No website open")
                        .foregroundStyle(.secondary)
                }
                if browser.privacyBusy {
                    ProgressView().controlSize(.small)
                }
                if !browser.privacyMessage.isEmpty {
                    Text(browser.privacyMessage)
                        .font(.caption)
                        .lineLimit(2)
                        .help(browser.privacyMessage)
                }
                Divider()
                Button("Privacy & Security…") {
                    visible = false
                    browser.panel = .privacy
                }
            }
            .controlSize(.small)
            .padding(12)
            .frame(width: 196, alignment: .leading)
            .background(Color.black.opacity(0.88))
            .preferredColorScheme(.dark)
        }
    }
}

struct PrivacyCoreDetails: View {

    @ObservedObject var browser: Browser

    private func metric(
        _ label: String,
        _ value: String
    ) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .monospacedDigit()
        }
        .font(.system(size: 12))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            Label(
                browser.privacyLabel,
                systemImage: browser.privacyActive
                    ? "checkmark.shield.fill" : "shield"
            )
            .foregroundStyle(
                browser.privacyActive ? Color.green : Color.gray
            )
            .font(.headline)

            metric(
                "Website",
                browser.page?.web.url?.host ?? "Home"
            )

            metric(
                "Privacy Core",
                browser.privacyCoreVersion
            )

            metric(
                "Installed rules",
                browser.privacyInstalledRules.formatted()
            )

            metric(
                "Cosmetic database",
                (browser.privacyCore?.status().cosmeticRules ?? 0)
                    .formatted()
            )

            metric(
                "Network database",
                (browser.privacyCore?.status().networkRules ?? 0)
                    .formatted()
            )

            metric(
                "URLs sanitized this session",
                browser.privacySanitizedURLs.formatted()
            )

            Text("Network filtering remains disabled by default for website compatibility.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Button(
                browser.privacyActive
                    ? "Disable protection for this website"
                    : "Enable protection for this website"
            ) {
                browser.changePrivacySite(!browser.privacyActive)
            }
            .disabled(
                browser.privacyBusy ||
                browser.page?.web.url?.host == nil
            )

            Button("Enable global protection") {
                browser.changePrivacyGlobal(true)
            }
            .disabled(browser.privacyBusy)

            Button("Disable global protection") {
                browser.changePrivacyGlobal(false)
            }
            .disabled(browser.privacyBusy)

            Toggle(
                "Automatic filter updates",
                isOn: Binding(
                    get: { browser.privacyAutomatic },
                    set: { browser.changePrivacyAutomatic($0) }
                )
            )

            Button {
                browser.updatePrivacyDatabase()
            } label: {
                Label(
                    "Update filter databases",
                    systemImage: "arrow.clockwise"
                )
            }
            .disabled(browser.privacyBusy)

            if browser.privacyBusy {
                ProgressView()
                    .controlSize(.small)
            }

            if !browser.privacyMessage.isEmpty {
                Text(browser.privacyMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
