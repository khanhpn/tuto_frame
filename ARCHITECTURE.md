# Architecture

## 1. Decisions
ADR-001 Native Swift. ADR-002 Two recording paths: direct native recording first, then controlled sample-buffer writer. ADR-003 Non-destructive project storage. ADR-004 Offline by default. ADR-005 No third-party dependency until a measured need exists. ADR-006 SDR first. Each ADR may be revisited with evidence.

## 2. Module boundaries
```text
Package.swift
Makefile
Sources/
  TutoFrameApp/       # @main SwiftUI app, AppKit integration, features
  TutoFrameCore/      # settings, state, geometry, time, storage, protocols
  TutoFrameMedia/     # capture, writer, audio, rendering, editor/export
Tests/
  TutoFrameCoreTests/
  TutoFrameMediaTests/
Resources/           # Info.plist, AppIcon.icns, localized resources
scripts/             # build.sh, package.sh, release.sh, verify.sh
dist/               # generated products, ignored by Git
```
Use SwiftPM executable product `TutoFrame`, library targets Core and Media, test targets. Declare macOS 15, Swift 6 mode and explicit dependencies; Core must not depend on UI. Use app feature folders initially, split targets only when justified. SwiftPM executable alone is not an application bundle; packaging is mandatory. Bundle SwiftPM resources correctly, including generated resource bundles if used; verify Bundle.module lookup from a relocated app. See BUILD_RELEASE.md.

## 3. Capture paths
```mermaid
flowchart TD
 A[Recording UI] --> B[Recording Coordinator]
 B --> C[ScreenCaptureKit SCStream]
 C --> D{Recording mode}
 D -->|Direct M1| E[SCRecordingOutput]
 D -->|Controlled M2+| F[Bounded sample queues]
 F --> G[Timestamp mapping and audio processing]
 G --> H[AVAssetWriter or VTCompressionSession + writer]
 E --> I[Temporary media]
 H --> I
 I --> J[Finalize and validate]
 J --> K[File or project library]
```

### DirectRecorder (M1)
Use SCShareableContent or supported system picker, SCContentFilter, SCStreamConfiguration and SCRecordingOutput. Enumerate available codec/container values rather than assume combinations. Start/stop via documented APIs and await delegate completion; handle asynchronous failure. Do not advertise manual bitrate, independently editable tracks or gapless pause through this path unless validated. M1 output uses actual supported native defaults. Do not attach a second encoder merely to estimate progress.

### ControlledRecorder (M2)
Use SCStreamOutput callbacks for screen/audio/microphone, serial media writer ownership, AVAssetWriterInput settings for H.264/HEVC/AAC. Check writer status, readiness and append results. Use `expectsMediaDataInRealTime` for live inputs. If precise hardware-only policy or encoder telemetry is required, use VTCompressionSession with supported encoder specification and validate the hardware acceleration property, then mux compressed samples using a compatible writer input. Do not encode the same video twice. Capability probe per codec/resolution; fail with a useful error or offer explicitly approved fallback. AVAssetWriter usage alone is not evidence of hardware encoding.

### Capture geometry
Represent display ID/window ID/region with stable session identity. Convert AppKit points, ScreenCaptureKit sourceRect and pixel-space through tested transforms. Handle negative monitor origins, Retina scale, window resize, portrait displays and even dimensions. Freeze region selection at start; stop or ask explicitly if target disappears. Preserve aspect ratio; fit to preset bounds. Exclude own controls via supported filters; do not assume window filtering excludes every system overlay.

### Backpressure
Start queueDepth=3, benchmark 5 if necessary, never exceed 8. Use bounded video queue (e.g. 3–5 frames) and bounded audio queue with explicit limits; under overload drop video with metrics, never silently discard audio. On sustained audio backpressure stop safely and report. Avoid CPU readback, per-frame CGImage conversion, synchronous disk I/O and retaining IOSurface-backed buffers unnecessarily. Preview throttled independently (e.g. 5–15 fps). Use pooled CVPixelBuffers and Metal/Core Image only when rendering is necessary.

## 4. State machine and interface contracts
```
idle -> configuring -> countdown -> starting -> recording
recording -> pausing -> paused -> resuming -> recording
recording/paused -> stopping -> finalizing -> completed -> idle
any active state -> failed -> recovery/idle
```
Cancel countdown returns idle; start/stop guarded and idempotent; stop during starting cancels or waits safely; callbacks tagged by session UUID to reject stale callbacks. Timeout bounded; UI cannot claim recording before backend start signal. No two active sessions.

