# Contributing

Identify the edition in your issue or pull request. This checkout builds the 7.1.8 Python edition. The 8.0.0 instructions require the separate Xcode project. Follow the matching [build guide](BUILD.md).

## Test a browser change

Use a controlled site and disposable data. Record macOS version, processor, build version and which checks you ran.

1. Open two tabs. Confirm selection updates immediately and storage stays separate in the Swift build.
2. Reload the home page and an HTTPS page. Check for a blank view, stale favicon or incorrect address.
3. Change the accent twice. Check tab borders, the shield, toolbar icons and menu hover colors. Right-click and Control-click the page and address field. Confirm each menu opens once and dismisses with Escape.
4. Search with ⌘F, press Return and dismiss with Escape. Check About, window placement and full screen.
5. Save a small test download, lock and unlock the browser, then wipe the session. Confirm tabs and bookmarks clear while the saved file remains.

For the Swift edition, run the reference checks when changing identity logic. Report skipped checks explicitly. Exclude build output, personal profiles, credentials and notarization logs from commits. Follow [private reporting guidance](SECURITY.md) for vulnerabilities.
