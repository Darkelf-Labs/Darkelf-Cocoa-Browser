# Darkelf Cocoa 8.0.6

For Apple Silicon Macs running macOS 14 Sonoma or later.

## Privacy controls

Click the shield beside the address bar to check site protection in a smaller panel. Open **Privacy & Security** for global controls, filter updates and database details. Both About views display 8.0.6.

## Install

Download `Darkelf-Cocoa-8.0.6-macOS-arm64.dmg` and `SHA256SUMS.txt`. For the custom Finder file icon, use the Finder ZIP instead of the direct DMG download and expand it with Archive Utility. Both options contain the same signed and notarized disk image with a branded volume and installer background.

In the download directory, run `shasum -a 256 -c SHA256SUMS.txt`. After it reports OK, quit Darkelf, mount the disk image and drag Darkelf into Applications.

For an existing Homebrew installation, run `brew update` followed by `brew upgrade --cask darkelf-labs/tap/darkelf-cocoa`.
