# Install Darkelf Cocoa 8.0.1

One universal app supports Apple Silicon and Intel Macs running macOS Sonoma 14 or later. Choose one installation method.

## Install or upgrade from the DMG

1. Open the [8.0.1 release](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.1). Under **Assets**, download `Darkelf-Cocoa-8.0.1-macOS-universal.dmg` and the matching `.dmg.sha256` into Downloads.
2. In Terminal, run the following check. Continue only when it prints **OK**.

```bash
cd "$HOME/Downloads" && shasum -a 256 -c Darkelf-Cocoa-8.0.1-macOS-universal.dmg.sha256
```

3. Quit Darkelf. Open the disk image and drag Darkelf into Applications. Replace your previous copy if prompted.
4. Eject the volume. Launch Darkelf from Applications and check that **About** shows **8.0.1**.

Finder may use a generic icon for the downloaded file. The mounted volume and application have their own artwork. If verification fails, discard the download and retrieve both files again. If macOS blocks the app, stop and review the [security guide](SECURITY.md).

## Install or upgrade with Homebrew

Check which version the [Darkelf Labs tap](https://github.com/Darkelf-Labs/homebrew-tap) offers.

```bash
brew update
brew info --cask darkelf-labs/tap/darkelf-cocoa
```

If the tap is behind, use the DMG for 8.0.1 or wait for the tap update. For a first installation, run `brew install --cask darkelf-labs/tap/darkelf-cocoa`. For a Homebrew-managed copy, run `brew upgrade --cask darkelf-labs/tap/darkelf-cocoa`.

Launch with `open -a Darkelf`. See the [Homebrew instructions](README.md#homebrew) for trust prompts and adopting an identical app.

[Build from source](BUILD.md) · [Changes](CHANGELOG.md) · [Session privacy](PRIVACY.md)
