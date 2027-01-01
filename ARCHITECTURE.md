# Return to House — Architecture

Return to House (RtH) is a modular Elder Scrolls Online Lua/XML add-on organized into **21 files** (`ReturnToHouse.txt`, 14 Lua modules, 5 XML layout files, and `Bindings.xml`).

## Module Layout

### Core & Persistence
- `ReturnToHouse.lua` — Add-on lifecycle, SavedVariables initialization, visibility/autohide rules, scene fragment integration, and no-op `DiagLog` fallback.
- `ReturnToHouseSavedVars.lua` — Default schema, `schemaVersion` migrations, entry normalization, hotkey deduplication, and screen-bounds clamping.

### Shared UI & Domain Data
- `ReturnToHouseUI.lua` — Shared layout resolution (`GetLayout`), cross-window refresh (`RefreshAllWindows`), tooltips (`AttachTooltip`, `InitializeHeaderTooltips`), `ZO_ControlPool` helpers, dynamic sizing, frame styling, and standalone window helpers.
- `ReturnToHouseRecord.lua` — Single-house record logic: arrival modes, ownership/preview checks (including live unlock sync), icons, labels, tooltips, and chat link sharing (`ShareHouseLink`).
- `ReturnToHouseList.lua` — Collection operations (`GetVisibleHudHouses`, `FindHouseEntry`, `AddCurrentHouse`, `RemoveHouseAt`, `SwapHouseEntries`, `FindHouseByQuery`) and ESO collectible/zone metadata resolution.
- `ReturnToHouseHotkeys.lua` — Keybinding slot allocation, key-binding text lookup, static `SI_BINDING_NAME_*` registration, and XML keybind entry points.
- `ReturnToHouseTeleport.lua` — PvP/location guards, arrival-mode resolution, and `RequestJumpToHouse` / `JumpToSpecificHouse` dispatch.
- `ReturnToHouseDiagnostics.lua` — **RtH Debug** snapshot builder (add-on/API/library versions, zone/house state, appearance), live debug log, and copy/clear controls.

### Windows, Commands & Settings
- `ReturnToHouseHUD.lua` — HUD pooling, dynamic row binding (`btn.rowIndex`), appearance updates, and drag persistence.
- `ReturnToHouseEdit.lua` — Editor window lifecycle, column headers, commit/discard flow, and delete confirmation dialog.
- `ReturnToHouseEditRow.lua` — Editor row initialization, inline nickname editing, slot cycling, reordering, and dynamic row binding (`row.rowIndex`).
- `ReturnToHouseSlashCmds.lua` — `/rth` command routing and `LibSlashCommander` prefix autocomplete provider.
- `ReturnToHouseSettings.lua` — `LibAddonMenu-2.0` settings panel and **Reporting Bugs** trigger.

### XML & Bindings
- `ReturnToHouseTemplates.xml` — Shared virtual window chrome and header/footer/label templates.
- `ReturnToHouseHUD.xml` — HUD top-level layout and layout constants.
- `ReturnToHouseEdit.xml` — Editor top-level layout, headers, and layout constants.
- `ReturnToHouseRows.xml` — Virtual row templates for the HUD and Editor.
- `ReturnToHouseDiagnostics.xml` — **RtH Debug** window layout.
- `Bindings.xml` — ESO keybinding category and action definitions.

## Data Flow & Synchronization
- **Single Source of Truth:** `RTH.sv.houses` drives the HUD, Editor, and `LibSlashCommander` prefix autocomplete; collectible icons and ownership resolve live in memory (with session caching for static collectible metadata and zone names).
- **Pool Safety:** `RefreshHUDButton` and `RefreshEditRow` assign `rowIndex` on every refresh so `ZO_ControlPool` reuse never desyncs click handlers.
- **Debug Logging:** `DiagLog` is a zero-overhead no-op when **RtH Debug** is closed; opening or mutating state refreshes the snapshot on demand.

