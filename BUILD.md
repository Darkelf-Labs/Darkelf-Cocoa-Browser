# Build and verify Darkelf Cocoa 8.0.1

Select full Xcode on macOS 14 or later and allow network access for the first CryptoSwift 1.8.4 fetch.

To reproduce the release, start from [v8.0.1](https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser/tree/v8.0.1) at commit `83ec38934f05dab92feff5318038c840ac15c01f`. Run commands from the project root.

```bash
git clone --branch v8.0.1 --depth 1 https://github.com/Darkelf-Labs/Darkelf-Cocoa-Browser.git
cd Darkelf-Cocoa-Browser
git rev-parse HEAD
```

For a local build, signature check, reference test and launch, run `bash build-and-run.command`. For debugging, select the Darkelf scheme and My Mac in Xcode.

## Source checks

With SwiftLint installed, run `swiftlint lint --strict --no-cache Source`. Run `bash Checks/verify-release.sh` for the universal build, ad hoc signature and reference checks. The script also runs the Node fixtures when Node is available.

## Universal build check

Run the entire block from the Swift project root. It creates an unsigned build for inspection.

```bash
(
set -eu
xcodebuild -project Darkelf.xcodeproj -scheme Darkelf \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath "$PWD/.build" ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO MARKETING_VERSION=8.0.1 CODE_SIGNING_ALLOWED=NO build
app="$PWD/.build/Build/Products/Release/Darkelf.app"
bin="$app/Contents/MacOS/Darkelf"
archs="$(lipo -archs "$bin")"
echo "$archs"
for arch in arm64 x86_64; do
  echo "$archs" | grep -qw "$arch"
done
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")" = 8.0.1
test "$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")" = 2
for asset in Darkelf.icns CocoaData/darkelf.png CocoaData/darkelf-mark.png CocoaData/menu.svg; do
  test -s "$app/Contents/Resources/$asset"
done
)
```

Run `.build/Build/Products/Release/Darkelf.app/Contents/MacOS/Darkelf --verify-pq` on a locally signed build. Optionally run `node Checks/reference.cjs` to compare 2,502 synthetic inspections at 11 checkpoints. The Node check does not exercise WebKit.

## Distribution checklist

- Match the source revision, About panel and bundle version. Review release entitlements and exclude debug access.
- Sign the distribution app with Developer ID and hardened runtime. Confirm notarization acceptance and staple the ticket before packaging.
- Include the app, an Applications shortcut and the volume icon. Sign, notarize and staple the final DMG. Validate the ticket with `xcrun stapler validate` followed by the image path.
- Generate the SHA-256 sidecar after stapling. Download a fresh copy, compare the digest, mount it and test installation on both architectures. Verify the volume logo, installed app icon and in-app artwork.
- Publish matching source, dependency notices, DMG and checksum together. Keep signing credentials and submission logs private.
