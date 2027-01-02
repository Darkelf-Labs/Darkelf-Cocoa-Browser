# Darkelf Privacy Core

Introduced in Darkelf Cocoa 8.0.3.

## Architecture

Darkelf Privacy Core is a native Swift privacy
library integrated with Apple's system WebKit.

It uses WKContentRuleList and WKUserContentController
for native content filtering.

## Privacy Database

The bundled database is derived from EasyList
and EasyPrivacy filter lists.

The initial compatibility configuration prepares:

- 22,834 cosmetic filtering rules
- 153 cosmetic exception rules
- 22,987 total physical rules

Actual counts may change following database updates.

## Compatibility Mode

Network filtering is disabled by default to
preserve website compatibility.

Cosmetic filtering is not equivalent to network-level
tracker blocking.

## Reading the Privacy panel in 8.0.7

Open the toolbar shield on a website to see its protection status and installed rule count. Choose **Privacy & Security** for database details and global controls.

**Active** indicates that the current tab has installed Privacy Core rules. A zero network rule count is expected in the default configuration. The 153 exception entries explain why the prepared total is higher than the cosmetic rule count. None of these numbers measures ads removed.

## YouTube ad blocking

Darkelf Cocoa 8.0.7 enables [YouTube ad blocking](YOUTUBE.md) by default. The browser filters player data on your Mac and hides promotional cards even when the general network rule count is zero. The player scripts ship with the app and are independent of EasyList and EasyPrivacy updates.

Optional SponsorBlock uses community timestamps to skip sponsor reads. [Privacy settings](../PRIVACY.md#youtube-and-sponsorblock) explain what the service receives.

## Dependencies

Darkelf Privacy Core has no external Swift package
dependencies. It uses Apple system frameworks.

This statement applies to the Privacy Core library,
not the entire Darkelf Cocoa application.

## Database Integrity

Downloaded filter databases use SHA-256 integrity
checks and HTTPS transport.

Checksums detect changes relative to stored digests.
They do not independently authenticate publishers.

## Browser Security

Darkelf Privacy Core supplements the existing Cocoa
security architecture rather than replacing it.

Native WebKit, Sentinel, private browsing sessions,
and existing fingerprinting defenses remain separate
components.

## Filter Attribution

EasyList and EasyPrivacy are third-party filter
databases maintained by their respective contributors.

https://easylist.to/

Applicable redistribution licenses and attribution
notices must accompany distributed filter databases.

## Integration with Darkelf Cocoa 8.0.7

Cocoa uses embedded JavaScript resources and asset
integrity verification to the browser application.

Darkelf Privacy Core remains a separate native Swift library.

See [Architecture](../ARCHITECTURE.md) and
[Security](../SECURITY.md) for implementation details.
