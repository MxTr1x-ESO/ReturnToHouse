local RTH = ReturnToHouse

--- Returns true when the player is in a PvP zone where fast-traveling to houses is disallowed.
--- @return boolean
function RTH.IsInPvpZone()
    return IsPlayerInAvAWorld() or IsActiveWorldBattleground()
end

--- Returns true when the player is inside a 12-player Trial.
--- @return boolean
function RTH.IsInTrialZone()
    return (IsPlayerInRaid and IsPlayerInRaid()) == true
end

--- Returns true when the player is inside an instanced 4-player Dungeon or Arena (excluding player houses).
--- @return boolean
function RTH.IsInDungeonOrArenaZone()
    if RTH.IsInTrialZone() then
        return false
    end
    local houseId = GetCurrentZoneHouseId and GetCurrentZoneHouseId()
    if houseId and houseId > 0 then
        return false
    end
    if GetMapContentType and MAP_CONTENT_DUNGEON then
        return GetMapContentType() == MAP_CONTENT_DUNGEON
    end
    return (IsUnitInDungeon and IsUnitInDungeon("player")) == true
end

--- Returns true (plus the active reason string) if any combat or zone condition should autohide the HUD.
--- @return boolean shouldHide
--- @return string|nil reason
function RTH.ShouldAutohide()
    local sv = RTH.sv
    if not sv then return false, nil end
    if sv.autohideInCombat and IsUnitInCombat("player") then return true, "combat" end
    if sv.autohideInPvpZones and RTH.IsInPvpZone() then return true, "pvp" end
    if sv.autohideInTrials and RTH.IsInTrialZone() then return true, "trial" end
    if sv.autohideInDungeons and RTH.IsInDungeonOrArenaZone() then return true, "dungeon" end
    return false, nil
end

--- Teleports the player into or outside of a saved house entry.
--- @param entry RTHHouseEntry|nil
--- @param forceOutside boolean|nil
function RTH.JumpToEntry(entry, forceOutside)
    if not entry then
        RTH.DebugLog("JumpToEntry aborted: entry is nil")
        return
    end

    if IsUnitInCombat and IsUnitInCombat("player") then
        RTH.DebugLog("JumpToEntry blocked: player is in combat")
        RTH.Log("FF4444", "Cannot teleport to a house while in combat.")
        return
    end

    local inPvp   = RTH.IsInPvpZone()
    local canJump = (not CanJumpToHouseFromCurrentLocation) or CanJumpToHouseFromCurrentLocation()
    if inPvp or not canJump then
        RTH.DebugLog("JumpToEntry blocked (inPvp=%s, canJump=%s)", tostring(inPvp), tostring(canJump))
        RTH.Log("FF4444", "Cannot teleport to a house from your current location.")
        return
    end

    local isOwnHouse = RTH.IsOwnHouse(entry)
    local isOtherPlayer = RTH.IsOtherPlayerHouse(entry)

    local jumpOutside = false
    if isOwnHouse then
        if forceOutside ~= nil then
            jumpOutside = (forceOutside == true)
        else
            jumpOutside = (RTH.GetArrivalMode(entry) == "out")
        end
    end

    RTH.DebugLog("JumpToEntry: %s (houseId=%d, owner=%s, outside=%s)",
        RTH.GetEntryLabel(entry),
        entry.houseId,
        isOtherPlayer and entry.ownerName or "self",
        tostring(jumpOutside))

    if isOtherPlayer then
        JumpToSpecificHouse(entry.ownerName, entry.houseId)
    else
        RequestJumpToHouse(entry.houseId, jumpOutside)
    end
end

