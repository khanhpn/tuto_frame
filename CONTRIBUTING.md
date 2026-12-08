# Contributing to TutoFrame

Thank you for helping make native macOS tutorial recording reliable and private. TutoFrame is maintained by **KhanhPham** and is currently a development preview.

## Before you start

Read [AGENTS.md](AGENTS.md), [BUILD_RELEASE.md](BUILD_RELEASE.md), [SECURITY.md](SECURITY.md) and [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md). Feature specifications describe intended behavior; they do not certify that every feature exists. Check the latest status before proposing work.

Use the existing Apple Swift compiler and Command Line Tools on an Apple Silicon Mac. Deployment target is macOS 15; the current native webcam timestamp path requires 15.2+. No full Xcode IDE, external Swift package, Homebrew dependency, Rust, Docker, FFmpeg, Node or additional runtime is required to develop the app.

```sh
make setup    # inspect tools and SDK imports; installs nothing
make test     # actual Swift Testing and native synthetic-media tests
make build    # stage, sign and validate dist/TutoFrame.app
make run      # launch the native app
make release  # tests + app + verified local DMG
```

Quit the target app normally before replacing its bundle. The build deliberately refuses to overwrite a running copy. Never reset TCC, remove quarantine, disable Gatekeeper or change someone else's privacy settings to make a test pass.

## Propose a change

1. Open an issue for a substantial feature or architecture change; explain the user problem and acceptance criteria.
2. Create a focused branch from `main`. Preserve unrelated changes and original media.
3. Write regression tests for behavior changes, then implement using actual Apple SDK declarations.
4. Run relevant tests and `make release`. Use [manual acceptance](docs/MANUAL_ACCEPTANCE.md) for permissions, camera LED, real recording and audio checks. Label anything you cannot test as pending.
5. Update `CHANGELOG.md` and `IMPLEMENTATION_STATUS.md`; update `TASKS.md` only with real acceptance evidence.
6. Open a pull request describing the problem, resulting behavior, validation and remaining risks. Never include private recordings, signing credentials or local `.env` files.

Source and code comments are English. User documentation may be bilingual. Prefer small, cohesive changes and explain any intentional limitations in the UI.

## Engineering expectations

- Swift 6 concurrency: MainActor UI, serialized capture/writer lifecycle off main. Bound queues and memory. No per-frame SwiftUI updates or full-recording RAM buffering.
- Keep sample-buffer ownership explicit. Do not add broad `@unchecked Sendable`, force unwraps or swallowed errors. Review any necessary SDK isolation boundary.
- Require explicit recording consent. Microphone/camera must stay inactive when disabled. No keystroke text logging, telemetry, cloud uploads or surprise network requests.
- Keep source media immutable. Use same-volume staging, atomic finalization, no overwrite, output validation and recoverable error paths.
- Use dependency injection for logic tests. Mock capture only in tests/previews, never as a production feature.
- Do not claim hardware encoding, performance targets, audio sync, minimum-OS support or clean-Mac installation from compilation alone.

## Documentation and images

Use repository-relative links so documentation works on GitHub. Screenshots must be generated from the native app UI with synthetic test metadata, or explicitly reviewed for private content. Label fixtures and mockups honestly. Never upload owner recordings as test assets.

The product site lives in `site/`; screenshots live in `docs/assets/`. There is no site package manager or build-time download. To generate a local site after `make release`:

```sh
./scripts/site.sh dist/site "$(cat VERSION)" 1 "$(git rev-parse HEAD)" dist/TutoFrame-arm64.dmg
open dist/site/index.html
./scripts/test-delivery.sh
```

## Continuous delivery

Pull requests run read-only build/test/package checks. Successful pushes to `main` create a versioned **development preview**, a tag and release assets, then deploy the matching website. See [delivery operations](docs/DELIVERY.md). Do not merge unreviewed changes to `main`: a push is a publication trigger.

## Reporting bugs and vulnerabilities

Use the GitHub issue templates for reproducible non-sensitive bugs. Include app version, macOS version, hardware, steps, expected/actual behavior and which tests were run. Redact paths, window titles, screen content and credentials.

Report sensitive vulnerabilities privately through the repository's Security → Report a vulnerability if enabled; otherwise contact the maintainer to arrange a private channel without posting exploit details or secrets publicly.

## License

No open-source license has been selected by the owner. Public source availability does not grant a general reuse or redistribution license. A contribution must be your own work or include explicit permission; discuss licensing with the maintainer before substantial contributions. Do not add third-party assets without documenting their license.
