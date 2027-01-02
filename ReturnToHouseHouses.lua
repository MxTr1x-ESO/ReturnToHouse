local RTH = ReturnToHouse

local ARRIVAL_MODES = {
    ["in"]   = { short = GetString(SI_RTH_ARRIVAL_IN_SHORT),   next = "out",  tooltip = GetString(SI_RTH_ARRIVAL_IN_TOOLTIP) },
    ["out"]  = { short = GetString(SI_RTH_ARRIVAL_OUT_SHORT),  next = "both", tooltip = GetString(SI_RTH_ARRIVAL_OUT_TOOLTIP) },
    ["both"] = { short = GetString(SI_RTH_ARRIVAL_BOTH_SHORT), next = "in",   tooltip = GetString(SI_RTH_ARRIVAL_BOTH_TOOLTIP) },
}

--- Returns true if `mode` is a recognized arrival mode ("in", "out", or "both").
--- @param mode any
--- @return boolean
function RTH.IsValidArrivalMode(mode)
    return type(mode) == "string" and ARRIVAL_MODES[mode] ~= nil
end

--- Resolves a house record's collectible icon dynamically at runtime.
--- @param entry RTHHouseEntry|nil
--- @return string
function RTH.GetEntryIcon(entry)
    local fallback = RTH.GetLayout().fallbackIcon
    if not entry then return fallback end

    local _, _, liveIcon = RTH.ResolveCollectibleMetadata(entry.houseId)
    return liveIcon or fallback
end

--- Returns true if the saved house record belongs to another player.
--- @param entry RTHHouseEntry|nil
--- @return boolean
function RTH.IsOtherPlayerHouse(entry)
    if not entry then return false end
    local owner = entry.ownerName or ""
    return owner ~= "" and not RTH.EqualsIgnoreCase(owner, GetDisplayName() or "")
end

--- Returns true if the given houseId corresponds to an unlocked collectible on this account.
--- @param houseId number|nil
--- @return boolean
function RTH.IsHouseUnlocked(houseId)
    local collectibleId = RTH.ResolveCollectibleMetadata(houseId)
    if collectibleId and IsCollectibleUnlocked then
        return IsCollectibleUnlocked(collectibleId) == true
    end
    return false
end

