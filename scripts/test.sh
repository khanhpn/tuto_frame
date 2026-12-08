#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
developer=$(xcode-select -p)
frameworks="$developer/Library/Developer/Frameworks"
plugin="$developer/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib"
# Other preinstalled Apple toolchains expose Testing directly through SwiftPM.
if [[ ! -f "$plugin" || ! -d "$frameworks/Testing.framework" ]]; then
    exec swift test --disable-xctest
fi
# CLT 6.4 ships Testing outside the SDK. Explicit paths avoid requiring Xcode.
swift test --build-system native --disable-xctest \
    -Xswiftc -F -Xswiftc "$frameworks" \
    -Xswiftc -load-plugin-library -Xswiftc "$plugin" \
    -Xlinker -F -Xlinker "$frameworks" \
    -Xlinker -rpath -Xlinker "$frameworks"
