<img src="CocoaData/darkelf.png" width="96" alt="Darkelf Cocoa logo">

# Darkelf Cocoa Browser 8.0.0

A native macOS browser built with SwiftUI, AppKit and Apple WebKit. Each tab opens with a separate temporary website data store. Browser Lock lets you restrict access when you step away.

**macOS 14 or later · Apple Silicon and Intel**

[Homebrew](#install-with-homebrew) · [Download 8.0.0](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.0) · [Installation](INSTALL.md) · [Changes](CHANGELOG.md) · [Website](https://darkelfbrowser.com)

## Install with Homebrew

[![Homebrew](https://img.shields.io/badge/Homebrew-Install-FBB040?logo=homebrew)](https://github.com/Darkelf-Labs/homebrew-tap)
[![Swift](https://img.shields.io/badge/Swift-Native-F05138?logo=swift&logoColor=white)](https://www.swift.org/)
[![macOS](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest)
[![Release](https://img.shields.io/github/v/release/Darkelf-Labs/Darkelf-Cocoa-Browser)](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Darkelf-Labs/Darkelf-Cocoa-Browser/total)](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases)

### Installation

```bash
brew install --cask darkelf-labs/tap/darkelf-cocoa
```

### Launch

```bash
open -a Darkelf
```

### Update

```bash
brew update
brew upgrade --cask darkelf-labs/tap/darkelf-cocoa
```

### Adopt an existing identical installation

```bash
brew install --cask --adopt darkelf-labs/tap/darkelf-cocoa
```

### Verify installation

```bash
brew list --cask --versions darkelf-cocoa
```

### Uninstall

```bash
brew uninstall --cask darkelf-labs/tap/darkelf-cocoa
```

[Official Darkelf Labs Homebrew Tap](https://github.com/Darkelf-Labs/homebrew-tap)

## Direct DMG Installation

Download the signed and notarized universal macOS application.

[Download Latest Release](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest)

## System Requirements

| Component | Details |
|---|---|
| macOS | 14 Sonoma or later |
| Apple Silicon | ARM64 |
| Intel | x86_64 |
| Architecture | Universal |
| Language | Swift |
| Interface | SwiftUI and AppKit |
| Engine | Apple WebKit |
| Distribution | Homebrew and DMG |
| Signing | Apple Developer ID |
| Notarization | Apple notarized |

## Using 8.0.0

Open the three-line menu beside the address field and choose **Appearance**. The active tab, browser icons and menu highlights follow the accent. Sites can supply their own favicon. The shield appears when an icon is unavailable.

Press **⌘F** to search the current page. Enter a term, press Return to search and press Escape to close the Find bar. About opens in a glass panel inside the browser. Right-click a page for navigation commands or the address field for editing commands.

| Action | Shortcut |
| --- | --- |
| Focus the address field | ⌘L |
| Open or close a tab | ⌘T / ⌘W |
| Reload | ⌘R |
| Toggle a bookmark | ⌘D |
| Show or hide the bookmarks bar | ⇧⌘B |
| Paste and go | ⇧⌘V |
| Open privacy controls | ⌘, |
| Open MiniAI | ⌥⌘I |
| Toggle full screen | ⌃⌘F |

## Privacy and compatibility

WebKit renders pages using the version supplied with macOS. Site behavior, media playback and content filtering can vary. Websites can still see your network address. Files you save survive a session wipe.

Read [Privacy](PRIVACY.md) for data handling and [Security](SECURITY.md) for protection limits and reporting.

## Development

[Build and verify](BUILD.md) · [Architecture](ARCHITECTURE.md) · [Contributing](CONTRIBUTING.md) · [Third-party notices](THIRD_PARTY_NOTICES.md)

Darkelf Labs distributes Darkelf Cocoa under [LGPL-3.0-or-later](LICENSE).
