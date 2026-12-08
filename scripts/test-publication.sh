#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/tutoframe-publish-test.XXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/bin" "$stage/scripts" "$stage/dist/site"
cp "$root/scripts/publish-release.sh" "$stage/scripts/"
printf 'fixture installer\n' > "$stage/dist/TutoFrame-arm64.dmg"
printf '{"version":"0.2.42"}\n' > "$stage/dist/site/version.json"
printf 'preview\n' > "$stage/dist/release-notes.md"
(cd "$stage/dist" && shasum -a 256 TutoFrame-arm64.dmg > SHA256SUMS)
cat > "$stage/bin/gh" <<'STUB'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "$FAKE_LOG"
case "$1 $2" in
  'api repos/khanhpn/tuto_frame/git/ref/tags/v0.2.42')
    if [[ "$FAKE_MODE" == mismatch ]]; then echo 'commit 0000000000000000000000000000000000000000'; else echo "commit $RELEASE_COMMIT"; fi;;
  'release view') [[ "$FAKE_MODE" == draft ]] && echo true || echo false;;
  'release download')
    destination="${!#}"
    cp "$FAKE_PAYLOAD/TutoFrame-arm64.dmg" "$FAKE_PAYLOAD/SHA256SUMS" "$FAKE_PAYLOAD/site/version.json" "$destination/"
    if [[ "$FAKE_MODE" == changed ]]; then printf changed >> "$destination/TutoFrame-arm64.dmg"; fi;;
  'release upload'|'release edit') [[ "$FAKE_MODE" == draft ]];;
  *) echo "Unexpected mutation: $*" >&2; exit 90;;
esac
STUB
chmod +x "$stage/bin/gh"
export PATH="$stage/bin:$PATH" RELEASE_VERSION=0.2.42 RELEASE_COMMIT=1234567890123456789012345678901234567890 GH_REPO=khanhpn/tuto_frame
export FAKE_LOG="$stage/log" FAKE_PAYLOAD="$stage/dist"
FAKE_MODE=published "$stage/scripts/publish-release.sh" > /dev/null
if /usr/bin/grep -Eq 'release (edit|upload|create)' "$FAKE_LOG"; then echo 'FAIL: mutated published release'; exit 1; fi
if FAKE_MODE=changed "$stage/scripts/publish-release.sh" > /dev/null 2>&1; then echo 'FAIL: replaced changed public assets'; exit 1; fi
if FAKE_MODE=mismatch "$stage/scripts/publish-release.sh" > /dev/null 2>&1; then echo 'FAIL: moved existing tag'; exit 1; fi
FAKE_MODE=draft "$stage/scripts/publish-release.sh" > /dev/null
/usr/bin/grep -Eq 'release upload' "$FAKE_LOG"
/usr/bin/grep -Eq 'release edit.*--draft=false' "$FAKE_LOG"
printf 'Immutable public assets, tag mismatch, draft repair and retry tests: PASS\n'
cp "$root/scripts/should-deploy.sh" "$stage/scripts/"
cat > "$stage/bin/gh" <<'STUB'
#!/bin/bash
set -euo pipefail
# Model the real CLI contract instead of silently accepting incompatible flags.
for argument in "$@"; do
  [[ "$argument" != --slurp ]] || { echo 'FAIL: --slurp cannot be combined with --jq' >&2; exit 91; }
done
[[ "$*" == *--paginate* && "$*" == *--jq* ]] || exit 92
[[ "$FAKE_LATEST" != api-error ]] || exit 77
printf '%s\n' "$FAKE_LATEST"
STUB
FAKE_LATEST=0.2.43 "$stage/scripts/should-deploy.sh" 0.2.42 | /usr/bin/grep -q '^false$'
FAKE_LATEST=0.2.43 "$stage/scripts/should-deploy.sh" 0.2.43 | /usr/bin/grep -q '^true$'
if FAKE_LATEST=null "$stage/scripts/should-deploy.sh" 0.2.43 2>/dev/null; then echo 'FAIL: deployed without a release'; exit 1; fi
printf 'Older Pages retry cannot roll back newer release: PASS\n'

# Emulate per-page jq output, including versions whose lexical order differs.
FAKE_LATEST=$'0.2.9\n0.2.42\n0.2.100\n0.2.10' "$stage/scripts/should-deploy.sh" 0.2.100 | /usr/bin/grep -q '^true$'
FAKE_LATEST=$'0.2.100\n0.2.9' "$stage/scripts/should-deploy.sh" 0.2.9 | /usr/bin/grep -q '^false$'
FAKE_LATEST=$'0.10.1\n0.9.999\n1.0.0' "$stage/scripts/should-deploy.sh" 1.0.0 | /usr/bin/grep -q '^true$'
if FAKE_LATEST='' "$stage/scripts/should-deploy.sh" 0.2.43 2>/dev/null; then echo 'FAIL: deployed with empty release list'; exit 1; fi
printf 'Compatible gh pagination and numeric version ordering across pages: PASS (CLI fixtures)\n'

if FAKE_LATEST=api-error "$stage/scripts/should-deploy.sh" 0.2.43 >/dev/null 2>&1; then echo 'FAIL: API failure allowed deployment'; exit 1; fi
printf 'API failure blocks deployment: PASS\n'
