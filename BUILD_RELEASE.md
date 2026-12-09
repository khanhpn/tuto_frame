# Build, packaging and release — mandatory contract

## 1. Owner requirement
One command produces the usable product: `make build` → `dist/TutoFrame.app`. `make release` → `dist/TutoFrame.app` and `dist/TutoFrame-arm64.dmg`. No IDE, Docker, installed packages or additional compiler/runtime. A clean checkout with the existing Apple CLT must work. Build pipeline is part of M0, not deferred to M6.

## 2. Preflight (read-only)
Run `sw_vers`, `uname -m`, `swift --version`, `xcode-select -p`, `xcrun --sdk macosx --show-sdk-version`, `xcrun --sdk macosx --show-sdk-path`, `command -v make swift codesign hdiutil plutil ditto file`. Confirm SDK imports SwiftUI, AppKit, ScreenCaptureKit, AVFoundation, VideoToolbox, Metal using a temporary swiftc probe. Check executable architecture and OS minimum with available Apple tools. If any command fails, report exact output and alternative using already installed tools; never install automatically.

## 3. SwiftPM contract
Package.swift starts with a supported tools version (6.0 is a conservative baseline); platforms `[.macOS(.v15)]`; executable product `TutoFrame`; Core/Media libraries and test targets. Explicit `swiftLanguageModes: [.v6]` if compatible with manifest version. No external dependencies initially. Use availability guards for newer APIs and test deployment target. `swift build -c release --arch arm64 --product TutoFrame` and corresponding `--show-bin-path` to locate actual output (do not hardcode .build layout). Verify minimum OS load command if tools available. Build and tests run on macOS host, NOT Linux container.

## 4. Commands
| Command | Contract |
|---|---|
| make setup | Read-only preflight, no installs |
| make build | Release compile, stage, package, sign, validate and publish app |
| make run | Launch dist/TutoFrame.app, build if absent; do not silently kill running app |
| make dev | Debug build to separate dist/dev, launch only after successful validation |
| make test | swift test, return nonzero on failure |
| make release | Run tests, build app, create and verify DMG |
| make clean | Remove only known generated build dirs/artifacts, never recordings or user source |

Makefile should delegate to executable shell scripts using `set -euo pipefail` (bash) and quoted paths; support execution from paths with spaces. Scripts resolve repo root themselves. No sudo. No download at build time for core. Document exact commands in README. Fallback: `./scripts/build.sh`, `./scripts/release.sh` if make absent.

## 5. Bundle layout
```
dist/TutoFrame.app/Contents/
  Info.plist
  MacOS/TutoFrame
  Resources/AppIcon.icns
  Resources/… (localization and any actual resources)
```
Info.plist required values: CFBundleIdentifier=com.khanhpham.tutoframe, CFBundleName/CFBundleDisplayName=TutoFrame, CFBundleExecutable=TutoFrame, CFBundlePackageType=APPL, CFBundleShortVersionString=0.1.0 initially, CFBundleVersion=1 initially, LSMinimumSystemVersion=15.0, CFBundleIconFile=AppIcon, NSHighResolutionCapable=true. Add NSMicrophoneUsageDescription and NSCameraUsageDescription with truthful purpose; add other purpose strings only if supported/required. Keep regular app activation initially; menu bar behavior optional. Generate original icon using native tools or include a valid prebuilt local resource, never reference a nonexistent file. If SwiftPM resource bundles or dylibs exist, package all needed files in appropriate locations and verify runtime lookup/linking; prefer system frameworks and no external dylibs. Use a stable identifier and app path to reduce TCC permission confusion.

## 6. Signing and publication
Stage into unique temp directory on same volume as dist. Check plist with plutil, executable bit, Mach-O arm64, bundle ID and resource existence; inspect dependencies and minimum OS using available tools (e.g. otool/vtool). Fail if dependencies point into build directories. Sign nested code individually if any, then bundle using `codesign --force --sign - <staged-app>` for local development. Verify with `codesign --verify --deep --strict --verbose=2`. Do not sign after publishing or mutate signed resources. Publish only verified app, preserving previous successful artifact if replacement fails; refuse to overwrite a running copy without clear instructions. Use safe scoped paths and cleanup traps. Do not remove quarantine, reset TCC, disable Gatekeeper or SIP. Ad-hoc signature is not Developer ID or notarization; local output may have restrictions on other Macs. Owner controls permission prompts.

## 7. DMG
`make release` runs deterministic tests and build first. Stage signed app and Applications symlink; use `hdiutil create -volname TutoFrame -srcfolder <stage> -format UDZO <temporary.dmg>`; verify with hdiutil verify and test mount read-only, inspect contents, detach own mount. Publish `dist/TutoFrame-arm64.dmg` only after success. Never require paid Apple Developer membership for local DMG. For public distribution, separate explicit Developer ID signing/hardened runtime/notarization/stapling workflow when credentials and required tools exist; never log secrets or pretend local signing is public trust. Document exact status in release notes.

