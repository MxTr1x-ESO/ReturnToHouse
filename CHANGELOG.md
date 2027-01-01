# Changelog

All notable changes to **Return to House (RtH)** are documented in this file.

## - 2026
### Added
- **Quick-Travel HUD (`ReturnToHouseHUD`):** Compact, draggable, resizable window listing saved houses with collectible icons, keybinding badges, **Link in Chat** icons, and inline **`In` / `Out`** arrival buttons.
- **Standalone House Editor (`ReturnToHouseEdit`):** Dedicated management table to capture houses (`+`), edit custom nicknames (up to 60 characters), view official house names, zones, and owners (`You`, `@OwnerName`, or `Preview`), cycle arrival modes (`In` / `Out` / `Both`), toggle HUD visibility (`Shown` / `Hidden`), assign keybinding slots (`1`–`10`), share chat links, reorder rows, and delete entries with confirmation.
- **Slash Commands & Prefix Autocomplete (`/rth`, `/returntohouse`):** Instant teleport by nickname or house name (`/rth <nickname>`), plus `add`, `editor`, `settings`, `debug`, and `help` subcommands with optional **LibSlashCommander** prefix autocomplete.
- **Controls Keybindings (`Bindings.xml`):** Global bindings for **Toggle Return to House HUD**, **Toggle Return to House Editor**, **Add Current House**, and **House in Slot 1** through **House in Slot 10**.
- **Smart Autohide & PvP Guard:** Configurable autohide rules for Combat, PvP zones, 12-player Trials, and 4-player Dungeons & Arenas (excluding player houses), with manual override via `/rth` and fast-travel blocking inside PvP zones.
- **Settings Panel (`LibAddonMenu-2.0`):** Controls for quick window actions (**Open HUD**, **Open Editor**, **Lock / Unlock Windows**, **Recall Windows**), background/button opacity, window scale (`75%`–`150%`), max visible HUD/Editor rows, tooltip delay, HUD element toggles, autohide toggles, usage notes, and a **Reporting Bugs** section with **Open Debug**.
- **Live Debug Window (`/rth debug`):** Copy-pasteable environment snapshot and live timestamped event log with **Select All**, **Refresh**, and **Clear Log** actions.
- **Account-Wide Megaserver Persistence:** Non-destructive `SavedVariables` schema (`ReturnToHouseSavedVars`) shared across characters on the same account and megaserver, with memory-only collectible icon and ownership resolution and saved screen-clamped window coordinates.
