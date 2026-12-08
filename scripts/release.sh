#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
configuration=${1:-release}
case "$configuration" in release) output="$root/dist";; debug) output="$root/dist/dev";; *) exit 2;; esac
"$root/scripts/test.sh"
"$root/scripts/build.sh" "$configuration"
stage=$(mktemp -d "$output/.dmg-stage.XXXXXX")
mounted=0
cleanup() { if [[ "$mounted" == 1 ]]; then hdiutil detach "$stage/mount"; fi; rm -rf "$stage"; }
trap cleanup EXIT
mkdir "$stage/payload" "$stage/mount"
ditto "$output/TutoFrame.app" "$stage/payload/TutoFrame.app"
ln -s /Applications "$stage/payload/Applications"
hdiutil create -volname TutoFrame -srcfolder "$stage/payload" -format UDZO "$stage/TutoFrame-arm64.dmg"
hdiutil verify "$stage/TutoFrame-arm64.dmg"
hdiutil attach -readonly -nobrowse -mountpoint "$stage/mount" "$stage/TutoFrame-arm64.dmg"
mounted=1
"$root/scripts/verify.sh" "$stage/mount/TutoFrame.app"
test -L "$stage/mount/Applications"
version=$(plutil -extract CFBundleShortVersionString raw -o - "$stage/mount/TutoFrame.app/Contents/Info.plist")
build=$(plutil -extract CFBundleVersion raw -o - "$stage/mount/TutoFrame.app/Contents/Info.plist")
digest=$(shasum -a 256 "$stage/TutoFrame-arm64.dmg" | cut -d ' ' -f 1)
plutil -create xml1 "$stage/TutoFrame-delivery.plist"
plutil -insert version -string "$version" "$stage/TutoFrame-delivery.plist"
plutil -insert build -string "$build" "$stage/TutoFrame-delivery.plist"
plutil -insert sha256 -string "$digest" "$stage/TutoFrame-delivery.plist"
hdiutil detach "$stage/mount"
mounted=0
mv -f "$stage/TutoFrame-arm64.dmg" "$output/TutoFrame-arm64.dmg"
mv -f "$stage/TutoFrame-delivery.plist" "$output/TutoFrame-delivery.plist"
(cd "$output" && shasum -a 256 TutoFrame-arm64.dmg > SHA256SUMS)
echo "Created: $output/TutoFrame-arm64.dmg (local development preview)"
