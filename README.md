# Return to House

**Author:** MxTr1x

**Return to House (RtH)** is a lightweight, customizable Elder Scrolls Online HUD add-on that helps you save and return to houses you have visited—your own homes, friend or guildmate residences, and unowned previews.

## Features

- **Compact Dynamic HUD:** Displays your visible saved houses in a scrollable, dynamically sized **RtH** HUD window centered on first load, with optional collectible icons, an aligned `[Key]` binding column to the left of the house name, a **Link in Chat** icon, and hover tooltips (showing your custom nickname, official house name, zone, owner/preview status, arrival mode, and assigned binding). Opening **RtH** via `/rth` or your bound key automatically activates mouse cursor mode.
- **One-Click Capture (`+` or `/rth add`):** Step inside any player house (yours, an unowned preview, or another player's home) and click the green **`+`** icon or run **`/rth add`** to save it in **RtH** immediately.
- **Direct Slash-Command Teleport (`/rth <nickname>`):** Type `/rth <nickname>` (or the first few letters of any saved house label) in chat to teleport directly to the first matching house in your **RtH** Editor list—with **`Tab` autocomplete** (once 1+ characters are typed) when **LibSlashCommander** is installed.
- **Share Clickable House Links in Chat:** Click the chat-bubble **Link in Chat** icon on any row in the **RtH** HUD or Editor to insert a clickable ESO house link directly into your chat input box (press **`Enter`** to send).
- **Direct House Keybindings (`Slot 1` – `Slot 10`):** Bind keys once under **Controls → Keybindings → Return to House** (**Toggle Return to House HUD**, **Toggle Return to House Editor**, **Add Current House**, and **House in Slot 1–10**), then assign slots to individual houses in the **RtH** Editor's **`SLOT`** column. Both the **RtH** Editor and HUD display `[Key]` (or `[unset]` if a slot is assigned without a key bound).
- **RtH Editor:** Click the **Pencil** icon (or run `/rth editor`) to manage your list across **Nickname**, **House Name**, **Zone**, **Owner**, **Arrival**, **HUD**, **Slot**, **Binding**, and **Link** columns:
  - **Rename** houses inline (`Enter` to save, `Esc` to cancel)—automatically sizes the Nickname column when opened to fit your longest nickname and scrolls to the start of the text
  - **Cycle Arrival Mode (`In` / `Out` / `Both`)** for houses you own—when **Both** is selected, inline **`In`** and **`Out`** buttons appear directly on that row in the **RtH** HUD (clicking the house name itself travels **Inside**)
  - **Show / Hide in HUD (`Shown` / `Hidden`)** per house so you can keep houses organized in the **RtH** Editor without cluttering the HUD
  - **Assign Binding Slot (`—` / `1–10`) & View Live Key (`[Key]` / `[unset]`)** per house without affecting HUD order or visibility
  - **Link in Chat (`Link`)** per house directly into the chat input box
  - **Reorder (`▲` / `▼`)** your saved house list
  - **Remove (`X`)** houses with a confirmation prompt
  - **Auto-Close on Movement or Zone Change:** Automatically commits changes and closes the **RtH** Editor when your character begins moving or teleports to another zone
- **Context-Aware Autohide:** Automatically hides the **RtH** HUD during **Combat**, in **PvP Zones** (Cyrodiil, Imperial City, Battlegrounds), in **12-player Trials**, and in **instanced Dungeons & Arenas** (while staying visible inside player houses). Manually toggling **RtH** with `/rth` or your bound key temporarily overrides autohide until the next combat or zone transition.
- **Full Settings Menu:** Includes quick-action **`Open HUD`**, **`Open Editor`**, **`Lock Windows`** / **`Unlock Windows`**, and **`Recall Windows`** buttons plus **Window Appearance**, **Behavior** (including **`Show House Icons in HUD`**, **`Show Share Button in HUD`**, **`Show Keybindings in HUD`**, **Autohide** options, and **`Tooltip Delay (seconds)`**), **Usage Notes**, and **Reporting Bugs** (`Open Debug`) sections under **Settings → Addons → Return to House**.

## Slash Commands & Keybindings

- `/rth` or `/returntohouse` — Toggle **RtH** HUD visibility (activates cursor mode and temporarily overrides active autohide rules)
- `/rth <nickname>` — Teleport directly to the first saved house matching the nickname or label (supports **`Tab`** autocomplete after 1+ characters with **LibSlashCommander**)
- `/rth add` — Add the current house to your **RtH** list
- `/rth editor` (or `/rth edit`) — Open or close the **RtH** Editor window
- `/rth settings` (or `/rth config`) — Open the **RtH** settings panel
- `/rth debug` (or `/rth diagnostics` / `/rth diag`) — Open the copy-pasteable **RtH Debug** window with live action logging
- `/rth help` — Display all available **RtH** slash commands in chat
- **Keybindings (`Controls → Keybindings → Return to House`):**
  - **Toggle Return to House HUD**
  - **Toggle Return to House Editor**
  - **Add Current House**
  - **House in Slot 1 – 10**

## Dependencies

- **Required:** **LibAddonMenu-2.0** (`>= 43`)
- **Optional:** **LibSlashCommander** (enables native `Tab` autocomplete in chat for `/rth` subcommands and saved house nicknames)

## Known Limitations

- **Overland Zone Access Required for Outside (`Out`) Travel:** Traveling **Outside** (`Out`) of a house requires access to the surrounding overland zone (via ESO Plus or owning the chapter/DLC). Without access to that zone, ESO intercepts the jump and opens its native DLC/Chapter store prompt—click the house name or **`In`** to enter directly instead.
- **Visitor Permissions Required for Other Players' Houses:** Teleporting to another player's residence requires active visitor permission (or guild/primary-residence access) granted by that house's owner. If permissions are revoked or set to private, **RtH** cannot override ESO's access restrictions.
- **Chat Link Sending Requires Pressing Enter:** ZeniMax Online Studios (ZOS) allows add-ons to populate the chat input box with a message or link, but restricts sending messages automatically—you must press **`Enter`** to send the link in chat.
- **Night's Den Exterior Teleport:** Teleporting to the **outside** of **Night's Den** (`Out`) is only permitted by the game server while the **Night Market** event is active. Outside of the event, ESO displays `"You can't do that now."` when attempting an exterior jump; click the house name or the **`In`** button to teleport inside instead.

## Reporting Bugs

If you encounter a problem with **RtH**, please open an issue on GitHub (or leave a comment on ESOUI) with:
1. **Debug Output:** Run **`/rth debug`** in chat (or click **Open Debug** in **Settings → Addons → Return to House**), reproduce the issue while the window is open, click **Select All**, press **`Ctrl+C`**, and paste the output.
2. **Full Lua Error Stack Trace:** Copy the entire error message and stack trace (using **BugCatcher**, **BugEater**, or `Documents/Elder Scrolls Online/live/Logs/Errors.log`).
3. **Steps to Reproduce:** What you were doing when the issue occurred (and the house name/ID if house-specific).

## Collaboration

- **AI-Assisted Development:** I consulted with AI during development—especially around ESO UI/API patterns—and will continue to do so when exploring new features.
- **Translations:** If you want to translate **RtH** into another language, please let me know and I will restructure the strings to support localization.
- **Console Porting / Testing:** If you play on console and want to port or test **RtH**, please reach out.

## Related Resources

- **Discovering New Houses:** Check out ESO's built-in **Housing Tours** to browse and visit player homes.
- **Comprehensive Housing Tools:** Looking for a full suite of housing management features? **Housing HUB** is quite extensive.
- **Wayshrine & Zone Fast-Travel:** Looking to jump to Wayshrines or friends across zones? **BeamMeUp** and similar travel add-ons cover that.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for the full release history.

---

## Legal & Non-Affiliation Notice
This add-on is not created by, affiliated with, or supported by ZeniMax Media Inc. or its affiliates. *The Elder Scrolls®* and related logos are registered trademarks or trademarks of ZeniMax Media Inc. in the United States and/or other countries. All rights reserved.
