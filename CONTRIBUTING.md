# Contributing to Darkelf Cocoa 8.0.7

Start with the [build guide](BUILD.md). Include the commit and Xcode version when reporting build problems.

## Before opening a pull request

Branch from the latest `main`. Use the [source map](ARCHITECTURE.md) to locate the relevant component. When adding a Swift file, include it in the Darkelf target and update that map.

```bash
swiftlint lint --strict --no-cache Source
bash Checks/verify-release.sh
```

Include the results and any visible behavior changes in the pull request. Check the Semgrep Swift Security results for the same commit.

## Test a browser change

Use a controlled site and disposable data. Record macOS version, processor, build version and which checks you ran.

1. Open two tabs. Confirm selection updates immediately and storage stays separate in the Swift build.
2. Reload the home page and an HTTPS page. Check for a blank view, stale favicon or incorrect address.
3. Change the accent twice. Check tab borders, the shield, toolbar icons and menu hover colors. Right-click and Control-click the page and address field. Confirm each menu opens once and dismisses with Escape.
4. Search with ⌘F, press Return and dismiss with Escape. Check About, window placement and full screen.
5. Save a small test download, lock and unlock the browser, then wipe the session. Confirm tabs and bookmarks clear while the saved file remains.

For the Swift edition, run the reference checks when changing identity logic. Report skipped checks explicitly. Exclude build output, personal profiles, credentials and notarization logs from commits. Follow [private reporting guidance](SECURITY.md) for vulnerabilities.

## Video regression check

Test the player fullscreen button and Escape on YouTube, ESPN and an embedded player that permits fullscreen. Check window fullscreen separately with ⌃⌘F.

## Playback changes

Use Node.js to run `node Checks/youtube.cjs` and `node Checks/sponsor.cjs` from an 8.0.7 checkout. Add a synthetic regression fixture for each parser change. Keep unrelated hosts and unknown response formats unchanged.

Report live results separately from fixture results. Include the two switch settings, whether you used a fresh tab, and whether playback stopped on close. Follow the [playback checklist](docs/YOUTUBE.md#playback-checks). Omit account details, cookies, private URLs and viewing history.

## Resource verification

Before submitting browser script changes, run:

    python3 Checks/verify-assets.py
    node Checks/reference.cjs
    node Checks/youtube.cjs
    node Checks/sponsor.cjs

Keep generated Swift resources, original scripts and the
asset manifest synchronized.

Do not commit credentials, private validation archives,
notarization logs, disk images or local build directories.

Report public and private security validation separately.


## Toolbar checks

Check the shield on Home and a long hostname in a narrow window and in full screen. Verify that the site control affects only the selected host and that Privacy & Security opens the complete settings. Check both About views against the bundle version.
