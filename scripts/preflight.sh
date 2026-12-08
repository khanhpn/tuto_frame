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
import CoreImage
// Match the application's actual isolation boundaries instead of requiring every SDK object to be Sendable.
actor SDKIsolationProbe {
    func videoTrackCount(at url: URL) async throws -> Int {
        try await AVURLAsset(url: url).loadTracks(withMediaType: .video).count
    }
    func displayCount() async throws -> Int {
        try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true).displays.count
    }
}
func requireSendable<T: Sendable>(_ type: T.Type) {}
requireSendable(CIContext.self)
print("Native framework imports and Swift 6 SDK isolation compatibility verified")
SWIFT
xcrun swiftc -swift-version 6 -target arm64-apple-macosx15.0 "$stage/probe.swift" -o "$stage/probe"
"$stage/probe"
