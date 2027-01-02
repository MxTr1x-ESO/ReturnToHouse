local RTH = ReturnToHouse

ZO_CreateStringId("SI_BINDING_CATEGORY_RETURNTOHOUSE",           "Return to House")
ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_TOGGLE_WINDOW", "Toggle Return to House HUD")
ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_TOGGLE_EDITOR", "Toggle Return to House Editor")
ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_ADD_HOUSE",     "Add Current House")

for slot = 1, RTH.MAX_BINDING_SLOTS do
    ZO_CreateStringId("SI_BINDING_NAME_RETURNTOHOUSE_BINDING_" .. slot, string.format(GetString(SI_RTH_BINDING_SLOT_FORMAT), slot))
end

--- Returns a map of `[slotNumber] = entry` for all houses currently assigned a binding slot.
--- @return table<number, RTHHouseEntry>
function RTH.GetAssignedBindingSlots()
    local assigned = {}
    if not RTH.sv then return assigned end
    for _, entry in ipairs(RTH.sv.houses) do
        local slot = entry.bindingSlot
        if slot and slot >= 1 and slot <= RTH.MAX_BINDING_SLOTS and not assigned[slot] then
            assigned[slot] = entry
        end
    end
    return assigned
end

--- Finds the saved house entry assigned to `slot` (`1..MAX_BINDING_SLOTS`), or nil if unassigned.
--- @param slot number
--- @return RTHHouseEntry|nil
function RTH.GetEntryForBindingSlot(slot)
    if not RTH.sv or not slot or slot < 1 or slot > RTH.MAX_BINDING_SLOTS then
        return nil
    end
    for _, entry in ipairs(RTH.sv.houses) do
        if entry.bindingSlot == slot then
            return entry
        end
    end
    return nil
end

--- Returns the next unassigned binding slot strictly greater than `currentSlot`, or nil if none remain.
--- @param currentSlot number
--- @return number|nil
function RTH.GetNextAvailableBindingSlot(currentSlot)
    local assigned = RTH.GetAssignedBindingSlots()
    for slot = (currentSlot or 0) + 1, RTH.MAX_BINDING_SLOTS do
        if not assigned[slot] then
            return slot
        end
    end
    return nil
end

--- Cycles `entry.bindingSlot` through available unassigned slots (`none -> next free -> ... -> none`) without stealing slots.
--- @param entry RTHHouseEntry
function RTH.CycleEntryBindingSlot(entry)
    if not entry then return end
    local current = entry.bindingSlot or 0
    entry.bindingSlot = RTH.GetNextAvailableBindingSlot(current)
    RTH.RefreshBindingNames()
end

--- Returns the key-binding display text for `slot` (`1..MAX_BINDING_SLOTS`), or nil if unbound.
--- @param slot number
--- @return string|nil
function RTH.GetBindingSlotText(slot)
    if not slot or slot < 1 or slot > RTH.MAX_BINDING_SLOTS then return nil end
    local categoryName = GetString(SI_BINDING_CATEGORY_RETURNTOHOUSE) or "Return to House"
    local actionName   = "RETURNTOHOUSE_BINDING_" .. slot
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

--- Returns "[Key]" if a key is bound to `entry.bindingSlot`, "[unset]" if a slot is assigned with no key bound, or "" if unassigned.
--- @param entry RTHHouseEntry|nil
--- @return string
function RTH.GetEntryBindingBadge(entry)
    if not entry or not entry.bindingSlot then return "" end
    local slot = entry.bindingSlot
    if slot < 1 or slot > RTH.MAX_BINDING_SLOTS then return "" end

    local keyText = RTH.GetBindingSlotText(slot)
    if keyText and keyText ~= "" then
        return string.format("[%s]", keyText)
    end
    return GetString(SI_RTH_BINDING_UNSET_BADGE)
end

--- Kept as a no-op compatibility stub (ESO loads Controls -> Keybindings strings at game launch).
function RTH.RefreshBindingNames()
end

function ReturnToHouse_ToggleWindow()
    RTH.DebugLog("Keybind: Toggle Window")
    RTH.ToggleWindow()
end

function ReturnToHouse_ToggleEditor()
    RTH.DebugLog("Keybind: Toggle Editor")
    RTH.ToggleEditWindow()
end

function ReturnToHouse_AddCurrentHouse()
    RTH.DebugLog("Keybind: Add Current House")
    RTH.AddCurrentHouse()
end

function ReturnToHouse_JumpToBindingSlot(slot)
    RTH.DebugLog("Keybind: Binding Slot %s", tostring(slot))
    if not slot or slot < 1 or slot > RTH.MAX_BINDING_SLOTS then return end
    local entry = RTH.GetEntryForBindingSlot(slot)
    if not entry then
        RTH.Log("FFAA00", "House in Slot %d is not assigned to any house.", slot)
        return
    end
    RTH.JumpToEntry(entry)
end

