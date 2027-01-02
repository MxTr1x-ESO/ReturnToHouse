# Return to House (RtH) — Developer & AI Context Guide

> **Purpose:** Reference document capturing project conventions, architectural invariants, ESO API gotchas, and release workflows so future development sessions (or contributors) can resume work months later without re-discovering past lessons.

---

## 1. Project Identity & Environment
- **Add-on Title:** `Return to House` (`RtH`)
- **Author:** `MxTr1x`
- **GitHub Repository:** `https://github.com/MxTr1x-ESO/ReturnToHouse` (Git author: `MxTr1x <375562669+MxTr1x-ESO@users.noreply.github.com>`)
- **SavedVariables Global:** `ReturnToHouseSavedVars` (Account-Wide, megaserver-scoped via `GetWorldName()`)
- **Dependencies (`ReturnToHouse.txt`):**
  - `## DependsOn: LibAddonMenu-2.0>=43`
  - `## OptionalDependsOn: LibSlashCommander`
- **Development Platform:** **macOS**
  - ESO AddOns path: `~/Documents/Elder Scrolls Online/live/AddOns/ReturnToHouse`
  - SavedVariables path: `~/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua`
  - Error log path: `~/Documents/Elder Scrolls Online/live/Logs/Errors.log`
  - Always package release `.zip` archives with `zip -r -X` (and `-x "*.DS_Store" "*__MACOSX*"`) so macOS metadata never leaks into Minion/ESOUI builds.

---

## 2. Backward & Forward Compatibility Invariants
1. **Never bump `ZO_SavedVars` `version = 1`:**
   - In `ReturnToHouseSavedVars.lua`, keep `ZO_SavedVars:NewAccountWide("ReturnToHouseSavedVars", 1, ...)` permanently at `1`. Changing it wipes player saved data back to defaults.
   - Use `schemaVersion` inside `DEFAULT_SAVED_VARS` + `MigrateSavedVars(sv)` for non-destructive future upgrades.
2. **Never rename `Bindings.xml` `<Action>` IDs:**
   - Keep `RETURNTOHOUSE_TOGGLE_WINDOW`, `RETURNTOHOUSE_TOGGLE_EDITOR`, `RETURNTOHOUSE_ADD_HOUSE`, and `RETURNTOHOUSE_HOTKEY_1` through `RETURNTOHOUSE_HOTKEY_10` unchanged so players' bound keys in `UserSettings.txt` never break across updates.
3. **Store stable numeric `houseId` + `ownerName`:**
   - Never key saved entries by localized house names (`houseName`), which vary by client language (`en`, `de`, `fr`, `es`, `ru`, `jp`) and may be renamed by ZOS patches.
4. **Memory-only collectible & ownership resolution:**
   - Do not persist derived `icon` or `isOwned` fields in `SavedVariables` (`NormalizeHouseEntries` strips them on load).
   - `RTH.GetEntryIcon(entry)` resolves live icons via `GetCollectibleIdForHouse` / `GetCollectibleInfo` (falling back to `RTH.GetLayout().fallbackIcon`).
   - `RTH.IsOwnHouse(entry)` checks live `IsCollectibleUnlocked(collectibleId)` so previewed houses bought later automatically promote to owned (`You`) with `Arrival` controls enabled.
5. **Persisted window coordinates:**
   - All three windows save independent screen-clamped coordinates in `SavedVariables`: `hudLeft`/`hudTop`, `editorLeft`/`editorTop`, and `debugLeft`/`debugTop` (`nil` centers the window on load; **Recall Windows** resets all three to `CENTER`).

---

## 3. ESO-Specific UI & API Gotchas
- **XML vs. Lua Reloading:**
  - Lua-only changes reload via `/reloadui`.
  - Any `.xml` or `ReturnToHouse.txt` manifest change requires a **full ESO client quit and relaunch** (ESO caches parsed XML and manifest file lists across `/reloadui`).
- **`ZO_ControlPool` LIFO Reuse (`ReturnToHouseUI.lua`):**
  - `ZO_ControlPool:AcquireObject(i)` pops free controls in LIFO order without renaming them.
  - Always assign `btn.rowIndex = index` / `row.rowIndex = index` dynamically inside `RefreshHUDButton` / `RefreshEditRow` instead of relying on creation-time control name suffixes.
  - Always keep `pool:SetCustomResetBehavior(function(ctrl) ctrl:SetHidden(true) end)` inside `RTH.CreateRowPool` so released rows never ghost behind active rows.
