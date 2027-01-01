import AppKit
import Darwin
import QuartzCore
import SwiftUI
import WebKit

@MainActor
final class NativeGlassRow: NSButton {
    private var accentColor: NSColor = .systemGreen
    private var hoverTracking: NSTrackingArea?
    private var callback: (() -> Void)?

    init(
        title: String, symbol: String, shortcut: String,
        enabled: Bool, accent: NSColor,
        action: @escaping () -> Void
    ) {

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
        icon.frame = NSRect(x: 10, y: 8, width: 18, height: 18)
        addSubview(icon)

        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .white
        label.frame = NSRect(x: 38, y: 7, width: 150, height: 20)
        addSubview(label)

        let key = NSTextField(labelWithString: shortcut)
        key.font = .systemFont(ofSize: 12)
        key.textColor = NSColor.white.withAlphaComponent(0.55)
        key.alignment = .right
        key.frame = NSRect(x: 180, y: 7, width: 52, height: 20)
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
            options: [
                .mouseEnteredAndExited,
                .activeAlways,
                .inVisibleRect
            ],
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

@MainActor
final class DarkelfSystemMenuRow: NSView {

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
            self.shortcut =
                (option ? "⌥⌘" : "⌘")
                + item.keyEquivalent.uppercased()
        }

        super.init(frame: NSRect(x: 0, y: 0, width: 270, height: 24))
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
                roundedRect: bounds.insetBy(dx: 4, dy: 1),
                xRadius: 5,
                yRadius: 5
            ).fill()
        }

        let foreground: NSColor =
            highlighted ? .white : .labelColor

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13),
            .foregroundColor: foreground
        ]

        (caption as NSString).draw(
            at: NSPoint(x: 14, y: 4),
            withAttributes: attributes
        )

        let key = shortcut as NSString
        let size = key.size(withAttributes: attributes)

        key.draw(
            at: NSPoint(x: bounds.width - size.width - 14, y: 4),
            withAttributes: attributes
        )
    }

    override func mouseDown(with event: NSEvent) {
        guard let item,
            item.isEnabled,
            let menu = item.menu,
            let action = item.action
        else { return }

        menu.cancelTracking()
        NSApp.sendAction(action, to: item.target, from: item)
    }
}
