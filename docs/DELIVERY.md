# Continuous delivery operations

## Pipeline and version policy

- `ci.yml`: PRs and non-main branches receive read-only native tests, app packaging and DMG checks. No secrets, tags, releases or Pages deployment from untrusted PR code.
- `publish.yml`: main push or manual dispatch on main → native build/test/DMG on `macos-15` arm64 → release job on Ubuntu → Pages job only after release succeeds.
- The preinstalled runner toolchain is inspected; nothing is installed. No xcodebuild/Xcode project is used. Hosted runners may have Xcode preinstalled; the workflow neither installs nor invokes its IDE.
- `VERSION` defines the local version (initially `0.2.0`). CI keeps major/minor and uses `github.run_number` as patch, e.g. run 37 → `0.2.37`, build `37`. Changing major/minor starts a new line. Never rename the publication workflow or reset its run sequence without checking existing tags.
- Packaging reads `TUTOFRAME_VERSION` / `TUTOFRAME_BUILD`, validates them and applies them to the **staged** plist before signing. The tracked plist is not modified by CI.
- A lightweight `v<version>` tag targets the exact source SHA. No forced tag moves, no bot version commits, no tag push trigger loop.
- A release is created as a draft, receives DMG/checksums/version metadata, then becomes a **prerelease**. Hardware and clean-Mac acceptance remain pending; public publication does not change this.
- Published assets are immutable. A completed release retry compares assets byte-for-byte and fails if they differ. Re-run only failed jobs to reuse the original validated payload. A new package job may produce different DMG bytes; use a new dispatch/run number rather than replace a published installer.
- The website's version.json, displayed version and download link use the same version as the app. Site build fails if the DMG is absent. Pages deploys only after the matching release exists.
- Main publications queue with cancellation disabled. GitHub may replace an older pending run with a newer one; a pending push may be skipped, but published versions are never rolled backward by concurrent jobs.

## One-time repository settings

After the reviewed workflow files are pushed:

1. Repository **Settings → Actions → General**: allow the official `actions/*` actions used by these workflows. Organization restrictions may require an administrator. The workflow grants narrowly scoped job permissions; no personal access token is required.
2. **Settings → Pages → Build and deployment → Source: GitHub Actions**. Enable Pages for this public repository if it has not been enabled.
3. Ensure the `github-pages` environment allows deployments from `main`. Optional reviewer approval intentionally pauses deployment; omit it if fully unattended deployment is desired.
4. Push to `main` or open **Actions → Release and deploy → Run workflow → main**.
5. Observe package, release and pages jobs. Verify the published DMG checksum, release tag SHA, app About version and website `version.json` agree.
6. Expected website: <https://khanhpn.github.io/tuto_frame/>. It is not live until the first successful Pages deployment.

Do not weaken OS security or fabricate an acceptance result to unblock CI. Credentials for Developer ID/notarization have not been supplied; this pipeline uses local ad-hoc signing. Future trusted public distribution needs a separately reviewed credential workflow.

## Failure and recovery

| Failure | Result and action |
|---|---|
| Toolchain, tests, signing or DMG validation | No release job or Pages deployment. Inspect log; fix source and push. |
| Tag API/network failure | No forced ref update; retry failed release job. |
| Upload interrupted | Release stays draft; retry the release job with the original artifact. |
| Existing tag targets another SHA | Fail; do not move it. Dispatch a new run/version. |
| Published assets differ on retry | Fail, preserve public assets; use a new run/version. |
| Pages configuration or deployment fails | Existing release remains usable and old website stays. Enable Pages/check environment and re-run only failed jobs. |
| Bad published application | Do not replace bytes under the same version. Publish a fixed higher version; document the issue. |

Artifacts expire after 14 days (PR artifacts after 7). If an old failed release job loses its artifact, dispatch a new version instead of reconstructing an installer under an old tag. Actions and GitHub Releases are external publication infrastructure; the recorder itself stays local and does not upload media.

## Local checks

```sh
bash -n scripts/*.sh
./scripts/test-delivery.sh
make release
./scripts/site.sh dist/site "$(cat VERSION)" 1 "$(git rev-parse HEAD)" dist/TutoFrame-arm64.dmg
open dist/site/index.html
```

