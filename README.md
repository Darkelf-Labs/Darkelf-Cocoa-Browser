<img src="https://raw.githubusercontent.com/Darkelf-Labs/Darkelf-Cocoa-Browser/main/darkelf_cocoa/assets/branding/darkelf.png" width="96" alt="Darkelf Cocoa logo">

# Darkelf Cocoa Browser

Darkelf Cocoa is a macOS browser built around Apple WebKit. Open a private tab, choose an accent in Appearance and use Browser Lock to restrict access when you step away.

[Download 7.1.8](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v.7.1.8) · [Installation](INSTALL.md) · [Changes](CHANGELOG.md) · [Website](https://darkelfbrowser.com)

## Choose your version

| Version | Availability | Technology |
| --- | --- | --- |
| 7.1.8 | Published DMG and Python package. This repository contains the Python source. | PyObjC, AppKit and WebKit |
| 8.0.0 | Standalone macOS 14+ development build for Apple Silicon and Intel. Swift source and release assets are pending publication. | SwiftUI, AppKit and WebKit |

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
