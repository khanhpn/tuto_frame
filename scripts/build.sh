#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
configuration=${1:-release}
case "$configuration" in release) output="$root/dist";; debug) output="$root/dist/dev";; *) exit 2;; esac
mkdir -p "$output"
check_not_running() {
    xcrun swift "$root/scripts/check-running.swift" "$output/TutoFrame.app"
}
check_not_running
swift build --build-system native -c "$configuration" --arch arm64 --product TutoFrame
swift build --build-system native -c "$configuration" --arch arm64 --product TutoFrameUpdater
bin=$(swift build --build-system native -c "$configuration" --arch arm64 --show-bin-path)
stage=$(mktemp -d "$output/.build-stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/TutoFrame.app"
mkdir -p "$app/Contents/Helpers" "$app/Contents/MacOS" "$app/Contents/Resources" "$stage/AppIcon.iconset"
ditto "$bin/TutoFrameUpdater" "$app/Contents/Helpers/TutoFrameUpdater"
codesign --force --sign - "$app/Contents/Helpers/TutoFrameUpdater"
ditto "$bin/TutoFrame" "$app/Contents/MacOS/TutoFrame"
cp "$root/Resources/Info.plist" "$app/Contents/Info.plist"
version=${TUTOFRAME_VERSION:-$(cat "$root/VERSION")}
build=${TUTOFRAME_BUILD:-1}
[[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || { echo 'Invalid application version' >&2; exit 2; }
[[ "$build" =~ ^[1-9][0-9]{0,8}$ ]] || { echo 'Invalid application build number' >&2; exit 2; }
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$build" "$app/Contents/Info.plist"
# SwiftPM resource bundles must travel with the signed application, not remain in .build.
for resource in "$bin"/*.bundle; do
    [[ -d "$resource" ]] || continue
    ditto "$resource" "$app/Contents/Resources/$(basename "$resource")"
done
for localized in "$root/Resources/"*.lproj; do
    [[ -d "$localized" ]] || continue
    ditto "$localized" "$app/Contents/Resources/$(basename "$localized")"
done
xcrun swift "$root/scripts/icon.swift" "$stage/icon.png"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$stage/icon.png" --out "$stage/AppIcon.iconset/icon_${size}x${size}.png" > /dev/null
    double=$((size * 2))
    sips -z "$double" "$double" "$stage/icon.png" --out "$stage/AppIcon.iconset/icon_${size}x${size}@2x.png" > /dev/null
done
iconutil -c icns "$stage/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
# Optional deterministic fault injection to test preservation of a previous product.
if [[ "${TUTOFRAME_TEST_PACKAGING_FAILURE:-0}" == 1 ]]; then echo 'Injected packaging failure' >&2; exit 70; fi
codesign --force --sign - "$app"
"$root/scripts/verify.sh" "$app"
# Recheck immediately before publication, after the potentially long compile/sign steps.
check_not_running
previous="$output/.TutoFrame.previous.app"
if [[ -e "$previous" ]]; then echo 'Previous backup exists; inspect it before rebuilding.' >&2; exit 1; fi
if [[ -e "$output/TutoFrame.app" ]]; then mv "$output/TutoFrame.app" "$previous"; fi
if ! mv "$app" "$output/TutoFrame.app"; then
    if [[ -e "$previous" ]]; then mv "$previous" "$output/TutoFrame.app"; fi
    exit 1
fi
rm -rf "$previous"
echo "Built: $output/TutoFrame.app"
