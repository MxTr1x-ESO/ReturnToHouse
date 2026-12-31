---
name: Release UAT Checklist
about: Streamlined end-to-end UAT checklist for a Return to House release
title: "UAT: v"
labels: testing
---

## Build Info
- **Version:** v1.0.0
- **ESO APIVersion:** 101051
- **SavedVariables Reset Tested:** Yes / No

## Pre-Test Setup (Fresh SavedVariables Baseline)
1. Back up your existing `~/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua` into `tests/work/ReturnToHouse.backup.lua` (which is gitignored).
2. With ESO closed, delete `~/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua` so the game starts with a clean first-time state.

## 1. First-Time Load, Slash Commands & Diagnostics (Overland)
- [ ] **Clean First-Time Launch & SavedVariables Diff:** Launch ESO cleanly with zero Lua errors, run `/reloadui` to flush `SavedVariables` to disk, then sanitize and compare against the baseline fixture:
  ```bash
  ./tests/scripts/sanitize-sv.sh "\$HOME/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua" tests/work/first-load.lua
  diff -u tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua tests/work/first-load.lua
  ```
  - [ ] **RtH** HUD appears centered with `"Enter a house and click + above."`, default opacity (`85%`), scale (`100%`), and matching green `+`, Pencil, Gear, and `X` icons (compare against `docs/images/rth-hud-first-load.png`)
  - [ ] **RtH Editor** does not auto-open on launch
  - [ ] `diff -u` shows zero unexpected schema differences (only `left`/`top` coordinates if screen resolution changed)
- [ ] **Slash Commands & Diagnostics Window:** Run `/rth help` and `/rth diagnostics` (plus `/rth info` alias):
  - [ ] All commands print cleanly in chat with `[RTH]` prefix
  - [ ] Diagnostics window matches `docs/images/rth-diagnostics-empty.png` with system, API, server, and library versions (`LibAddonMenu-2.0`, `LibSlashCommander`)
  - [ ] **Select All** highlights text for `Ctrl+C`, **Refresh** updates snapshot, and **Clear Log** clears event lines
- [ ] **Overland Guard:** Click `+` (or run `/rth add`) outside a player house:
  - [ ] Red `[RTH]` warning prints in chat and logs to Diagnostics

## 2. Capturing Houses, Teleporting & Chat Integration
- [ ] **Add Owned House & Duplicate Guard:** Enter one of your own homes and click `+` (or `/rth add`) twice:
  - [ ] First click saves the house with its collectible icon, `[Key]` column, and **Share** icon, resizes the HUD, and logs to Diagnostics
  - [ ] Second click prints an amber duplicate warning without adding a second row
- [ ] **Capture Other Player & Unowned Preview Houses:** Visit another player's home and preview an unowned house, clicking `+` in each:
  - [ ] Other player's house saves as `House Name (@OwnerName)` with Owner = `@OwnerName`
  - [ ] Preview house saves as `<House Name> (Preview)` with Owner = `Preview`, **Arrival** button hidden, and row click entering a preview
- [ ] **Live Ownership Promotion:** With an owned house set to `isOwned = false` in SavedVariables, run `/reloadui`:
  - [ ] House promotes automatically to Owner = `You` with **Arrival** button enabled
- [ ] **Slash Teleport & Autocomplete:** Test `/rth ` autocomplete and `/rth zzz` in chat:
  - [ ] With **LibSlashCommander** active, `/rth ` matches `docs/images/rth-slash-autocomplete.png` (only `add`, `editor`, `config`, `diagnostics`, `help` until 1+ characters are typed, and `Tab` autocompletes cleanly without re-sorting)
  - [ ] `/rth zzz` prints a red `[RTH]` error in chat
  - [ ] Briefly disabling **LibSlashCommander** + `/reloadui` keeps `/rth`, `/rth <nickname>`, `/rth editor`, and `/rth help` working
- [ ] **Chat Link Share & Tooltips:** Click the **Share** icon on a HUD/Editor row and hover across UI controls:
  - [ ] Clicking **Share** inserts `[House Name]` into chat input without auto-sending
  - [ ] Hovering HUD rows, header icons, and Editor controls shows nickname, official house name, hotkey info, and respects **Tooltip Delay (seconds)**

## 3. RtH Editor Window
- [ ] **Open Editor & Verify Layout:** From normal reticle mode, run `/rth editor` (and `/rth edit`):
  - [ ] Mouse cursor mode (`hudui`) activates automatically without pressing `.`
  - [ ] All 9 headers (**NICKNAME**, **HOUSE NAME**, **ZONE**, **OWNER**, **ARRIVAL**, **HUD**, **SLOT**, **HOTKEY**, **LINK**) align cleanly (compare against `docs/images/rth-editor-first-load.png`)
