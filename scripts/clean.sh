#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
rm -rf "$root/.build" "$root/dist/TutoFrame.app" "$root/dist/TutoFrame-arm64.dmg" "$root/dist/dev" "$root/dist/site" "$root/dist/SHA256SUMS" "$root/dist/TutoFrame-delivery.plist"
