#!/bin/bash
set -euo pipefail
: "${GH_REPO:?}"
version=${1:?Version required}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
# Include previews: a retry of an older workflow must not roll Pages back.
latest=$(gh api --paginate --slurp "repos/$GH_REPO/releases?per_page=100" --jq '[.[][] | select(.draft == false) | .tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))] | sort_by(ltrimstr("v") | split(".") | map(tonumber)) | last')
[[ "$latest" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'No valid published version; refusing deployment.' >&2; exit 1; }
if [[ "$latest" == "v$version" ]]; then echo true; else echo false; fi
