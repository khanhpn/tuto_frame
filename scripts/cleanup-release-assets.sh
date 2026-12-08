#!/bin/bash
set -euo pipefail
# Only the newest successfully deployed release may retire older download payloads.
: "${GH_REPO:?}" "${RELEASE_VERSION:?}"
[[ "$GH_REPO" == khanhpn/tuto_frame ]] || exit 2
[[ "$RELEASE_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
root=$(cd "$(dirname "$0")/.." && pwd)
[[ $("$root/scripts/should-deploy.sh" "$RELEASE_VERSION") == true ]] || { echo 'Newer release exists; cleanup skipped.'; exit 0; }
current="v$RELEASE_VERSION"
ready=$(gh api "repos/$GH_REPO/releases/tags/$current" --jq '.draft == false and ([.assets[].name] | contains(["TutoFrame-arm64.dmg", "SHA256SUMS", "version.json"]))')
[[ "$ready" == true ]] || { echo 'Current published payload is incomplete; refusing cleanup.' >&2; exit 1; }
plan=$(mktemp)
trap 'rm -f "$plan"' EXIT
# Resolve the entire plan before deleting anything. Drafts, foreign tags and custom assets stay intact.
tags=$(gh api --paginate "repos/$GH_REPO/releases?per_page=100" --jq '.[] | select(.draft == false) | .tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))')
while IFS= read -r tag; do
    [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ && "$tag" != "$current" ]] || continue
    newest=$(printf '%s\n%s\n' "${tag#v}" "$RELEASE_VERSION" | LC_ALL=C sort -t . -k1,1n -k2,2n -k3,3n | tail -n 1)
    [[ "$newest" == "$RELEASE_VERSION" ]] || continue
    assets=$(gh api "repos/$GH_REPO/releases/tags/$tag" --jq '.assets[].name | select(. == "TutoFrame-arm64.dmg" or . == "SHA256SUMS" or . == "version.json")')
    while IFS= read -r asset; do
        case "$asset" in TutoFrame-arm64.dmg|SHA256SUMS|version.json) printf '%s %s\n' "$tag" "$asset" >> "$plan";; esac
    done <<< "$assets"
done <<< "$tags"
while read -r tag asset; do
    echo "Retiring $tag/$asset"
    gh release delete-asset "$tag" "$asset" --yes
 done < "$plan"
echo 'Old application payload cleanup complete; release notes and tags preserved.'
