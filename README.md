<p align="center">
  <img src="CocoaData/darkelf.png" width="112" alt="Darkelf Cocoa logo">
</p>

<h1 align="center">Darkelf Cocoa</h1>

<p align="center">
  <strong>One browser window. Separate sign-ins in every tab.</strong><br>
  Open the same site with two accounts, inspect tracker activity and clear your session in one place.
</p>

<p align="center">
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/preview-8.0.4-237A57" alt="8.0.4 preview"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-24292f?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-F05138?logo=swift&logoColor=white" alt="SwiftUI and AppKit">
  <img src="https://img.shields.io/badge/WebKit-Native-1861A3" alt="System WebKit">
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#shortcuts">Shortcuts</a> · <a href="#build-from-source">Build from source</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="https://darkelfbrowser.com">Website</a>
</p>

## 8.0.4 preview · YouTube playback

Open YouTube in a regular tab. Darkelf filters recognized video ad instructions and hides selected promotional cards by default. You keep the standard player, captions and fullscreen controls. No extension is required.

**Press ⌘, to open Privacy.** Change a switch, then open the video in a **new tab**. Reloading an existing tab keeps its original scripts.

| Control | Default | What changes |
| --- | --- | --- |
| YouTube ad filtering | On | Processes supported player data locally. Ads can still appear, especially on live streams or when ads are part of the stream. |
| Skip sponsors with SponsorBlock | Off | Skips community-marked sponsor segments on supported watch pages. The service receives your IP address and a short video hash prefix. |

Darkelf uses a Safari-style user agent for YouTube compatibility. Other sites use WebKit’s default. The user agent is independent of both switches.

[8.0.4 highlights](docs/RELEASE-8.0.4.md) · [Playback troubleshooting](docs/YOUTUBE.md) · [Privacy details](PRIVACY.md)

## Feature highlights

| Feature | What you can do |
| --- | --- |
| **Isolated tabs** | Sign in to work and personal accounts side by side. Each tab has its own temporary WebKit store for cookies and site data. |
| **MiniAI Sentinel** | Press **⌥⌘I** to see tracker matches, blocked requests, fingerprinting hints and bursts of login activity. |
| **[Darkelf Privacy Core](docs/DARKELF_PRIVACY_CORE.md)** | Check protection on the active tab. The default configuration applies cosmetic rules and exceptions alongside built-in browser protections. |
| **Navigation controls** | Open a new tab when the host changes or turn off JavaScript for pages. |
| **Browser Lock** | Lock the window immediately, after ten minutes or when minimized. Return with macOS authentication and keep your tabs open. |
| **Session wipe** | Close tabs, cancel transfers and clear session bookmarks and counters in one action. |
| **Snapshots and downloads** | Save the visible page as a PNG and review download checksums during the session. |
| **Native Mac interface** | Search with the inline Find bar, identify tabs by favicon and customize accent colors across tabs, icons and menus. Open About in a glass panel inside the window. |

### Two ways to go fullscreen

Use the player’s fullscreen button and **Esc** for video. Use **⌃⌘F** for the whole browser window. An embedded player needs permission from its host page.

## Install

The 8.0.4 preview describes the development build. For a packaged release, check [GitHub Releases](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest). The following instructions cover 8.0.3.

**[Download Darkelf Cocoa 8.0.3](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.3)** · [Verify the DMG](INSTALL.md) · [Build from the tagged source](#build-from-source)

Darkelf Cocoa runs on **macOS Sonoma 14 or later**. The 8.0.3 DMG requires Apple Silicon.

### Homebrew

Check the version with `brew info --cask darkelf-labs/tap/darkelf-cocoa`. If the tap lists an earlier version, use the DMG below for 8.0.3.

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

1. Open the [8.0.3 release](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.3) and download the `macOS-arm64.dmg` under **Assets**.
2. [Verify the checksum](INSTALL.md), then open the disk image.
3. Drag **Darkelf** into **Applications**, eject the volume and launch the installed app.

## What stays on your Mac

**Locking** keeps your session open. **End session and start fresh** clears the browsing session. Downloads and snapshots you saved to disk remain, as do persistent preferences.

Separate tabs keep cookies apart. Sites can still see your network address and recognize accounts you sign in to. Sentinel’s activity counts are signals for review. They cannot establish whether a site is safe.

[Privacy and data handling](PRIVACY.md) · [Security and reporting](SECURITY.md)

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

Press **⌘D** to bookmark the current page for this session and **⇧⌘B** to toggle the bookmarks bar.

To change the accent color, open the three-line menu beside the address bar and choose **Appearance**. The active tab, browser icons and menu highlights follow your selection. When a site has no usable favicon, its tab shows the Darkelf shield.

## Build from source

For the 8.0.3 release, with full Xcode selected, run these commands on your Mac. The first build downloads CryptoSwift.

```bash
git clone --branch v8.0.3 --depth 1 https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser.git
cd Darkelf-Cocoa-Browser
bash build-and-run.command
```

[Build and verification guide](BUILD.md) · [Architecture](ARCHITECTURE.md) · [Contributing](CONTRIBUTING.md) · [Third-party notices](THIRD_PARTY_NOTICES.md)

Darkelf Labs distributes Darkelf Cocoa under [LGPL-3.0-or-later](LICENSE).
