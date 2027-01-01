---
name: ZOS API Update Checklist
about: Checklist for testing and updating Return to House when ZOS bumps ESO APIVersion
title: "API Bump: "
labels: maintenance
---

## Target Release Info
- **ZOS Update / Chapter:** 
- **New `APIVersion`:** 
- **Current `APIVersion` in `ReturnToHouse.txt`:** `101051`

## Pre-Release PTS Verification
- [ ] **Review ZOS Patch Notes & UI API Changes:** Check official PTS patch notes for changes to housing (`RequestJumpToHouse`, `JumpToSpecificHouse`, `GetCurrentZoneHouseId`, `GetCurrentHouseOwner`, `GetHouseFoundInZoneId`), collectibles (`GetCollectibleIdForHouse`, `GetCollectibleInfo`, `IsCollectibleUnlocked`), keybindings, `LibAddonMenu-2.0`, or `LibSlashCommander`.
- [ ] **Test on PTS:** Copy `ReturnToHouse` into `~/Documents/Elder Scrolls Online/pts/AddOns/` and run a smoke test of HUD, Editor, Settings, Slash Commands, Keybindings, and **RtH Debug** with zero Lua errors.
- [ ] **Verify Dual `APIVersion` Support (if applicable):** If maintaining compatibility across live and PTS during transition, confirm `## APIVersion: <old> <new>` loads cleanly on both clients.

## Manifest, Docs & Release
- [ ] **Update `ReturnToHouse.txt`:** Update `## APIVersion:` (and increment `## Version:` / `## AddOnVersion:` if shipping a new release).
- [ ] **Update `CHANGELOG.md` & `ESOUI.bbcode`:** Document the API compatibility update.
- [ ] **Tag & Publish:** Commit changes, tag the release on GitHub, and upload the updated package (`zip -r -X`) to **GitHub Releases** and **ESOUI**.
