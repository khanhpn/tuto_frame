#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
"$root/scripts/test.sh"
"$root/scripts/build.sh"
stage=$(mktemp -d "$root/dist/.dmg-stage.XXXXXX")
mounted=0
cleanup() { if [[ "$mounted" == 1 ]]; then hdiutil detach "$stage/mount"; fi; rm -rf "$stage"; }
trap cleanup EXIT
mkdir "$stage/payload" "$stage/mount"
ditto "$root/dist/TutoFrame.app" "$stage/payload/TutoFrame.app"
ln -s /Applications "$stage/payload/Applications"
hdiutil create -volname TutoFrame -srcfolder "$stage/payload" -format UDZO "$stage/TutoFrame-arm64.dmg"
hdiutil verify "$stage/TutoFrame-arm64.dmg"
hdiutil attach -readonly -nobrowse -mountpoint "$stage/mount" "$stage/TutoFrame-arm64.dmg"
mounted=1
"$root/scripts/verify.sh" "$stage/mount/TutoFrame.app"
test -L "$stage/mount/Applications"
hdiutil detach "$stage/mount"
mounted=0
mv -f "$stage/TutoFrame-arm64.dmg" "$root/dist/TutoFrame-arm64.dmg"
echo "Created: $root/dist/TutoFrame-arm64.dmg (local development preview)"
