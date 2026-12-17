#!/usr/bin/env bash
set -euo pipefail

# Keep the previous config if the export fails or produces no output.
output=${1:?output path required}
shift
tmp=$(mktemp "./.$output.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
"$@" > "$tmp"
if [[ ! -s "$tmp" ]]; then
    echo "Empty configuration for $output" >&2
    exit 1
fi
mv -f -- "$tmp" "$output"
