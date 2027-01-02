# Darkelf Cocoa changes

## [8.0.7](docs/RELEASE-8.0.7.md)

- Open the browser window when the first homepage finishes loading. Remove the temporary shield screen on unlocked startup.
- Request both WebKit rule lists concurrently and wait for both before opening the first tab.

## [8.0.6](docs/RELEASE-8.0.6.md)

- This release supports Apple Silicon Macs only (arm64, macOS 14 or later).
- The toolbar shield opens a smaller Privacy Core panel. Check protection for the current website and open Privacy & Security for detailed controls.
- Both About views show 8.0.6 from the application bundle.
- The Apple Silicon installer includes a branded background and a custom mounted volume icon.

## 8.0.5 · Build 6

- Both About views display the version from the installed application bundle.
- WebKit uses JavaScript compiled into the application. Build checks compare the embedded scripts with all 12 reviewed JavaScript files.
- Release checks compare the bundled artwork, scripts, filters and notices against the source files.

## 8.0.4 · Build 5

- Added built-in YouTube ad blocking. Darkelf filters video ads locally and hides promotional cards by default.
- Added optional SponsorBlock skipping for marked sponsor segments. Direct lookups disclose an IP address and a short video hash prefix.
- Added a Safari-style user agent for YouTube and separate Privacy switches for new tabs.
- Updated tab disposal to suspend media and close video presentations. Test tab closure separately from switching tabs.
- Added offline player and sponsor fixtures. See the [release notes](docs/RELEASE-8.0.4.md) for highlights and playback test results.

## 8.0.3 · Build 4

- Integrated Darkelf Privacy Core with native WebKit filtering, partitioned cosmetic rules and site exceptions.
- Added protection status and refresh controls. Broad Privacy Core network filtering defaults to off for site compatibility.
- Distributed an Apple Silicon DMG. [Release and checksum](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.3)

## 8.0.2

[Release and checksum](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.2) · [Installation](INSTALL.md)

- Restored WebKit fullscreen requests for video players and other page elements.
- Hid the window title beside the macOS traffic lights while retaining the window controls.
- Clarified what the MiniAI Sentinel session counters include. Detection rules are unchanged.

## 8.0.1

[Release and checksum](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.1) · [Installation](INSTALL.md) · [Source changes](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/compare/v8.0.0...v8.0.1)

### Browser and development changes

- Split browser, navigation, menu and privacy code into [15 Swift files](ARCHITECTURE.md).
- Simplified keyboard handling and context menus.
- Replaced the retired PyPI menu link with the Darkelf Labs Homebrew tap.
- Addressed SwiftLint violations across the app.

## 8.0.0

- Rebuilt the macOS interface in SwiftUI and AppKit while keeping WebKit for browsing. The universal build includes arm64 and x86_64.
- Added an inline Find bar and a glass About panel. Restored tab favicons with a shield fallback.
- Updated accent handling for browser controls and menu highlights. Addressed repeated flashing when opening context menus.
- Added window placement controls and full-screen access. See the [shortcut table](README.md#shortcuts).
- See [port limitations](ARCHITECTURE.md#port-limitations).
