# UI and UX specification

Native macOS HIG-inspired interface, light/dark mode via system colors, English labels first, localization keys from M0. No Electron/webview. Keyboard navigation, VoiceOver labels, visible focus and reduced-motion support. Avoid crowded OBS-like panels.

## Main window (M1)
```
┌ TutoFrame ───────────────────────────── Settings ┐
│ New Recording                                       │
│ [Display] [Window] [Region]                          │
│ Source: [Built-in Display ▾]                        │
│ ┌────────── optional lightweight preview ─────────┐ │
│ └────────────────────────────────────────────────┘ │
│ Microphone [On] [MacBook Microphone ▾]  meter         │
│ System audio [On]                                   │
│ Quality [Tutorial Lite ▾]  Codec [HEVC ▾]            │
│ Save to [Movies/TutoFrame]  [Choose…]              │
│ [ ] Show cursor        Countdown [3 sec ▾]          │
│                    [● Start Recording]              │
└─────────────────────────────────────────────────────┘
```
Hide unsupported bitrate controls in M1. No fake preview, fake meter or unsupported toggles. Source list reload and permission status. Region selector uses overlay with dimming, coordinates and dimensions; cancel Esc, confirm Return. Never begin recording immediately on source selection.

## Permission UX
Explain why each permission is required before request. Screen denied: show Open System Settings and Retry; mic denied: allow explicit screen-only selection; camera denied: only disable webcam. No permission prompt for optional functionality until enabled. Show restart guidance if macOS requires it.

## Menu bar and recording toolbar (M2)
Menu bar: New Recording, Pause/Resume, Stop, elapsed, Open Library, Settings, Quit. Recording indicator remains visible even when window hidden. Floating toolbar: red dot, duration, pause, stop, mic mute if supported, disk status. Exclude from capture where supported. Confirm quit during recording; stop/finalize before exit. Default global shortcut Cmd+Shift+R start/stop, Cmd+Shift+P pause/resume (configurable; detect conflicts and provide UI fallback). Stop always accessible.

## Library (M3)
List/grid with real thumbnails, duration, size, status, date. Open project, play, reveal, rename, export, delete with confirmation/trash. Show incomplete/recoverable entries separately. Source/project path explicit. Do not scan unrelated user folders.

## Editor (M4)
```
┌ Library / Tutorial                 Undo Redo Export ┐
│ Tools       │ Preview 16:9        │ Inspector       │
│ Selection   │                     │ Zoom / Crop     │
│ Split       │    Screen + camera  │ Audio / Mask    │
│ Text / Blur │                     │ Background      │
├─────────────┴─────────────────────┴─────────────────┤
│ Play  00:12 / 30:00    timeline zoom                 │
│ Screen   [────────────][──────────────]              │
│ Webcam   [───────────]                              │
│ Mic      [waveform───────────────────]              │
│ System   [waveform───────────────────]              │
│ Zoom            [1.8x]        [1.4x]                │
│ Text/Mask      [note]         [blur]                 │
└─────────────────────────────────────────────────────┘
```
Timeline scrub, selection, trim handles, split, ripple delete, undo/redo, track mute, zoom keyframes. Preview can be low-resolution proxy; exported output retains target resolution. Inspector updates selected item. Avoid rendering every waveform sample; cache downsampled peaks. Keyboard: Space play/pause, Cmd+Z undo, Cmd+Shift+Z redo; Delete removes selected edit, never source media.

## Export/settings
Export dialog: destination, resolution, codec, FPS, bitrate/preset, estimated size (label estimate), audio mix, progress, cancel. Show real error and preserve project. Settings tabs: General, Recording, Audio, Shortcuts, Storage, Privacy. Provide Reset to Defaults with confirmation. Accessibility: meaningful labels, no color-only state, error messages actionable.
