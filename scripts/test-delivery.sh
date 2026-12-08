#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/tutoframe-delivery-test.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cd "$root"
printf 'synthetic packaging fixture\n' > "$stage/TutoFrame-arm64.dmg"
mkdir -p "$stage/TutoFrame.app/Contents"
cat > "$stage/TutoFrame.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleShortVersionString</key><string>0.2.123</string><key>CFBundleVersion</key><string>123</string></dict></plist>
PLIST
digest=$(shasum -a 256 "$stage/TutoFrame-arm64.dmg" | cut -d ' ' -f 1)
plutil -create xml1 "$stage/TutoFrame-delivery.plist"
plutil -insert version -string 0.2.123 "$stage/TutoFrame-delivery.plist"
plutil -insert build -string 123 "$stage/TutoFrame-delivery.plist"
plutil -insert sha256 -string "$digest" "$stage/TutoFrame-delivery.plist"
./scripts/site.sh "$stage/site" 0.2.123 123 abcdef1234567890 "$stage/TutoFrame-arm64.dmg"
/usr/bin/plutil -extract version raw -o - "$stage/site/version.json" | /usr/bin/grep -q '^0.2.123$'
/usr/bin/grep -Eq '0.2.123' "$stage/site/index.html"
/usr/bin/grep -Eq 'v0.2.123/TutoFrame-arm64.dmg' "$stage/site/version.json"
/usr/bin/grep -Eq 'development-preview' "$stage/site/version.json"
test -f "$stage/site/assets/dashboard-light.png"
# The visible size must be substituted from this installer, not a hardcoded benchmark.
/usr/bin/grep -q '0.0 MB compressed DMG' "$stage/site/index.html"
[[ $(plutil -extract bytes raw -o - "$stage/site/version.json") == $(wc -c < "$stage/TutoFrame-arm64.dmg" | tr -d ' ') ]]
if ./scripts/site.sh "$stage/mismatch" 0.2.124 123 abcdef "$stage/TutoFrame-arm64.dmg" 2>/dev/null; then
    echo 'FAIL: website version mismatched the app' >&2; exit 1
fi
# Rebuild the same Pages output for a new release: every installer link must move with it.
plutil -replace CFBundleShortVersionString -string 0.2.124 "$stage/TutoFrame.app/Contents/Info.plist"
plutil -replace CFBundleVersion -string 124 "$stage/TutoFrame.app/Contents/Info.plist"
plutil -replace version -string 0.2.124 "$stage/TutoFrame-delivery.plist"
plutil -replace build -string 124 "$stage/TutoFrame-delivery.plist"
./scripts/site.sh "$stage/site" 0.2.124 124 abcdef1234567890 "$stage/TutoFrame-arm64.dmg"
for page in index.html guide.html; do
    links=$(/usr/bin/grep -oE 'https://github.com/khanhpn/tuto_frame/releases/download/v[^" ]+' "$stage/site/$page" | sort -u)
    [[ "$links" == 'https://github.com/khanhpn/tuto_frame/releases/download/v0.2.124/TutoFrame-arm64.dmg' ]] || { echo "FAIL: stale or missing download link in $page"; exit 1; }
    if /usr/bin/grep -q '0.2.123' "$stage/site/$page"; then echo "FAIL: old version retained in $page"; exit 1; fi
done
/usr/bin/plutil -extract version raw -o - "$stage/site/version.json" | /usr/bin/grep -q '^0.2.124$'
# Restore the fixture version for the remaining negative cases.
plutil -replace CFBundleShortVersionString -string 0.2.123 "$stage/TutoFrame.app/Contents/Info.plist"
plutil -replace CFBundleVersion -string 123 "$stage/TutoFrame.app/Contents/Info.plist"
plutil -replace version -string 0.2.123 "$stage/TutoFrame-delivery.plist"
plutil -replace build -string 123 "$stage/TutoFrame-delivery.plist"
printf changed >> "$stage/TutoFrame-arm64.dmg"
if ./scripts/site.sh "$stage/changed" 0.2.123 123 abcdef "$stage/TutoFrame-arm64.dmg" 2>/dev/null; then
    echo 'FAIL: changed installer accepted after verification' >&2; exit 1
fi
if ./scripts/site.sh "$stage/bad" '0.2.1<script>' 1 abcdef "$stage/TutoFrame-arm64.dmg" 2>/dev/null; then
    echo 'FAIL: unsafe version accepted' >&2; exit 1
fi
if ./scripts/site.sh "$stage/bad" 0.2.1 1 abcdef "$stage/missing.dmg" 2>/dev/null; then
    echo 'FAIL: missing installer accepted' >&2; exit 1
fi
if ./scripts/site.sh "$root/site" 0.2.1 1 abcdef "$stage/TutoFrame-arm64.dmg" 2>/dev/null; then
    echo 'FAIL: site sources may be overwritten' >&2; exit 1
fi
printf 'Delivery metadata, version validation, missing-asset and source-protection tests: PASS\n'
