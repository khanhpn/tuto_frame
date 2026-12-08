#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/TutoFrame test driver.XXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/scripts" "$stage/bin"
cp "$root/scripts/test.sh" "$stage/scripts/"
if [[ -f "$root/scripts/collect-test-diagnostics.sh" ]]; then cp "$root/scripts/collect-test-diagnostics.sh" "$stage/scripts/"; fi
cat > "$stage/bin/xcode-select" <<'STUB'
#!/bin/bash
printf '/nonexistent/test-toolchain\n'
STUB
cat > "$stage/bin/swift" <<'STUB'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "$DRIVER_CALLS"
case "$*" in *--filter*TutoFrameMediaTests*) [[ "$DRIVER_MODE" != fail ]] || exit 86;; esac
printf 'Test-driver fixture only; no native test execution\n'
STUB
chmod +x "$stage/bin/"*
export PATH="$stage/bin:$PATH" DRIVER_CALLS="$stage/calls" DRIVER_MODE=pass
"$stage/scripts/test.sh" > "$stage/output" 2>&1
[[ $(wc -l < "$DRIVER_CALLS" | tr -d ' ') == 3 ]] || { echo 'FAIL: test targets were not isolated'; exit 1; }
for target in TutoFrameCoreTests TutoFrameMediaTests TutoFrameAppTests; do
    /usr/bin/grep -E -- "--no-parallel.*--filter $target" "$DRIVER_CALLS" > /dev/null
    test -s "$stage/dist/test-diagnostics/$target.log"
done
printf 'Old diagnostic fixture, not a real crash report\n' > "$stage/dist/test-diagnostics/TutoFramePackageTests-old.ips"
: > "$DRIVER_CALLS"
export DRIVER_MODE=fail
set +e
"$stage/scripts/test.sh" > "$stage/failure-output" 2>&1
result=$?
set -e
[[ "$result" == 86 ]] || { echo "FAIL: test failure was lost: $result"; exit 1; }
[[ $(wc -l < "$DRIVER_CALLS" | tr -d ' ') == 2 ]] || { echo 'FAIL: ran later targets after failure'; exit 1; }
/usr/bin/grep -q 'TutoFrameMediaTests' "$stage/failure-output"
[[ ! -e "$stage/dist/test-diagnostics/TutoFramePackageTests-old.ips" ]] || { echo 'FAIL: stale crash report mixed into new diagnostics'; exit 1; }
echo 'Test-driver process isolation, serialization, logs and failure propagation: PASS (CLI stubs only)'
