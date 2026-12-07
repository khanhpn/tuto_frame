# Screen + webcam implementation

Owner explicitly requested webcam implementation now (2026-12-08). This prioritizes the requested M3/M4 camera slice without asserting earlier milestone gates passed.

- Capture: camera off by default; request permission/list devices only after enabling. Camera file output runs in a dedicated actor, 720p when supported, no audio input (screen recorder owns mic/system audio). Wait for native delegate start/finish.
- Sync: camera startPTS converted from AVCaptureSession synchronizationClock to host clock; first complete SCStream screen sample contributes only a copied CMTime, never a transferred CMSampleBuffer. Requires macOS 15.2 for camera startPTS; screen-only remains macOS 15.
- Storage: unique local session directory with immutable screen/camera files and atomic versioned JSON manifest. Preserve sources when export fails/cancels. No claim of segmented crash recovery or full editor.
- Overlay: rectangular aspect-fit camera at selectable corner/size with optional mirroring; native AVMutableComposition/video composition produces H.264 MP4 after stopping. Retain original screen audio. Offset derived from native timestamps, persisted for review; hardware sync still needs manual validation.
- UI: camera toggle/device, corner/size/mirror; no live camera access while disabled. Finished merged playback provides actual output preview; live camera preview is outside this slice.
- Tests: timing/layout bounds and invalid options; actual synthetic two-video export with pixel inspection, source byte preservation and export cancellation. Real camera permission/LED/device/audio/lip-sync tests remain pending owner.
