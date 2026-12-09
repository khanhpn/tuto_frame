![TutoFrame — Record. Teach. Inspire. Native recording for Mac, by KhanhPham.](docs/assets/readme-cover.svg)

# TutoFrame

Record your screen, voice and webcam in a native Mac workspace. Keep the originals. Share your tutorial.

[Download](https://github.com/khanhpn/tuto_frame/releases) · [Website](https://khanhpn.github.io/tuto_frame/) · [User guide](docs/USER_GUIDE.md) · [Tiếng Việt](README.vi.md) · [Contribute](CONTRIBUTING.md)

<picture>
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/dashboard-light.png">
  <img src="docs/assets/dashboard-dark.png" alt="TutoFrame native screen and webcam recording dashboard" width="100%">
</picture>

*Actual native SwiftUI interface rendered with test-only device metadata. No user footage or simulated camera stream is included.*

TutoFrame helps you record coding walkthroughs, software demonstrations and tutorials with your screen, voice and face. It uses SwiftUI, AppKit, ScreenCaptureKit, AVFoundation and Core Image/Metal, keeps recording local and requires no account.

> **Development preview.** Automated builds are ad-hoc signed, **not notarized**. Real camera/audio synchronization, long recordings, performance targets and clean-Mac installation still require acceptance testing. This repository contains a working app and a longer specification; the specification is not a claim that M0–M6 are complete.

## A lighter workflow for local tutorials

TutoFrame focuses on a small setup: native Mac controls, no account, no automatic upload and no bundled browser runtime. It has no external Swift package dependencies. The screen queue is bounded and recordings go to disk instead of being held entirely in RAM.

| Criterion | TutoFrame | [OBS Studio](https://obsproject.com/) | [Screen Studio](https://screen.studio/pricing) | [Loom](https://www.loom.com/pricing) |
|---|---|---|---|---|
| Focus | Native local tutorials; preview | Scenes, mixing, livestreams | Auto zoom and editing | Sharing links and feedback |
| Price (USD) | Preview download, no purchase required; future pricing undecided | Free, open source | $9/month billed yearly; $29/month billed monthly | Starter $0: 25 videos/person, 5 min/recording; paid plans available |
| Download size | Current DMG size shown on [download page](https://khanhpn.github.io/tuto_frame/#compare) | 209.6 MB DMG; 33.0.3 arm64 | 665.8 MB DMG; 4.2.1-5116 Apple Silicon | 54.1 MB current Mac DMG; version/architecture unpublished |
| Installed size | Not measured | Not measured | Not measured | Not measured |
| Recording CPU / RAM | Not measured | Not measured | Not measured | Not measured |
| Startup / export speed | Not measured | Not measured | Not measured | Not measured |
| Output video size | Not measured against other apps | Not measured | Not measured | Not measured |

“Lightweight” is the design direction, not a measured CPU/RAM advantage. No matched performance benchmark has been run. TutoFrame’s editor and auto zoom remain planned. Read the [comparison, official sources and measurement method](docs/COMPARISON.md), checked 9 December 2026.

Prices are USD and terms may change. Competitor DMG bytes checked 9 December 2026 from official metadata/HTTP headers; MB = 1,000,000 bytes. These are different builds/variants, not a performance ranking. Download size is separate from installed size and RAM. Output bytes depend on codec, bitrate/quality, resolution, fps, content and duration; compare equal workloads and readable text.

## Record your screen and your face

| Capability | Current behavior |
|---|---|
| Screen recording | Explicitly choose a full display, one window or a selected region |
| Native output | H.264 / HEVC MP4 according to native capabilities; Native/Retina by default, optional 4K/1080p bounds, 24/30/60 fps |
| Audio | Optional microphone with device selection and optional system audio; independent studio audio editing remains planned |
| Webcam | Record screen and camera separately; floating live preview, circle/rounded/rectangle shapes, corner, size and mirror |
| Final video | Compose the webcam overlay after Stop, with progress/cancellation; preserve original source tracks |
| Recording controls | Countdown, visible status, Stop in app/menu bar, setup/permission guidance |
| Storage | Choose a local folder; validate finalized media before offering Play/Reveal; never overwrite originals |
| Build | One-command app bundle and verified DMG using installed Apple tools |

Dragging the floating camera moves the **preview only**. The exported overlay uses the Position selected before recording. Webcam is off when the app launches and starts only after explicit Start Recording.

Hardware acceleration and low CPU/RAM are engineering goals, not measured guarantees. The direct capture path uses native automatic quality; it does not yet expose controlled bitrate or a reliable file-size estimate.

## Get started

Download an Apple Silicon installer from [Releases](https://github.com/khanhpn/tuto_frame/releases). Open the DMG and drag TutoFrame to Applications. Stop recording and quit the app before replacing an older version. Verify the download with the release's `SHA256SUMS`:

```sh
shasum -a 256 -c SHA256SUMS
```

A downloaded ad-hoc preview may be restricted by macOS. No Developer ID/notarization is claimed. Use a local source build if needed; do not disable Gatekeeper or reset privacy permissions.

### Developer requirements

- Apple Silicon ARM64 Mac; macOS 15+ for screen recording, macOS 15.2+ for the current webcam timestamp path.
- Existing Apple Swift 6 compiler and macOS SDK from Command Line Tools.
- Current verified development environment: Swift 6.4.2 and macOS SDK 27.2. Minimum-OS runtime testing is pending.
- No full Xcode IDE, Rust, Docker, Homebrew packages, FFmpeg, extra runtime or third-party Swift package required.

```sh
git clone https://github.com/khanhpn/tuto_frame.git
cd tuto_frame
make setup    # read-only tool and SDK checks, no installation
make build    # dist/TutoFrame.app — complete, signed, validated bundle
make run      # launch the app
make test     # native automated tests
make release  # dist/TutoFrame-arm64.dmg + SHA256SUMS
```

`make dev` builds a separate debug app in `dist/dev`. If make is unavailable, use `./scripts/build.sh` and `./scripts/release.sh`. The build refuses to replace a running target app and preserves the previous verified artifact when staging fails. See [BUILD_RELEASE.md](BUILD_RELEASE.md) for the full contract.

## Record your first tutorial

1. Open TutoFrame and allow Screen Recording. In **System Settings → Privacy & Security → Screen & System Audio Recording**, enable TutoFrame; reopen if macOS asks.
2. Choose **Full Screen**, **Window** or **Selection**, refresh sources if needed and explicitly choose a display/window. Selection also needs a region.
3. Enable only the audio inputs you need. Microphone permission is separate from Screen Recording; the footer explains missing setup.
4. For your face, enable **Record with webcam**, allow Camera, select a device and choose shape/position/size/mirror.
5. Choose a save folder and press **Start Recording**. Stop when finished; wait for finalization and webcam composition, then use Play or Reveal.

Read the [English / Tiếng Việt user guide](docs/USER_GUIDE.md) for permissions, storage, troubleshooting and safe updates.

## Language, Help and updates

Open **TutoFrame → Settings…** (Cmd+,) to select **English** or **Tiếng Việt**; the app updates its interface immediately and remembers your choice. Native macOS permission dialogs follow your system language. Open **Help → TutoFrame User Guide** for the bundled offline guide.

**TutoFrame → Check for Updates…** checks the official GitHub releases, including numeric preview versions. Automatic checks are optional and off by default. Choose **Update and Relaunch** to download with byte progress, verify the release SHA-256 and bundle, then install through the bundled helper after the app exits. Recording is blocked during an update; cancel a download or quit to stop and clean up. A writable app folder is required; DMG/read-only locations use the manual release-page fallback. The previous app is retained as a hidden sibling backup. Ad-hoc signing and HTTPS/checksum integrity do not provide Developer ID authentication. Install a build containing this updater once to enable future in-app upgrades. Recordings are never uploaded.

![Native Vietnamese language and update settings](docs/assets/settings-vietnamese.png)

*Native Settings render, automatic update checks disabled.*

<details><summary>Light appearance</summary>

![TutoFrame native dashboard in light mode](docs/assets/dashboard-light.png)

*Native UI test render with fixture metadata, not a recording of a user's desktop.*

</details>

## Privacy and media ownership

Recording works offline. No login, analytics, cloud processing or automatic footage upload. The app does not start capture on launch. Disabled camera/microphone inputs must remain inactive. Source recordings stay local and may contain sensitive content even when a composed output has a different crop.

Screen-only saves MP4. Webcam sessions save a `.tutoframe` folder containing independent screen and camera media, a manifest and the composed export. Keep originals until you review the final result. Do not commit private recordings or credentials. Read [SECURITY.md](SECURITY.md).

## Automated delivery

```mermaid
flowchart LR
    A[Push to main] --> B[Native tests + app + DMG]
    B --> C[Validate signature and installer]
    C --> D[Version + immutable tag + preview release]
    D --> E[Matching GitHub Pages deployment]
```

PRs run validation without release permissions. Main-branch builds derive `major.minor` from `VERSION` and use the workflow run number as the patch: for example, `0.2.37`. App version, release tag `v0.2.37`, download links and website metadata agree. No bot version commits and no tag-trigger loop. Published assets are immutable; failed uploads remain drafts.

See [delivery setup and recovery](docs/DELIVERY.md). GitHub-hosted CI uses the runner's existing Apple toolchain; it installs no toolchain. The website uses local CSS/JavaScript only, no package manager, remote font or analytics.

## Roadmap and validation

The non-destructive timeline editor, smart auto zoom, cursor effects, annotations, controlled bitrate/hardware telemetry, independent studio audio mixer, crash recovery and offline subtitles remain future work. They are not available buttons or certified features in this preview.

- [Implementation status and actual evidence](IMPLEMENTATION_STATUS.md)
- [Manual device acceptance](docs/MANUAL_ACCEPTANCE.md)
- [Tasks and milestone gates](TASKS.md)
- [Performance targets and measurement protocol](PERFORMANCE.md)
- [Architecture and concurrency](ARCHITECTURE.md) · [Concurrency boundaries](docs/CONCURRENCY.md)

## Contribute

Bug reports, reproducible tests, accessibility improvements and native performance work are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md). Source and comments are English. License selection remains pending; public availability alone is not a general reuse license.
