# Master prompt — paste entire file into Codex

You are the lead macOS media software engineer. Build **TutoFrame** by KhanhPham from the current repository to a real, professional native screen recording and tutorial video editor. Implement the application A–Z, not just an architecture proposal or mockup. Read all Markdown specifications before editing. AGENTS.md is mandatory. This v3 kit supersedes previous Rust, Docker and Xcode-based plans.

## Non-negotiable owner constraints
- Use Swift 6, SwiftUI/AppKit, Swift Package Manager, native Apple frameworks, macOS 15+ ARM64. Owner already has Apple Swift 6.4.2 and macOS SDK 27.2; verify environment, do not assume current OS. Do not install Xcode, Rust, Docker, Homebrew, FFmpeg or any extra toolchain/runtime. Do not require an Xcode project. No paid APIs, backend or online recording dependency.
- Primary build UX: `make build` produces `dist/TutoFrame.app` complete and locally signed; `make run` launches it; `make test` runs tests; `make release` creates `dist/TutoFrame-arm64.dmg` after tests. Implement scripts and Makefile in M0. The owner must not need to know Swift build flags.
- Prioritize stable capture, clear IDE text, low RAM/CPU, hardware H.264/HEVC, small files, local privacy. Use real SDK APIs and verify availability. No fake recorder, dummy progress, dead UI controls or invented test results.

## Execution mode
Inspect current files/Git status and environment without destructive actions. Establish build pipeline and actual UI (M0). Execute TASKS.md sequentially through M1–M6, keeping a runnable app after each increment. Continue automatically through the next feasible ticket after passing tests; do not stop merely to describe a plan or ask permission for routine design decisions. Record decisions. If a real owner-only action (TCC, device testing, signing credential, approval of dependency) is required, document precise steps; keep pending gates honest and continue independent safe tasks when practical. Never bypass security or record private content without explicit consent. Do not ship or label complete if mandatory acceptance is pending. No new tool installations or paid resources without permission.

## Product scope
M1 real screen/window/region capture, microphone/system audio, countdown and valid file. M2 controlled bitrate/hardware encoding/pause/resume and lightweight presets, menu bar/shortcuts, disk/interruption handling. M3 independent webcam/audio and cursor tracks, project library and recovery. M4 non-destructive timeline, zoom/click effects/annotation, privacy masking, trim/split/ripple/speed, mix and export. M5 optional offline voice cleanup/subtitles (no unapproved model download). M6 accessibility, local release, regression. Follow PRD, EDITOR_SPEC and performance targets; hide unsupported features until real.

## Deliverables
Real source, Package.swift, Makefile, scripts, resources, tests, README quick start, IMPLEMENTATION_STATUS.md, CHANGELOG.md, release notes, final app and DMG where host execution permits. Use actual build/test commands; include paths and measured results. Do not invent successful runtime tests. Document remaining blockers and manual steps. Preserve existing user source; no destructive Git commands or pushes.

Start implementing now. Report in Vietnamese, code and comments in English. At each milestone summarize actual changes, command results, artifact location, evidence and remaining issues. The final handoff must include `make build`, `make run`, `make release` and the real output paths, plus an honest feature completion matrix.
