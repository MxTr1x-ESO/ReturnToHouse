local RTH = ReturnToHouse

--- @class RTHHouseEntry
--- @field houseId number
--- @field houseName string
--- @field nickname string
--- @field ownerName string
--- @field showInHud boolean
--- @field arrivalMode "in"|"out"|"both"
--- @field bindingSlot number|nil

--- @class RTHSavedVars
--- @field schemaVersion number
--- @field hudLeft number|nil
--- @field hudTop number|nil
--- @field editorLeft number|nil
--- @field editorTop number|nil
--- @field debugLeft number|nil
--- @field debugTop number|nil
--- @field hidden boolean
--- @field locked boolean
--- @field bgAlpha number
--- @field buttonAlpha number
--- @field scale number
--- @field maxHudHouses number
--- @field maxEditorHouses number
--- @field showIcons boolean
--- @field showShareButton boolean
--- @field showBindingLabels boolean
--- @field tooltipDelay number
--- @field autohideInCombat boolean
--- @field autohideInPvpZones boolean
--- @field autohideInTrials boolean
--- @field autohideInDungeons boolean
--- @field houses RTHHouseEntry[]

--- @type RTHSavedVars
local DEFAULT_SAVED_VARS = {
    schemaVersion      = 1,
    hudLeft            = nil,
    hudTop             = nil,
    editorLeft         = nil,
    editorTop          = nil,
    debugLeft          = nil,
    debugTop           = nil,
    hidden             = false,
    locked             = false,
    bgAlpha            = 0.85,
    buttonAlpha        = 1.0,
    scale              = 1.0,
    maxHudHouses       = 3,
    maxEditorHouses    = 5,
    showIcons          = true,
    showShareButton    = true,
    showBindingLabels   = true,
    tooltipDelay       = 1000,
    autohideInCombat   = true,
    autohideInPvpZones = true,
    autohideInTrials   = true,
    autohideInDungeons = true,
    houses             = {},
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
            entry.icon        = nil
            entry.isOwned     = nil

            local slot = entry.bindingSlot
            if type(slot) == "number" and slot >= 1 and slot <= RTH.MAX_BINDING_SLOTS and not usedSlots[slot] then
                usedSlots[slot] = true
                entry.bindingSlot = slot
            else
                entry.bindingSlot = nil
            end

            validHouses[#validHouses + 1] = entry
        end
    end

    sv.houses = validHouses
end

--- Clamps saved window coordinates within GuiRoot bounds so monitor/resolution changes never strand a window off-screen.
--- @param frame Control|nil
--- @param sv RTHSavedVars
--- @param leftKey string
--- @param topKey string
function RTH.ClampFramePositionToScreen(frame, sv, leftKey, topKey)
    if not frame or not sv or not sv[leftKey] or not sv[topKey] then return end
    local scale  = sv.scale or 1.0
    local rootW  = GuiRoot and GuiRoot:GetWidth() or 1920
    local rootH  = GuiRoot and GuiRoot:GetHeight() or 1080
    local frameW = (frame:GetWidth() or 235) * scale
    local frameH = (frame:GetHeight() or 120) * scale

    sv[leftKey] = zo_clamp(sv[leftKey], 0, math.max(0, rootW - frameW))
    sv[topKey]  = zo_clamp(sv[topKey],  0, math.max(0, rootH - frameH))
end

--- Clamps saved HUD coordinates within GuiRoot bounds.
--- @param sv RTHSavedVars
function RTH.ClampHUDPositionToScreen(sv)
    RTH.ClampFramePositionToScreen(ReturnToHouseHUD, sv, "hudLeft", "hudTop")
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