- [ ] **Inline Rename & Cross-System Sync:** Rename a house to `Zzzz` in the Editor and press `Enter` (also test a 60-character name and `Esc` cancel):
  - [ ] Shows `Zzzz` in the **RtH Editor** Nickname field (and `Esc` reverts unsaved edits)
  - [ ] Updates immediately to `Zzzz` in the **RtH HUD**
  - [ ] Logs `Nickname updated: ... -> Zzzz` in **RtH Diagnostics**
  - [ ] Teleports directly via `/rth zzzz` (and autocompletes via `/rth z` + `Tab`)
  - [ ] Reopening Editor with a 60-character nickname widens the column cleanly with zero overlap and starts at cursor `0` (and hovering an ellipsized label `SetWidth(55)` shows the full tooltip)
- [ ] **Auto-Close on Movement or Zone Change:** With an unsaved edit typed in the Editor, walk your character (and test zoning/teleporting):
  - [ ] Editor commits changes and closes automatically on movement and on zone transition
- [ ] **Arrival Modes (`In` / `Out` / `Both`):** Cycle **Arrival** on an owned house and test each mode from the HUD:
  - [ ] `In` teleports inside; `Out` teleports outside (and triggers ESO's native `"You can't do that now."` alert at Night's Den outside the Night Market event)
  - [ ] `Both` widens the HUD row and displays inline **`In`** and **`Out`** buttons while clicking the house name jumps inside
- [ ] **HUD Visibility, Reordering & Delete:** Toggle **HUD** (`Show`/`Hide`), reorder rows (`▲`/`▼`), and delete a row (`X`):
  - [ ] Hiding all houses displays `"All houses are hidden from the HUD."` on the HUD while keeping rows in the Editor
  - [ ] Reordering rows updates boundary arrows, leaves zero ghost/overlapping row text, and keeps HUD row clicks jumping to the exact matching house
  - [ ] Clicking `X` cancels on **No** and deletes cleanly on **Yes**/`E` without window flicker

## 4. Controls & Hotkey Slots
- [ ] **Assign Hotkey Slots in Editor:** Cycle **`SLOT`** on two houses to assign **Slot 1** and **Slot 2**:
  - [ ] Cycling skips taken slots without stealing and shows `[unset]` in both Editor and HUD when unbound in Controls (blank `""` when `—`)
  - [ ] Slot assignments persist when rows are reordered (`▲`/`▼`)
- [ ] **Bind Keys & Test Execution:** Open **Controls → Keybindings → Return to House** and bind keys to **Toggle Return to House Window**, **Toggle Return to House Editor**, **Add Current House**, **Hotkey Slot 1**, and **Hotkey Slot 2**:
  - [ ] Controls menu labels update live with house nicknames (`Hotkey Slot 1: <Nickname>`)
  - [ ] `[Key]` badges appear in HUD/Editor, respect **Show Hotkeys in HUD**, and show full tooltip when truncated (`SetWidth(24)`)
  - [ ] Pressing Slot 1 and Slot 2 keys teleports directly to each assigned house

## 5. Settings, Autohide & Persistence
- [ ] **Settings Layout & Live Controls:** Open **Settings → Addons → Return to House** (compare against `docs/images/rth-settings-part1.png` and `docs/images/rth-settings-part2.png`):
  - [ ] Adjusting **Background Opacity**, **Button Opacity**, **Window Scale** (`75%–150%`), **Max Visible Houses** (`3–30`), and HUD column toggles updates HUD, Editor, and Diagnostics snapshot live
- [ ] **Autohide & PvP Guard:** Test HUD visibility inside a house, in combat, in Cyrodiil/Imperial City, in a Trial, and in a 4-player Dungeon:
  - [ ] HUD stays visible inside a player house and autohides in combat, PvP zones, Trials, and Dungeons (logging reason in Diagnostics)
  - [ ] Manual `/rth` toggle overrides autohide until the next combat or zone transition, and clicking a house inside a PvP zone blocks the jump with a red `[RTH]` message
- [ ] **Lock, Recall, Screen Clamp & Reload Persistence:** Test **Lock Windows**, **Recall Windows**, out-of-bounds coordinates (`sv.left = 99999; ReloadUI()`), `/reloadui`, and full client restart:
  - [ ] **Lock Windows** disables dragging across all 3 windows; **Recall Windows** unlocks and centers all 3 windows
  - [ ] Off-screen coordinates clamp back onto the visible screen on reload, and all houses/settings persist across `/reloadui` and client restarts

## 6. Cross-Character, Megaserver & Account Isolation
- [ ] **Shared vs. Isolated SavedVariables:** Test logging into a second character, switching megaservers (`NA` vs. `EU`), and logging into a second ESO account:
  - [ ] Second character on the same account/megaserver shares all saved houses, nicknames, order, arrival modes, hotkeys, and settings
  - [ ] Switching megaservers (`NA` vs. `EU`) or ESO accounts maintains completely independent profiles

