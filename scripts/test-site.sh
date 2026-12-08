#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
site=${1:-"$root/dist/site"}
output=${2:-"${TMPDIR:-/tmp}/tutoframe-pages-review"}
stage=$(mktemp -d "${TMPDIR:-/tmp}/tutoframe-webkit.XXXXXX")
trap 'rm -rf "$stage"' EXIT
xcrun swiftc -parse-as-library "$root/scripts/test-site.swift" -o "$stage/check"
"$stage/check" "$site" "$output"
