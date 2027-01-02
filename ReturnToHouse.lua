local ADDON_NAME    = "ReturnToHouse"
local ADDON_AUTHOR  = "MxTr1x"
local ADDON_VERSION = "1.0.0"

--- @class ReturnToHouseNamespace
--- @field sv RTHSavedVars|nil
--- @field optionsPanel Control|nil
--- @field overrideAutohide boolean
--- @field MAX_BINDING_SLOTS number
--- @field SCHEMA_VERSION number
local RTH = {
    ADDON_NAME       = ADDON_NAME,
    ADDON_AUTHOR     = ADDON_AUTHOR,
    ADDON_VERSION    = ADDON_VERSION,
    MAX_BINDING_SLOTS = 10,
    SCHEMA_VERSION   = 1,
    optionsPanel     = nil,
    sv               = nil,
    overrideAutohide = false,
}
ReturnToHouse = RTH

local sceneFragment
local lastLoggedHudVisible

local function CenterWindow(frame)
    if not frame then return end
    frame:ClearAnchors()
    frame:SetAnchor(CENTER, GuiRoot, CENTER, 0, 0)
end

--- Refreshes HUD visibility based on hidden state, combat preference, and zone restrictions.
--- @param clearOverride boolean|nil
function RTH.RefreshWindowVisibility(clearOverride)
    if clearOverride then
        RTH.overrideAutohide = false
    end
    if sceneFragment then
        sceneFragment:Refresh()
    end
    if RTH.sv and ReturnToHouseHUD then
        local autohide, reason = RTH.ShouldAutohide()
        local shouldShow = (not RTH.sv.hidden) and (RTH.overrideAutohide or not autohide)
        ReturnToHouseHUD:SetHidden(not shouldShow)

        if lastLoggedHudVisible ~= shouldShow then
            lastLoggedHudVisible = shouldShow
            local why = RTH.sv.hidden and "user hidden"
                or (autohide and not RTH.overrideAutohide and ("autohide: " .. (reason or "active")))
                or (RTH.overrideAutohide and "manual override" or "normal")
            RTH.DebugLog("HUD visibility -> %s (%s)", shouldShow and "shown" or "hidden", why)
        end

        if RTH.RefreshDebugWindow then
            RTH.RefreshDebugWindow()
        end
    end
end


--- Updates visibility state and refreshes the HUD scene fragment.
--- @param hidden boolean
function RTH.SetWindowHidden(hidden)
    if not RTH.sv then return end
    RTH.sv.hidden = hidden
    if hidden then
        RTH.overrideAutohide = false
    end
    RTH.RefreshWindowVisibility()
end

--- Toggles HUD visibility; unhides temporarily if currently suppressed by an autohide condition.
function RTH.ToggleWindow()
    if not RTH.sv then return end
    local isCurrentlyHidden = RTH.sv.hidden or (not RTH.overrideAutohide and RTH.ShouldAutohide())
    if isCurrentlyHidden then
        RTH.EnsureCursorMode()
        RTH.overrideAutohide = true
        RTH.SetWindowHidden(false)
    else
        RTH.SetWindowHidden(true)
    end
end

--- Updates movability for all RtH windows so none can be repositioned when locked.
--- @param locked boolean
function RTH.SetWindowLocked(locked)
    if not RTH.sv then return end
    local changed = (RTH.sv.locked ~= locked)
    RTH.sv.locked = locked
    for _, frame in ipairs({ ReturnToHouseHUD, ReturnToHouseEditWindow, ReturnToHouseDebugWindow }) do
        if frame then
            frame:SetMouseEnabled(true)
            frame:SetMovable(not locked)
        end
    end
    if changed and RTH.DebugLog then
        RTH.DebugLog("Windows %s", locked and "locked" or "unlocked")
    end
end

--- Moves all RtH windows back to the center of the screen, unlocks them, and makes the HUD visible.
function RTH.ResetWindowPosition()
    if not RTH.sv then return end

    CenterWindow(ReturnToHouseHUD)
    RTH.sv.hudLeft = ReturnToHouseHUD:GetLeft()
    RTH.sv.hudTop  = ReturnToHouseHUD:GetTop()

    CenterWindow(ReturnToHouseEditWindow)
    RTH.sv.editorLeft = nil
    RTH.sv.editorTop  = nil

    CenterWindow(ReturnToHouseDebugWindow)
    RTH.sv.debugLeft = nil
    RTH.sv.debugTop  = nil

    RTH.SetWindowLocked(false)
    RTH.SetWindowHidden(false)
    if RTH.RefreshSettingsPanel then
        RTH.RefreshSettingsPanel()
    end
    RTH.Log("FFD700", "Window positions reset.")
end

--- Opens the LibAddonMenu-2.0 settings panel for Return to House.
function RTH.OpenSettings()
    if LibAddonMenu2 and RTH.optionsPanel then
        LibAddonMenu2:OpenToPanel(RTH.optionsPanel)
    else
        RTH.Log("FF4444", "LibAddonMenu-2.0 settings panel is not available.")
    end
end

--- Title-bar "+" button handler to capture and add the current house.
function RTH.OnAddHouseClicked()
    RTH.AddCurrentHouse()
