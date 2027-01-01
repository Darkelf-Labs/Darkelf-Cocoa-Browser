# Darkelf Cocoa 8.0.4 development checks

The Privacy panel controls new tabs. Close old tabs after changing settings. A Safari-style UA remains enabled for YouTube independently of both switches. No theme changes.

## Reported playback test

The developer reported three reboots and three videos with filtering enabled. No ads, playback interruptions or compatibility issues were observed in that test.

## Implementation and regression checks

- Filter on by default. Locally authored, limited uBO-compatible json-prune and json-prune-fetch-response rules remove known player ad arrays and hide ad cards. No external code downloads. No full uBO runtime or upstream filter updater. Response.json interception does not cover all fetch consumption paths. Embedded players, server-stitched ads, live playback and future YouTube changes may limit results.
- SponsorBlock off by default. Opting in contacts https://sponsor.ajay.app for playing /watch pages. The server receives your IP, timing and four hexadecimal SHA-256 prefix characters. It may infer the video. Matching is local. Only marked sponsor skip ranges are used. Data by SponsorBlock contributors, https://sponsor.ajay.app/ . No database redistribution.
- Test signed-out and signed-in YouTube, a normal video, next video in the same tab, live playback, fullscreen and Esc, seeking, captions, and an embed. Check an unrelated site after leaving YouTube. Compare the same video with the filter off in a new tab if playback stalls.
- With SponsorBlock off check for zero SponsorBlock traffic. Opt in, open a fresh tab and play a known sponsored video. Verify skipping once, rewind, navigate during loading, and try offline. Disable and close the test tabs afterward.
- Local tests use synthetic data. Verify on macOS before distribution. Keep this development build separate from the signed release.
