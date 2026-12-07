# Technical references and verification notes

Apple official documentation checked 2026-12-07 for core capture/encoding design:
- ScreenCaptureKit overview: https://developer.apple.com/documentation/screencapturekit/
- Capturing screen content in macOS (sample): https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-in-macos
- SCStreamConfiguration: https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration
- SCRecordingOutput: https://developer.apple.com/documentation/screencapturekit/screcordingoutput
- SCRecordingOutputConfiguration: https://developer.apple.com/documentation/screencapturekit/screcordingoutputconfiguration
- ScreenCaptureKit updates: https://developer.apple.com/documentation/updates/screencapturekit
- VideoToolbox: https://developer.apple.com/documentation/videotoolbox/
- Hardware encoder requirement: https://developer.apple.com/documentation/videotoolbox/kvtvideoencoderspecification_requirehardwareacceleratedvideoencoder
- Hardware encoder telemetry: https://developer.apple.com/documentation/videotoolbox/kvtcompressionpropertykey_usinghardwareacceleratedvideoencoder
- Average bitrate: https://developer.apple.com/documentation/videotoolbox/kvtcompressionpropertykey_averagebitrate

Additional implementation reference entry points (verify exact API availability in local SDK):
- AVFoundation: https://developer.apple.com/documentation/avfoundation/
- Core Media: https://developer.apple.com/documentation/coremedia/
- Metal: https://developer.apple.com/documentation/metal/
- Apple HIG: https://developer.apple.com/design/human-interface-guidelines/
- Optional local transcription: https://github.com/ggml-org/whisper.cpp

## Verified design implications
ScreenCaptureKit supports video/audio sample outputs, and its newer recording APIs support recording directly to a file with capability discovery. Apple recommends bounded stream queue depth (default 3, no more than 8). VideoToolbox offers properties to request hardware encoding and inspect whether it is used. Use native direct capture first; do not assume direct recording exposes custom bitrate control, arbitrary track separation, or seamless pause. Controlled writer is required if direct APIs cannot meet these acceptance criteria.

## Open decisions / blockers to validate in M0–M2
- Installed macOS/Swift/SDK and exact API signatures, real codec/container combinations, mic device selection on target OS.
- Hardware encoder throughput and output legibility on M2; performance targets are proposals, no benchmark yet.
- Timestamp mapping across independent capture sources; static-screen duration; pause gap removal and recovery rollover.
- App sandbox/entitlements and own-window filtering behavior; global shortcut approach; distribution signing credentials.
- Default compact bitrate and audio mix are engineering starting points, not a guaranteed file size. User may prefer sharper 1440p output.
- No app code or device test performed during preparation of this kit.

## Build references
- SwiftPM: https://docs.swift.org/swiftpm/documentation/packagemanagerdocs/
- PackageDescription: https://docs.swift.org/package-manager/PackageDescription/PackageDescription.html
- Apple bundle structure: https://developer.apple.com/library/archive/documentation/CoreFoundation/Conceptual/CFBundles/BundleTypes/BundleTypes.html
- Apple notarization: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution
- Local `man codesign`, `man hdiutil`, `swift build --help`, `swift test --help` are authoritative for installed command options.
