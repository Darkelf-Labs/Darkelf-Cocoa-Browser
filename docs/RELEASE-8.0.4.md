# Darkelf Cocoa 8.0.4 · Build 5

**Preview for Apple Silicon · macOS 14 Sonoma or later**

Watch YouTube in its usual player with two independent controls under **Privacy** (⌘,). After changing a setting, open the video in a new tab.

## Highlights

- **YouTube ad filtering is on by default.** Darkelf removes recognized ad instructions from supported player responses and hides selected promotional cards. Processing happens on your Mac. Results vary as YouTube changes how it delivers ads.
- **SponsorBlock is optional.** Enable it to skip community-marked sponsor reads on supported videos. It starts off because lookups disclose your IP and a short video hash prefix to SponsorBlock.
- **YouTube compatibility.** A Safari-style user agent applies to supported YouTube hosts. The filter leaves recognized live and upcoming player data intact. Fullscreen still uses the video player’s controls.
- **Tab closure.** Closing a tab requests media suspension and dismissal of video presentations. Switching tabs keeps the previous tab open.
- **Separate sessions.** Each tab retains its own temporary WebKit data store. Darkelf Privacy Core keeps cosmetic filtering and exceptions separate from the YouTube switches. Broad Privacy Core network filtering remains off by default.

## Test coverage

The developer reported three reboots and three videos with filtering enabled, with no playback issues reported in that trial. The offline YouTube and SponsorBlock fixtures passed. They cover synthetic player responses and sponsor timestamps. The trial did not establish how many ads would otherwise have played. Live SponsorBlock behavior and audio after tab closure need separate checks.

[Playback tests](YOUTUBE.md#playback-checks) · [Privacy](../PRIVACY.md) · [Installation](../INSTALL.md) · [Change history](../CHANGELOG.md)
