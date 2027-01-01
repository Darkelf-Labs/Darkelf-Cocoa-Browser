<p align="center">
  <img src="CocoaData/darkelf.png" width="112" alt="Darkelf Cocoa logo">
</p>

<h1 align="center">Darkelf Cocoa</h1>

<p align="center">
  A native macOS browser with a separate browsing session for every tab.<br>
  Built with SwiftUI, AppKit and Apple WebKit.
</p>

<p align="center">
  <a href="https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest"><img src="https://img.shields.io/github/v/release/Darkelf-Labs/Darkelf-Cocoa-Browser?label=Download" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-24292f?logo=apple" alt="macOS 14 or later">
  <a href="https://github.com/Darkelf-Labs/homebrew-tap"><img src="https://img.shields.io/badge/Homebrew-Cask-FBB040?logo=homebrew&logoColor=white" alt="Homebrew cask"></a>
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#how-tabs-work">How tabs work</a> · <a href="#shortcuts">Shortcuts</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="https://darkelfbrowser.com">Website</a>
</p>

## Install

Darkelf Cocoa runs on **macOS Sonoma 14 or later**. The same universal app works on Apple Silicon and Intel Macs. Choose one installation method.

### Homebrew

```bash
brew install --cask darkelf-labs/tap/darkelf-cocoa
open -a Darkelf
```

<details>
<summary>Trust the cask, manage an existing installation or upgrade</summary>

If Homebrew asks for trust, review the [cask definition](https://github.com/Darkelf-Labs/homebrew-tap/blob/main/Casks/darkelf-cocoa.rb). If you trust it, run the following command and retry installation.

```bash
brew trust --cask darkelf-labs/tap/darkelf-cocoa
```

If you already installed an identical copy from the DMG, let Homebrew manage it.

```bash
brew install --cask --adopt darkelf-labs/tap/darkelf-cocoa
```

Check the installed version and upgrade.

```bash
brew list --cask --versions darkelf-cocoa
brew update
brew upgrade --cask darkelf-labs/tap/darkelf-cocoa
```

To uninstall the app, run `brew uninstall --cask darkelf-labs/tap/darkelf-cocoa`.

</details>

### Download the DMG

1. Open the [latest release](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest) and download the universal `.dmg` under **Assets**.
2. [Verify the checksum](INSTALL.md), then open the disk image.
3. Drag **Darkelf** into **Applications**, eject the volume and launch the installed app.

## How tabs work

Sign in to a site in one tab, then press **⌘T** and visit the same site in the new tab. The new tab starts with its own temporary WebKit data store, so it won’t inherit the first tab’s sign-in cookies. You can use two accounts side by side without switching profiles.

| When you want to… | What to do |
| --- | --- |
| Keep a page handy for this session | Press **⌘D** to bookmark it. **⇧⌘B** shows the bookmarks bar. |
| Step away and keep your tabs open | Enable **Browser Lock** and choose **Lock now**. Use macOS authentication to return. |
| Clear the current session | Choose **End session and start fresh** in the wipe panel. This closes tabs, clears session bookmarks and cancels transfers. |

**Saved downloads, snapshots and persistent preferences survive a session wipe.** Websites can still see your network address and recognize accounts you sign in to. See [Privacy](PRIVACY.md) for data handling and [Security](SECURITY.md) for limitations and reporting.

## Shortcuts

| Action | Keys |
| --- | --- |
| Focus the address bar | ⌘L |
| Open or close a tab | ⌘T / ⌘W |
| Find on the page | ⌘F, then Return to search or Esc to close |
| Reload | ⌘R |
| Paste and go immediately | ⇧⌘V |
| Open privacy controls | ⌘, |
| Open MiniAI Sentinel | ⌥⌘I |
| Toggle full screen | ⌃⌘F |

To change the accent color, open the three-line menu beside the address bar and choose **Appearance**. The active tab, browser icons and menu highlights follow your selection. When a site has no usable favicon, its tab shows the Darkelf shield.

## Build from source

The `main` branch contains **8.0.1**. For a packaged build, use the [published releases](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases).

With full Xcode selected, run these commands on your Mac. The first build downloads CryptoSwift.

```bash
git clone https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser.git
cd Darkelf-Cocoa-Browser
bash build-and-run.command
```

[Build and verification guide](BUILD.md) · [Architecture](ARCHITECTURE.md) · [Contributing](CONTRIBUTING.md) · [Third-party notices](THIRD_PARTY_NOTICES.md)

Darkelf Labs distributes Darkelf Cocoa under [LGPL-3.0-or-later](LICENSE).
