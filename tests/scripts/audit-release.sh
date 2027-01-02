#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

python3 - << 'PY'
import glob, re, sys

with open("lang/en.lua", "r", encoding="utf-8") as f:
    lang_text = f.read()
defined = set(re.findall(r"\b(SI_RTH_[A-Z0-9_]+)\s*=", lang_text))

used = set()
for path in glob.glob("*.lua") + glob.glob("*.xml"):
    with open(path, "r", encoding="utf-8") as f:
        used.update(re.findall(r"\b(SI_RTH_[A-Z0-9_]+)\b", f.read()))

missing = sorted(used - defined)
unused  = sorted(defined - used)
print("Missing SI_RTH keys:", missing or "NONE (Pass)")
print("Unused SI_RTH keys :", unused or "NONE (Pass)")

stale_terms = [
    "ReturnToHouseRecord",
    "ReturnToHouseList",
    "ReturnToHouseEditRow",
    "ReturnToHouseUtils",
    "ReturnToHouseHotkeys",
    "ReturnToHouseDiagnostics",
    "Enter a house and click + above.",
]
stale_found = False
for doc in ["README.md", "ESOUI.bbcode", "ARCHITECTURE.md", "DEV_GUIDE.md", ".github/ISSUE_TEMPLATE/release-uat.md"]:
    with open(doc, "r", encoding="utf-8") as f:
        text = f.read()
    hits = [t for t in stale_terms if t in text]
    if hits:
        print(f"Stale hits in {doc}: {hits}")
        stale_found = True

if missing or unused or stale_found:
    sys.exit(1)
print("All release audits passed!")
PY