- **`ButtonControl` Texture Tinting (`ReturnToHouseTemplates.xml`):**
  - ESO's `ButtonControl` has no `:GetNormalTexture()` or `:SetColor()` method. Tint icon buttons using a child `<Texture name="$(parent)Icon" textureFile="..." color="..." />`.
- **Tooltips (`ReturnToHouseUI.lua`):**
  - Always attach tooltips with `ZO_PreHookHandler` (never `SetHandler`, which overwrites existing mouse handlers) and validate `type(text) == "string" and text ~= ""` before calling `ZO_Tooltips_ShowTextTooltip`.
- **Chat Links & Slash Autocomplete:**
  - ESO allows add-ons to insert links into the chat input box (`ZO_LinkHandler_InsertLink` / `StartChatInput`) but prohibits sending chat messages programmatically—players must press `Enter`.
  - `LibSlashCommander` delegates to `ZO_AutoComplete`'s fuzzy Levenshtein scorer; `ReturnToHouseSlashCmds.lua` intentionally pre-filters by case-insensitive prefix (`BuildAutocompleteResults`) and hides house names until 1+ characters are typed after `/rth `.
- **Controls Keybinding Display Strings (`ReturnToHouseHotkeys.lua`):**
  - ESO loads `SI_BINDING_NAME_*` display strings into **Controls → Keybindings** only at client game launch; runtime updates via `SafeAddString` do not refresh the Controls list dynamically. Keep keybinding labels static (`"Toggle Return to House HUD"`, `"House in Slot 1"`..`"House in Slot 10"`).
- **`ZO_ScrollContainer` Right Scrollbar Gutter (`ReturnToHouseHUD.lua`):**
  - `ZO_ScrollContainer` reserves `~16px` on the right edge for its vertical scrollbar track even when hidden. Subtract `SCROLLBAR_GUTTER` (`16`) when computing HUD row width (`rowW`) so right-aligned buttons (`Link in Chat`) never clip underneath the scrollbar area.
- **Reticle vs. UI Cursor Movement Events (`ReturnToHouseUtils.lua`):**
  - `EVENT_NEW_MOVEMENT_IN_UI_MODE` only fires while `IsGameCameraUIModeActive()` is true. When a player exits a full-screen menu (such as Controls) with `Esc`, ESO returns directly to `hud` reticle mode—so `StartMovementClosePoll` pairs `EVENT_NEW_MOVEMENT_IN_UI_MODE` with a `100ms` `IsPlayerMoving()` check.
- **Exterior (`Out`) Travel Zone & Event Restrictions:**
  - Traveling **Outside** (`Out`) of a house requires access to the surrounding overland zone (ESO Plus or owning the chapter/DLC); without zone access, ESO intercepts the jump with its native store upsell prompt.
  - Exterior jumps (`Out`) to Night's Den only succeed on the server while the Night Market event is active; outside the event, ESO triggers its native `"You can't do that now."` alert.

---

