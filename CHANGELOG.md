# Darkelf Cocoa changes

## 8.0.0 · Unreleased

- Rebuilt the macOS interface in SwiftUI and AppKit while keeping WebKit for browsing. The universal build includes arm64 and x86_64.
- Added an inline Find bar and a glass About panel. Restored tab favicons with a shield fallback.
- Updated accent handling for browser controls and menu highlights. Addressed repeated flashing when opening context menus.
- Added window placement controls and full-screen access. See the [shortcut table](README.md#using-800).
- See [port limitations](ARCHITECTURE.md) before switching from 7.1.8.

## [7.1.8](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v.7.1.8)

- Corrected a WebKit content-rule compilation error caused by conflicting rule-trigger conditions.
- Updated the content-rule engine to **v15.33**, ensuring a fresh compiled rule list.
- Restored reliable adblocking initialization in the compiled macOS application.
- Preserved site-specific compatibility handling for CNN, GameSpot, and Deutsche Welle.
- Refined Browser Lock menu interactions and locked-state behavior.
- Improved native application-menu handling and interface stability.
- Continued improvements to window arrangement, link previews, and macOS integration.
