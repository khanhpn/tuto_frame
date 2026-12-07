# AGENTS.md — TutoFrame

## Read first
Read every specification in the kit including BUILD_RELEASE.md, PERFORMANCE.md and EDITOR_SPEC.md. If specifications conflict, prioritize privacy, data integrity, explicit user requirements, then the current ticket. Record unresolved conflicts rather than silently expanding scope.

## Working contract
- Implement M0 through M6 in ordered, gated increments under the master prompt. Continue automatically when gates pass; stop for actual blockers or owner-only actions, not routine decisions. Inspect the actual repository and installed SDK first. Preserve existing user changes; never run destructive git commands.
- Native Swift/SwiftUI + AppKit, ScreenCaptureKit, AVFoundation, VideoToolbox as needed. No Electron, Rust, FFmpeg, cloud service, network dependency or external package for M0–M1 unless owner approves. Do not invent Apple APIs; inspect SDK declarations and official documentation. Deployment target macOS 15.0, arm64 first; use existing Apple Swift compiler and macOS SDK through Command Line Tools; no Xcode IDE or new toolchain installation.
- Use Swift 6 strict concurrency where supported; avoid blanket @unchecked Sendable, force unwraps, swallowed errors, global mutable state and blocking the main thread. Document any unavoidable unsafe boundary. Keep CMSampleBuffer ownership explicit; do not send non-Sendable buffers across actors without a reviewed mechanism.
- UI state on MainActor; serialized capture/writer lifecycle off main thread. Bound all queues. No per-frame SwiftUI state updates. No buffering entire recordings in RAM.
- Dependency injection for capture, writer, clock, filesystem, permissions. Mock only in tests/previews; never expose a fake recording as functional.
- All public-facing states have real behavior or are hidden/disabled with reason. No placeholder buttons marketed as complete.
- Explicit recording consent, visible recording indicator, local-only storage, no keystroke text logging. No silent permissions changes or TCC resets. Never log captured content, tokens, file contents or raw input events.
- Never overwrite source media; use temporary files and atomic finalization. Do not mark success until writer completion and output validation. Preserve recoverable media on errors.
- Add tests for new logic, update TASKS.md only when acceptance evidence exists, and update CHANGELOG.md and IMPLEMENTATION_STATUS.md (create them in M0). No fake test results.

## Build and reporting
- BUILD_RELEASE.md is authoritative for build commands. Use Swift Package Manager, no .xcodeproj, xcodebuild, xcodegen, Docker, Rust or required external package. Never install tools without explicit owner approval. Existing Apple system tools only.
- `make build` must produce a complete launchable `dist/TutoFrame.app`, not just a binary; `make release` must create the local DMG. Verify output paths and exit codes, do not publish partial outputs.
- Use `swift test` and real manual native integration tests. Never require XCUITest or Xcode-only tooling. If permission or GUI interaction requires the owner, record pending tests and provide exact steps; do not bypass or claim success.
- Track CHANGELOG.md and IMPLEMENTATION_STATUS.md. For each milestone report changed files, commands, pass/fail/pending, actual output, known issues and next tasks. Continue independent work if a noncritical manual test is pending, but do not mark the gate passed or ship a release falsely. Do not push commits without permission. Source code/comments English, reports Vietnamese.
