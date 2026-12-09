
### Language, Help and update settings

Use **TutoFrame → Settings…** (Cmd+,) to choose English or Tiếng Việt. Open **Help → TutoFrame User Guide** for the offline guide. **TutoFrame → Check for Updates…** checks official GitHub versions, including previews, only when idle. Automatic checks are off by default; enable them explicitly in Settings if desired. When a newer version is found, choose Update and Relaunch. The app shows download progress, checks the release SHA-256 and app bundle, then quits so its bundled helper can install and reopen it. Cancel is available during download. Updates require a writable app folder; apps launched from a DMG must be copied to Applications first. The official release page remains a manual fallback. Previews are ad-hoc signed, not notarized; checksum checks are not Developer ID authentication. macOS permission dialogs use system language.

### Permissions and first recording

1. Launch the app. No capture begins automatically.
2. Click **Allow Screen Recording** and follow macOS's System Settings instructions. Screen Recording, Microphone and Camera are separate permissions. Reopen the app if macOS requests it, then refresh sources.
3. Select **Full Screen**, **Window** or **Selection**. Explicitly choose a display/window; Selection needs a rectangle on that display. Nothing is selected silently.
4. Enable System Audio and/or Microphone as needed, choose a mic device and grant mic permission. If Start reports Setup required, read its footer reason; screen permission does not grant mic permission.
5. Optional: enable **Record with webcam**, grant Camera and choose a camera. Set Position, Size, Mirror and Circle/Rounded/Rectangle before Start. Webcam uses macOS 15.2+; screen-only uses 15+.
6. Pick a writable save folder, codec, FPS and countdown. Review your desktop for sensitive content. Click **Start Recording**.
7. Your camera appears in a floating bubble while recording. Dragging changes only the preview; export uses the selected Position. Stop from the app or menu bar.
8. Wait for finalization and the optional webcam render. Play/Reveal is offered only after validation. Cancel Overlay Export keeps the sources.

### Files and quality

Screen-only recording saves an MP4. Webcam sessions preserve screen MP4, camera MOV and `manifest.json` inside a `.tutoframe` directory; the composed tutorial is in `exports/`. Keep originals until you have checked the final video. Original tracks may contain private material.

Recording defaults to Native/Retina, retaining source pixels within 7680×4320 without upscaling. Choose 4K or 1080p to reduce dimensions, supported H.264/HEVC and 24/30/60 fps. Pause stops screen, microphone and camera; Resume creates a synchronized segment. Stop joins completed segments without the paused interval. Source segments are retained. Controlled bitrate, guaranteed file size, a full editor and crash recovery remain unavailable.

### Shortcuts and troubleshooting

- Cmd+Shift+R is an app-local recording shortcut; it is not registered globally.
- Cmd+Q quits normally. An active capture/export prompts before shutdown and preserves sources.
- If the source list is empty: check Screen Recording permission, return to the app and Refresh Sources. Select the source explicitly.
- If mic/camera blocks setup: grant that separate permission and select a device, or disable the unneeded input.
- If a device disappears or finalization fails: keep the reported staging files. Do not overwrite or delete recoverable media. Report a redacted error with app/macOS version and reproduction steps.

### Updates

Use [official Releases](https://github.com/khanhpn/tuto_frame/releases) to obtain a newer preview and its checksum. Stop recording and quit before replacing TutoFrame. Existing local recordings are separate from the app bundle. Public previews are ad-hoc signed, not notarized; macOS may restrict downloaded apps. Use local source builds if necessary, without disabling OS security.


## Recording settings

Hover over Codec, FPS or Countdown for an explanation, or expand Recording settings explained. H.264 favors playback compatibility; HEVC can reduce size at similar quality but needs compatible players. Start with 30 fps for tutorials; 60 fps is smoother for motion but can increase processing and size. Countdown gives time to switch apps before capture. Native/Retina is the default; optional 4K/1080p bounds reduce dimensions. Quality and bitrate are automatic.


## Pause, resume and recording status

The menu bar shows a red REC icon and elapsed recorded time while capture is active. Pause changes it to an amber pause icon; Resume continues with a fresh synchronized segment. These shortcuts work while TutoFrame is active: Cmd+Shift+P for Pause/Resume and Cmd+Shift+R for Stop. They are not global shortcuts.

Webcam pause may briefly render the completed segment before becoming paused. Export progress/cancellation remain visible; cancellation preserves raw sources. Do not change source dimensions while paused: a changed window size can make lossless joining fail, with originals retained. The .tutoframe folder contains media/segment-N and a schema-2 segmented manifest; per-webcam source manifests remain inside their segment folders. No source media is overwritten.
