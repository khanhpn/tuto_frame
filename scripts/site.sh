#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
if [[ $# != 5 ]]; then echo 'Usage: site.sh OUTPUT VERSION BUILD COMMIT DMG' >&2; exit 2; fi
xcrun swift "$root/scripts/site.swift" "$root" "$@"