Website files are static and can be opened locally. English/Vietnamese text is switched on-device. No remote fonts, analytics or tracking scripts. `version.json` includes installer SHA-256, byte count, source SHA, minimum OS and signature status.

## Official references

- [GitHub runner architecture and labels](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run)
- [GitHub Pages custom workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)
- [GitHub release API](https://docs.github.com/en/rest/releases/releases)

A stale Pages retry compares its version with the highest published numeric release before uploading/deploying; it skips an older version. Site generation verifies the app plist plus `TutoFrame-delivery.plist`, which binds the mounted app version/build to the exact verified DMG SHA-256. Replacing the installer or changing its version invalidates generation.

When the release app is running, `./scripts/release.sh debug` independently exercises the same pipeline in `dist/dev` without replacing the active release bundle. It is a debug validation artifact, not the final release output. The default `make release` path remains `dist/TutoFrame-arm64.dmg`.

### Visual site acceptance

After generating the site, run `./scripts/test-site.sh dist/site` on macOS to exercise the local WebKit layout and interactions. It checks landing/guide pages at 1440, 1024, 768, 600, 390 and 320 pixels in English/Vietnamese, screenshot aspect ratio, local links/assets, mobile menu focus/Escape, appearance switching and FAQ state. Review PNGs in `$TMPDIR/tutoframe-pages-review`. These DOM/native-render checks do not replace screen-reader or real-device touch acceptance. No additional runtime is installed.

### Hosted toolchain selection

The macos-15 image defaults to Xcode 16.4, despite also containing newer toolchains. Both native jobs explicitly set `DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer`, using the already installed toolchain. Nothing is downloaded or installed; no xcodebuild or IDE is invoked, and the local CLT selection is unchanged. The workflow fails clearly if that directory is unavailable. Its preflight prints Swift/SDK versions and compiles representative Swift 6 actor calls to AVFoundation/ScreenCaptureKit plus CIContext's Sendable requirement.

Official inventory: <https://github.com/actions/runner-images/blob/main/images/macos/macos-15-arm64-Readme.md>. Verify that inventory when updating the pin. Hosted execution on the exact selected compiler/SDK still requires a real workflow run; local SDK compatibility tests do not certify another compiler.

### Native test crash diagnostics

`make test` executes all three current package test targets (Core, Media, App) in separate processes with `--no-parallel`. Add any future test target to the driver list. Internal concurrency tests still create their own tasks; serialization limits contention among independent native fixtures. Any test or log-write error fails release. CLI-stub driver checks are distinct from actual native test results.

On a failed native job, download `test-diagnostics-<run_number>` (or `test-diagnostics-pr-<run_number>`). It includes each executed target's log and available TutoFramePackageTests crash reports from the current run only. Look for signal/exception, crashed thread and last started test. Swift backtraces run noninteractively. A missing OS crash report is not evidence that no crash occurred. Earlier passing assertions are not a successful suite; do not publish until all target processes complete successfully. Device-specific CI failures still need a real report rather than speculative production fallbacks.

### Hosted media test exclusion

Both workflows explicitly use `TUTOFRAME_TEST_PROFILE=hosted`. Five encode/render integration functions are excluded after hosted VM crashes; Core, App, storage, capability and corrupt-media tests remain required. Compilation, signing and DMG verification still run. Release notes disclose the gap. The local default remains full coverage: `make test` or `TUTOFRAME_TEST_PROFILE=full make test`. See [BUILD_RELEASE.md](../BUILD_RELEASE.md#hosted-runner-test-exception-owner-authorized-2026-12-09) for the exact exclusions. A published preview does not certify hardware recording or the omitted tests on that runner.

### Old release download retention

After a successful Pages deployment, the separate `cleanup` job rechecks that its version is still the newest published numeric version and that its three download assets exist. It then removes only `TutoFrame-arm64.dmg`, `SHA256SUMS` and `version.json` from older published `vX.Y.Z` releases. Tags, release notes, drafts, newer releases and other assets are retained. No cleanup runs after a failed or skipped Pages deployment. Cleanup failures fail the cleanup job; they do not undo a successful deployment. Rerunning the cleanup tolerates assets already removed.

Historical download links will stop working by design. An old publication rerun cannot restore retired downloads through the immutable-release path; use a new version for a new build. Workflow artifacts retain their separate existing 7/14-day retention policies. This policy changes historical asset retention, not the immutable bytes of a retained asset.
