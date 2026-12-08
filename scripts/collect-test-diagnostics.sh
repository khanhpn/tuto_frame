#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
output="$root/dist/test-diagnostics"
mkdir -p "$output"
# Only this project's synthetic test-process reports; never collect arbitrary user/app reports.
for directory in "$HOME/Library/Logs/DiagnosticReports" /Library/Logs/DiagnosticReports; do
    for report in "$directory"/TutoFramePackageTests*.ips "$directory"/TutoFramePackageTests*.crash; do
        [[ -f "$report" && -r "$report" ]] || continue
        [[ -f "$output/run-start" && "$report" -nt "$output/run-start" ]] || continue
        cp "$report" "$output/$(basename "$report")"
    done
done
printf 'Test logs and available test-process crash reports: %s\n' "$output"
