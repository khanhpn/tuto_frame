# Documentation and continuous delivery implementation plan

Goal: bilingual product documentation, contribution guidance and a native macOS release → Pages pipeline.
Architecture: dependency-free static site; Swift metadata generator; existing make release pipeline; GitHub-hosted arm64 macOS runner with preinstalled Apple tools.

Decisions: every successful main push uses VERSION major/minor plus workflow run number as patch. Re-runs retain the same version. Published releases/tags are immutable. No version-bump commits or recursive tag workflows. All releases remain development previews until manual hardware and distribution acceptance pass. Public automation does not imply notarization.

- [x] Write failing delivery tests for version validation, HTML escaping, metadata/version agreement, missing artifacts and immutable publication.
- [x] Implement native metadata/site generation, version injection and release checksums.
- [x] Create illustrated README, CONTRIBUTING, issue templates and bilingual static product/help pages.
- [x] Add read-only PR validation and sequential main release / Pages deployment with scoped permissions, cancellation-safe draft publication and retry behavior.
- [x] Run tests, render/inspect screenshots, build site/app/DMG; obtain independent code review.
- [ ] Publish only with owner authorization for the concrete diff; configure Pages source and observe the actual remote run if available.

Review focus: untrusted version/ref values; failed build must not publish; retries must not replace assets; Pages must reference an existing release; a pending manual capture gate must never appear as a stable production claim.

Ruling: retain the current checkout and owner commit history; no destructive git actions or tool installations. Earlier English/Vietnamese app UI, offline Help and update requests remain in scope after delivery foundation. No screenshot includes owner screen content; native UI fixture screenshots are labeled.
