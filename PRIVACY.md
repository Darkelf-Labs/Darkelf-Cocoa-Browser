# Privacy in Darkelf Cocoa 8.0.5

## Choose how to leave a session

| Action | Result |
| --- | --- |
| Open another tab | The new tab starts with a separate website data store. The original tab stays open. |
| Lock the browser | Open tabs stay available after authentication. |
| End the session | Tabs and session bookmarks clear. Files already saved remain on disk. |

## What stays on the Mac

Tabs use separate nonpersistent WebKit data stores. Ending the browser session clears open tabs, session bookmarks and the transfer list. Saved downloads and snapshots remain on disk. Preferences such as Browser Lock can persist across launches.

Browser Lock uses macOS authentication to restrict access to the running interface. Locking preserves the session. To remove the open browsing session, use the wipe action instead.

## What leaves the Mac

- Websites receive requests from your network and can associate activity with accounts you sign into.
- Search terms submitted through the address bar go to the search provider. Paste and Go submits clipboard content immediately.
- A tab can request a site icon from the page origin. The favicon request omits credentials. A failed lookup leaves the shield in place.
- Updating an optional filter subscription contacts its provider.

## YouTube and SponsorBlock

YouTube ad blocking runs on your Mac by default. The filter does not send your viewing history to a separate filtering service. The player still contacts YouTube and Google to load videos. YouTube receives a Safari-style user agent and can associate viewing with a signed-in account. Filtering does not make viewing anonymous.

**SponsorBlock starts off.** If you turn it on, a supported playing video can trigger an HTTPS request to `sponsor.ajay.app`. Darkelf sends the first four hexadecimal characters of a SHA-256 hash of the video ID. It compares the returned candidates with the full ID locally. The service can see your IP address, timing and prefix, which may reveal what you watched. This request uses a separate ephemeral session without browser cookies.

Both switches persist across launches. To stop sponsor lookups, turn the switch off. Close existing playback tabs and open a fresh tab to discard scripts and any previously loaded segments. [How the controls work](docs/YOUTUBE.md)

## Limits

Blocking and fingerprint mitigations can miss trackers or interfere with sites. A session wipe cannot remove server logs, copies in backups or files you saved. Review [security limits](SECURITY.md) before relying on these controls.

## MiniAI Sentinel

The panel summarizes activity observed during this session. WebKit can block resources before the browser sees them, so the totals exclude those blocks.

## Build 6 resource integrity

Reviewed JavaScript resources are embedded in compiled Swift
and verified against their source files.

This improves resource integrity verification. It does not
establish anonymity or change the disclosed privacy boundaries
of optional third-party services.
