#!/bin/bash
# Native local integration fixture. Opens an accessory test app, never captures screen/audio/camera.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/tutoframe-helper-test.XXXXXX")
stage=$(cd "$stage" && pwd -P)
helper_pid=''
cleanup() {
    local cleanup_result=$?
    if [[ "$cleanup_result" != 0 && -f "$stage/helper.log" ]]; then
        cp "$stage/helper.log" /tmp/tutoframe-helper-failure.log
        echo 'Native helper fixture failed; diagnostic: /tmp/tutoframe-helper-failure.log' >&2
    fi
    for file in "$stage"/host-*.pid; do
        [[ ! -f "$file" ]] || kill -TERM "$(cat "$file")" 2>/dev/null || true
    done
    [[ -z "$helper_pid" ]] || kill -TERM "$helper_pid" 2>/dev/null || true
    rm -rf "$stage"
}
trap cleanup EXIT
cat > "$stage/host.swift" <<'SWIFT'
import AppKit
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
let marker = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("host-\(version).pid")
try String(ProcessInfo.processInfo.processIdentifier).write(to: marker, atomically: true, encoding: .utf8)
DispatchQueue.main.asyncAfter(deadline: .now() + 90) { app.terminate(nil) }
app.run()
SWIFT
bin=$(cd "$root" && swift build --build-system native --arch arm64 --show-bin-path)
test -x "$bin/TutoFrameUpdater"
xcrun swiftc "$stage/host.swift" -o "$stage/host"
for item in 'TutoFrame.app:1.0.0:1' '.TutoFrame-update-fixture.app:1.0.1:2'; do
    IFS=: read -r name version build <<< "$item"
    app="$stage/$name"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Helpers"
    cp "$stage/host" "$app/Contents/MacOS/TutoFrame"
    cp "$bin/TutoFrameUpdater" "$app/Contents/Helpers/TutoFrameUpdater"
    codesign --force --sign - "$app/Contents/Helpers/TutoFrameUpdater" >/dev/null 2>&1
    cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.khanhpham.tutoframe</string><key>CFBundleExecutable</key><string>TutoFrame</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>$version</string><key>CFBundleVersion</key><string>$build</string><key>LSMinimumSystemVersion</key><string>15.0</string><key>LSUIElement</key><true/></dict></plist>
PLIST
    codesign --force --sign - "$app" >/dev/null 2>&1
done
bin=$(cd "$root" && swift build --build-system native --arch arm64 --show-bin-path)
test -x "$bin/TutoFrameUpdater"
open -n -g "$stage/TutoFrame.app"
for _ in {1..100}; do [[ ! -f "$stage/host-1.0.0.pid" ]] || break; sleep 0.05; done
test -f "$stage/host-1.0.0.pid"
pid=$(cat "$stage/host-1.0.0.pid")
ready="$stage/.TutoFrame-update-fixture.app.ready"
"$stage/TutoFrame.app/Contents/Helpers/TutoFrameUpdater" "$pid" "$stage/TutoFrame.app" "$stage/.TutoFrame-update-fixture.app" "$stage/.TutoFrame-backup-fixture.app" 1.0.1 2 > "$stage/helper.log" 2>&1 &
helper_pid=$!
for _ in {1..100}; do [[ ! -f "$ready" ]] || break; sleep 0.05; done
test -f "$ready"
# The old app must remain untouched while its process is alive.
test "$(plutil -extract CFBundleShortVersionString raw -o - "$stage/TutoFrame.app/Contents/Info.plist")" = 1.0.0
kill -TERM "$pid"
for _ in {1..200}; do [[ ! -f "$stage/host-1.0.1.pid" ]] || break; sleep 0.05; done
test -f "$stage/host-1.0.1.pid"
wait "$helper_pid"
helper_pid=''
test ! -e "$ready"
test "$(plutil -extract CFBundleShortVersionString raw -o - "$stage/TutoFrame.app/Contents/Info.plist")" = 1.0.1
test "$(plutil -extract CFBundleShortVersionString raw -o - "$stage/.TutoFrame-backup-fixture.app/Contents/Info.plist")" = 1.0.0
codesign --verify --strict "$stage/TutoFrame.app"
echo 'Native helper handoff, wait-for-exit, verified bundle replacement, backup and relaunch: PASS (isolated app fixture, no capture)'
