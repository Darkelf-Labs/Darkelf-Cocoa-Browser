# Install Darkelf Cocoa

## Published macOS app

1. Open the [7.1.8 release](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/releases/tag/v.7.1.8). Download both the DMG and its matching .sha256 file into Downloads.
2. In Terminal, compare the first column of these two outputs. The complete 64-character digests must match. Stop if they differ.

```bash
cd "$HOME/Downloads" &&
shasum -a 256 Darkelf-Cocoa-7.1.8.dmg &&
cat Darkelf-Cocoa-7.1.8.dmg.sha256
```

3. Open the DMG, drag the app into Applications and eject the mounted volume. Launch the installed copy from Applications. If macOS blocks it, check the download source and signature before continuing.

## Python edition

On macOS with Python 3.11, install the published package in a dedicated environment.

```bash
python3.11 -m venv "$HOME/.venvs/darkelf-cocoa"
source "$HOME/.venvs/darkelf-cocoa/bin/activate"
python -m pip install darkelf-cocoa==7.1.8
darkelf
```

Authentication prompts may show a different application name when launched through Python.

## Testing 8.0.0

The universal build targets macOS 14 or later. Keep your existing app while testing the [standalone project](BUILD.md). Check About for version 8.0.0. The Python installer supplies the older edition.

The planned image is `Darkelf-Cocoa-8.0.0-macOS-universal.dmg`. Finder may display a generic icon for the downloaded file. Check the mounted volume and the app separately. An icon alone cannot establish authenticity.
