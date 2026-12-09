#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
profile=${TUTOFRAME_TEST_PROFILE:-full}
case "$profile" in
    full|hosted) ;;
    *) echo "Unknown TUTOFRAME_TEST_PROFILE: $profile (use full or hosted)" >&2; exit 64 ;;
esac
# Explicit owner-authorized CI exclusion. Local tests default to the full suite.
media_render_tests='nativeSyntheticMoviePassesValidation|nativeOverlayRendersCameraAndPreservesSources|cancellingAfterRenderNeverPublishesOrChangesSources|nativeMirrorAndCornerRenderMatchOptions|nativeShapeMaskPreservesBackgroundAtCorners|nativeOverlayKeepsScreenVisibleOutsideCameraTimeRange|nativeOverlayPreservesRotatedScreenPixels|nativeJoinedSegmentsHaveNoPauseGapAndPreserveOriginals'
if [[ "$profile" == hosted ]]; then
    echo "SKIPPED native encode/render integration on hosted VM: $media_render_tests"
    echo 'Hardware/video acceptance remains pending; run make test on a physical Mac.'
fi
developer=$(xcode-select -p)
frameworks="$developer/Library/Developer/Frameworks"
plugin="$developer/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib"
arguments=(test --disable-xctest --no-parallel)
if [[ -f "$plugin" && -d "$frameworks/Testing.framework" ]]; then
    # CLT 6.4 ships Testing outside the SDK; no Xcode installation is needed.
    arguments+=(--build-system native
        -Xswiftc -F -Xswiftc "$frameworks"
        -Xswiftc -load-plugin-library -Xswiftc "$plugin"
        -Xlinker -F -Xlinker "$frameworks"
        -Xlinker -rpath -Xlinker "$frameworks")
fi
# Keep native media and AppKit fixtures in separate processes with bounded concurrency.
# Run all three current package test targets; update this list when adding a target.
mkdir -p "$root/dist/test-diagnostics"
rm -f "$root/dist/test-diagnostics/TutoFrameCoreTests.log" "$root/dist/test-diagnostics/TutoFrameMediaTests.log" "$root/dist/test-diagnostics/TutoFrameAppTests.log"
for report in "$root/dist/test-diagnostics"/TutoFramePackageTests*.ips "$root/dist/test-diagnostics"/TutoFramePackageTests*.crash; do
    [[ ! -f "$report" ]] || rm -f "$report"
done
touch "$root/dist/test-diagnostics/run-start"
for target in TutoFrameCoreTests TutoFrameMediaTests TutoFrameAppTests; do
    echo "Running $target in its own process (serial test execution)"
    target_arguments=(--filter "$target")
    if [[ "$profile" == hosted && "$target" == TutoFrameMediaTests ]]; then
        target_arguments+=(--skip "$media_render_tests")
    fi
    set +e
    swift "${arguments[@]}" "${target_arguments[@]}" 2>&1 | tee "$root/dist/test-diagnostics/$target.log"
    results=("${PIPESTATUS[@]}")
    result=${results[0]}
    if [[ "$result" == 0 && "${results[1]}" != 0 ]]; then result=${results[1]}; fi
    set -e
    if [[ "$result" != 0 ]]; then
        echo "$target failed or crashed (exit $result); later targets will not run." >&2
        "$root/scripts/collect-test-diagnostics.sh"
        exit "$result"
    fi
done
