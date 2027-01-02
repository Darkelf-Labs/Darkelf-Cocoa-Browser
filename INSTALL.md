# Install Darkelf Cocoa

Use an Apple Silicon Mac running macOS 14 Sonoma or later for the ARM64 download. Check [GitHub Releases](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/latest) for the published version and matching assets.

## 8.0.7

See the [YouTube controls guide](docs/YOUTUBE.md) for filtering and optional sponsor skipping. For a source checkout, follow the [build guide](BUILD.md). Match the version in About to the release you selected.

## 8.0.7 download example

1. Open [GitHub Releases](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases). Once 8.0.7 is available, download `Darkelf-Cocoa-8.0.7-macOS-arm64.dmg` and `SHA256SUMS.txt` into Downloads.
2. In Terminal, run the following check. Continue only when it prints **OK**.

```bash
cd "$HOME/Downloads" &&
grep -E '^[0-9a-fA-F]{64} [ *]Darkelf-Cocoa-8[.]0[.]7-macOS-arm64[.]dmg$' SHA256SUMS.txt | shasum -a 256 -c -
```

3. Quit Darkelf. Open the disk image and drag Darkelf into Applications. Replace your previous copy if prompted.
4. Eject the volume. Launch Darkelf from Applications and verify the version in Finder using Get Info. Both About views display the installed bundle version. Confirm that both show 8.0.7.

For the custom Finder file icon, download `Darkelf-Cocoa-8.0.7-macOS-arm64-Finder.zip` and expand it with Archive Utility before verifying the extracted DMG. A direct DMG download can show a generic file icon. The mounted volume and application have their own artwork. If verification fails, discard the download and retrieve both files again. If macOS blocks the app, stop and review the [security guide](SECURITY.md).

## Install or upgrade with Homebrew

Check which version the [Darkelf Labs tap](https://github.com/Darkelf-Labs/homebrew-tap) offers.

```bash
brew update
brew info --cask darkelf-labs/tap/darkelf-cocoa
```

If the tap is behind, use the DMG for 8.0.7 or wait for the tap update. For a first installation, run `brew install --cask darkelf-labs/tap/darkelf-cocoa`. For a Homebrew-managed copy, run `brew upgrade --cask darkelf-labs/tap/darkelf-cocoa`.

Launch with `open -a Darkelf`. See the [Homebrew instructions](README.md#homebrew) for trust prompts and adopting an identical app.

[Build from source](BUILD.md) · [Changes](CHANGELOG.md) · [Session privacy](PRIVACY.md)
