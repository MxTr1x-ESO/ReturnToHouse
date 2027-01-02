#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="$(awk -F': ' '/^## Version:/{print $2}' "$REPO_ROOT/ReturnToHouse.txt" | tr -d '\r')"
OUT_DIR="$REPO_ROOT/tests/work"
STAGE_DIR="$OUT_DIR/ReturnToHouse"
ZIP_PATH="$OUT_DIR/ReturnToHouse-${VERSION}.zip"

rm -rf "$STAGE_DIR" "$ZIP_PATH"
mkdir -p "$STAGE_DIR"

cp -r "$REPO_ROOT"/ReturnToHouse.txt \
   "$REPO_ROOT"/Bindings.xml \
   "$REPO_ROOT"/LICENSE \
   "$REPO_ROOT"/README.md \
   "$REPO_ROOT"/CHANGELOG.md \
   "$REPO_ROOT"/*.xml \
   "$REPO_ROOT"/*.lua \
   "$REPO_ROOT"/lang \
   "$STAGE_DIR/"

(
  cd "$OUT_DIR"
  zip -r -X "$ZIP_PATH" "ReturnToHouse" -x "*.DS_Store" "*__MACOSX*"
)

rm -rf "$STAGE_DIR"
echo "Built clean release archive: $ZIP_PATH"
unzip -l "$ZIP_PATH"
