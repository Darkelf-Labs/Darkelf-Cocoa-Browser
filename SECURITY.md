# Darkelf Cocoa 8.0.6 security and reporting

## Report a vulnerability

Check the [Security tab](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/security) for private reporting. If private reporting is unavailable, request a confidential contact channel from Darkelf Labs before sharing sensitive details.

Include the app version, install method, macOS version, CPU architecture, expected behavior and minimal steps using a test account. Remove cookies, tokens, personal URLs and signing material. Keep exploit details and private browsing data out of public issues.

## Verify the downloaded image

The example uses the published 8.0.6 ARM64 filename. Substitute the exact asset you downloaded.

After [checking the checksum](INSTALL.md), use macOS to inspect the disk image. The stapler check requires Xcode tools.

```bash
image="$HOME/Downloads/Darkelf-Cocoa-8.0.6-macOS-arm64.dmg"
codesign --verify --verbose=2 "$image"
xcrun stapler validate "$image"
spctl --assess --type open --context context:primary-signature --verbose=2 "$image"
```

Stop if any check fails. Preserve the error output for reporting and remove personal paths before sharing.

## Protection boundaries

- WebKit comes from macOS. Keep the operating system updated.
- Browser Lock controls the interface. Use macOS account protection and disk encryption for data at rest.
- In 8.0.6, certificate change indicators rely on observed certificate data. A routine renewal can trigger a change. macOS still evaluates trust.
- Local monitoring can miss suspicious activity or flag legitimate pages. Treat indicators as prompts to investigate.
- The 8.0.6 PQ checks compare local identity calculations against synthetic fixtures. Passing them establishes neither tracking resistance nor post-quantum transport encryption.

See [installation](INSTALL.md) for checksum instructions and [build verification](BUILD.md) for release checks.

## Playback boundary

Treat player metadata and sponsor segment responses as untrusted. Report unexpected lookups when SponsorBlock is disabled, cross-site script execution or unauthorized access to the native bridge through the private reporting process above. For ordinary missed ads and playback issues, use the [playback checklist](docs/YOUTUBE.md#playback-checks).

## 8.0.6 JavaScript hardening

JavaScript resources are embedded in compiled Swift and compared
against the reviewed source files during resource verification.

Release validation covers:

- 12 embedded JavaScript resources.
- 27 verified resources.
- Developer ID signing.
- Hardened runtime.
- App Sandbox.
- Apple notarization.
- SHA-256 release checksums.

Review the [Swift CodeQL runs](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/actions/workflows/cocoa-codeql.yml) for the release commit.

Public code-scanning alerts must be evaluated independently.
The release checksum file is SHA256SUMS.txt.
