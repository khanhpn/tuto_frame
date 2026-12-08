#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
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
    set +e
    swift "${arguments[@]}" --filter "$target" 2>&1 | tee "$root/dist/test-diagnostics/$target.log"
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
