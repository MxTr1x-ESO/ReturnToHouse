cat << 'EOF' > .github/ISSUE_TEMPLATE/release-uat.md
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

## 1. First-Time Load, Slash Commands & Debug Window (Overland)
- [ ] **Clean First-Time Launch & SavedVariables Diff:** Launch ESO cleanly with zero Lua errors, run `/reloadui` to flush `SavedVariables` to disk, then sanitize and compare against the baseline fixture:
  ```bash
  ./tests/scripts/sanitize-sv.sh "$HOME/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua" tests/work/first-load.lua
  diff -u tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua tests/work/first-load.lua
  ```
  - [ ] **RtH** HUD appears centered with `"Enter a house and click + above."`, default opacity (`85%`), scale (`100%`), and matching green `+`, Pencil, Gear, and `X` icons
  - [ ] **RtH Editor** and **RtH Debug** do not auto-open on launch
  - [ ] `diff -u` shows zero unexpected schema differences (only `hudLeft`/`hudTop` coordinates if screen resolution changed)
  <details><summary>Preview: rth-hud-first-load.png</summary>

  ![rth-hud-first-load.png](https://github.com)

  </details>
- [ ] **Slash Commands & RtH Debug Window:** Run `/rth help` (and quiet aliases `/rth info`, `/rth ?`) and `/rth debug` (and quiet aliases `/rth diagnostics`, `/rth diag`):
  - [ ] All commands print cleanly in chat with `[RTH]` prefix, listing `/rth`, `/rth <nickname>`, `/rth add`, `/rth editor`, `/rth settings`, `/rth debug`, and `/rth help`
  - [ ] **RtH Debug** window opens with system, API, server, and library versions (`LibAddonMenu-2.0`, `LibSlashCommander`) above `--- Live Debug Log ---`
  - [ ] **Select All** highlights all debug output for `Ctrl+C`, **Refresh** updates the debug snapshot, and **Clear Log** clears event lines
  <details><summary>Preview: rth-diagnostics-empty.png</summary>

  ![rth-diagnostics-empty.png](https://github.com)

  </details>
- [ ] **Overland Guard:** Click `+` (or run `/rth add`) outside a player house:
  - [ ] Red `[RTH]` warning prints in chat and logs to **RtH Debug**
- [ ] **HUD-Only Toggle Behavior:** With **RtH HUD**, **RtH Editor**, and **RtH Debug** all open, run `/rth` to hide the HUD:
  - [ ] Only the **RtH HUD** hides; **RtH Editor** and **RtH Debug** remain open independently

## 2. Capturing Houses, Teleporting & Chat Integration
- [ ] **Add Owned House & Duplicate Guard:** Enter one of your own homes and click `+` (or `/rth add`) twice:
  - [ ] First click saves the house with its collectible icon and **Link in Chat** icon, resizes the HUD cleanly without clipping the right-edge icon under the scrollbar gutter, and logs to **RtH Debug**
  - [ ] Second click prints an amber duplicate warning without adding a second row
- [ ] **Capture Other Player & Unowned Preview Houses:** Visit another player's home and preview an unowned house, clicking `+` in each:
  - [ ] Other player's house saves as `House Name (@OwnerName)` with Owner = `@OwnerName`
  - [ ] Preview house saves as `<House Name> (Preview)` with Owner = `Preview`, **Arrival** button hidden, and row click entering a preview
- [ ] **Memory-Only Ownership & Icon Schema:** Run `/reloadui` and inspect `SavedVariables/ReturnToHouse.lua`:
  - [ ] Saved house records contain only `houseId`, `houseName`, `nickname`, `ownerName`, `showInHud`, `arrivalMode`, and `hotkeySlot` (no persisted `icon` or `isOwned` fields), while icons and ownership resolve live in-game
- [ ] **Slash Teleport & Autocomplete:** Test `/rth ` autocomplete and `/rth zzz` in chat:
  - [ ] With **LibSlashCommander** active, `/rth ` lists only `add`, `editor`, `settings`, `debug`, `help` until 1+ characters are typed, and `Tab` autocompletes cleanly without re-sorting
  - [ ] `/rth zzz` prints a red `[RTH]` error in chat
  - [ ] Briefly disabling **LibSlashCommander** + `/reloadui` keeps `/rth`, `/rth <nickname>`, `/rth editor`, `/rth settings`, `/rth debug`, and `/rth help` working
  <details><summary>Preview: rth-slash-autocomplete.png</summary>

  ![rth-slash-autocomplete.png](https://github.com)

  </details>
- [ ] **Link in Chat & Tooltips:** Click the **Link in Chat** icon on a HUD/Editor row and hover across UI controls:
  - [ ] Clicking **Link in Chat** inserts `[House Name]` into chat input without auto-sending
  - [ ] Hovering HUD rows, header icons, and Editor controls shows nickname, official house name, zone, arrival/ownership, `Binding: Slot <N> [<Key>]` info, and respects **Tooltip Delay (seconds)**

## 3. RtH Editor Window
- [ ] **Open Editor & Verify Layout:** From normal reticle mode, run `/rth editor` (and `/rth edit`):
  - [ ] Mouse cursor mode (`hudui`) activates automatically without pressing `.`
  - [ ] All 9 headers (**NICKNAME**, **HOUSE NAME**, **ZONE**, **OWNER**, **ARRIVAL**, **HUD**, **SLOT**, **BINDING**, **LINK**) align cleanly
  <details><summary>Preview: rth-editor-first-load.png</summary>

  ![rth-editor-first-load.png](https://github.com)

  </details>
- [ ] **Inline Rename & Cross-System Sync:** Rename a house to `Zzzz` in the Editor and press `Enter` (also test a 60-character name and `Esc` cancel):
  - [ ] Shows `Zzzz` in the **RtH Editor** Nickname field (and `Esc` reverts unsaved edits)
  - [ ] Updates immediately to `Zzzz` in the **RtH HUD** and widens the HUD cleanly to fit long nicknames
  - [ ] Logs `Nickname updated: ... -> Zzzz` in **RtH Debug**
  - [ ] Teleports directly via `/rth zzzz` (and autocompletes via `/rth z` + `Tab`)
  - [ ] Reopening Editor with a 60-character nickname widens the column cleanly with zero overlap and starts at cursor `0`
- [ ] **Auto-Close on Movement or Zone Change:** With an unsaved edit typed in the Editor, walk your character (test both in UI cursor mode AND after opening `/rth editor` from Controls and pressing `Esc` back to reticle mode) and test zoning/teleporting:
  - [ ] Editor commits changes and closes automatically on movement in both cursor and reticle modes, as well as on zone transition
- [ ] **Arrival Modes (`In` / `Out` / `Both`):** Cycle **Arrival** on an owned house and test each mode from the HUD:
  - [ ] Editor **Arrival** button displays `In`, `Out`, and `Both` cleanly without overlapping text
  - [ ] `In` teleports inside; `Out` teleports outside (note: requires overland zone access; triggers ESO's native `"You can't do that now."` alert at Night's Den outside the Night Market event)
  - [ ] `Both` widens the HUD row and displays inline **`In`** and **`Out`** buttons (with `Travel Inside` / `Travel Outside` tooltips) while clicking the house name travels inside
- [ ] **HUD Visibility, Reordering & Delete:** Toggle **HUD** (`Shown`/`Hidden`), reorder rows (`▲`/`▼`), and delete a row (`X`):
  - [ ] Editor **HUD** button toggles **`Shown`** / **`Hidden`** with tooltips `"HUD Visibility: Shown (click to hide this house in HUD)"` / `"HUD Visibility: Hidden (click to show this house in HUD)"`
  - [ ] Hiding all houses displays `"All houses are hidden from the HUD."` on the HUD while keeping rows in the Editor
  - [ ] Reordering rows updates boundary arrows, leaves zero ghost/overlapping row text in HUD or Editor, and keeps HUD row clicks traveling to the exact matching house
  - [ ] Clicking `X` cancels on **No** and deletes cleanly on **Yes**/`E` without window flicker

## 4. Controls & Keybinding Slots
- [ ] **Assign Binding Slots in Editor:** Cycle **`SLOT`** on two houses to assign **Slot 1** and **Slot 2**:
  - [ ] Cycling skips taken slots without stealing and shows `[unset]` in both Editor and HUD when unbound in Controls (blank `""` when `—`)
  - [ ] Slot assignments persist when rows are reordered (`▲`/`▼`)
- [ ] **Bind Keys & Test Execution:** Open **Controls → Keybindings → Return to House** and bind keys to **Toggle Return to House HUD**, **Toggle Return to House Editor**, **Add Current House**, **House in Slot 1**, and **House in Slot 2**:
  - [ ] `[Key]` badges appear in HUD/Editor, dynamically widen the HUD to fit longer key names, align all HUD house nicknames vertically across bound and unbound rows, and respect **Show Keybindings in HUD**
  - [ ] Pressing **House in Slot 1** and **House in Slot 2** keys teleports directly to each assigned house

## 5. Settings, Autohide & Persistence
- [ ] **Settings Layout, Live Controls & Reporting Bugs:** Open **Settings → Addons → Return to House** (or run `/rth settings` / `/rth config`):
  - [ ] Quick-action buttons (**`Open HUD`**, **`Open Editor`**, **`Lock Windows`** / **`Unlock Windows`**, **`Recall Windows`**), sliders (**Background Opacity**, **Button Opacity**, **Window Scale** `75%–150%`, **Max Visible Houses** `3–30`), and toggles (**Show House Icons**, **Show Share Button**, **Show Keybindings in HUD**, **Autohide in PvP Zones**, etc.) update HUD, Editor, and Debug snapshot live
  - [ ] **Reporting Bugs** section appears at the bottom with instructions and an **`Open Debug`** button that opens **RtH Debug**
  <details><summary>Preview: rth-settings-part1.png & rth-settings-part2.png</summary>

  ![rth-settings-part1.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-settings-part1.png?raw=true)
  ![rth-settings-part2.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-settings-part2.png?raw=true)

  </details>
- [ ] **Autohide & PvP Guard:** Test HUD visibility inside a house, in combat, in Cyrodiil/Imperial City, in a Trial, and in a 4-player Dungeon:
  - [ ] HUD stays visible inside a player house and autohides in combat, PvP zones, Trials, and Dungeons (logging reason in **RtH Debug**)
  - [ ] Manual `/rth` toggle overrides autohide until the next combat or zone transition, and clicking a house inside a PvP zone blocks the jump with a red `[RTH]` message
- [ ] **Lock, Recall, Screen Clamp & Window Position Persistence:** Test **Lock Windows**, **Recall Windows**, dragging all 3 windows, out-of-bounds coordinates (`hudLeft = 99999; ReloadUI()`), `/reloadui`, and full client restart:
  - [ ] **Lock Windows** disables dragging across all 3 windows; **Recall Windows** unlocks and centers all 3 windows (`hudLeft`/`hudTop`, `editorLeft`/`editorTop`, `debugLeft`/`debugTop`)
  - [ ] Saved positions for **RtH HUD**, **RtH Editor**, and **RtH Debug** persist across `/reloadui` and full client restarts, and off-screen coordinates clamp back onto the visible screen on reload

## 6. Cross-Character, Megaserver & Account Isolation
- [ ] **Shared vs. Isolated SavedVariables:** Test logging into a second character, switching megaservers (`NA` vs. `EU`), and logging into a second ESO account:
  - [ ] Second character on the same account/megaserver shares all saved houses, nicknames, order, arrival modes, keybindings, and settings
  - [ ] Switching megaservers (`NA` vs. `EU`) or ESO accounts maintains completely independent profiles

