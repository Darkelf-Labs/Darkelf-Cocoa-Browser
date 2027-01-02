#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ "$(sysctl -n hw.optional.arm64)" == 1 ]] || { echo "Apple Silicon required"; exit 1; }
if ! xcodebuild -project Darkelf.xcodeproj -scheme Darkelf -configuration Release -destination 'platform=macOS' -derivedDataPath "$PWD/.build" ARCHS=arm64 build 2>&1 | tee "$PWD/build.log"; then
    grep -F "error:" "$PWD/build.log" >&2 || true
    exit 1
fi
app="$PWD/.build/Build/Products/Release/Darkelf.app"
/usr/bin/codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/Darkelf" --verify-pq
# Quit only the previous Cocoa Swift preview before launching this exact build.
/usr/bin/osascript -e 'if application id "com.darkelflabs.cocoa.swiftpreview" is running then tell application id "com.darkelflabs.cocoa.swiftpreview" to quit' || true
for i in {1..30}; do
    if ! /usr/bin/pgrep -f '/Darkelf.app/Contents/MacOS/Darkelf$' >/dev/null; then break; fi
    sleep 1
done
/usr/bin/open -n "$app"
