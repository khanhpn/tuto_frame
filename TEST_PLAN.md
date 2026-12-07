# Test plan

## Automated tests
XCTest or Swift Testing for pure logic; manual UI smoke checks for UI flows (no Xcode-dependent test runner). Separate hardware/permission integration tests from deterministic tests; do not rely on mocks to establish recording quality.

| Area | Cases | Expected |
|---|---|---|
| Settings | invalid dimensions, unsupported codecs, missing path | Reject with actionable error |
| State | double start/stop, stop during countdown/start, stale callback, timeout | No duplicate session, terminal state consistent |
| Geometry | Retina 2x, external display, portrait, negative origins, odd pixels | Correct crop, no stretching |
| Timing | irregular PTS, absent audio, pause intervals, late callback | Monotonic timestamps, common timeline, correct duration |
| Writer | append false, unavailable input, failed finish, queue overload | No false success, bounded memory, clear error |
| Storage | duplicate filenames, low disk, rename fail, corrupted manifest, traversal | No overwrite or escape, safe failure |
| Timeline | split edges, trim, ripple, undo, speed, invalid overlap | Correct ranges, immutable source |
| Input | modifier shortcut vs ordinary typing, opt-out | No plain typed text persisted |
| Export | cancel, unsupported codec, masked frame | Source unchanged; correct output or error |

## Manual integration matrix (actual Mac)
Record test patterns and non-sensitive tutorial content. Use a local audio tone/video sync marker, not real secrets. Record OS/Swift/SDK version, build configuration, source, resolution/FPS, codec, duration and audio flags.

| ID | Scenario | Acceptance |
|---|---|---|
| IT01 | First launch, deny/grant screen permission, retry | No crash or recording before consent |
| IT02 | 1 min display, window, region | Playable, correct crop, expected dimensions |
| IT03 | Screen-only, mic-only, system-only, both | Tracks/mix match settings, actual sound verified |
| IT04 | External monitor and Retina, own toolbar exclusion | Correct geometry and exclusion where supported |
| IT05 | Static screen for 60 s | Duration preserved even without new content frames |
| IT06 | Start/stop repeated 10x, pause 10s twice | No leaked sessions; active duration accurate |
| IT07 | Close window/unplug monitor or audio device | Warn and stop or approved continuation, never capture another source silently |
| IT08 | Simulate disk-full, permission revoked, writer failure | No false success; retain recoverable data |
| IT09 | Quit during active session, sleep/wake | Safe stop/finalization, visible status |
| IT10 | Force terminate studio during segment rollover | Recover committed segments, quantify lost tail |
| IT11 | Trim/split/zoom/blur/mix, export | Verify preview/export, duration, masked pixels, audio |
| IT12 | Export cancel, destination exists | Source and existing file intact |
| IT13 | Airplane/offline mode | Core recording/editing/export still works |
| IT14 | Keyboard-only/VoiceOver, dark/light mode | All core controls reachable and labeled |

## Performance protocol (M2 release gate)
Hardware baseline: MacBook Air M2 16GB/256GB; record current OS and free disk, power state, ambient conditions if available. Release build; 2-min idle baseline; 30-min typical terminal/IDE/browser tutorial with scrolling, plus 10-min high-motion stress and 2h endurance. Test with and without preview; webcam/editor not part of basic recording target. Repeat at least 3 runs for 30-min scenario. No simulated load results passed as real. Avoid measuring with debug instrumentation enabled except dedicated profiling runs.

| Metric | Target | Method |
|---|---|---|
| CPU | app median <15% of one core in basic recording | Activity Monitor/Instruments; also report WindowServer/system overhead and p95 |
| Memory | idle <150 MB, recording <350 MB | report metric (physical footprint or RSS) consistently, peak and growth |
| Output | <700 MB, 30 min Tutorial Lite | actual bytes, final single-audio export, not project total |
| Readability | readable 12–14 pt IDE/terminal at 100% playback | inspect representative frames and scrolling text; owner review |
| A/V sync | absolute offset/drift <40 ms | visible/audio sync marker at beginning/end, report method precision |
| Frame loss | <0.5% of eligible delivered frames in typical scenario | distinguish intentional static-frame suppression from dropped frames; count capture/writer losses separately |
| Hardware encoder | evidence where required | query VideoToolbox property for own session; do not infer merely from low CPU |
| Endurance | 2 h without crash or unbounded growth | periodic metrics and validated final file |
| Startup | <2 s target | cold/warm separately, repeat and record methodology |

If target misses, report evidence and profile before adjusting settings; do not silently reduce quality. Validate with AVURLAsset (duration, format descriptions, dimensions, audio/video tracks, playability) and manual QuickTime playback; optional ffprobe if owner already has it, never required dependency.

## Report template
Ticket / commit / date / environment / commands / pass-fail-skipped / artifact metadata / observed defects / metrics / screenshots if safe / next steps. Any unexecuted hardware test = pending, not passed. Keep recordings outside Git and use synthetic test fixtures only.
