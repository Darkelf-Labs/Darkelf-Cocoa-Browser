# Darkelf Cocoa 8.0.7

On an unlocked launch, the window opens directly on the homepage with the toolbar and tab bar visible. If browser lock is enabled, the unlock screen still appears.

Darkelf requests both WebKit rule lists together. The first tab waits for both lists. Startup errors remain visible, and a five-second fallback after startup initialization lets you see the window if WebKit is slow.

## macOS verification

- Launch with browser lock off and check for a single homepage without a temporary shield or duplicate title.
- Enable browser lock, quit and reopen. Confirm that the homepage stays hidden until authentication succeeds.
- Verify that both About views display 8.0.7 and that a new tab loads normally.
