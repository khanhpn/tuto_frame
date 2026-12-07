# TutoFrame implementation plan

Spec: CODEX_START.md, TASKS.md and all root specifications. Owner explicitly requests direct execution without design approval pauses.

1. M0: verify native SDK imports; create SwiftPM Core/Media/App targets; test settings, geometry and lifecycle; build native settings and permission shell; implement staged signing, app validation, launch and DMG verification. Run build twice, test, release, failure preservation and relocation checks.
2. M1: implement ScreenCaptureKit source discovery, region selection, native recording delegate completion, microphone/system audio, countdown, atomic output validation and clear consent. Run deterministic tests; owner executes permission/audio/long recording matrix. M1 gate requires actual 1/10/30 minute recordings.
3. M2 after M1 gate: controlled bounded writer, verified hardware codec, pause timeline, audio mix, disk guard and endurance measurements.
4. M3 after M2 gate: safe versioned project store, segments, independent camera/audio, opt-in cursor events and library.
5. M4 after M3 gate: rational timeline and undo, shared preview/export composition, zoom, masks, annotations and mix.
6. M5 after M4 gate: optional native offline audio/subtitles; no model downloads.
7. M6: accessibility, regression, clean-machine testing and release notes.

Ruling: work in the supplied directory; it has no Git repository, so no worktree, branch or commit is created. No dependencies or tools installed. Later gates cannot be declared passed using synthetic tests. Local DMG is a development artifact, not a feature-complete release.

Review focus: stale callbacks; stop while starting; path collisions and failed finalization; negative/Retina geometry; permission denial and active-app quit.
