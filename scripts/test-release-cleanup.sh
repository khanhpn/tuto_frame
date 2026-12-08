#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/bin" "$stage/scripts"
cp "$root/scripts/cleanup-release-assets.sh" "$stage/scripts/"
cat > "$stage/scripts/should-deploy.sh" <<'STUB'
#!/bin/bash
printf '%s\n' "${CURRENT:-true}"
STUB
cat > "$stage/bin/gh" <<'STUB'
#!/bin/bash
set -euo pipefail
if [[ "$1" == release && "$2" == delete-asset ]]; then
    printf '%s %s\n' "$3" "$4" >> "$DELETE_LOG"
    exit 0
fi
if [[ "$*" == *contains* ]]; then printf '%s\n' "${READY:-true}"
elif [[ "$*" == *'per_page=100'* ]]; then printf 'v0.2.9\nv0.2.10\nv0.2.100\nv0.3.0\nforeign\n'
elif [[ "$*" == *'/tags/v0.2.9'* ]]; then
    [[ "${API_FAIL:-0}" != 1 ]] || exit 77
    printf 'TutoFrame-arm64.dmg\nSHA256SUMS\nversion.json\ncustom.txt\n'
elif [[ "$*" == *'/tags/v0.2.10'* ]]; then :
else echo "Unexpected call: $*" >&2; exit 90
fi
STUB
chmod +x "$stage/scripts/"* "$stage/bin/gh"
export PATH="$stage/bin:$PATH" GH_REPO=khanhpn/tuto_frame RELEASE_VERSION=0.2.100 DELETE_LOG="$stage/deleted"
"$stage/scripts/cleanup-release-assets.sh" >/dev/null
printf 'v0.2.9 TutoFrame-arm64.dmg\nv0.2.9 SHA256SUMS\nv0.2.9 version.json\n' > "$stage/expected"
cmp "$stage/expected" "$DELETE_LOG"
: > "$DELETE_LOG"
CURRENT=false "$stage/scripts/cleanup-release-assets.sh" >/dev/null
[[ ! -s "$DELETE_LOG" ]]
if READY=false "$stage/scripts/cleanup-release-assets.sh" >/dev/null 2>&1; then exit 1; fi
[[ ! -s "$DELETE_LOG" ]]
if API_FAIL=1 "$stage/scripts/cleanup-release-assets.sh" >/dev/null 2>&1; then exit 1; fi
[[ ! -s "$DELETE_LOG" ]]
echo 'Release cleanup: older owned payload only, current/future/custom protected, empty retry, stale/incomplete/API-error guards PASS (CLI fixtures)'
