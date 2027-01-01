# YouTube in Darkelf Cocoa 8.0.4

Open **Privacy** with **⌘,**. Set the switches, then press **⌘T** and open the video again. An existing tab keeps the scripts it received when it was created.

| If you want to… | Choose |
| --- | --- |
| Filter supported video ads and promotional cards locally | Leave **YouTube ad filtering** on. |
| Skip sponsor reads within a creator’s video | Enable **Skip sponsors with SponsorBlock**. Read [what leaves your Mac](../PRIVACY.md#youtube-and-sponsorblock) first. |
| Troubleshoot a blank player or playback error | Turn both switches off, then retry in a fresh tab. Turn them back on one at a time. |
| Stop audio | Close the playing tab with **⌘W**. Switching tabs can leave audio playing. |

## What the controls cover

The bundled filter runs in the top-level page on `youtube.com`, `www.youtube.com` and `m.youtube.com` over HTTPS. It skips embedded player paths. It recognizes the player fields `adPlacements`, `playerAds` and `adSlots` in supported responses. It leaves unfamiliar formats, restricted playback responses and recognized live or upcoming player data alone. Ads stitched into the video stream can still play.

The Safari-style user agent applies independently on these hosts. It does not set the page theme. Captions and fullscreen remain part of YouTube’s player.

SponsorBlock handles marked sponsor segments on supported `/watch` pages. It does not skip every intro, promotion or Short. Missing data, a duration mismatch or a failed lookup leaves the video playing normally. A segment already skipped can be replayed by rewinding.

## Playback checks

1. Keep SponsorBlock off. With the same account state, compare the same videos in fresh tabs with filtering off and on. Record ad appearances separately from playback errors. Some sessions receive no ads in either condition.
2. Check a longer video, a playlist transition, a Short, a live stream and an embedded player. Try captions, seeking, fullscreen and Escape. Check that unrelated sites use the standard WebKit user agent.
3. Start audio, switch tabs, then close the playing tab. Repeat with the close button and ⌘W. Verify that other open tabs keep playing and that ending the session stops all playback.
4. With SponsorBlock off, check for zero calls to its service. Opt in and play a video with a known sponsor segment. Rewind after the skip. Switch videos during a lookup and verify that the earlier response cannot move the new video.
5. Report the build, macOS version, switch settings, tab state and observed result. Remove private links, cookies and account information.
