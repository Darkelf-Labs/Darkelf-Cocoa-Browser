#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project Darkelf.xcodeproj -scheme Darkelf -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$PWD/.build" \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build
app=.build/Build/Products/Release/Darkelf.app
bin="$app/Contents/MacOS/Darkelf"
archs=$(lipo -archs "$bin")
for arch in arm64 x86_64; do echo "$archs" | grep -qw "$arch"; done
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")" = 8.0.5
test "$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")" = 6
python3 Checks/verify-assets.py "$app"
grep -Fq 'cfg.preferences.isElementFullscreenEnabled = true' Source/Browser.swift
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
"$bin" --verify-pq
if command -v node >/dev/null; then node Checks/reference.cjs; fi
node Checks/youtube.cjs
node Checks/sponsor.cjs
for script in YouTube SponsorBlock; do
  cmp "CocoaData/$script.js" "$app/Contents/Resources/CocoaData/$script.js"
done
