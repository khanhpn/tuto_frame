# TutoFrame — Swift Native Implementation Kit v3.0
Author: KhanhPham | 2026-12-07

**Record. Teach. Inspire.** Professional, lightweight native screen recording and tutorial editing for macOS. This kit supersedes all Khanh Studio and Rust/Docker specifications. Do not merge conflicting old instructions.

## Start in 3 steps
1. Extract the ZIP into the root of `~/Projects/tutoframe` (or the existing tutoframe repo). Review existing AGENTS.md before replacing it; preserve user source and changes.
2. Open the directory in Codex. Paste the entire CODEX_START.md. Approve only necessary local actions, especially recording permission prompts.
3. Once Codex implements the build pipeline, run `make build` and then `make run`. For the installer use `make release`.

## Required developer experience
```sh
make build   # compile + bundle + local sign + validate -> dist/TutoFrame.app
make run     # launch the built app, build if missing
make test    # deterministic SwiftPM tests
make release # test + build + DMG -> dist/TutoFrame-arm64.dmg
```
No setup install step. No Xcode IDE, xcodeproj, Docker, Rust, Homebrew, Python, Node, FFmpeg or additional runtime required for core. Use existing Swift and Apple system tools. `make` is a convenience; scripts/build.sh and scripts/release.sh are direct fallbacks if make is unavailable.

## Environment supplied by owner
Swift 6.4.2, swift-driver 1.168.6, arm64-apple-macosx27.2.0 target, macOS SDK 27.2. Actual macOS version and tool availability must be checked locally; the target triple does not establish the running OS version. Minimum supported deployment target macOS 15.0, arm64. Verify availability guards and test the minimum OS separately.

## Read order
AGENTS.md → PRD.md → BUILD_RELEASE.md → ARCHITECTURE.md → UI_UX.md → ROADMAP.md → TASKS.md → TEST_PLAN.md → SECURITY.md → REFERENCES.md. EDITOR_SPEC.md and PERFORMANCE.md add detail. CODEX_START.md is the master implementation prompt.

This ZIP contains specifications, not a compiled app or implementation source. Codex must produce and validate the product on the Mac. No promise of measured performance or minimum-OS compatibility until tested. UI English initially with Vietnamese localization. License and trademark clearance pending owner decision.

## Implementation build workflow

```sh
make setup   # read-only environment and native SDK import checks
make build   # release arm64 app, staged and ad-hoc signed
make run     # open dist/TutoFrame.app; build only if absent
make test    # Swift Testing using frameworks already in Apple CLT
make release # tests + signed app + verified/mounted local DMG
make dev     # separate debug app in dist/dev
```

No additional tool installation is needed. CLT 6.4.2 currently requires the existing SwiftPM native engine and explicit paths to its bundled Testing framework/plugin; the scripts handle this. The engine emits an upstream deprecation warning. The app has no Testing dependency at runtime.

The local ad-hoc signature is not Developer ID signing or notarization. See IMPLEMENTATION_STATUS.md for actual feature status and pending acceptance. No capture begins at launch. Do not treat successful packaging as evidence of successful recording.

Build refuses to replace the app while its executable is running. Quit normally, then rebuild. Build stages on the destination volume and preserves the previous verified app if staging/validation fails. `TUTOFRAME_TEST_PACKAGING_FAILURE=1 make build` exercises failure preservation. `make clean` removes only named generated artifacts, not recordings.

## Current preview: direct recording

The current build has a real ScreenCaptureKit direct recorder, awaiting owner device acceptance. Allow Screen Recording, refresh sources, explicitly select a display/window, optionally select a region and audio, then Start/Stop. Play and Reveal appear after native completion and media validation. See [manual acceptance](docs/MANUAL_ACCEPTANCE.md) and [implementation status](IMPLEMENTATION_STATUS.md). M2–M6 are not implemented yet; the required M1 recording gate must pass first.

## Screen + webcam preview

Enable **Record screen + webcam**, grant Camera permission, explicitly choose a camera and select the face corner/size/mirror. Start records a video-only camera MOV and screen/audio MP4 independently. Stop finalizes both, then renders the overlay MP4 with native export progress/cancel. **Source Tracks** reveals the preserved originals inside the local `.tutoframe` session. Camera is off on each app launch. This slice requires macOS 15.2+ for native camera start timestamps; screen-only remains macOS 15+. The current preview renders the overlay after Stop and does not provide a live camera preview or full editor. Actual camera/LED/lip-sync validation remains pending owner; see IMPLEMENTATION_STATUS.md for the latest scope (camera updates supersede older preview notes).

## Live webcam and compact dashboard

The latest preview adds a native floating live camera bubble while recording, Circle/Rounded/Rectangle masking in preview and export, and a two-column recording dashboard. Start the camera with **Record with webcam**, select a camera, then press Start Recording. Camera is off at app launch. Drag moves only the live preview; the output uses the selected Position/Size/Shape snapshot. See the latest sections of IMPLEMENTATION_STATUS.md and RELEASE_NOTES.md; they supersede older notes saying live preview or masks were unavailable.