## 4. Debug & Maintenance Conventions
- **Pre-UAT Release Audits (Run Before Every Release UAT Pass):**
  1. **Runtime Performance Audit:** Confirm zero idle `OnUpdate` timers, minimal event listeners, `ZO_ControlPool` reuse, singleton off-screen measure labels, session-cached static metadata (`zoneNameCache`, `collectibleMetaCache`), and zero-overhead `DiagLog` when **RtH Debug** is hidden.
  2. **Global Namespace & Variable Leak Audit:** Confirm no accidental global variables exist across `*.lua` (`luac -p -l *.lua | grep SETGLOBAL` — only `ReturnToHouse` and the 4 XML keybind callbacks should appear).
  3. **Manifest (`ReturnToHouse.txt`) & `Bindings.xml` Cross-Reference:** Confirm all `.lua`/`.xml` files are listed in dependency order, `## Version` matches `RTH.ADDON_VERSION`, and all 13 `Bindings.xml` `<Action>` IDs match `ReturnToHouseHotkeys.lua`.
  4. **`SavedVariables` Defensive Nil & Duplicate-Slot Audit:** Confirm `NormalizeHouseEntries` guards nil fields, strips derived `icon`/`isOwned`, and deduplicates `hotkeySlot` entries without startup errors.
  5. **Repository Hygiene & Stale Reference Audit:** Confirm `git ls-files` excludes temporary/OS artifacts and `git grep` shows zero stale references in code or docs (`README.md`, `ARCHITECTURE.md`, `DEV_GUIDE.md`, `ESOUI.bbcode`).
  6. **ESOUI Compatibility Audit:** Confirm `ESOUI.bbcode` uses valid BBCode tags (`[SIZE]`, `[COLOR]`, `[B]`, `[I]`, `[LIST]`, `[*]`, `[URL]`, `[HR]`), gallery screenshots are under ESOUI's size limit (`<= 2 MB`), and `## Title` / `## Version` / `## DependsOn` match the ESOUI listing.
  7. **Minion Compatibility Audit:** Confirm the release archive (`tests/scripts/build-release.sh`) extracts to a single top-level `ReturnToHouse/` directory containing `ReturnToHouse/ReturnToHouse.txt`, keeps `## Version` and `## AddOnVersion` aligned, matches `## SavedVariables: ReturnToHouseSavedVars` with `ZO_SavedVars:NewAccountWide`, uses lowercase `esoui/art/...` paths, and excludes `.git/`, `.github/`, `docs/`, `tests/`, `ESOUI.bbcode`, `.DS_Store`, and `__MACOSX`.
- **Release UAT Checklist (`.github/ISSUE_TEMPLATE/release-uat.md`):**
  - Keep the UAT checklist organized by in-game location/session flow (Overland → Capturing Houses → Editor & Keybindings → Travel & Autohide Matrix → Settings & Persistence) using the concrete **Reference Houses, Zones & Keybindings** table, and always verify slash commands with **`LibSlashCommander` disabled** (since it is an optional dependency).
- **Live Debug Window (`ReturnToHouseDiagnostics.lua`):**
  - `/rth debug` (quiet aliases `/rth diagnostics`, `/rth diag`) opens the selectable multi-line **RtH Debug** `EditBox` window (`--- Live Debug Log ---`) for `Ctrl+C` bug reports; `/rth help` (quiet aliases `/rth info`, `/rth ?`) prints the command reference.
  - `RTH.DiagLog(...)` is a zero-overhead no-op while **RtH Debug** is hidden. Log new user-initiated actions and state transitions upfront so bug reports capture full context.
- **Code Organization (`ARCHITECTURE.md`):**
  - Keep modules single-responsibility and under ~250 lines (`Record` = single entry, `List` = collection + ESO metadata, `SavedVars` = schema/migration/clamping, `UI` = shared pools/layout/tooltips/windows, `Hotkeys` = slots + keybinds, `Settings` = LibAddonMenu-2.0 panel).
- **Collaboration, Pass Sizing & Regression Prevention:**
  - **Split work into small, single-theme passes (typically 2–4 files max per pass)** rather than bundling refactors, file renames, XML edits, and feature changes together. Large multi-file regenerations increase the risk of subtle variable/template drift or accidental regressions in untouched functions.
  - **Separate structural moves from behavior changes:** Keep file renames, function moves, and documentation/fixture updates in their own isolated passes so every diff is small and easy to review.
  - **Use exact-match Python patch scripts + `git diff`** for targeted multi-file updates rather than regenerating full files from memory.
  - **Markdown formatting in chat:** When sharing Markdown files containing nested fences or checklists, wrap outer fences in 4 backticks (````text).

---

## 5. Active Release Execution (`v1.0.0` — Pass 14)
- **Pass 14A — End-to-End `v1.0.0-rc2` UAT Run:** Deploy `tests/work/ReturnToHouse-1.0.0.zip` cleanly into `AddOns/` with a fresh `SavedVariables` baseline and complete `.github/ISSUE_TEMPLATE/release-uat.md` (**Phases A–E** + **Edge-Case Matrix**).
- **Pass 14B — ZOS PTS Verification:** Review upcoming ZOS PTS patch notes and test `ReturnToHouse` on PTS (verifying dual `## APIVersion` tags in `ReturnToHouse.txt` if applicable).
- **Pass 14C — Final Release Screenshots:** Capture populated HUD and Editor screenshots, `docs/images/rth-hud-house-tooltip.png`, and a single combined scrolling capture of the Settings panel (`rth-settings.png` / `.pdf`).
- **Pass 14D — Packaging, Minion Smoke Test & `v1.0.0` Launch:** Commit and tag `v1.0.0`, rebuild `ReturnToHouse-1.0.0.zip` via `./tests/scripts/build-release.sh`, smoke-test installation via **Minion**, and publish on **GitHub Releases** and **ESOUI** (`ESOUI.bbcode`).

