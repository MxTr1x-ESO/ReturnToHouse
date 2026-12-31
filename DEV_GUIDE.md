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
4. **Live collectible & ownership resolution:**
   - `RTH.GetEntryIcon(entry)` resolves live icons via `GetCollectibleIdForHouse` / `GetCollectibleInfo` (falling back to cached `entry.icon`).
   - `RTH.IsOwnHouse(entry)` checks live `IsCollectibleUnlocked(collectibleId)` so previewed houses bought later automatically promote to owned (`You`) with `Arrival` controls enabled.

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
- **Night's Den Exterior Teleport:**
  - Exterior jumps (`Out`) to Night's Den only succeed on the server while the Night Market event is active; outside the event, ESO triggers its native `"You can't do that now."` alert.

---

## 4. Diagnostics & Maintenance Conventions
- **Live Diagnostics (`ReturnToHouseDiagnostics.lua`):**
  - `/rth diagnostics` (alias `/rth info`) opens a selectable multi-line `EditBox` window for `Ctrl+C` bug reports.
  - `RTH.DiagLog(...)` is a zero-overhead no-op while the Diagnostics window is hidden. Log new user-initiated actions and state transitions upfront so bug reports capture full context.
- **Code Organization (`ARCHITECTURE.md`):**
  - Keep modules single-responsibility and under ~250 lines (`Record` = single entry, `List` = collection + ESO metadata, `SavedVars` = schema/migration/clamping, `UI` = shared pools/layout/tooltips/windows, `Hotkeys` = slots + keybinds).
- **Collaboration, Pass Sizing & Regression Prevention:**
  - **Split work into small, single-theme passes (typically 2–4 files max per pass)** rather than bundling refactors, file renames, XML edits, and feature changes together. Large multi-file regenerations increase the risk of subtle variable/template drift or accidental regressions in untouched functions.
  - **Separate structural moves from behavior changes:** Keep file renames, function moves, and documentation/fixture updates in their own isolated passes so every diff is small and easy to review.
  - **Prefer targeted diffs over full-file rewrites** when modifying existing files, copying untouched functions verbatim.
  - **Markdown formatting in chat:** When sharing Markdown files containing nested fences or checklists, wrap outer fences in 4 backticks (````text).

---

## 5. Planned Future Enhancements (`v1.1.0+`)
- **Capture House from Chat Link:** Allow adding a house directly from an ESO chat housing link (e.g., `/rth add |H1:housing:71:@aurahna|h|h` and/or a right-click context menu option `"Add to Return to House"` on chat house links) without needing to zone into the house first.
- **Reporting Bugs Section in Settings (`ReturnToHouseConfig.lua`):** Add a compact **Reporting Bugs** section in the LibAddonMenu-2.0 Settings panel with brief instructions (capturing Lua stack traces and diagnostic logs) alongside an **`Open Diagnostics`** button (`RTH.OpenDiagnosticsWindow()`).

