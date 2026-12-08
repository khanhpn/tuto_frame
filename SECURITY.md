# Security, privacy and distribution

## Permissions and consent
Screen & System Audio Recording: use documented macOS authorization/picker flow; user must initiate capture. Microphone/camera: request only when enabled; configure usage descriptions (`NSMicrophoneUsageDescription`, `NSCameraUsageDescription`) and relevant entitlements for actual signing/sandbox mode. Global shortcuts should prefer registration without broad input monitoring where feasible; use Accessibility/Input Monitoring only for functionality that demonstrably requires it. No TCC reset, SIP bypass, privilege escalation, hidden capture or DRM bypass. Check actual SDK and distribution requirements rather than invent Info.plist keys. Provide clear recording indicator and stop action; stop capture callbacks on session end.

## Data policy
Local-only by default: recordings, project, audio, cursor metadata, transcripts. No accounts, analytics, telemetry uploads, automatic updates over network, or remote AI in initial release. Explicit opt-in for optional model download later. Never send screen content to external APIs. Use OSLog privacy protection and redact file paths when sensitive; no raw pixel/audio/text logging. No persisted raw keyboard text, no password detection guarantees: shortcut capture allowlist modifiers + approved key combinations; suspend when secure input known, and offer manual disable. Never collect clipboard contents. Do not record microphone or camera when disabled.

## Sensitive tutorials
Warn about IDE env files, AWS access keys, customer data and browser tabs. Region/window capture and exclude-own-window filters reduce risk but cannot guarantee secrets are absent. Blur/mask affects exported output only; original recordings still contain sensitive data. User must review export. No automatic credential discovery feature in MVP. Treat imported media/projects as untrusted; validate schema, path containment, sizes and supported types. No executable scripts from project files.

## Storage and integrity
Unique temporary files, safe finalize, no overwrite, atomic manifest, explicit delete confirmation. Respect user-selected directory authorization; security-scoped bookmarks only if required by sandbox. Handle bookmark expiration. Avoid tracking unrelated files. Add `.gitignore` for recordings, exports, projects, DerivedData, local signing config, `.env`, private keys and models; never commit media with real user data.

## Distribution decision
Local development first with local ad-hoc signing using macOS codesign. Decide App Sandbox and Mac App Store feasibility after capture/shortcut capability tests; direct distribution may require Developer ID and Apple notarization. No assumed paid membership. Do not disable hardened runtime/security globally. Document entitlements, dependencies/licenses and reproducible build. Keep signing certificates out of source control. Do not claim notarization without actual verified result.

## Owner-requested update checks (0.2 preview)

The owner has explicitly requested update support, superseding the initial-release exclusion above for this feature. Recording remains offline by default. A manual update check, or an optional automatic check enabled in Settings, requests only public release metadata from GitHub. Automatic checks are off by default and begin only when capture is idle. No recording, project, screen content, local file path or credential is uploaded. The app validates the official repository/tag/installer URLs and opens the release page only after user action. It does not install code or replace a running app automatically. Public release infrastructure and GitHub Pages are distinct from local recording; previews remain ad-hoc signed and not notarized.
