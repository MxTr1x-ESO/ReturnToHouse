#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <path/to/raw-ReturnToHouse.lua> <path/to/output-fixture.lua>" >&2
    echo "Example: $0 tests/work/ReturnToHouse.lua tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua" >&2
    exit 1
fi

SV_SOURCE="$1"
OUT_FILE="$2"

if [[ ! -f "$SV_SOURCE" ]]; then
    echo "Error: Input file not found: $SV_SOURCE" >&2
    exit 1
fi

mkdir -p "$(dirname "$OUT_FILE")"

awk '
BEGIN {
    acct_count = 0
    owner_count = 0
}
{
    line = $0

    # Replace top-level account keys: ["@AccountName"]
    if (match(line, /\["@[^"]+"\]/)) {
        raw = substr(line, RSTART + 2, RLENGTH - 4)
        if (!(raw in acct_map)) {
            acct_count++
            acct_map[raw] = "@Account" acct_count
        }
        gsub("\\[\"" raw "\"\\]", "[\"" acct_map[raw] "\"]", line)
    }

    # Replace ownerName values: ["ownerName"] = "@PlayerName"
    if (match(line, /\["ownerName"\][[:space:]]*=[[:space:]]*"@[^"]+"/)) {
        seg = substr(line, RSTART, RLENGTH)
        match(seg, /"@[^"]+"/)
        raw_owner = substr(seg, RSTART + 1, RLENGTH - 2)
        if (!(raw_owner in owner_map)) {
            owner_count++
            owner_map[raw_owner] = "@Player" owner_count
        }
        gsub("\"" raw_owner "\"", "\"" owner_map[raw_owner] "\"", line)
    }

    print line
}
' "$SV_SOURCE" > "$OUT_FILE"

echo "Sanitized fixture written to: $OUT_FILE"

