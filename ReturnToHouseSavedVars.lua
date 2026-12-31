local RTH = ReturnToHouse

--- @class RTHHouseEntry
--- @field houseId number
--- @field houseName string
--- @field nickname string
--- @field icon string
--- @field ownerName string
--- @field isOwned boolean|nil
--- @field showInHud boolean
--- @field arrivalMode "in"|"out"|"both"
--- @field hotkeySlot number|nil

--- @class RTHSavedVars
--- @field schemaVersion number
--- @field left number|nil
--- @field top number|nil
--- @field hidden boolean
--- @field locked boolean
--- @field bgAlpha number
--- @field buttonAlpha number
--- @field scale number
--- @field maxHudHouses number
--- @field maxEditorHouses number
--- @field showIcons boolean
--- @field showShareButton boolean
--- @field showHotkeyLabels boolean
--- @field tooltipDelay number
--- @field autohideInCombat boolean
--- @field autohideInPvpZones boolean
--- @field autohideInTrials boolean
--- @field autohideInDungeons boolean
--- @field houses RTHHouseEntry[]

--- @type RTHSavedVars
local DEFAULT_SAVED_VARS = {
    schemaVersion      = 1,
    left               = nil,
    top                = nil,
    hidden             = false,
    locked             = false,
    bgAlpha            = 0.85,
    buttonAlpha        = 1.0,
    scale              = 1.0,
    maxHudHouses       = 3,
    maxEditorHouses    = 5,
    showIcons          = true,
    showShareButton    = true,
    showHotkeyLabels   = true,
    tooltipDelay       = 1000,
    autohideInCombat   = true,
    autohideInPvpZones = true,
    autohideInTrials   = true,
    autohideInDungeons = true,
    houses             = {},
}

local VALID_ARRIVAL_MODES = {
    ["in"]   = true,
    ["out"]  = true,
    ["both"] = true,
}

--- Runs non-destructive SavedVariables schema upgrades across future v1.x releases.
--- @param sv RTHSavedVars
local function MigrateSavedVars(sv)
    if type(sv.houses) ~= "table" then
        sv.houses = {}
    end
    sv.schemaVersion = RTH.SCHEMA_VERSION
end

--- Validates and normalizes saved house entries on startup to guard against corrupted or legacy data.
--- @param sv RTHSavedVars
local function NormalizeHouseEntries(sv)
    local validHouses = {}
    local usedSlots   = {}

    for _, entry in ipairs(sv.houses) do
        if type(entry) == "table" and type(entry.houseId) == "number" and entry.houseId > 0 then
            entry.houseName   = (type(entry.houseName) == "string" and entry.houseName ~= "") and entry.houseName or ("House #" .. entry.houseId)
            entry.nickname    = (type(entry.nickname) == "string") and entry.nickname or ""
            entry.ownerName   = (type(entry.ownerName) == "string") and entry.ownerName or ""
            entry.showInHud   = (entry.showInHud ~= false)
            entry.arrivalMode = RTH.IsValidArrivalMode(entry.arrivalMode) and entry.arrivalMode or "in"
            entry.icon        = RTH.GetEntryIcon(entry)

            local slot = entry.hotkeySlot
            if type(slot) == "number" and slot >= 1 and slot <= RTH.MAX_HOTKEY_SLOTS and not usedSlots[slot] then
                usedSlots[slot] = true
                entry.hotkeySlot = slot
            else
                entry.hotkeySlot = nil
            end

            validHouses[#validHouses + 1] = entry
        end
    end

    sv.houses = validHouses
end

--- Clamps saved HUD coordinates within GuiRoot bounds so monitor/resolution changes never strand the window off-screen.
--- @param sv RTHSavedVars
function RTH.ClampHUDPositionToScreen(sv)
    if not sv or not sv.left or not sv.top or not ReturnToHouseHUD then return end
    local rootW = GuiRoot and GuiRoot:GetWidth() or 1920
    local rootH = GuiRoot and GuiRoot:GetHeight() or 1080
    local hudW  = ReturnToHouseHUD:GetWidth() or 235
    local hudH  = ReturnToHouseHUD:GetHeight() or 120

    sv.left = zo_clamp(sv.left, 0, math.max(0, rootW - hudW))
    sv.top  = zo_clamp(sv.top,  0, math.max(0, rootH - hudH))
end

--- Loads, migrates, and normalizes account-wide SavedVariables for the active megaserver.
--- @return RTHSavedVars
function RTH.InitializeSavedVars()
    local sv = ZO_SavedVars:NewAccountWide("ReturnToHouseSavedVars", 1, GetWorldName(), DEFAULT_SAVED_VARS)
    RTH.sv = sv
    MigrateSavedVars(sv)
    NormalizeHouseEntries(sv)
    return sv
end

