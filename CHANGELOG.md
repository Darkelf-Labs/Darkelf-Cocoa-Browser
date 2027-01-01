# Darkelf Cocoa changes

## 8.0.1

- Split browser, navigation, menu and privacy code into focused Swift files.
- Simplified keyboard handling and context menus.
- Replaced the retired PyPI menu link with the Darkelf Labs Homebrew tap.
- Addressed SwiftLint violations across the app.

## 8.0.0

- Rebuilt the macOS interface in SwiftUI and AppKit while keeping WebKit for browsing. The universal build includes arm64 and x86_64.
- Added an inline Find bar and a glass About panel. Restored tab favicons with a shield fallback.
- Updated accent handling for browser controls and menu highlights. Addressed repeated flashing when opening context menus.
- Added window placement controls and full-screen access. See the [shortcut table](README.md#using-800).
- See [port limitations](ARCHITECTURE.md).
