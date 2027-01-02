#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo "Usage: $0 <path/to/raw-ReturnToHouse.lua> [path/to/output-fixture.lua]" >&2
    echo "Examples:" >&2
    echo "  $0 tests/work/ReturnToHouse.lua tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua" >&2
    echo "  $0 tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua   # sanitize & sort in place" >&2
    exit 1
fi

SV_SOURCE="$1"
if [[ ! -f "$SV_SOURCE" ]]; then
    echo "Error: Input file not found: $SV_SOURCE" >&2
    exit 1
fi

IN_PLACE=0
if [[ $# -eq 1 || "$1" == "$2" ]]; then
    IN_PLACE=1
    mkdir -p tests/work
    TARGET_FILE="$(mktemp tests/work/sanitize-sv.XXXXXX)"
    FINAL_FILE="$SV_SOURCE"
else
    TARGET_FILE="$2"
    FINAL_FILE="$2"
    mkdir -p "$(dirname "$TARGET_FILE")"
fi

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
' "$SV_SOURCE" > "$TARGET_FILE"

python3 - "$TARGET_FILE" << 'PY'
import ast, re, sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

body = re.sub(r"^\s*ReturnToHouseSavedVars\s*=\s*", "", text, count=1).strip()
body = re.sub(r'\["([^"]+)"\]\s*=', r'"\1":', body)
body = re.sub(r'\[(\d+)\]\s*=', r'\1:', body)
body = re.sub(r'\btrue\b', 'True', body)
body = re.sub(r'\bfalse\b', 'False', body)
body = re.sub(r'\bnil\b', 'None', body)
data = ast.literal_eval(body)

def format_lua(val, level=0):
    indent = "    " * level
    next_indent = "    " * (level + 1)
    if isinstance(val, dict):
        if not val:
            return "{\n" + indent + "}"
        lines = ["{"]
        keys = sorted(val.keys(), key=lambda k: (0, k) if isinstance(k, int) else (1, str(k)))
        for k in keys:
            key_str = f"[{k}]" if isinstance(k, int) else f'["{k}"]'
            v = val[k]
            if isinstance(v, dict):
                lines.append(f"{next_indent}{key_str} = ")
                lines.append(f"{next_indent}{format_lua(v, level + 1)},")
            else:
                lines.append(f"{next_indent}{key_str} = {format_lua(v, level + 1)},")
        lines.append(f"{indent}}}")
        return "\n".join(lines)
    if isinstance(val, bool):
        return "true" if val else "false"
    if val is None:
        return "nil"
    if isinstance(val, str):
        escaped = val.replace("\\", "\\\\").replace('"', '\\"')
        return f'"{escaped}"'
    if isinstance(val, float):
        return f"{val:.10f}" if val != int(val) else str(int(val))
    return str(val)

with open(path, "w", encoding="utf-8") as f:
    f.write("ReturnToHouseSavedVars =\n" + format_lua(data, 0) + "\n")
PY

if [[ "$IN_PLACE" -eq 1 ]]; then
    mv "$TARGET_FILE" "$FINAL_FILE"
fi

echo "Sanitized & canonically sorted fixture written to: $FINAL_FILE"
