# Return to House

**Author:** MxTr1x

A lightweight, customizable Elder Scrolls Online HUD add-on (**RtH**) for one-click teleportation to your saved player houses—your own homes, previewed houses, and other players' residences.

## Features

- **Compact Dynamic HUD:** Displays your visible saved houses in a scrollable, dynamically sized **RtH** HUD window centered on first load, with optional collectible icons, a dedicated `[Key]` hotkey column to the left of the house name, an inline **Share** chat-link button, and hover tooltips (showing your custom nickname, official house name, zone, owner/preview status, arrival mode, and assigned hotkey). Opening **RtH** via `/rth` or your hotkey automatically activates mouse cursor mode.
- **One-Click Capture (`+` or `/rth add`):** Step inside any player house (yours, an unowned preview, or another player's home) and click the green **`+`** icon or run **`/rth add`** to bookmark it in **RtH** immediately.
- **Direct Slash-Command Teleport (`/rth <nickname>`):** Type `/rth <nickname>` (or the first few letters of any saved house label) in chat to teleport directly to the first matching house in your **RtH** Editor list—with **`Tab` autocomplete** (once 1+ characters are typed) when **LibSlashCommander** is installed.
- **Share Clickable House Links in Chat:** Click the chat-bubble **Share** icon on any row in the **RtH** HUD or Editor to insert a clickable ESO house link directly into your chat input box (press **`Enter`** to send).
- **Direct House Hotkeys (`Slot 1` – `Slot 10`):** Bind keys once under **Controls → Keybindings → Return to House** (including **Toggle Return to House Window**, **Toggle Return to House Editor**, **Add Current House**, and **Hotkey Slots 1–10**), then assign slots to individual houses in the **RtH** Editor's **`SLOT`** column. Keybindings dynamically display each assigned house's **Nickname** in ESO's Controls menu and show `[Key]` (or `[unset]` if a slot is assigned without a key bound) in both the **RtH** Editor and HUD.
- **RtH Editor:** Click the **Pencil** icon (or run `/rth editor`) to manage your list across **Nickname**, **House Name**, **Zone**, **Owner**, **Arrival**, **HUD**, **Slot**, **Hotkey**, and **Link** columns:
  - **Rename** houses inline (`Enter` to save, `Esc` to cancel)—automatically sizes the Nickname column when opened to fit your longest nickname and scrolls to the start of the text
  - **Cycle Arrival Mode (`In` / `Out` / `Both`)** for houses you own—when **Both** is selected, inline **`In`** and **`Out`** buttons appear directly on that row in the **RtH** HUD (clicking the house name itself teleports **Inside**)
  - **Show / Hide in HUD (`Show` / `Hide`)** per house so you can keep houses organized in the **RtH** Editor without cluttering the HUD
  - **Assign Hotkey Slot (`—` / `1–10`) & View Live Key (`[Key]` / `[unset]`)** per house without affecting HUD order or visibility
  - **Share Link (`Link`)** per house directly into the chat input box
  - **Reorder (`▲` / `▼`)** your saved house list
  - **Remove (`X`)** houses with a confirmation prompt
  - **Auto-Close on Movement or Zone Change:** Automatically commits changes and closes the **RtH** Editor when your character begins moving or teleports to another zone
- **Context-Aware Autohide:** Automatically hides the **RtH** HUD during **Combat**, in **PvP Zones** (Cyrodiil, Imperial City, Battlegrounds), in **12-player Trials**, and in **instanced Dungeons & Arenas** (while staying visible inside player houses). Manually toggling **RtH** with `/rth` or your bound key temporarily overrides autohide until the next combat or zone transition.
- **Full Settings Menu:** Includes quick-action **`Open HUD`**, **`Open Editor`**, **`Lock Windows`** / **`Unlock Windows`**, and **`Recall Windows`** buttons plus **Window Appearance**, **Behavior** (including **`Show House Icons in HUD`**, **`Show Share Button in HUD`**, **`Show Hotkeys in HUD`**, **Autohide** options, and **`Tooltip Delay (seconds)`**), and **Usage Notes** sections under **Settings → Addons → Return to House**.

## Slash Commands & Keybinds

- `/rth` or `/returntohouse` — Toggle **RtH** HUD visibility (activates cursor mode and temporarily overrides active autohide rules)
- `/rth <nickname>` — Teleport directly to the first saved house matching the nickname or label (supports **`Tab`** autocomplete after 1+ characters with **LibSlashCommander**)
- `/rth add` — Add the current house to your **RtH** list
- `/rth editor` (or `/rth edit`) — Open or close the **RtH** Editor window
- `/rth config` — Open the **RtH** settings panel
- `/rth diagnostics` (or `/rth info`) — Open the copy-pasteable **RtH Diagnostics** window with live action logging
- `/rth help` — Display all available **RtH** slash commands in chat
- **Keybinds (`Controls → Keybindings → Return to House`):**
  - **Toggle Return to House Window**
  - **Toggle Return to House Editor**
  - **Add Current House**
  - **Hotkey Slot 1 – 10** (dynamically named after each assigned house's Nickname)

## Dependencies

- **Required:** **LibAddonMenu-2.0** (`>= 43`)
- **Optional:** **LibSlashCommander** (enables native `Tab` autocomplete in chat for `/rth` subcommands and saved house nicknames)

## Known Limitations

- **Visitor Permissions Required for Other Players' Houses:** Teleporting to another player's residence requires active visitor permission (or guild/primary-residence access) granted by that house's owner. If permissions are revoked or set to private, **RtH** cannot override ESO's access restrictions.
- **Chat Link Sending Requires Pressing Enter:** ZeniMax Online Studios (ZOS) allows add-ons to populate the chat input box with a message or link, but restricts sending messages automatically—you must press **`Enter`** to send the link in chat.
- **Night's Den Exterior Teleport:** Teleporting to the **outside** of **Night's Den** (`Out`) is only permitted by the game server while the **Night Market** event is active. Outside of the event, ESO displays `"You can't do that now."` when attempting an exterior jump; click the house name or the **`In`** button to teleport inside instead.

## Reporting Bugs

If you encounter a problem with **RtH**, please open an issue on GitHub (or leave a comment on ESOUI) with:
1. **Diagnostic Output:** Run **`/rth diagnostics`** in chat, reproduce the issue while the window is open, click **Select All**, press **`Ctrl+C`**, and paste the output.
2. **Full Lua Error Stack Trace:** Copy the entire error message and stack trace (using **BugCatcher**, **BugEater**, or `Documents/Elder Scrolls Online/live/Logs/Errors.log`).
3. **Steps to Reproduce:** What you were doing when the issue occurred (and the house name/ID if house-specific).

---

## Legal & Non-Affiliation Notice
This add-on is not created by, affiliated with, or supported by ZeniMax Media Inc. or its affiliates. *The Elder Scrolls®* and related logos are registered trademarks or trademarks of ZeniMax Media Inc. in the United States and/or other countries. All rights reserved.

