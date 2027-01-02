#!/usr/bin/env bash 

python3 - << 'PY'
import glob, re

# 1. Verify every SI_RTH_* key used in Lua/XML exists in lang/en.lua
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

# 2. Check docs for stale module filenames or old empty-state text
stale_terms = ["ReturnToHouseRecord", "ReturnToHouseList", "ReturnToHouseEditRow", "ReturnToHouseUtils", "ReturnToHouseHotkeys", "ReturnToHouseDiagnostics", "Enter a house and click + above."]
for doc in ["README.md", "ESOUI.bbcode", "ARCHITECTURE.md", "DEV_GUIDE.md", ".github/ISSUE_TEMPLATE/release-uat.md"]:
    with open(doc, "r", encoding="utf-8") as f:
        text = f.read()
    hits = [t for t in stale_terms if t in text]
    if hits:
        print(f"Stale hits in {doc}: {hits}")
PY