---

## 6. Planned Future Enhancements & Post-Release Cleanup (`v1.0.1` / `v1.1.0+`)
### Features (`v1.1.0+`)
- **Pre-Jump Zone & Event Access Detection:** Check zone DLC collectible unlock (`GetZoneCollectibleId` / `IsCollectibleUnlocked`) and event-gated exterior access (e.g., Night's Den) before calling `RequestJumpToHouse(..., true)` so RtH can display a clear `[RTH]` chat message instead of ESO's Crown Store upsell prompt or generic error alert.
- **Capture House from Chat Link:** Allow adding a house directly from an ESO chat housing link (e.g., `/rth add |H1:housing:71:@aurahna|h|h` and/or a right-click context menu option `"Add to Return to House"` on chat house links) without needing to zone into the house first.

### Code Hygiene (`v1.0.1` / `v1.1.0`)
- **Internal Naming Alignment (`Hotkey` / `Diagnostics` / `Config` → `Binding` / `Debug` / `Settings`):** Align internal function and file names (`ReturnToHouseDiagnostics.*`, `ReturnToHouseHotkeys.lua`, `RTH.OpenConfig`, `RTH.ToggleDiagnosticsWindow`) if desired—while keeping existing `SavedVariables` keys (`showHotkeyLabels`, `hotkeySlot`) unchanged (or migrating them cleanly via `MigrateSavedVars`) to preserve player data.
- **Consolidate HUD Width Constants into `layout` (`ReturnToHouseHUD.lua` & `ReturnToHouseHUD.xml`):** Move local constants (`SCROLLBAR_GUTTER`, `ROW_BASE_PAD`, `shareBtn` width, `JumpIn`/`JumpOut` combined width) into `ReturnToHouseHUD.xml`'s `self.layout` table and `ReturnToHouseUI.lua`'s fallback layout.
- **Deduplicate Collectible Unlock Check (`ReturnToHouseRecord.lua` & `ReturnToHouseList.lua`):** Extract a shared `RTH.IsHouseUnlocked(houseId)` helper in `ReturnToHouseList.lua` so `RTH.IsOwnHouse` and `ResolveCurrentHouseMetadata` share one `IsCollectibleUnlocked` check.

### Architecture & Refactoring (`v1.1.0+`)
- **Localization String Table (`lang/en.lua`):** Extract inline UI labels, tooltips, chat messages, and Settings descriptions into `lang/en.lua` using `ZO_CreateStringId` / `GetString` (loaded first in `ReturnToHouse.txt`) so community translations can be added without modifying core logic.
- **Centralized Mutation Dispatch (`RTH.NotifyDataChanged`):** Route house-list mutations (`AddCurrentHouse`, `RemoveHouseAt`, `SwapHouseEntries`, `CommitEditRow`, `CycleEntryHotkeySlot`) through a single `RTH.NotifyDataChanged(reason)` helper to synchronize HUD, Editor, Debug snapshot, and logs consistently.
- **Data-Driven Window Registry (`ReturnToHouseUI.lua`):** Consolidate window position restoration, screen-bounds clamping, drag-stop persistence, and `Recall Windows` resets into a parameterized window registry (`{ frame, leftKey, topKey }`) inside `ReturnToHouseUI.lua` instead of separate per-window handlers in `ReturnToHouse.lua`.
- **Module Consolidation Candidates (21 files → ~18 files):**
  - Merge `ReturnToHouseRecord.lua` + `ReturnToHouseList.lua` into a single `ReturnToHouseHouses.lua` domain module (~280 lines combined).
  - Merge `ReturnToHouseEditRow.lua` into `ReturnToHouseEdit.lua` so Editor row pooling and list lifecycle live together like `ReturnToHouseHUD.lua`.
  - Fold `ReturnToHouseUtils.lua` (~75 lines) into `ReturnToHouseUI.lua`.

