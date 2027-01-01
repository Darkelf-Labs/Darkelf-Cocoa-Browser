# YouTube in Darkelf Cocoa 8.0.5

**Ad blocking is on by default.** Open YouTube in a normal tab and play a video. Use the player’s fullscreen button to expand it and **Esc** to return. Captions and video quality stay in YouTube’s controls.

## Two kinds of advertising

| What you see | How Darkelf handles it |
| --- | --- |
| A video ad before or during playback | Darkelf filters ad instructions from player data on your Mac. |
| A promotional card in the feed | Darkelf hides matching cards. |
| A creator reading a sponsor message | Optional SponsorBlock skips the time range marked by community contributors. |

## Change your settings

1. Press **⌘,** to open **Privacy**.
2. Use **YouTube ad filtering** for video ads and promotional cards. Enable **Skip sponsors with SponsorBlock** separately if you want to skip sponsor reads. [Review what SponsorBlock receives](../PRIVACY.md#youtube-and-sponsorblock).
3. Press **⌘T** and open the video again. Reloading an existing tab keeps its original scripts.

To stop playback, close the playing tab with **⌘W**. Switching tabs keeps the player open. To replay a skipped sponsor segment, rewind in the same video.

## How playback works

Darkelf uses a Safari-style user agent on YouTube. Both switches operate independently of that setting. The filter acts on player data on the main YouTube page. It leaves recognized live and upcoming player responses alone. SponsorBlock checks community timestamps for the current watch page and matches them locally before seeking.

## Historical 8.0.4 playback test results

In a test covering three reboots and three videos with ad blocking enabled, the developer observed no advertisements, playback interruptions or compatibility issues.

## Playback checks

1. Keep SponsorBlock off. With the same account state, compare the same videos in fresh tabs with filtering off and on. Record ad appearances separately from playback errors. Some sessions receive no ads in either condition.
2. Check a longer video, a playlist transition, a Short, a live stream and an embedded player. Try captions, seeking, fullscreen and Escape. Check that unrelated sites use the standard WebKit user agent.
3. Start audio, switch tabs, then close the playing tab. Repeat with the close button and ⌘W. Verify that other open tabs keep playing and that ending the session stops all playback.
4. With SponsorBlock off, check for zero calls to its service. Opt in and play a video with a known sponsor segment. Rewind after the skip. Switch videos during a lookup and verify that the earlier response cannot move the new video.
5. Report the build, macOS version, switch settings, tab state and observed result. Remove private links, cookies and account information.

## Build 6 verification

Darkelf Cocoa 8.0.5 embeds reviewed YouTube and SponsorBlock
JavaScript resources in compiled Swift.

The release passed offline YouTube and SponsorBlock fixtures.
These synthetic checks do not replace live playback testing.

Ad filtering effectiveness may vary as YouTube changes.