end

--- Title-bar "X" close button handler shared by HUD, Editor, and Debug frames.
--- @param frame Control
function RTH.OnWindowCloseClicked(frame)
    if frame == ReturnToHouseEditWindow then
        RTH.CloseEditWindow()
    elseif frame == ReturnToHouseDebugWindow then
        RTH.CloseDebugWindow()
    else
        RTH.SetWindowHidden(true)
    end
end

--- XML OnMoveStop callback to persist HUD window coordinates.
--- @param frame Control
function RTH.OnHUDMoveStop(frame)
    if not RTH.sv or not frame then return end
    RTH.sv.hudLeft = frame:GetLeft()
    RTH.sv.hudTop  = frame:GetTop()
end

--- XML OnMoveStop callback to persist Editor window coordinates.
--- @param frame Control
function RTH.OnEditMoveStop(frame)
    if not RTH.sv or not frame then return end
    RTH.sv.editorLeft = frame:GetLeft()
    RTH.sv.editorTop  = frame:GetTop()
end

--- XML OnMoveStop callback to persist Debug window coordinates.
--- @param frame Control
function RTH.OnDebugMoveStop(frame)
    if not RTH.sv or not frame then return end
    RTH.sv.debugLeft = frame:GetLeft()
    RTH.sv.debugTop  = frame:GetTop()
end

local function RegisterConfirmationDialogs()
    ZO_Dialogs_RegisterCustomDialog("RETURNTOHOUSE_CONFIRM_DELETE", {
        title = { text = "Remove House" },
        mainText = { text = "Are you sure you want to remove |cFFD700<<1>>|r from your list?" },
        buttons = {
            {
                text = SI_DIALOG_YES,
                callback = function(dialog)
                    local index = dialog.data and dialog.data.index
                    if index then
                        RTH.RemoveHouseAt(index)
                    end
                end,
            },
            { text = SI_DIALOG_NO },
        },
        finishedCallback = function()
            zo_callLater(function()
                if ReturnToHouseEditWindow and not ReturnToHouseEditWindow:IsHidden() then
                    RTH.EnsureCursorMode()
                end
            end, 50)
        end,
    })
end

local function RegisterRuntimeEvents(sv)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PLAYER_COMBAT_STATE, function(_, inCombat)
        if sv.autohideInCombat then
            RTH.RefreshWindowVisibility(inCombat == true)
        end
    end)

    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PLAYER_ACTIVATED, function()
        RTH.CloseEditWindow()
        RTH.RefreshWindowVisibility(true)
        if RTH.DebugLog then
            RTH.DebugLog("Zone activated (zoneId=%d, houseId=%d)", GetZoneId(GetUnitZoneIndex("player")) or 0, (GetCurrentZoneHouseId and GetCurrentZoneHouseId()) or 0)
        end
    end)

    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PREPARE_FOR_JUMP, function()
        RTH.CloseEditWindow()
    end)

    local function OnKeybindingsChanged()
        RTH.RefreshAllWindows()
    end
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_KEYBINDINGS_LOADED, OnKeybindingsChanged)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_KEYBINDING_SET, OnKeybindingsChanged)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_KEYBINDING_CLEARED, OnKeybindingsChanged)
end

EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED, function(_, addonName)
    if addonName ~= ADDON_NAME then return end
    EVENT_MANAGER:UnregisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED)

    RegisterConfirmationDialogs()

    local sv = RTH.InitializeSavedVars()

    ReturnToHouseHUD:ClearAnchors()
    local function RestoreSavedPosition(frame, leftKey, topKey)
        if not frame then return end
        frame:ClearAnchors()
        if sv[leftKey] and sv[topKey] then
            RTH.ClampFramePositionToScreen(frame, sv, leftKey, topKey)
            frame:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, sv[leftKey], sv[topKey])
        else
            CenterWindow(frame)
        end
    end

    RestoreSavedPosition(ReturnToHouseHUD, "hudLeft", "hudTop")
    if not sv.hudLeft or not sv.hudTop then
        sv.hudLeft = ReturnToHouseHUD:GetLeft()
        sv.hudTop  = ReturnToHouseHUD:GetTop()
    end
    RestoreSavedPosition(ReturnToHouseEditWindow, "editorLeft", "editorTop")
    RestoreSavedPosition(ReturnToHouseDebugWindow, "debugLeft", "debugTop")

    sceneFragment = ZO_HUDFadeSceneFragment:New(ReturnToHouseHUD)
    sceneFragment:SetConditional(function()
        if sv.hidden then return false end
        if not RTH.overrideAutohide and RTH.ShouldAutohide() then return false end
        return true
    end)

    HUD_SCENE:AddFragment(sceneFragment)
    HUD_UI_SCENE:AddFragment(sceneFragment)

    RegisterRuntimeEvents(sv)

    RTH.SetWindowLocked(sv.locked)
    RTH.InitializeHeaderTooltips()
    RTH.SetupSlashCommands()
    RTH.RefreshBindingNames()
    RTH.ApplyAppearance()
    RTH.SetupSettingsMenu()
end)

