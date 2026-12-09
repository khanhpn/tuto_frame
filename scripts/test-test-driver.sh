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
export PATH="$stage/bin:$PATH" DRIVER_CALLS="$stage/calls" DRIVER_MODE=pass TUTOFRAME_TEST_PROFILE=full
"$stage/scripts/test.sh" > "$stage/output" 2>&1
[[ $(wc -l < "$DRIVER_CALLS" | tr -d ' ') == 3 ]] || { echo 'FAIL: test targets were not isolated'; exit 1; }
! /usr/bin/grep -q -- '--skip' "$DRIVER_CALLS" || { echo 'FAIL: full profile excluded tests'; exit 1; }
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
# Hosted runners may omit only the explicitly named native encode/render fixtures.
: > "$DRIVER_CALLS"
export DRIVER_MODE=pass TUTOFRAME_TEST_PROFILE=hosted
"$stage/scripts/test.sh" > "$stage/hosted-output" 2>&1
[[ $(/usr/bin/grep -c -- '--skip' "$DRIVER_CALLS") == 1 ]] || { echo 'FAIL: hosted media exclusion missing or leaks into other targets'; exit 1; }
/usr/bin/grep -E -- '--filter TutoFrameMediaTests.*--skip.*nativeSyntheticMoviePassesValidation' "$DRIVER_CALLS" > /dev/null
/usr/bin/grep -q 'SKIPPED native encode/render integration' "$stage/hosted-output"
echo 'Hosted profile explicit media exclusions: PASS (CLI stubs only)'
for fixture in nativeSyntheticMoviePassesValidation nativeOverlayRendersCameraAndPreservesSources cancellingAfterRenderNeverPublishesOrChangesSources nativeMirrorAndCornerRenderMatchOptions nativeShapeMaskPreservesBackgroundAtCorners nativeOverlayKeepsScreenVisibleOutsideCameraTimeRange nativeOverlayPreservesRotatedScreenPixels nativeJoinedSegmentsHaveNoPauseGapAndPreserveOriginals; do
    /usr/bin/grep -q "$fixture" "$DRIVER_CALLS" || { echo "FAIL: missing hosted exclusion $fixture"; exit 1; }
done
: > "$DRIVER_CALLS"
export TUTOFRAME_TEST_PROFILE=invalid
set +e
"$stage/scripts/test.sh" > "$stage/invalid-output" 2>&1
result=$?
set -e
[[ "$result" == 64 && ! -s "$DRIVER_CALLS" ]] || { echo 'FAIL: invalid profile did not fail closed'; exit 1; }
echo 'Complete hosted exclusion list and invalid profile rejection: PASS (CLI stubs only)'
