#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 <path/to/fixture.lua> <@YourESOAccountName>" >&2
    echo "Example: $0 tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua @YourAtName" >&2
    exit 1
fi

FIXTURE_FILE="$1"
TARGET_ACCOUNT="$2"
OUT_FILE="tests/work/ReturnToHouse.lua"

if [[ ! -f "$FIXTURE_FILE" ]]; then
    echo "Error: Fixture file not found: $FIXTURE_FILE" >&2
    exit 1
fi

if [[ "$TARGET_ACCOUNT" != @* ]]; then
    TARGET_ACCOUNT="@$TARGET_ACCOUNT"
fi

mkdir -p "$(dirname "$OUT_FILE")"

sed "s/\\[\"@Account1\"\\]/[\"$TARGET_ACCOUNT\"]/g" "$FIXTURE_FILE" > "$OUT_FILE"

echo "Prepared test SavedVariables at: $OUT_FILE"
echo "Next step (with ESO closed): copy '$OUT_FILE' to '~/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua'"

