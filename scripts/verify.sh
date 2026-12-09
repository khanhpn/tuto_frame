#!/bin/bash
set -euo pipefail
app=${1:?App path required}
plutil -lint "$app/Contents/Info.plist"
test -x "$app/Contents/MacOS/TutoFrame"
test -x "$app/Contents/Helpers/TutoFrameUpdater"
codesign --verify --strict "$app/Contents/Helpers/TutoFrameUpdater"
test -s "$app/Contents/Resources/AppIcon.icns"
resources="$app/Contents/Resources/TutoFrame_TutoFrameApp.bundle/Resources"
for resource in Vietnamese.json Guide-en.md Guide-vi.md; do test -s "$resources/$resource"; done
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Contents/Info.plist")" = com.khanhpham.tutoframe
file "$app/Contents/MacOS/TutoFrame" | /usr/bin/grep -q 'arm64'
xcrun otool -L "$app/Contents/MacOS/TutoFrame" > /dev/null
if xcrun otool -L "$app/Contents/MacOS/TutoFrame" | tail -n +2 | /usr/bin/grep -E '\.build/|/Users/|/opt/homebrew/'; then
    echo 'Unexpected non-system dependency' >&2; exit 1
fi
xcrun vtool -show-build "$app/Contents/MacOS/TutoFrame"
codesign --verify --deep --strict --verbose=2 "$app"
"$app/Contents/MacOS/TutoFrame" --verify-resources
