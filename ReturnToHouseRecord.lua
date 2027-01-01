local RTH = ReturnToHouse

local ARRIVAL_MODES = {
    ["in"]   = { short = "In",   next = "out",  tooltip = "Arrival: Inside (click for Outside)" },
    ["out"]  = { short = "Out",  next = "both", tooltip = "Arrival: Outside (click for Both)" },
    ["both"] = { short = "Both", next = "in",   tooltip = "Arrival: Both (click for Inside)" },
}

--- Returns true if `mode` is a recognized arrival mode ("in", "out", or "both").
--- @param mode any
--- @return boolean
function RTH.IsValidArrivalMode(mode)
    return type(mode) == "string" and ARRIVAL_MODES[mode] ~= nil
end

--- Resolves a house record's collectible icon dynamically, falling back to cached entry.icon or fallbackIcon.
--- @param entry RTHHouseEntry|nil
--- @return string
function RTH.GetEntryIcon(entry)
    local fallback = RTH.GetLayout().fallbackIcon
    if not entry then return fallback end

    local _, _, liveIcon = RTH.ResolveCollectibleMetadata(entry.houseId)
    if liveIcon then
        entry.icon = liveIcon
        return liveIcon
    end

    if entry.icon and entry.icon ~= "" then
        return entry.icon
    end
    return fallback
end

--- Returns true if the saved house record belongs to another player.
--- @param entry RTHHouseEntry|nil
--- @return boolean
function RTH.IsOtherPlayerHouse(entry)
    if not entry then return false end
    local owner = entry.ownerName or ""
    return owner ~= "" and not RTH.EqualsIgnoreCase(owner, GetDisplayName() or "")
end

--- Returns true if the saved house record is owned by the currently logged-in account.
--- @param entry RTHHouseEntry|nil
--- @return boolean
function RTH.IsOwnHouse(entry)
    if not entry or RTH.IsOtherPlayerHouse(entry) then return false end
    if (entry.ownerName or "") ~= "" then
        return true
    end
    local collectibleId = RTH.ResolveCollectibleMetadata(entry.houseId)
    if collectibleId and IsCollectibleUnlocked then
        local unlocked = IsCollectibleUnlocked(collectibleId) == true
        if unlocked and entry.isOwned == false then
            entry.isOwned = true
        end
        return unlocked
    end
    if entry.isOwned ~= nil then
        return entry.isOwned == true
    end
    return true
end

--- Returns true if the saved house record should be shown in the HUD window.
--- @param entry RTHHouseEntry|nil
--- @return boolean
function RTH.IsShownInHud(entry)
    return entry ~= nil and entry.showInHud ~= false
end

--- Returns the arrival mode ("in", "out", or "both") for an owned house record.
--- @param entry RTHHouseEntry
--- @return "in"|"out"|"both"
function RTH.GetArrivalMode(entry)
    return RTH.IsValidArrivalMode(entry.arrivalMode) and entry.arrivalMode or "in"
end

--- Returns the short button label and hover tooltip text for a record's arrival mode.
--- @param entry RTHHouseEntry
--- @return string shortLabel
--- @return string tooltipText
function RTH.GetArrivalDisplay(entry)
    local info = ARRIVAL_MODES[RTH.GetArrivalMode(entry)]
    return info.short, info.tooltip
end

--- Cycles an owned house record through "in" -> "out" -> "both" -> "in".
--- @param entry RTHHouseEntry
function RTH.CycleArrivalMode(entry)
    local current = RTH.GetArrivalMode(entry)
    entry.arrivalMode = ARRIVAL_MODES[current].next
end

--- Returns the display label for a saved house record.
--- @param entry RTHHouseEntry
--- @return string
function RTH.GetEntryLabel(entry)
    if entry.nickname and entry.nickname ~= "" then
        return entry.nickname
    end
    if RTH.IsOtherPlayerHouse(entry) then
        return string.format("%s (%s)", entry.houseName, entry.ownerName)
    end
    if not RTH.IsOwnHouse(entry) then
        return string.format("%s (Preview)", entry.houseName)
    end
    return entry.houseName
end

--- Returns the hover tooltip text for a saved house record.
--- @param entry RTHHouseEntry
--- @return string
function RTH.GetEntryTooltip(entry)
    local isOwnHouse    = RTH.IsOwnHouse(entry)
    local isOtherPlayer = RTH.IsOtherPlayerHouse(entry)
    local lines         = {}

    if entry.nickname and entry.nickname ~= "" then
        lines[#lines + 1] = entry.nickname
        lines[#lines + 1] = "House: " .. entry.houseName
    else
        lines[#lines + 1] = entry.houseName
    end

    local zoneName = RTH.GetHouseZoneName(entry.houseId)
    if zoneName ~= "" then
        lines[#lines + 1] = "Zone: " .. zoneName
    end

    if isOtherPlayer then
        lines[#lines + 1] = "Owner: " .. entry.ownerName
    elseif isOwnHouse then
        lines[#lines + 1] = "Your House"
        local mode = RTH.GetArrivalMode(entry)
        local arrivalText = (mode == "both" and "Both (In / Out)") or (mode == "out" and "Outside") or "Inside"
        lines[#lines + 1] = "Arrival: " .. arrivalText
    else
        lines[#lines + 1] = "Unowned (Preview)"
    end

    local badge = RTH.GetEntryHotkeyBadge(entry)
    if badge ~= "" and entry.hotkeySlot then
        lines[#lines + 1] = string.format("Binding: Slot %d %s", entry.hotkeySlot, badge)
    end

    return table.concat(lines, "\n")
end

--- Inserts a clickable chat link for a saved house record into the chat input box.
--- @param entry RTHHouseEntry|nil
function RTH.ShareHouseLink(entry)
    if not entry then return end
    RTH.InsertHouseChatLink(entry.houseId, entry.ownerName)
    RTH.DiagLog("Shared house link: %s", RTH.GetEntryLabel(entry))
end

