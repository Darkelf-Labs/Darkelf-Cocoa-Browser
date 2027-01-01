# Darkelf Cocoa 8.0.4 · Build 5

**Apple Silicon · macOS 14 Sonoma or later**

## Built-in YouTube ad blocking

Darkelf filters video ads and hides promotional cards directly in YouTube’s player. Filtering runs locally and starts enabled. You can still choose video quality, turn on captions and use fullscreen without installing an extension.

## Other highlights

- **Optional sponsor skipping.** SponsorBlock uses community timestamps to skip paid segments within videos. It starts off. When enabled, lookups send your IP address and a short video hash prefix to SponsorBlock.
- **YouTube compatibility.** Darkelf uses a Safari-style user agent on YouTube. Other sites retain WebKit’s default.
- **Tab audio.** Closing a tab tells WebKit to suspend playback and dismiss video presentations. Switching tabs keeps the original tab open.
- **Separate browsing sessions.** Each tab has its own temporary WebKit data store. YouTube filtering works independently of Privacy Core’s general network rules.

Press **⌘,** to open **Privacy**. After changing either YouTube setting, open the video in a new tab.

## Playback test

The developer tested three videos with ad blocking enabled across three reboots and observed **no ads, playback interruptions or compatibility issues**. The automated player and SponsorBlock tests also passed using simulated responses.

[Playback tests](YOUTUBE.md#playback-checks) · [Privacy](../PRIVACY.md) · [Installation](../INSTALL.md) · [Change history](../CHANGELOG.md)
