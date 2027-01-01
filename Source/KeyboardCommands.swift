import AppKit
import Darwin
import QuartzCore
import SwiftUI
import WebKit

extension Browser {
    func handleMenuEvent(_ event: NSEvent) -> Bool {
        if let handled = popupDisposition(event) { return handled }
        guard let window, event.window === window else { return false }
        if event.type == .keyDown && event.keyCode == 53 {
            if aboutVisible {
                aboutVisible = false
                return true
            }
            if findVisible {
                closeFind()
                return true
            }
        }
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if let handled = contextDisposition(event, window: window, flags: flags) { return handled }
        guard event.type == .keyDown, flags.contains(.command) else { return false }
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
        if let handled = editDisposition(flags, key: key) { return handled }
        return handleShortcut(event, window: window, flags: flags, key: key)
    }

    private func popupDisposition(_ event: NSEvent) -> Bool? {
        if let popup {
            let repeatedRightClick =
                event.type == .rightMouseDown
                || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))

            if repeatedRightClick {
                return true
            }

            if event.window === popup && event.type != .keyDown {
                return false
            }
            if event.type == .leftMouseDown || event.type == .keyDown {
                dismissPopup()
                if event.type == .keyDown && event.keyCode == 53 { return true }
            }
        }
        return nil
    }
    private func contextDisposition(
        _ event: NSEvent, window: NSWindow, flags: NSEvent.ModifierFlags
    ) -> Bool? {
        let right =
            event.type == .rightMouseDown
            || (event.type == .leftMouseDown && flags.contains(.control))
        if right && menuReady {
            let point = event.locationInWindow
            if let marker = addressMarker,
                marker.convert(marker.bounds, to: nil).insetBy(dx: -10, dy: -6).contains(point) {
                openNativeContext(event, editing: true)
                return true
            }
            if let web = page?.web, web.window === window,
                web.convert(web.bounds, to: nil).contains(point) {
                if event.type == .rightMouseDown {
                    return false
                }
                openNativeContext(event, editing: false)
                return true
            }
        }
        return nil
    }
    private func editDisposition(_ flags: NSEvent.ModifierFlags, key: String) -> Bool? {
        if flags == .command && key == "q" {
            NSApp.terminate(nil)
            return true
        }
        if flags == .command {
            let edit = ["x": "cut:", "c": "copy:", "v": "paste:", "a": "selectAll:", "z": "undo:"]
            if let selector = edit[key], !locked {
                return NSApp.sendAction(NSSelectorFromString(selector), to: nil, from: nil)
            }
        }
        if flags == [.command, .shift] && key == "z" && !locked {
            return NSApp.sendAction(NSSelectorFromString("redo:"), to: nil, from: nil)
        }
        return nil
    }
    private func handleShortcut(
        _ event: NSEvent, window: NSWindow, flags: NSEvent.ModifierFlags, key: String
    ) -> Bool {
        guard menuReady else { return false }
        if flags == [.command, .control] && key == "f" {
            window.toggleFullScreen(nil)
            return true
        }
        if flags == [.command, .option] && key == "i" {
            show(.sentinel)
            return true
        }
        if flags == [.command, .shift] { return handleShiftShortcut(key, event: event) }
        guard flags == .command else { return false }
        return handleCommand(key, event: event, window: window)
    }
    private func handleShiftShortcut(_ key: String, event: NSEvent) -> Bool {
        switch key {
        case "c": copyPage()
        case "v": pasteGo()
        case "b": barVisible.toggle()
        case "s": snapshot()
        case "]", "}": cycle(1)
        case "[", "{": cycle(-1)
        case "+": zoom(0.1)
        default: if event.keyCode == 51 { show(.wipe) } else { return false }
        }
        return true
    }
    private func handleCommand(_ key: String, event: NSEvent, window: NSWindow) -> Bool {
        switch key {
        case "t": newTab()
        case "w": if let page { close(page) }
        case "l": NotificationCenter.default.post(name: .focusLocation, object: nil)
        case "[": page?.web.goBack()
        case "]": page?.web.goForward()
        case "r": reloadPage()
        case "f": findVisible = true
        default: return handleViewCommand(key, event: event, window: window)
        }
        return true
    }
    private func handleViewCommand(_ key: String, event: NSEvent, window: NSWindow) -> Bool {
        switch key {
        case "d": toggleBookmark()
        case "=", "+": zoom(0.1)
        case "-": zoom(-0.1)
        case "0": zoom(0)
        case ",": show(.privacy)
        default:
            guard !(window.firstResponder is NSTextView) else { return false }
            if event.keyCode == 123 {
                page?.web.goBack()
            } else if event.keyCode == 124 {
                page?.web.goForward()
            } else {
                return false
            }
        }
        return true
    }
}
