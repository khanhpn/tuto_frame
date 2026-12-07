# Professional tutorial editor — detailed acceptance

Use non-destructive edits; original captured media remains immutable. Project format `.tutoframe` is versioned, relative paths only. Preview and export share composition logic. See architecture for timebase and storage.

| Feature | Behavior and acceptance |
|---|---|
| Timeline | Zoomable ruler, scrubbing, track selection, trim handles, play/pause, playhead and timecode; drag/drop edits undoable; no negative ranges |
| Split / ripple delete | Split at playhead within clip; ripple removal shifts synchronized tracks; undo restores exact ranges; linked A/V stays aligned |
| Speed | 0.5–4x initial range; audio pitch preservation where supported, explain unsupported cases; duration maps consistently |
| Auto zoom | Click/dwell clusters, debounce, clamp to source bounds, smooth easing, editable keyframes and enable/disable per segment; no zoom jitter |
| Cursor | Independent normalized position/click metadata where possible; avoid duplicate native cursor; highlight/ripple configurable radius/color/opacity; no secret text |
| Keyboard shortcuts | Opt-in display modifier combinations only, visible pause switch; no ordinary typed text, no password capture, honor secure input and macOS permission constraints |
| Annotations | Arrow, rectangle, freehand, highlight, numbered steps, text; time ranges and coordinate transforms; render in preview and export |
| Webcam | Independent video source, position/scale/mask, optional mirror/blur, hide per segment; preserve sync and no camera access when disabled |
| Audio | Independent meters and gain/mute; final audible mix in one AAC track, no clipping; waveform cache bounded; voice-over independent |
| Privacy | Rectangular blur or opaque mask with editable range, preview and exported pixel test; opaque mask preferred for secrets; originals remain sensitive |
| Canvas | Source fit/padding/background/shadow, 16:9/9:16/1:1 where supported, preserve aspect ratio; never stretch silently |
| Chapters | Named time markers, export timestamp text for YouTube; validate times after edits |
| Export | H.264 MP4 compatibility and HEVC compact; estimate based on target bitrate, report actual bytes; progress/cancel, preserve source, atomic output |
| Subtitles | Optional offline Vietnamese transcription, editable UTF-8 SRT, timestamp validation, no automatic model download; render captions only if implemented |

Keyboard shortcuts are discoverable, conflict-aware, remappable where feasible. Every user-visible effect must have an export parity test. UI remains responsive during rendering. Long recordings use cached thumbnails/waveforms rather than decoding entire media into memory. Use a small synthetic project fixture to test editing; no user recordings in Git.
