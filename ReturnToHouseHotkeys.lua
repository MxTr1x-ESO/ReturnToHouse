local RTH = ReturnToHouse

ZO_CreateStringId("SI_BINDING_CATEGORY_RETURNTOHOUSE",           "Return to House")
ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_TOGGLE_WINDOW", "Toggle Return to House Window")
ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_TOGGLE_EDITOR", "Toggle Return to House Editor")
ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_ADD_HOUSE",     "Add Current House")

for slot = 1, RTH.MAX_HOTKEY_SLOTS do
    ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_HOTKEY_" .. slot, string.format("Hotkey Slot %d", slot))
end

--- Returns a map of `[slotNumber] = entry` for all houses currently assigned a hotkey slot.
--- @return table<number, RTHHouseEntry>
function RTH.GetAssignedHotkeySlots()
    local assigned = {}
    if not RTH.sv then return assigned end
    for _, entry in ipairs(RTH.sv.houses) do
        local slot = entry.hotkeySlot
        if slot and slot >= 1 and slot <= RTH.MAX_HOTKEY_SLOTS and not assigned[slot] then
            assigned[slot] = entry
        end
    end
    return assigned
end

--- Finds the saved house entry assigned to `slot` (`1..MAX_HOTKEY_SLOTS`), or nil if unassigned.
--- @param slot number
--- @return RTHHouseEntry|nil
function RTH.GetEntryForHotkeySlot(slot)
    if not RTH.sv or not slot or slot < 1 or slot > RTH.MAX_HOTKEY_SLOTS then
        return nil
    end
    for _, entry in ipairs(RTH.sv.houses) do
        if entry.hotkeySlot == slot then
            return entry
        end
    end
    return nil
end

--- Returns the next unassigned hotkey slot strictly greater than `currentSlot`, or nil if none remain.
--- @param currentSlot number
--- @return number|nil
function RTH.GetNextAvailableHotkeySlot(currentSlot)
    local assigned = RTH.GetAssignedHotkeySlots()
    for slot = (currentSlot or 0) + 1, RTH.MAX_HOTKEY_SLOTS do
        if not assigned[slot] then
            return slot
        end
    end
    return nil
end

--- Cycles `entry.hotkeySlot` through available unassigned slots (`none -> next free -> ... -> none`) without stealing slots.
--- @param entry RTHHouseEntry
function RTH.CycleEntryHotkeySlot(entry)
    if not entry then return end
    local current = entry.hotkeySlot or 0
    entry.hotkeySlot = RTH.GetNextAvailableHotkeySlot(current)
    RTH.RefreshKeybindingNames()
end

--- Returns the key-binding display text for `slot` (`1..MAX_HOTKEY_SLOTS`), or nil if unbound.
--- @param slot number
--- @return string|nil
function RTH.GetHotkeySlotBindingText(slot)
    if not slot or slot < 1 or slot > RTH.MAX_HOTKEY_SLOTS then return nil end
    local categoryName = GetString(SI_BINDING_CATEGORY_RETURNTOHOUSE) or "Return to House"
    local actionName   = "RETURNTOHOUSE_HOTKEY_" .. slot
    local layerIndex, categoryIndex, actionIndex = GetActionIndicesFromName(actionName)
    if not layerIndex or not categoryIndex or not actionIndex then
        return nil
    end
    local keyCode, mod1, mod2, mod3, mod4 = GetActionBindingInfo(layerIndex, categoryIndex, actionIndex, 1)
    if not keyCode or keyCode == KEY_INVALID then
        return nil
    end
    local formatted = ZO_Keybindings_GetBindingStringFromKeys(keyCode, mod1, mod2, mod3, mod4)
    if formatted and formatted ~= "" then
        return formatted
    end
    return categoryName and GetKeyName(keyCode) or nil
end

--- Returns "[Key]" if a key is bound to `entry.hotkeySlot`, "[unset]" if a slot is assigned with no key bound, or "" if unassigned.
--- @param entry RTHHouseEntry|nil
--- @return string
function RTH.GetEntryHotkeyBadge(entry)
    if not entry or not entry.hotkeySlot then return "" end
    local slot = entry.hotkeySlot
    if slot < 1 or slot > RTH.MAX_HOTKEY_SLOTS then return "" end

    local keyText = RTH.GetHotkeySlotBindingText(slot)
    if keyText and keyText ~= "" then
        return string.format("[%s]", keyText)
    end
    return "[unset]"
end

--- Synchronizes ESO's Controls -> Keybindings labels with current hotkey slot assignments.
function RTH.RefreshKeybindingNames()
    local assigned = RTH.GetAssignedHotkeySlots()
    for slot = 1, RTH.MAX_HOTKEY_SLOTS do
        local entry = assigned[slot]
        local label = entry
            and string.format("Hotkey Slot %d: %s", slot, RTH.GetEntryLabel(entry))
            or  string.format("Hotkey Slot %d", slot)
        SafeAddString(_G["SI_BINDING_NAME_RETURNTOHOUSE_HOTKEY_" .. slot], label, 1)
    end
end

function ReturnToHouse_ToggleWindow()
    RTH.DiagLog("Keybind: Toggle Window")
    RTH.ToggleWindow()
end

function ReturnToHouse_ToggleEditor()
    RTH.DiagLog("Keybind: Toggle Editor")
    RTH.ToggleEditWindow()
end

function ReturnToHouse_AddCurrentHouse()
    RTH.DiagLog("Keybind: Add Current House")
    RTH.AddCurrentHouse()
end

function ReturnToHouse_JumpToHotkeySlot(slot)
    RTH.DiagLog("Keybind: Hotkey Slot %s", tostring(slot))
    if not slot or slot < 1 or slot > RTH.MAX_HOTKEY_SLOTS then return end
    local entry = RTH.GetEntryForHotkeySlot(slot)
    if not entry then
        RTH.Log("FFAA00", "Hotkey Slot %d is not assigned to any house.", slot)
        return
    end
    RTH.JumpToEntry(entry)
end

