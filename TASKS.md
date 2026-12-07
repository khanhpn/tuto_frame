# Ordered engineering backlog

Check a ticket only after tests/evidence. All tickets include build, tests, documentation/status update. Dependencies are sequential unless noted.

## M0 — Foundation (start here)
- [x] TF-001 Inspect repo, `sw_vers`, `uname -m`, `xcode-select -p`, `swift --version`, `xcrun --sdk macosx --show-sdk-version`, SDK path, `command -v make codesign hdiutil`. Record environment and blockers. AC: real command results; identify supported deployment target and no destructive actions.
- [ ] TF-002 Create SwiftPM executable and test targets, SwiftUI app, AppKit seam, arm64/macOS 15, Makefile, packaging/signing/validation scripts. AC: make build outputs signed launchable dist/TutoFrame.app; make run opens it; make test passes; make release builds a mountable local DMG; no dependency downloads or installations.
- [x] TF-003 Add validated RecordingSettings, CaptureSource, RecordingState, backend capability model, coordinator protocol and test doubles in test target. AC: tests invalid settings, repeated start/stop, cancellation, stale callbacks.
- [ ] TF-004 Build real settings shell and permission status UI; add project status and changelog. AC: launchable app; recording action disabled with explanation until M1 implementation.

## M1 — Direct screen recording
- [ ] TF-101 Screen permission flow and source discovery. AC: denied/granted/retry handled; list real displays/windows.
- [ ] TF-102 Source filter and geometry for display/window. AC: verified Retina/multi-display capture; no source switch on disappearance.
- [ ] TF-103 SCRecordingOutput backend, capability discovery, unique output staging, start/stop delegate flow. AC: real playable 1-minute output, no duplicate sessions; validate output before success.
- [ ] TF-104 Mic/system audio settings and actual capture, mic permission/device choice. AC: test screen-only, mic-only, system-only, both; verify actual audible content.
- [ ] TF-105 Region selection and sourceRect transforms. AC: geometry tests including negative display origin and fractional scale; manually record selected region.
- [ ] TF-106 Countdown, recording indicator, elapsed timer, save directory, Finder reveal, useful errors. AC: cancel countdown produces no file; permission denied actionable.
- [ ] TF-107 Integration and real 10/30 min test; record output metadata, CPU/memory baseline and known direct path limitations. AC: M1 gate passes before M2.

## M2 — Controlled lightweight recording
- [ ] TF-201 SCStream sample backend with bounded queues and valid frame metadata filtering. AC: stress test backpressure; no unbounded growth; counters for accepted/dropped frames.
- [ ] TF-202 AVAssetWriter H.264/HEVC/AAC pipeline and bitrate/preset validation. AC: measured codec/dimensions/bitrate/duration; hardware encoding verification where possible, explicitly report unverified hardware status.
- [ ] TF-203 MediaClock and pause/resume mapping, audio alignment and quick-mode mix. AC: synthetic timing tests plus recording with 10 s pause, no gap, A/V drift target.
- [ ] TF-204 Menu bar/floating toolbar, global shortcut registration/conflicts, own-window exclusion. AC: stop always available; no hidden recording.
- [ ] TF-205 Disk guard, power/device interruption, lifecycle errors and cleanup. AC: simulated disk full, sleep/source removal/writer errors; preserve recoverable data.
- [ ] TF-206 Presets, real meters and size counters, controlled/direct mode labels. AC: measured values, compact 30-min target, readable IDE text; no unsupported controls.
- [ ] TF-207 Benchmarks and 2h endurance test. AC: TEST_PLAN report with baseline and targets; no mark complete if device tests pending.

## M3 — Studio capture
- [ ] TF-301 Versioned project manifest and atomic project store. AC: reopen, schema/invalid path tests, no overwrite.
- [ ] TF-302 Segmented recording and recovery. AC: kill during recording with test session, recover committed segments; quantify lost tail.
- [ ] TF-303 Separate microphone/system/camera tracks, timestamp sync. AC: independent mute/mix and sync test.
- [ ] TF-304 Cursor click/position and shortcut events with explicit opt-in. AC: no plain key text persisted; disable stops capture; secure-input limitations documented.
- [ ] TF-305 Webcam preview/overlay placement, basic click effects and annotation metadata. AC: actual preview and exportable composition data.
- [ ] TF-306 Recording library, thumbnails and recoverable state. AC: reopen/delete confirmation, no deletion of unrelated files.

## M4 — Editor/export
- [ ] TF-401 Timeline model, trim/split/ripple delete/undo/redo/speed. AC: rational-time unit tests, source immutable.
- [ ] TF-402 Playback, scrub, timeline selection and inspector. AC: preview corresponds to playhead and selected edits.
- [ ] TF-403 Auto zoom algorithm, manual keyframes, cursor highlight/click ripple/spotlight. AC: bounds and interpolation tests, deterministic output.
- [ ] TF-404 Text/annotation/mask/background/intro/outro/chapter markers. AC: rendered masks in exported frames; source warning.
- [ ] TF-405 Audio mix controls and webcam composition. AC: mute/volume independently, no clipping in test mix.
- [ ] TF-406 Export MP4/MOV, passthrough where valid, encode otherwise, progress/cancel. AC: playback/metadata/preview parity; cancellation leaves source intact.
- [ ] TF-407 End-to-end tutorial and regression. AC: record 30 min, trim, zoom, blur, mix, export and validate.

## M5 — Optional offline features
- [ ] TF-501 Evaluate native audio processing/noise gate/normalization and voice-over. AC: quality comparison, no destructive changes.
- [ ] TF-502 Evaluate Whisper.cpp/local Apple speech support for Vietnamese; owner approves dependency/license/model size. AC: offline test, no unapproved download or network inference.
- [ ] TF-503 Editable subtitles, SRT export, silence suggestions. AC: UTF-8 Vietnamese, correct timing, user review before edits.

## M6 — Release
- [ ] TF-601 Accessibility/localization/readiness, privacy and license review. AC: keyboard/VoiceOver tests and permissions audit.
- [ ] TF-602 Reproducible release build and local ad-hoc signed DMG (no credentials required); optional Developer ID/notarization only if credentials available and owner approves. AC: clean Mac install and launch tested, distribution limitations disclosed; never fabricate credentials.
- [ ] TF-603 Full regression and release notes. AC: all applicable gates documented; blockers disclosed.
