#!/bin/bash
set -euo pipefail
: "${GH_REPO:?}"
version=${1:?Version required}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
# Include previews: a retry of an older workflow must not roll Pages back.
# gh applies --jq per page. Sort every emitted version together, not each page's winner.
# --slurp and --jq are mutually exclusive in GitHub CLI.
latest=$(gh api --paginate "repos/$GH_REPO/releases?per_page=100" --jq '.[] | select(.draft == false) | .tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$")) | ltrimstr("v")' | LC_ALL=C sort -t . -k1,1n -k2,2n -k3,3n | tail -n 1)
[[ "$latest" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'No valid published version; refusing deployment.' >&2; exit 1; }
if [[ "$latest" == "$version" ]]; then echo true; else echo false; fi