Conceptual interfaces (implement real SDK types, not invented Apple interfaces):
- `RecordingCoordinator`: start(settings), pause(), resume(), stop(), cancel(); publishes coarse state and telemetry.
- `CaptureSource`: display/window/region; source catalog resolves capture objects at session start.
- `RecordingBackend`: prepare/start/stop; capabilities include pause, bitrate, container, codec and track support.
- `RecordingSettings`: Codable, validated dimensions/FPS/codec/audio options, destination.
- `PermissionService`: status/request/openSettings; no force reset.
- `ProjectStore`: create/commit/load/recover project; media URLs validated inside package.
- `ExportService`: export(snapshot, preset), progress, cancel; owns temporary output.

Use MainActor for UI, actor or dedicated serial queue for state and writer; explicit bridging for callback-owned media. Prefer monotonic clock and structured concurrency. Use OSLog with privacy redaction, signposts and counters, not frame dumps.

## 5. Media timing
Use Core Media PTS with a shared monotonic timeline; verify clock-domain conversion for independent camera/audio sources. Choose session origin from valid initial media timestamps with bounded startup buffering. Align tracks, handle missing initial audio with silence if needed, preserve monotonic PTS and track duration. Pause subtracts accumulated paused duration from all tracks using one shared mapping. Drop samples inside pause interval, preserve DTS/PTS validity if compressed video used. On resume ensure new segment/keyframe as required. Static screen must still have correct duration; hold last frame/emit terminal timing as appropriate and validate playback. Never derive video timestamps solely from UI timer. Handle sample format changes via controlled restart/segment, not silent corrupt append.

## 6. Audio
Capture screen/system and microphone separately when supported; camera later. Normalize sample rate (48 kHz preferred) and channel layout for mixing; use timestamp-based alignment and bounded buffering. M2 quick mode can mix to one AAC track; M3 studio uses separate media tracks and editor mix. Standard player may play only one of multiple alternate audio tracks, so final tutorial export mixes audible tracks intentionally. Meter RMS/peak from samples, refresh UI 10 Hz. Use clipping-safe gain. Mute at acquisition/mixing as specified; do not record disabled inputs. Device disconnect: warn, record other sources only if user opted in, otherwise finalize safely.

## 7. Storage and recovery
Use user-chosen local destination, app support for catalog/settings. Session staging resides on same volume as final destination where practical. Unique names `YYYY-MM-DD_HH-mm-ss_<shortUUID>`. Check free capacity before start, warn at configurable 2 GB reserve, safe stop at 500 MB reserve by default (test with mocked filesystem). Thresholds are proposals, never guarantees of remaining space. Never overwrite existing files. Finalize to temporary path, validate using AVURLAsset playable/video track/duration and then rename atomically on same volume. Preserve failed staging with clear status. Direct movie may be unrecoverable after crash; do not promise recovery before segmented backend.

Studio package:
```
Tutorial.tutoframe/
  manifest.json
  media/screen-0001.mov
  media/mic-0001.m4a
  media/system-0001.m4a
  media/camera-0001.mov
  events/cursor.jsonl
  edits/timeline.json
  thumbnails/
```
Manifest schemaVersion=1, UUID, dates, source dimensions, codec, track references, timebase, completed segment IDs, duration, state. Relative paths only; reject traversal/symlinks escaping package. Atomic JSON writes; version migrations backup prior manifest. For segmented recovery (M3), close/validate segments at configurable 30–60 s intervals; manifest commit only after finalized segment, avoid gaps through validated rollover strategy. Recover committed segments; uncommitted tail may be lost. Track segment durations and offsets. Crash recovery must never delete user media automatically.

## 8. Editor and renderer
Timeline uses rational CMTime or integer ticks (not accumulated floating seconds). Clip references source range, timeline range, speed and track. Edits immutable snapshots/commands with undo/redo. Shared composition rules for preview and export; AVMutableComposition / video composition or custom Metal compositor where needed. Do not duplicate renderer logic. Keep source tracks immutable. Store cursor coordinates normalized to source frame with timestamp, click types and allowed shortcut modifiers; no typed text. Auto zoom heuristic: cluster clicks/dwell, smooth easing, cap zoom 1.3–2.0x, clamp to bounds, debounce repeated actions, allow manual override. Blur masks attached to source/timeline space explicitly; export must render them, not just preview. Sensitive source remains sensitive even after exported masking.

## 9. Export
Use passthrough only if no visual/audio transforms, compatible container, codec and trim/keyframe semantics; verify output. Otherwise render with AVFoundation and hardware encode as available. Default export H.264/AAC MP4 for broad compatibility, HEVC compact option; source recording default HEVC controlled preset. Export snapshot independent of later edits. Cancel removes only own incomplete export; never source. Check output duration/codec/size and optional audio tracks, preview first/last frames. No upload.
