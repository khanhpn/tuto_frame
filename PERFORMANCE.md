# Performance and compact file specification

Primary device MacBook Air M2 16 GB/256 GB. Recording basic tutorial should not cause noticeable slowdown. Targets are hypotheses, not guarantees; measure on actual hardware. No benchmark in this documentation kit has been executed.

## Presets
Use PRD table as authoritative. Default controlled Tutorial Lite: HEVC, fit within 1920×1080, 30 fps, average target 2.5 Mbps, AAC 128 kbps, SDR. 30 min estimated (2.5+0.128)*1800/8 = 591.3 decimal MB before container overhead. Target <700 MB final mixed export, not source project size. Preserve readable text: increase bitrate/resolution or suggest IDE font size if readability fails. H.264 compatible fallback 5 Mbps ~1.15 GB/30 min; never silently switch codec. Actual direct SCRecordingOutput mode may not expose bitrate; label as native automatic quality. Same bitrate means same approximate size regardless of codec. HEVC may reach comparable quality at lower bitrate, not guaranteed.

## Pipeline rules
Bound capture queue, writer queue, audio buffers; no accumulating all frames. Use native CVPixelBuffer/IOSurface path where supported; avoid CPU image conversion and GPU readbacks. Use GPU composition only for effects. Hardware encoder requirement must be verified using actual VideoToolbox session property where available; AVAssetWriter alone does not prove hardware encoding. No double encoding. Preview throttled; don't update SwiftUI per frame. Disk guard and finalization protect media.

## Measurement
Use release app and TEST_PLAN protocol. Targets: median app CPU <15% of one logical core, idle <150 MB, basic capture <350 MB, <0.5% eligible frame loss, A/V drift/offset <40 ms, 2h endurance, startup <2 s, basic app <50 MB (excluding models). Report WindowServer and total system overhead separately, p95 CPU, peak memory and slope, temperature/power if available, exact bytes/metadata, text legibility, actual OS and hardware. Use Activity Monitor and native signposts; Instruments optional only if already installed. No additional tooling required. Record screen-only and mic/system cases separately. Stress with scrolling, static display, browser animation; do not sacrifice audio silently. If targets miss, report and profile, then propose tradeoffs; don't manipulate measurement.
