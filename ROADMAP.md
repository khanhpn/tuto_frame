# Roadmap and release gates

Estimates are planning ranges, not commitments. Implement sequentially; each gate requires actual evidence.

| Milestone | Deliverable | Gate |
|---|---|---|
| M0 Foundation | SwiftPM, Makefile, signed app bundle, settings model, test targets | make build creates launchable .app; make release creates DMG; actual build/test on Mac; no fake recorder |
| M1 First useful recorder | Display/window/region, mic/system audio, native direct recording | Real 1/10/30-minute recordings playable, permissions/error tests, metadata verified |
| M2 Lightweight recorder | Controlled encoder, presets, pause/resume, menu bar, shortcuts, disk guard | 30-min compact size/readability, 2h stability, timing and hardware evidence |
| M3 Studio capture | Independent tracks, camera, cursor events, project library, recovery | Reopen project, real sync, recovery drill, privacy tests |
| M4 Tutorial editor | Timeline, zoom, effects, masks, annotations, export | End-to-end tutorial export, preview parity, cancellation, source integrity |
| M5 Offline enhancement | Audio cleanup, voice-over, local subtitle/SRT, silence removal | Offline tests, opt-in dependencies, Vietnamese transcript review |
| M6 Release | Accessibility, regression tests, signing/notarization if available, DMG | Install/launch on clean supported Mac, release notes and reproducible build |

## Release scope
M1 is the first runnable preview, M2 is minimum usable recording product, M4 is first professional tutorial studio. M5/M6 are separate increments. Do not describe M1 as feature-complete. M2 targets can be revised only with owner approval and measurement evidence. Add `IMPLEMENTATION_STATUS.md` in M0 with current milestone, completed evidence, blockers and next ticket. Keep later-phase features hidden until functional.
