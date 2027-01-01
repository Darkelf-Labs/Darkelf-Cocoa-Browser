# Build and verify Darkelf Cocoa 8.0.5

Select full Xcode on macOS 14 or later and allow network access for the first CryptoSwift 1.8.4 fetch.

Use the checkout containing the 8.0.5 implementation (build 6) and run commands from its root. Check for the two scripts before building. Install Node.js for the fixture checks.

```bash
test -s CocoaData/YouTube.js && test -s CocoaData/SponsorBlock.js
node Checks/youtube.cjs
node Checks/sponsor.cjs
git rev-parse HEAD
```

For a local build, signature check, reference test and launch, run `bash build-and-run.command`. For debugging, select the Darkelf scheme and My Mac in Xcode.

## Source checks

With SwiftLint installed, run `swiftlint lint --strict --no-cache Source`. Run `bash Checks/verify-release.sh` for the universal build, ad hoc signature and reference checks. The YouTube and SponsorBlock fixtures use synthetic data. Follow the [manual playback checks](docs/YOUTUBE.md#playback-checks) on a Mac.

## Universal build check

Run the entire block from the Swift project root. It creates an unsigned build for inspection.

```bash
(
set -eu
xcodebuild -project Darkelf.xcodeproj -scheme Darkelf \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath "$PWD/.build" ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build
app="$PWD/.build/Build/Products/Release/Darkelf.app"
bin="$app/Contents/MacOS/Darkelf"
archs="$(lipo -archs "$bin")"
echo "$archs"
for arch in arm64 x86_64; do
  echo "$archs" | grep -qw "$arch"
done
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")" = 8.0.5
test "$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")" = 6
for asset in CocoaData/YouTube.js CocoaData/SponsorBlock.js Darkelf.icns CocoaData/darkelf.png CocoaData/darkelf-mark.png CocoaData/menu.svg; do
  test -s "$app/Contents/Resources/$asset"
done
)
```

Run `.build/Build/Products/Release/Darkelf.app/Contents/MacOS/Darkelf --verify-pq` on a locally signed build. Optionally run `node Checks/reference.cjs` to compare 2,502 synthetic inspections at 11 checkpoints. The Node check does not exercise WebKit.

## Distribution checklist

- Match the source revision, About panel and bundle version. Review release entitlements and exclude debug access.
- Sign the distribution app with Developer ID and hardened runtime. Verify its signature and entitlements before packaging.
- Use the volume name `Darkelf Cocoa`. Include Darkelf.app, an Applications shortcut and the custom volume icon. Check the local DMG icon separately. Sign, notarize and staple the final DMG. Validate the ticket with `xcrun stapler validate` followed by the image path.
- Generate the SHA-256 sidecar after stapling. Download a fresh copy, compare the digest, mount it and test installation on Apple Silicon. The universal source check above covers a separate build. Verify the volume logo, installed app icon and in-app artwork.
- Publish matching source, dependency notices, DMG and checksum together. Keep signing credentials and submission logs private.

## Build 6 resource verification

Run from the repository root:

    python3 Checks/verify-assets.py
    node Checks/reference.cjs
    node Checks/youtube.cjs
    node Checks/sponsor.cjs

Verify the compiled application:

    python3 Checks/verify-assets.py "$PWD/.build/Build/Products/Release/Darkelf.app"

The generated Swift resource file contains 12 embedded scripts.
The asset manifest covers 27 verified resources.

The published DMG targets Apple Silicon. Universal source-build
checks are separate from validation of the ARM64 distribution.

Private CodeQL validation reported zero findings.
Public code-scanning results must be evaluated separately.
