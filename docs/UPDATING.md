# Native in-app updates

TutoFrame uses only native Swift/Foundation/AppKit and Apple system tools. There is no Sparkle, package dependency, downloaded shell script, privileged installer or administrator escalation.

## User flow

Check for Updates while idle, then choose **Update and Relaunch**. The app streams the official installer to a private temporary directory, displays actual downloaded/total bytes, verifies it, stages the app in the installation folder and starts its bundled helper. The helper acknowledges readiness before the main app quits, waits for all instances at that path to stop, replaces the app and reopens it. Recording is blocked until completion or cancellation. Normal Quit cancels and waits for cleanup instead of abandoning the operation.

A build with this updater must be installed once to enable future in-app upgrades. Running from a DMG or a folder that cannot be written requires manual installation first. The official release page remains available as a fallback. Recordings, project folders and preferences are not modified. The previous app is kept as a hidden `.TutoFrame-backup-<UUID>.app` sibling; remove it manually only after confirming the new version works.

## Integrity and installation boundaries

- Metadata must name a newer numeric version, ARM64 architecture, a positive installer size no larger than 512 MiB, a lowercase SHA-256 and the exact GitHub installer URL for that version/repository.
- Metadata is bounded to 64 KiB. Downloaded data is streamed in 64 KiB buffers and size/hash checked; it is not retained in RAM. UI progress is throttled to at most five updates per second plus state changes.
- HTTPS redirects are limited to GitHub and the designated GitHub asset CDN hosts. No tokens, recording paths or media are sent.
- The DMG is verified and mounted read-only. Bundle identifier, executable, version/build, minimum OS, ARM64 architecture and strict code signature are checked before staging and again by the helper.
- The helper is built and signed with the current app, not fetched independently. It validates the parent app/path, waits for exit, rejects other active instances at the same path and rechecks the old version before replacement.
- Sibling staging/backup paths use canonical existing parent directories to handle system aliases such as `/var` and `/private/var`. Existing backups are never overwritten. Failure of the staged-app move restores the previous app; failed restoration leaves the backup for manual recovery. A relaunch failure attempts restoration and reopening of the previous app.

The release feed and checksum are served by the same GitHub publisher. These checks protect transport/artifact integrity; **they are not a signed update feed or Developer ID publisher authentication**. Current previews are ad-hoc signed and not notarized. No macOS security setting is disabled, no quarantine is removed, and no TCC permission is reset. A public Developer ID/notarized distribution remains a separate task.

## Verification

- `make test`: package validation, tampering/downgrade/foreign-URL rejection, retained backups, rollback on injected file-move failure, capture guard, cancellation and localization.
- `./scripts/test-update-helper.sh`: local GUI session required; isolated native AppKit fixture bundles, actual helper handoff, wait-for-exit, verification, replacement, backup and relaunch. It never captures or touches installed user apps.
- `TUTOFRAME_LIVE_UPDATE_VERSION=<published numeric version> make test`: opt-in network test, real public installer download/checksum/read-only mount/staging; never installs or launches downloaded code. Default tests do not fetch an update.
- [Manual acceptance](MANUAL_ACCEPTANCE.md): future version update of an installed app, cancellation/permissions and read-only fallback.

## Embedded-helper relaunch fix (0.3.12)

Earlier helpers could count their own process as another running TutoFrame instance because macOS associates an embedded helper with its containing app bundle. Installation then stopped after the parent quit, leaving the old app and a staged new bundle. The helper now excludes its own PID and the exited parent, and explicitly requests a new application instance at the verified target for both upgrade and recovery.

The native integration fixture now embeds and signs the helper inside its old app, matching production. This fixture failed before the PID fix and passes after it. An affected installed version needs one manual installation of the patched app; retrying its old helper cannot repair that helper. Quit TutoFrame before replacing the installed bundle.
