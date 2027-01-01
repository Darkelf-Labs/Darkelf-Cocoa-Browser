# Darkelf Cocoa 8.0.1 security and reporting

## Report a vulnerability

Check the [Security tab](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/security) for private reporting. If private reporting is unavailable, request a confidential contact channel from Darkelf Labs before sharing sensitive details.

Include the app version, install method, macOS version, CPU architecture, expected behavior and minimal steps using a test account. Remove cookies, tokens, personal URLs and signing material. Keep exploit details and private browsing data out of public issues.

## Verify the downloaded image

After [checking the checksum](INSTALL.md), use macOS to inspect the disk image. The stapler check requires Xcode tools.

```bash
image="$HOME/Downloads/Darkelf-Cocoa-8.0.1-macOS-universal.dmg"
codesign --verify --verbose=2 "$image"
xcrun stapler validate "$image"
spctl --assess --type open --context context:primary-signature --verbose=2 "$image"
```

Stop if any check fails. Preserve the error output for reporting and remove personal paths before sharing.

## Protection boundaries

- WebKit comes from macOS. Keep the operating system updated.
- Browser Lock controls the interface. Use macOS account protection and disk encryption for data at rest.
- In 8.0.1, certificate change indicators rely on observed certificate data. A routine renewal can trigger a change. macOS still evaluates trust.
- Local monitoring can miss suspicious activity or flag legitimate pages. Treat indicators as prompts to investigate.
- The 8.0.1 PQ checks compare local identity calculations against synthetic fixtures. Passing them establishes neither tracking resistance nor post-quantum transport encryption.

See [installation](INSTALL.md) for checksum instructions and [build verification](BUILD.md) for release checks.