--- Returns true if the saved house record is owned by the currently logged-in account.
--- @param entry RTHHouseEntry|nil
--- @return boolean
function RTH.IsOwnHouse(entry)
    if not entry or RTH.IsOtherPlayerHouse(entry) then return false end
    if (entry.ownerName or "") ~= "" then
        return true
    end
    return RTH.IsHouseUnlocked(entry.houseId)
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
    if not entry then return "" end
    local nick = entry.nickname and zo_strtrim(entry.nickname) or ""
    if nick ~= "" then
        return nick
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
        lines[#lines + 1] = string.format(GetString(SI_RTH_TIP_HOUSE_PREFIX), entry.houseName)
    else
        lines[#lines + 1] = entry.houseName
    end

    local zoneName = RTH.GetHouseZoneName(entry.houseId)
    if zoneName ~= "" then
        lines[#lines + 1] = string.format(GetString(SI_RTH_TIP_ZONE_PREFIX), zoneName)
    end

    if isOtherPlayer then
        lines[#lines + 1] = string.format(GetString(SI_RTH_TIP_OWNER_PREFIX), entry.ownerName)
    elseif isOwnHouse then
        lines[#lines + 1] = GetString(SI_RTH_TIP_YOUR_HOUSE)
        local mode = RTH.GetArrivalMode(entry)
        local arrivalText = (mode == "both" and GetString(SI_RTH_TIP_ARRIVAL_BOTH)) or (mode == "out" and GetString(SI_RTH_TIP_ARRIVAL_OUT)) or GetString(SI_RTH_TIP_ARRIVAL_IN)
        lines[#lines + 1] = arrivalText
    else
        lines[#lines + 1] = GetString(SI_RTH_TIP_UNOWNED_PREVIEW)
    end

    local badge = RTH.GetEntryBindingBadge(entry)
    if badge ~= "" and entry.bindingSlot then
        lines[#lines + 1] = string.format(GetString(SI_RTH_TIP_BINDING_SLOT), entry.bindingSlot, badge)
    end

    return table.concat(lines, "\n")
end

--- Inserts a clickable chat link for a saved house record into the chat input box.
--- @param entry RTHHouseEntry|nil
function RTH.ShareHouseLink(entry)
    if not entry then return end
    RTH.InsertHouseChatLink(entry.houseId, entry.ownerName)
    RTH.DebugLog("Shared house link: %s", RTH.GetEntryLabel(entry))
end

local zoneNameCache = {}
local collectibleMetaCache = {}

--- Resolves collectible ID, formatted name, and icon texture path for a given houseId (cached in memory for the session).
--- @param houseId number|nil
--- @return number|nil collectibleId
--- @return string|nil collectibleName
--- @return string|nil collectibleIcon
function RTH.ResolveCollectibleMetadata(houseId)
    if not houseId or houseId <= 0 or not GetCollectibleIdForHouse or not GetCollectibleInfo then
        return nil, nil, nil
    end
    local cached = collectibleMetaCache[houseId]
    if cached ~= nil then
        return cached.id, cached.name, cached.icon
    end
    local collectibleId = GetCollectibleIdForHouse(houseId)
    if not collectibleId or collectibleId <= 0 then
        collectibleMetaCache[houseId] = false
        return nil, nil, nil
    end
    local rawName, _, icon = GetCollectibleInfo(collectibleId)
    local formattedName = (rawName and rawName ~= "") and ZO_CachedStrFormat("<<C:1>>", rawName) or nil
    local resolvedIcon  = (icon and icon ~= "") and icon or nil
    collectibleMetaCache[houseId] = { id = collectibleId, name = formattedName, icon = resolvedIcon }
    return collectibleId, formattedName, resolvedIcon
end

--- Resolves the formatted zone name where a house is located (cached in memory for the session).
--- @param houseId number
--- @return string
function RTH.GetHouseZoneName(houseId)
    if not houseId or houseId == 0 or not GetHouseFoundInZoneId then
        return ""
    end
    if zoneNameCache[houseId] ~= nil then
        return zoneNameCache[houseId]
    end
    local resolved = ""
    local zoneId = GetHouseFoundInZoneId(houseId)
    if zoneId and zoneId > 0 then
        local rawZone = GetZoneNameById(zoneId)
        if rawZone and rawZone ~= "" then
            resolved = ZO_CachedStrFormat("<<C:1>>", rawZone)
        end
    end
    zoneNameCache[houseId] = resolved
    return resolved
end

--- Resolves the formatted display name, collectible icon, and ownership state for a houseId.
--- @param houseId number
--- @param ownerName string
--- @return string houseName
--- @return string icon
--- @return boolean isOwned
local function ResolveCurrentHouseMetadata(houseId, ownerName)
    local _, cName, icon = RTH.ResolveCollectibleMetadata(houseId)
    local isOwned = false

    if ownerName == "" or RTH.EqualsIgnoreCase(ownerName, GetDisplayName() or "") then
        isOwned = RTH.IsHouseUnlocked(houseId)
    end

    local fallbackZone = GetZoneNameById(GetZoneId(GetUnitZoneIndex("player")))
    local houseName = cName
        or ((fallbackZone and fallbackZone ~= "") and fallbackZone or nil)
        or ("House #" .. houseId)
    local resolvedIcon = icon or RTH.GetLayout().fallbackIcon
    return houseName, resolvedIcon, isOwned
end

--- Returns the list of saved house records currently visible in the HUD.
--- @return RTHHouseEntry[]
function RTH.GetVisibleHudHouses()
    local visible = {}
    if not RTH.sv then return visible end
    for _, entry in ipairs(RTH.sv.houses) do
        if RTH.IsShownInHud(entry) then
            visible[#visible + 1] = entry
        end
    end
    return visible
end

--- Finds the first saved house matching `query` in Editor order (exact or prefix match in a single case-insensitive pass).
--- @param query string|nil
--- @return RTHHouseEntry|nil
function RTH.FindHouseByQuery(query)
    if not RTH.sv or not query then return nil end
    local trimmed = zo_strtrim(query)
    if trimmed == "" then return nil end

    local lowerQuery = string.lower(trimmed)
    local queryLen   = #lowerQuery

    for _, entry in ipairs(RTH.sv.houses) do
        local label = RTH.GetEntryLabel(entry)
        if string.sub(string.lower(label), 1, queryLen) == lowerQuery
            or string.sub(string.lower(entry.houseName or ""), 1, queryLen) == lowerQuery then
            return entry
        end
    end

    return nil
end

--- Captures the current house (own, previewed, or another player's) and appends it to SavedVariables.
function RTH.AddCurrentHouse()
    if not RTH.sv then return end

    local houseId = GetCurrentZoneHouseId()
    if not houseId or houseId == 0 then
        RTH.Log("FF4444", GetString(SI_RTH_ERR_MUST_BE_IN_HOUSE))
        return
    end

    local ownerName = GetCurrentHouseOwner() or ""
    local houseName, icon, isOwned = ResolveCurrentHouseMetadata(houseId, ownerName)

    for _, existing in ipairs(RTH.sv.houses) do
        if existing.houseId == houseId and RTH.EqualsIgnoreCase(existing.ownerName or "", ownerName) then
            RTH.Log("FFAA00", GetString(SI_RTH_WARN_ALREADY_IN_LIST), RTH.GetEntryLabel(existing))
            return
        end
    end

    local newEntry = {
        houseId     = houseId,
        houseName   = houseName,
        nickname    = "",
        ownerName   = ownerName,
        showInHud   = true,
        arrivalMode = "in",
        bindingSlot  = nil,
    }
    table.insert(RTH.sv.houses, newEntry)

    RTH.NotifyDataChanged()

    if RTH.IsOtherPlayerHouse(newEntry) then
        RTH.Log("00FF00", GetString(SI_RTH_MSG_ADDED_OTHER), houseName, ownerName)
    elseif not isOwned then
        RTH.Log("00FF00", GetString(SI_RTH_MSG_ADDED_PREVIEW), houseName)
    else
        RTH.Log("00FF00", GetString(SI_RTH_MSG_ADDED_OWN), houseName)
    end
end

--- Removes a saved house record by index and rebuilds the HUD and Edit windows.
--- @param index number
function RTH.RemoveHouseAt(index)
    if not RTH.sv or not RTH.sv.houses[index] then return end
    local removed = table.remove(RTH.sv.houses, index)
    RTH.NotifyDataChanged(nil, { refreshBindings = true })
    if removed then
        RTH.Log("FFD700", GetString(SI_RTH_MSG_REMOVED), RTH.GetEntryLabel(removed))
    end
end

--- Swaps two saved house entries by index and refreshes both windows.
--- @param indexA number
--- @param indexB number
function RTH.SwapHouseEntries(indexA, indexB)
    local houses = RTH.sv and RTH.sv.houses
    if not houses or not houses[indexA] or not houses[indexB] then return end
    houses[indexA], houses[indexB] = houses[indexB], houses[indexA]
    RTH.NotifyDataChanged(string.format("Reordered rows %d <-> %d", indexA, indexB))
end

