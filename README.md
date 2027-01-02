<p align="center">
  <img src="CocoaData/darkelf.png" width="112" alt="Darkelf Cocoa logo">
</p>

<h1 align="center">Darkelf Cocoa</h1>

<p align="center">
  <strong>One browser window. Separate sign-ins in every tab.</strong><br>
  Open the same site with two accounts, inspect tracker activity and clear your session in one place.
</p>

<p align="center">
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/source-8.0.7-237A57" alt="Source 8.0.7"></a>
  <img src="https://img.shields.io/badge/Apple_Silicon-macOS_14%2B-24292f?logo=apple" alt="Apple Silicon only, macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-F05138?logo=swift&logoColor=white" alt="SwiftUI and AppKit">
  <img src="https://img.shields.io/badge/WebKit-Native-1861A3" alt="System WebKit">
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#shortcuts">Shortcuts</a> · <a href="#build-from-source">Build from source</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="https://darkelfbrowser.com">Website</a>
</p>

## [8.0.7 startup changes](docs/RELEASE-8.0.7.md)

When browser lock is off, Darkelf opens directly to the homepage with the toolbar and tabs in place. When lock is on, you still need to authenticate.

## Site protection

Click the shield in the address bar to check protection for the current site. The compact panel keeps more of the page visible. Open **Privacy & Security** for the full settings.

[Latest published download for Apple Silicon](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest) · [Verify the installer](INSTALL.md) · [Release notes](docs/RELEASE-8.0.7.md)

![Darkelf Cocoa start page with the privacy shield on the right of the address bar](docs/images/cocoa-home.webp)

## Built-in YouTube ad blocking

**Darkelf Cocoa 8.0.7 blocks YouTube video ads by default.** It filters player data on your Mac and hides promotional cards. Watch in YouTube’s own player with captions, quality selection and fullscreen controls. No extension or separate player is required.

| Feature | Default | What it does |
| --- | --- | --- |
| **YouTube ad blocking** | On | Filters video ads and hides promotional cards locally. |
| **SponsorBlock** | Off | Skips sponsor segments that viewers have marked inside videos. |

Press **⌘,** to open **Privacy**. Change **YouTube ad filtering** or **Skip sponsors with SponsorBlock**, then open the video in a **new tab**. SponsorBlock lookups share your IP address and a short video hash prefix with the service.

[8.0.7 release notes](docs/RELEASE-8.0.7.md) · [YouTube guide](docs/YOUTUBE.md) · [Privacy details](PRIVACY.md#youtube-and-sponsorblock)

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

See [GitHub Releases](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest) for the latest published installer.

**[Download the latest published version](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest)** · [Verify the DMG](INSTALL.md) · [Build from the tagged source](#build-from-source)

Darkelf Cocoa runs on **macOS Sonoma 14 or later**. **8.0.7 supports Apple Silicon only** for the DMG, Homebrew cask and source builds.

### Homebrew

Check the version with `brew info --cask darkelf-labs/tap/darkelf-cocoa`. If the tap lists an earlier version, use the DMG below for 8.0.7.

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

1. Open [GitHub Releases](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases). Once 8.0.7 is published, download `Darkelf-Cocoa-8.0.7-macOS-arm64.dmg` and `SHA256SUMS.txt` under **Assets**.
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

After the 8.0.7 tag is published, select full Xcode and run these commands on your Mac. The first build downloads CryptoSwift.

```bash
git clone --branch v8.0.7 --depth 1 https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser.git
cd Darkelf-Cocoa-Browser
bash build-and-run.command
```

[Build and verification guide](BUILD.md) · [Architecture](ARCHITECTURE.md) · [Contributing](CONTRIBUTING.md) · [Third-party notices](THIRD_PARTY_NOTICES.md)

Darkelf Labs distributes Darkelf Cocoa under [LGPL-3.0-or-later](LICENSE).

## Release integrity

Darkelf Cocoa 8.0.7 includes the following features.

- 12 JavaScript resources embedded in compiled Swift.
- Integrity verification of 27 resources.
- Native SwiftUI, AppKit and system WebKit.
- Developer ID signing and hardened runtime.
- App Sandbox protection.
- Apple-notarized ARM64 installer.
- SHA-256 verification using SHA256SUMS.txt.


Security validation does not guarantee the absence of vulnerabilities.
See [Security](SECURITY.md) for protection boundaries.
