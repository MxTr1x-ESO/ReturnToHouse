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

## Pre-Test Setup (Release Package & Fresh SavedVariables Baseline)
1. Build the release archive from your repository root:
   ```bash
   ./tests/scripts/build-release.sh
   ```
2. With ESO closed, replace your installed add-on folder directly from the built `.zip` (verifying the exact release package) and reset `SavedVariables`:
   ```bash
   cp "$HOME/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua" tests/work/ReturnToHouse.backup.lua 2>/dev/null || true
   rm -f "$HOME/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua"
   rm -rf "$HOME/Documents/Elder Scrolls Online/live/AddOns/ReturnToHouse"
   unzip -q tests/work/ReturnToHouse-1.0.0.zip -d "$HOME/Documents/Elder Scrolls Online/live/AddOns/"
   ```

## Reference Houses, Zones & Keybindings Used in This Plan
> The following houses, zones, nicknames, and keybindings are used in this test plan for the reasons noted below. If your account does not have access to one of these specific examples, substitute an equivalent house or zone in the same category.
> - **Global Keybindings (Controls → Keybindings → Return to House):** **Toggle Return to House HUD** = `Shift+R` | **Toggle Return to House Editor** = `Shift+E`

| House or Zone | Test Nickname | Keybinding | Category & Why It Is Used |
| :--- | :--- | :--- | :--- |
| **Snugpod** (Grahtwood) | *(blank — stays `Snugpod`)* | **`Shift+S`** *(Slot 1)* | Owned house in an owned base-game zone; tests standard capture (`You`), collectible icon, `In`/`Out`/`Both` arrival, and `/rth sn` prefix order vs. **Snow Globe**. |
| **Wildgrown Chapel of Julianos** | `123456789012345678901234567890123456789012345678901234567890` *(60 chars)* | — | Owned house in an unowned zone *(non-ESO+ test account)*; tests 60-char HUD/Editor max-width expansion and verifies `In` succeeds while `Out` triggers ESO's native DLC/Chapter store prompt. |
| **Night's Den** | *(blank — stays `Night's Den`)* | — | Owned house with event-gated exterior; verifies `In` succeeds while `Out` triggers ESO's native `"You can't do that now."` alert outside the Night Market event. |
| **Guild Hall** *(from one of your guilds)* | `Guild Hall` | **`Shift+G`** *(Slot 2)* | Another player's house (`@OwnerName`); tests `Arrival` hidden, `JumpToSpecificHouse`, and target-dummy combat autohide (`Shift+G`). |
| **Enchanted Snow Globe Home** | `Snow Globe` | — | Unowned house (`Preview`); tests `Arrival` hidden, preview jump, and `/rth sn` prefix-ordering swap against **Snugpod**. |
| **Vivec City** (Vvardenfell) | — | — | Overland hub; baseline state where HUD is visible, `+` triggers overland guard, and house teleports are allowed. |
| **Fungal Grotto I** | — | — | 4-player Dungeon; tests `Autohide in Dungeons & Arenas` (while HUD stays visible inside **Snugpod**). |
| **Aetherian Archive (AA)** | — | — | 12-player Trial; tests `Autohide in Trials`. |
| **Cyrodiil (Vengeance campaign)** | — | — | PvP zone *(never full — fast queue)*; tests `Autohide in PvP Zones`, manual `Shift+R` override, and PvP fast-travel block. |

---

## Phase A — Overland Baseline, Slash Commands & Debug Window (Vivec City)
- [ ] **A1. Clean First-Time Launch & SavedVariables Diff:**
  - **Do:** Launch ESO cleanly into **Vivec City**, run `/reloadui` to flush `SavedVariables` to disk, then sanitize and compare against the baseline fixture:
    ```bash
    ./tests/scripts/sanitize-sv.sh "$HOME/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua" tests/work/first-load.lua
    diff -u tests/fixtures/ReturnToHouse_first-load_one-acct_one-server.lua tests/work/first-load.lua
    ```
  - **Verify:**
    - [ ] Zero Lua errors on load; **RtH** HUD appears centered with `"Enter a house and click + above."`, default opacity (`85%`), scale (`100%`), and matching green `+`, Pencil, Gear, and `X` icons
    - [ ] **RtH Editor** and **RtH Debug** do not auto-open on launch
    - [ ] `diff -u` shows zero unexpected schema differences (only `hudLeft`/`hudTop` coordinates if screen resolution changed)
  <details><summary>Preview: rth-hud-first-load.png</summary>

  ![rth-hud-first-load.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-hud-first-load.png?raw=true)

  </details>
- [ ] **A2. Slash Commands & RtH Debug Window:**
  - **Do:** Run `/rth help` (and quiet aliases `/rth info`, `/rth ?`) and `/rth debug` (and quiet aliases `/rth diagnostics`, `/rth diag`).
  - **Verify:**
    - [ ] Chat prints `[RTH]` command help listing `/rth`, `/rth <nickname>`, `/rth add`, `/rth editor`, `/rth settings`, `/rth debug`, and `/rth help`
    - [ ] **RtH Debug** window opens with system, API, server, and library versions (`LibAddonMenu-2.0`, `LibSlashCommander`) above `--- Live Debug Log ---`
    - [ ] **Select All** highlights all debug output for `Ctrl+C`, **Refresh** updates the debug snapshot, and **Clear Log** clears event lines
  <details><summary>Preview: rth-diagnostics-empty.png</summary>

  ![rth-diagnostics-empty.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-diagnostics-empty.png?raw=true)

  </details>
- [ ] **A3. Overland Guard & HUD-Only `/rth` Toggle:**
  - **Do:** While still in **Vivec City**, click `+` (or `/rth add`); then open **RtH Editor** and **RtH Debug** alongside the HUD and run `/rth`.
  - **Verify:**
    - [ ] Clicking `+` overland prints a red `[RTH]` warning in chat and logs to **RtH Debug**
    - [ ] Running `/rth` hides **only the RtH HUD**; **RtH Editor** and **RtH Debug** remain open independently (run `/rth` again to show the HUD)

---

## Phase B — Capturing Houses & Memory-Only Schema
- [ ] **B1. Capture Owned House & Duplicate Guard (Snugpod):**
  - **Do:** Enter **Snugpod** and click `+` (or `/rth add`) twice.
  - **Verify:**
    - [ ] First click adds **Snugpod** with its collectible icon and **Link in Chat** icon, resizes the HUD cleanly without clipping the right-edge icon under the scrollbar gutter, and logs to **RtH Debug**
    - [ ] Second click prints an amber duplicate warning without adding a second row
- [ ] **B2. Capture Edge-Case Owned, Guild Hall & Unowned Preview Houses:**
  - **Do:** Enter and click `+` inside **Night's Den**, **Wildgrown Chapel of Julianos** *(if testing on non-ESO+ account)*, a **Guild Hall** from one of your guilds, and **Enchanted Snow Globe Home** (Preview).
  - **Verify:**
    - [ ] **Guild Hall** saves as `House Name (@OwnerName)` with Owner = `@OwnerName` and **Arrival** hidden
    - [ ] **Enchanted Snow Globe Home** saves as `Enchanted Snow Globe Home (Preview)` with Owner = `Preview` and **Arrival** hidden
    - [ ] Both owned houses show Owner = `You` with **Arrival** enabled
- [ ] **B3. Memory-Only Ownership & Icon Schema Check:**
  - **Do:** Run `/reloadui` and inspect `~/Documents/Elder Scrolls Online/live/SavedVariables/ReturnToHouse.lua`.
  - **Verify:**
    - [ ] Saved house records contain only `houseId`, `houseName`, `nickname`, `ownerName`, `showInHud`, `arrivalMode`, and `bindingSlot` (no persisted `icon` or `isOwned` fields), while icons and ownership resolve live in-game
- [ ] **B4. Link in Chat & Hover Tooltips:**
  - **Do:** Click the **Link in Chat** icon on a HUD/Editor row, and hover over HUD rows, header icons, and Editor controls.
  - **Verify:**
    - [ ] Clicking **Link in Chat** inserts `[House Name]` into chat input without auto-sending
    - [ ] Hovering rows and controls displays nickname, official house name, zone, arrival/ownership, `Binding: Slot <N> [<Key>]` info, and respects **Tooltip Delay (seconds)**

---

## Phase C — RtH Editor, Nicknames & Keybindings
- [ ] **C1. Open Editor & Verify Column Alignment:**
  - **Do:** From normal reticle mode, run `/rth editor` (and `/rth edit`).
  - **Verify:**
    - [ ] Mouse cursor mode (`hudui`) activates automatically without pressing `.`
    - [ ] All 9 headers (**NICKNAME**, **HOUSE NAME**, **ZONE**, **OWNER**, **ARRIVAL**, **HUD**, **SLOT**, **BINDING**, **LINK**) align cleanly above Row 1
  <details><summary>Preview: rth-editor-first-load.png</summary>

  ![rth-editor-first-load.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-editor-first-load.png?raw=true)

  </details>
- [ ] **C2. Set Reference Nicknames, Long Nickname Width & Slash Autocomplete:**
  - **Do:** Keep **Snugpod** blank (`Snugpod`); rename **Guild Hall** to `Guild Hall`; rename **Enchanted Snow Globe Home** to `Snow Globe`; rename **Wildgrown Chapel of Julianos** to the 60-character string `123456789012345678901234567890123456789012345678901234567890` and press `Enter`; test editing a row and pressing `Esc`; reopen `/rth editor`; test `/rth ` and `/rth sn` in chat (both with **LibSlashCommander** enabled and with **LibSlashCommander** disabled in **Add-Ons** + `/reloadui`).
  - **Verify:**
    - [ ] Each nickname updates immediately in both **RtH Editor** and **RtH HUD**, logs in **RtH Debug**, and `Esc` reverts unsaved edits
    - [ ] The 60-character nickname widens both **RtH HUD** and **RtH Editor** Nickname column cleanly with zero overlap and starts at cursor `0`
    - [ ] With **LibSlashCommander** active, `/rth ` lists only `add`, `editor`, `settings`, `debug`, `help` until 1+ characters are typed, and `/rth sn` shows **Snugpod** and **Snow Globe** without fuzzy re-sorting
    - [ ] **Required No-LibSlashCommander Check:** With **LibSlashCommander** unchecked in **Add-Ons** + `/reloadui`, `/rth`, `/rth sn`, `/rth add`, `/rth editor`, `/rth settings`, `/rth debug`, and `/rth help` all work natively (re-enable **LibSlashCommander** afterward)
  <details><summary>Preview: rth-slash-autocomplete.png</summary>

  ![rth-slash-autocomplete.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-slash-autocomplete.png?raw=true)

  </details>
- [ ] **C3. HUD Visibility (`Shown`/`Hidden`), Reordering (`/rth sn` Order) & Delete:**
  - **Do:** Place **Snugpod** above **Snow Globe** and run `/rth sn`; then use `▲`/`▼` to swap **Snow Globe** above **Snugpod** and run `/rth sn` again; toggle **HUD** (`Shown`/`Hidden`) on rows; test deleting a temporary house (`X`).
  - **Verify:**
    - [ ] `/rth sn` teleports to **Snugpod** when **Snugpod** is higher in the Editor, and reverses to **Snow Globe** when **Snow Globe** is moved above **Snugpod**
    - [ ] Editor **HUD** button toggles **`Shown`** / **`Hidden`** with tooltips `"HUD Visibility: Shown (click to hide this house in HUD)"` / `"HUD Visibility: Hidden (click to show this house in HUD)"`
    - [ ] Hiding all houses shows `"All houses are hidden from the HUD."` on the HUD while keeping rows in the Editor
    - [ ] Reordering rows updates boundary arrows, leaves zero ghost/overlapping row text in HUD or Editor, and keeps HUD row clicks traveling to the exact matching house
    - [ ] Clicking `X` cancels on **No** and deletes cleanly on **Yes**/`E` without window flicker
- [ ] **C4. Keybinding Slots & Controls Execution:**
  - **Do:** Cycle **`SLOT`** on **Snugpod** to assign **Slot 1** and on **Guild Hall** to assign **Slot 2**; open **Controls → Keybindings → Return to House** and bind: **Toggle Return to House HUD** (`Shift+R`), **Toggle Return to House Editor** (`Shift+E`), **House in Slot 1** (`Shift+S` for **Snugpod**), and **House in Slot 2** (`Shift+G` for **Guild Hall**); press `Esc` back to reticle mode and walk your character, then press `Shift+R`, `Shift+S`, and `Shift+G`.
  - **Verify:**
    - [ ] Cycling **`SLOT`** skips taken slots without stealing, shows `[unset]` when unbound in Controls (blank `""` when `—`), and persists across row reordering (`▲`/`▼`)
    - [ ] Exiting **Controls** with `Esc` and moving your character closes the open **RtH Editor** even in reticle mode
    - [ ] `[Shift-S]` and `[Shift-G]` badges appear in HUD/Editor, dynamically widen the HUD, align all HUD house nicknames vertically across bound and unbound rows, and pressing `Shift+S` / `Shift+G` teleports directly to **Snugpod** and **Guild Hall**

---

## Phase D — Travel Modes, Zone Edge Cases & Autohide
- [ ] **D1. Arrival Modes (`In` / `Out` / `Both`) & Edge-Case Houses:**
  - **Do:** Cycle **Arrival** on **Snugpod** (`In` → `Out` → `Both`) and click from the HUD; test **Out** on **Night's Den**, **Wildgrown Chapel of Julianos** *(on non-ESO+ account)*, **Guild Hall**, and **Snow Globe** (Preview).
  - **Verify:**
    - [ ] Editor **Arrival** button displays `In`, `Out`, and `Both` cleanly without overlapping text
    - [ ] **Snugpod** `In` jumps inside, `Out` jumps outside, and `Both` displays inline **`In`** and **`Out`** buttons (`Travel Inside` / `Travel Outside` tooltips) while clicking the house name jumps inside
    - [ ] **Night's Den** `Out` triggers ESO's native `"You can't do that now."` alert outside the Night Market event (while `In` enters directly)
    - [ ] **Wildgrown Chapel of Julianos** `Out` on a non-ESO+ account triggers ESO's native DLC/Chapter store prompt (while `In` enters directly)
    - [ ] **Guild Hall** jumps to the guild hall and **Snow Globe** enters a preview
- [ ] **D2. Autohide & PvP Guard Matrix:**
  - **Do:** Keep **RtH Debug** open (`/rth debug`) so you can verify the logged autohide reason at each stop, and test each environment below in order:

  | Location / State | Setting Active | Expected HUD & RtH Debug Behavior | Pass? |
  | :--- | :--- | :--- | :---: |
  | **Snugpod** (inside player house) | `Autohide in Dungeons & Arenas` = **ON** | HUD stays **visible** (player houses are excluded from dungeon autohide). | [ ] |
  | **Guild Hall** (`Shift+G` → attack target dummy) | `Autohide in Combat` = **ON** | HUD **autohides** on combat start (`RtH Debug` logs `"combat"`), then returns when combat ends. | [ ] |
  | **Fungal Grotto I** (4-player dungeon) | `Autohide in Dungeons & Arenas` = **ON** | HUD **autohides** on load (`RtH Debug` logs `"dungeon"`). | [ ] |
  | **Aetherian Archive (AA)** (12-player trial) | `Autohide in Trials` = **ON** | HUD **autohides** on load (`RtH Debug` logs `"trial"`). | [ ] |
  | **Cyrodiil (Vengeance campaign)** | `Autohide in PvP Zones` = **ON** | HUD **autohides** on load (`RtH Debug` logs `"pvp"`). | [ ] |
  | **Cyrodiil (Vengeance)** → press `Shift+R` (`/rth`) | Manual override active | HUD **appears** (`Override Autohide: true`); clicking any house row blocks travel with a red `[RTH]` chat error; zoning out clears the override. | [ ] |

---

## Phase E — Settings, Window Persistence & Isolation
- [ ] **E1. Settings Controls & Reporting Bugs Section:**
  - **Do:** Open **Settings → Addons → Return to House** (or `/rth settings` / `/rth config`) and test sliders, toggles, quick-action buttons, and **Reporting Bugs → Open Debug**.
  - **Verify:**
    - [ ] Quick-action buttons (**`Open HUD`**, **`Open Editor`**, **`Lock Windows`** / **`Unlock Windows`**, **`Recall Windows`**), sliders (**Background Opacity**, **Button Opacity**, **Window Scale** `75%–150%`, **Max Visible Houses** `3` vs. `5`), and toggles (**Show House Icons**, **Show Share Button**, **Show Keybindings in HUD**, **Autohide in PvP Zones**, etc.) update HUD, Editor, and Debug snapshot live
    - [ ] **Reporting Bugs** section appears at the bottom with instructions and an **`Open Debug`** button that opens **RtH Debug**
  <details><summary>Preview: rth-settings-part1.png & rth-settings-part2.png</summary>

  ![rth-settings-part1.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-settings-part1.png?raw=true)
  ![rth-settings-part2.png](https://github.com/MxTr1x-ESO/ReturnToHouse/blob/main/docs/images/rth-settings-part2.png?raw=true)

  </details>
- [ ] **E2. Lock, Recall, Screen Clamp & Window Position Persistence:**
  - **Do:** Drag **RtH HUD**, **RtH Editor**, and **RtH Debug** to distinct screen positions and run `/reloadui` + full client restart; test **Lock Windows** and **Recall Windows**; test out-of-bounds coordinates (`hudLeft = 99999; ReloadUI()`).
  - **Verify:**
    - [ ] Saved positions for all 3 windows (`hudLeft`/`hudTop`, `editorLeft`/`editorTop`, `debugLeft`/`debugTop`) persist across `/reloadui` and client restarts
    - [ ] **Lock Windows** disables dragging across all 3 windows; **Recall Windows** unlocks and centers all 3 windows
    - [ ] Off-screen coordinates clamp cleanly back onto the visible screen on reload
- [ ] **E3. Cross-Character, Megaserver & Account Isolation:**
  - **Do:** Log into a **second character on NA** first, then switch megaservers (**NA → EU**), and optionally test a second ESO account.
  - **Verify:**
    - [ ] Second character on the same account/megaserver shares all saved houses, nicknames, order, arrival modes, keybindings, and settings
    - [ ] Switching megaservers (**NA → EU**) or ESO accounts maintains completely independent profiles

---

## Edge-Case & Regression Coverage Matrix

| Scenario / Boundary State | Expected Behavior | Pass? |
| :--- | :--- | :---: |
| **0 houses saved** | HUD displays `"Enter a house and click + above."` and Editor shows empty-state prompt. | [ ] |
| **All saved houses set to `Hidden`** | HUD displays `"All houses are hidden from the HUD."` while Editor retains all rows. | [ ] |
| **60-character nickname (`Wildgrown Chapel`)** | Both HUD and Editor Nickname column widen up to `maxWidth` with zero text overlap or clipped icons. | [ ] |
| **Mix of bound `[Shift-S]`, `[unset]`, and unassigned `—` rows** | HUD reserves consistent badge column width so all house nicknames align vertically. | [ ] |
| **`LibSlashCommander` disabled (required check)** | `/rth`, `/rth sn` (prefix resolution + reorder reversal), `/rth add`, `/rth editor`, `/rth settings`, `/rth debug`, and `/rth help` work natively. | [ ] |
| **Off-screen saved coordinates (`99999`)** | `ClampFramePositionToScreen` clamps HUD, Editor, and Debug windows back onto visible `GuiRoot` bounds. | [ ] |

