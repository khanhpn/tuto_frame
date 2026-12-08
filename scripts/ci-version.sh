#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
base=$(cat "$root/VERSION")
run=${1:?Usage: ci-version.sh RUN_NUMBER}
[[ "$base" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || { echo 'Invalid VERSION' >&2; exit 2; }
[[ "$run" =~ ^[1-9][0-9]{0,8}$ ]] || { echo 'Invalid workflow run number' >&2; exit 2; }
printf '%s.%s\n' "${base%.*}" "$run"
