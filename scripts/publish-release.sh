#!/bin/bash
set -euo pipefail
# Executed only on a trusted main-branch workflow with a scoped GitHub token.
: "${RELEASE_VERSION:?}" "${RELEASE_COMMIT:?}" "${GH_REPO:?}"
[[ "$RELEASE_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
[[ "$RELEASE_COMMIT" =~ ^[a-f0-9]{40}$ ]] || exit 2
[[ "$GH_REPO" == khanhpn/tuto_frame ]] || exit 2
tag="v$RELEASE_VERSION"
cd "$(dirname "$0")/.."
(cd dist && shasum -a 256 -c SHA256SUMS)
# A tag created by an earlier attempt must point to exactly the same source.
if ref=$(gh api "repos/$GH_REPO/git/ref/tags/$tag" --jq '[.object.type, .object.sha] | join(" ")' 2>/dev/null); then
    read -r kind target <<< "$ref"
    if [[ "$kind" != commit || "$target" != "$RELEASE_COMMIT" ]]; then
        echo 'Existing tag does not match this commit; refusing to move it.' >&2; exit 1
    fi
else
    gh api --method POST "repos/$GH_REPO/git/refs" -f "ref=refs/tags/$tag" -f "sha=$RELEASE_COMMIT" > /dev/null
fi
if release=$(gh release view "$tag" --json isDraft --jq '.isDraft' 2>/dev/null); then
    if [[ "$release" == false ]]; then
        # Published releases are never overwritten. A retry verifies exact asset bytes.
        previous=$(mktemp -d)
        trap 'rm -rf "$previous"' EXIT
        gh release download "$tag" --pattern TutoFrame-arm64.dmg --pattern SHA256SUMS --pattern version.json --dir "$previous"
        cmp dist/TutoFrame-arm64.dmg "$previous/TutoFrame-arm64.dmg"
        cmp dist/SHA256SUMS "$previous/SHA256SUMS"
        cmp dist/site/version.json "$previous/version.json"
        echo 'Already published; verified identical assets.'
        exit 0
    fi
else
    gh release create "$tag" --verify-tag --draft --prerelease --title "TutoFrame $RELEASE_VERSION · Preview" --notes-file dist/release-notes.md
fi
# Draft assets may be repaired after a failed upload; public assets remain immutable.
gh release upload "$tag" dist/TutoFrame-arm64.dmg dist/SHA256SUMS dist/site/version.json --clobber
gh release edit "$tag" --draft=false --prerelease --latest=false
