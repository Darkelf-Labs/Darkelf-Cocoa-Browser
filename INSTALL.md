# Install Darkelf Cocoa 8.0.0

The universal app runs on Apple Silicon and Intel Macs with macOS 14 or later.

1. Open the [8.0.0 release](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v8.0.0). Download the universal DMG and its matching .sha256 file into Downloads.
2. Run this check in Terminal. Continue only if the command prints OK.

```bash
cd "$HOME/Downloads" && shasum -a 256 -c Darkelf-Cocoa-8.0.0-macOS-universal.dmg.sha256
```

3. Open the DMG, drag Darkelf into Applications and eject the mounted volume. Launch the installed copy and confirm About shows 8.0.0.

Finder may display a generic icon for a downloaded DMG. The mounted volume and installed app have separate icons. If macOS blocks the app, check the download source and signature before continuing.

For a source build, follow [Build and verify](BUILD.md).
