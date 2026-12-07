#!/bin/bash
set -euo pipefail
sw_vers
uname -m
swift --version
xcode-select -p
xcrun --sdk macosx --show-sdk-version
xcrun --sdk macosx --show-sdk-path
for tool in make swift codesign hdiutil plutil ditto file; do command -v "$tool"; done
stage=$(mktemp -d "${TMPDIR:-/tmp}/tutoframe-probe.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cat > "$stage/probe.swift" <<'SWIFT'
import SwiftUI
import AppKit
import ScreenCaptureKit
import AVFoundation
import VideoToolbox
import Metal
print("Native framework imports verified")
SWIFT
xcrun swiftc -target arm64-apple-macosx15.0 "$stage/probe.swift" -o "$stage/probe"
"$stage/probe"
