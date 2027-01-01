local RTH = ReturnToHouse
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
    local collectibleId, cName, icon = RTH.ResolveCollectibleMetadata(houseId)
    local isOwned = false

    if collectibleId and (ownerName == "" or RTH.EqualsIgnoreCase(ownerName, GetDisplayName() or "")) then
        isOwned = IsCollectibleUnlocked and IsCollectibleUnlocked(collectibleId) or false
    end

    local houseName = cName
        or GetZoneNameById(GetZoneId(GetUnitZoneIndex("player")))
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
        RTH.Log("FF4444", "You must be inside a player house to add it.")
        return
    end

    local ownerName = GetCurrentHouseOwner() or ""
    local houseName, icon, isOwned = ResolveCurrentHouseMetadata(houseId, ownerName)

    for _, existing in ipairs(RTH.sv.houses) do
        if existing.houseId == houseId and RTH.EqualsIgnoreCase(existing.ownerName or "", ownerName) then
            RTH.Log("FFAA00", "%s is already in your list.", RTH.GetEntryLabel(existing))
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
        hotkeySlot  = nil,
    }
    table.insert(RTH.sv.houses, newEntry)

    RTH.RefreshAllWindows()

    if RTH.IsOtherPlayerHouse(newEntry) then
        RTH.Log("00FF00", "Added %s (%s).", houseName, ownerName)
    elseif not isOwned then
        RTH.Log("00FF00", "Added %s (Preview).", houseName)
    else
        RTH.Log("00FF00", "Added %s.", houseName)
    end
end

--- Removes a saved house record by index and rebuilds the HUD and Edit windows.
--- @param index number
function RTH.RemoveHouseAt(index)
    if not RTH.sv or not RTH.sv.houses[index] then return end
    local removed = table.remove(RTH.sv.houses, index)
    RTH.RefreshKeybindingNames()
    RTH.RefreshAllWindows()
    if removed then
        RTH.Log("FFD700", "Removed %s.", RTH.GetEntryLabel(removed))
    end
end

--- Swaps two saved house entries by index and refreshes both windows.
--- @param indexA number
--- @param indexB number
function RTH.SwapHouseEntries(indexA, indexB)
    local houses = RTH.sv and RTH.sv.houses
    if not houses or not houses[indexA] or not houses[indexB] then return end
    houses[indexA], houses[indexB] = houses[indexB], houses[indexA]
    RTH.RefreshAllWindows()
    RTH.DiagLog("Reordered rows %d <-> %d", indexA, indexB)
end