## 8. Acceptance checks
- Clean checkout, run make build twice; correct signed bundle each time; no Xcode or Docker.
- Launch with open, confirm real UI and no external runtime dependency; relocate copy to a test path with spaces and launch.
- make test actual exit status; failure stops release. Inject packaging failure and preserve last good artifact.
- Validate DMG mount/install on actual Mac; verify runtime on macOS 15 separately (pending if unavailable).
- No source recordings in artifacts; dist/.build ignored by Git. Artifact size measured, not promised.
- On first app launch, native capture permission and a real short recording are manual integration gates in M1. No build success equals capture success.

## 9. Versioned preview delivery (owner-requested)

`VERSION` is the local version source. `TUTOFRAME_VERSION` and `TUTOFRAME_BUILD` optionally override the staged plist after strict validation; tracked source is not edited by CI. Version and build are applied before codesign. SwiftPM language/help resources and OS-localized permission strings are packaged inside Contents/Resources and checked by the real executable's `--verify-resources` diagnostic, which rejects .build fallbacks.

Release also emits `dist/SHA256SUMS` and `dist/TutoFrame-delivery.plist`. The latter records the app version/build read from the verified readonly DMG mount and the exact DMG SHA-256. Website generation must match this manifest and the packaged app; it cannot relabel old installer bytes.

The explicit owner request for push-triggered GitHub releases authorizes designing automated public **development previews**, superseding the original local-only distribution scope for the workflow. It does not certify clean-Mac trust, notarization, performance or milestone acceptance. Deployment to the shared repository still requires owner-authorized push. See docs/DELIVERY.md for immutable publication, opt-in app update checks and Pages setup.

### SDK compatibility validation

`#available` guards runtime OS availability; the SDK must still declare every referenced Swift API. Avoid redundant assignments to defaults added only in newer SDKs. `SCRecordingOutputConfiguration` retains native audio mixing by default; do not explicitly reference the macOS 27-only switch just to set its default true value. Apple documents that default at <https://developer.apple.com/documentation/screencapturekit/screcordingoutputconfiguration/mixesaudiowithmicrophone>.

When an older SDK is already installed, validate compilation without changing the selected toolchain or installing anything:

```sh
swift build --build-system native \
  --sdk /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk \
  --scratch-path /tmp/tutoframe-sdk26-compatibility \
  --arch arm64 --product TutoFrame
```

This proves compilation with that SDK, not runtime behavior on its corresponding OS or the exact compiler provided by a hosted runner. A rerun of an old GitHub commit still uses the old source; publish an authorized new commit containing the fix to test it remotely.

Hosted macos-15 CI uses the command-line tools in the runner's already installed Xcode 26.3 via a job-scoped DEVELOPER_DIR; its default Xcode16.4/SDK15.5 lacks the import/isolation compatibility expected by this source. No Xcode installation or xcodebuild is added. Local builds continue using the owner's existing Apple CLT. Preflight now tests actual Swift6 actor/SDK boundaries rather than merely importing frameworks; do not use blanket Sendable extensions or preconcurrency imports to hide an unsupported CI toolchain.

## Hosted runner test exception (owner-authorized, 2026-12-09)

`make test` and local `make release` default to the complete native test suite. GitHub workflows explicitly set `TUTOFRAME_TEST_PROFILE=hosted`: this omits only five AVAssetWriter/overlay encode-render fixture functions after repeated hosted VM process crashes, most recently SIGSEGV at `nativeSyntheticMoviePassesValidation`. The scaler-driver warning does not prove the underlying crash cause. This is a documented CI exclusion, not an encoder fix or successful hardware acceptance.

The excluded functions are `nativeSyntheticMoviePassesValidation`, `nativeOverlayRendersCameraAndPreservesSources`, `cancellingAfterRenderNeverPublishesOrChangesSources`, `nativeMirrorAndCornerRenderMatchOptions` and `nativeShapeMaskPreservesBackgroundAtCorners` (including their parameter cases). All other targets/tests remain required; compilation still includes these fixtures. Invalid profile values fail closed. Logs and automated release notes disclose the exclusions. Run `TUTOFRAME_TEST_PROFILE=full make test` on a physical Mac for full native integration evidence. No test failure is converted to success, and bundle signing/DMG validation remain required.

## 0.3 local preview and capture validation

The 0.3 line adds Native/Retina defaults, lossless joining of finalized pause segments and native updater packaging. The build must include and independently sign `Contents/Helpers/TutoFrameUpdater`; verification checks it before the outer bundle. Hosted CI additionally omits the new native encode/render regression functions `nativeOverlayKeepsScreenVisibleOutsideCameraTimeRange`, `nativeOverlayPreservesRotatedScreenPixels`, and `nativeJoinedSegmentsHaveNoPauseGapAndPreserveOriginals` under the previously owner-authorized encoder-fixture exception. Pause lifecycle/storage/failure tests still run in CI. A local DMG is not evidence that hardware pause, permissions, menu-bar rendering or the reported black-video incident passed owner acceptance.
