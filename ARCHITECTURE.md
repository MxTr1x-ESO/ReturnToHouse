# Return to House — Architecture

Return to House (RtH) is a modular Elder Scrolls Online Lua/XML add-on organized into **21 files** (13 Lua modules, 5 XML layout files, and `Bindings.xml`).

## Module Layout

### Core & Persistence
- `ReturnToHouse.lua` — Add-on lifecycle, SavedVariables initialization, visibility/autohide rules, scene fragment integration, and no-op `DiagLog` fallback.
- `ReturnToHouseSavedVars.lua` — Default schema, `schemaVersion` migrations, entry normalization, hotkey deduplication, and screen-bounds clamping.

### Shared UI & Domain Data
- `ReturnToHouseUI.lua` — Shared layout resolution (`GetLayout`), cross-window refresh (`RefreshAllWindows`), tooltips (`AttachTooltip`, `InitializeHeaderTooltips`), `ZO_ControlPool` helpers, dynamic sizing, frame styling, and standalone window helpers.
- `ReturnToHouseRecord.lua` — Single-house record logic: arrival modes, ownership/preview checks (including live unlock sync), icons, labels, tooltips, and chat link sharing (`ShareHouseLink`).
- `ReturnToHouseList.lua` — Collection operations (`GetVisibleHudHouses`, `FindHouseEntry`, `AddCurrentHouse`, `RemoveHouseAt`, `SwapHouseEntries`, `FindHouseByQuery`) and ESO collectible/zone metadata resolution.
- `ReturnToHouseHotkeys.lua` — Hotkey slot allocation, key-binding text lookup, `SI_BINDING_NAME_*` registration & label sync, and XML keybind entry points.
- `ReturnToHouseTeleport.lua` — PvP/location guards, arrival-mode resolution, and `RequestJumpToHouse` / `JumpToSpecificHouse` dispatch.
- `ReturnToHouseDiagnostics.lua` — Snapshot builder (add-on/API/library versions, zone/house state, appearance), live event log, and copy/clear controls.

### Windows, Commands & Config
- `ReturnToHouseHUD.lua` — HUD pooling, dynamic row binding (`btn.rowIndex`), appearance updates, and drag persistence.
- `ReturnToHouseEdit.lua` — Editor window lifecycle, column headers, commit/discard flow, and delete confirmation dialog.
- `ReturnToHouseEditRow.lua` — Editor row initialization, inline nickname editing, slot cycling, reordering, and dynamic row binding (`row.rowIndex`).
- `ReturnToHouseSlashCmds.lua` — `/rth` command routing and `LibSlashCommander` dynamic autocomplete provider.
- `ReturnToHouseConfig.lua` — `LibAddonMenu-2.0` settings panel.

### XML & Bindings
- `ReturnToHouseTemplates.xml` — Shared virtual window chrome and header/footer/label templates.
- `ReturnToHouseHUD.xml` — HUD top-level layout and layout constants.
- `ReturnToHouseEdit.xml` — Editor top-level layout, headers, and layout constants.
- `ReturnToHouseRows.xml` — Virtual row templates for the HUD and Editor.
- `ReturnToHouseDiagnostics.xml` — Diagnostics window layout.
- `Bindings.xml` — ESO keybinding category and action definitions.

## Data Flow & Synchronization
- **Single Source of Truth:** `RTH.sv.houses` drives the HUD, Editor, `LibSlashCommander` autocomplete, and `Controls -> Keybindings` labels.
- **Pool Safety:** `RefreshHUDButton` and `RefreshEditRow` assign `rowIndex` on every refresh so `ZO_ControlPool` reuse never desyncs click handlers.
- **Diagnostics:** `DiagLog` is a no-op when the Diagnostics window is closed; opening or mutating state refreshes the snapshot on demand.

