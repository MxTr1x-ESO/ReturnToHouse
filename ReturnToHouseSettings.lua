local RTH = ReturnToHouse
local ADDON_NAME = RTH.ADDON_NAME
local PANEL_NAME = ADDON_NAME .. "Options"

--- Refreshes dynamic control labels and tooltips in the LibAddonMenu-2.0 panel if created.
function RTH.RefreshSettingsPanel()
    if CALLBACK_MANAGER and RTH.optionsPanel then
        CALLBACK_MANAGER:FireCallbacks("LAM-RefreshPanel", RTH.optionsPanel)
    end
    local lockCtrl = _G[ADDON_NAME .. "_LockWindowsBtn"]
    if lockCtrl and lockCtrl.button then
        local locked = RTH.sv and RTH.sv.locked
        lockCtrl.button:SetText(locked and GetString(SI_RTH_SETTINGS_UNLOCK_WINDOWS) or GetString(SI_RTH_SETTINGS_LOCK_WINDOWS))
    end
end

local function MakePercentSlider(name, tooltip, svKey, minPct, maxPct)
    return {
        type    = "slider",
        name    = name,
        tooltip = tooltip,
        min     = minPct,
        max     = maxPct or 100,
        step    = 5,
        getFunc = function() return math.floor((RTH.sv[svKey] * 100) + 0.5) end,
        setFunc = function(pct)
            RTH.sv[svKey] = pct / 100
            RTH.ApplyAppearance()
        end,
    }
end

local function MakeBehaviorCheckbox(name, tooltip, svKey, onChangedFn)
    return {
        type    = "checkbox",
        name    = name,
        tooltip = tooltip,
        getFunc = function() return RTH.sv[svKey] ~= false end,
        setFunc = function(val)
            RTH.sv[svKey] = val
            onChangedFn()
        end,
    }
end

local function BuildIntroOptions()
    return {
        {
            type = "description",
            text = GetString(SI_RTH_SETTINGS_INTRO),
        },
        {
            type    = "button",
            name    = GetString(SI_RTH_SETTINGS_OPEN_HUD),
            tooltip = GetString(SI_RTH_SETTINGS_OPEN_HUD_TIP),
            width   = "half",
            func    = function()
                RTH.overrideAutohide = true
                RTH.SetWindowHidden(false)
            end,
        },
        {
            type    = "button",
            name    = GetString(SI_RTH_SETTINGS_OPEN_EDITOR),
            tooltip = GetString(SI_RTH_SETTINGS_OPEN_EDITOR_TIP),
            width   = "half",
            func    = function()
                RTH.OpenEditWindow()
            end,
        },
        {
            type      = "button",
            reference = ADDON_NAME .. "_LockWindowsBtn",
            name      = function()
                return (RTH.sv and RTH.sv.locked) and GetString(SI_RTH_SETTINGS_UNLOCK_WINDOWS) or GetString(SI_RTH_SETTINGS_LOCK_WINDOWS)
            end,
            tooltip   = function()
                return (RTH.sv and RTH.sv.locked)
                    and GetString(SI_RTH_SETTINGS_UNLOCK_TIP)
                    or  GetString(SI_RTH_SETTINGS_LOCK_TIP)
            end,
            width     = "half",
            func      = function()
                RTH.SetWindowLocked(not RTH.sv.locked)
                RTH.RefreshSettingsPanel()
            end,
        },
        {
            type      = "button",
            reference = ADDON_NAME .. "_RecallWindowsBtn",
            name      = GetString(SI_RTH_SETTINGS_RECALL),
            tooltip   = GetString(SI_RTH_SETTINGS_RECALL_TIP),
            width     = "half",
            func      = RTH.ResetWindowPosition,
        },
    }
end

local function BuildAppearanceOptions()
    return {
        {
            type      = "header",
            reference = ADDON_NAME .. "_AppearanceHeader",
            name      = GetString(SI_RTH_SETTINGS_APPEARANCE_HDR),
        },
        MakePercentSlider(
            GetString(SI_RTH_SETTINGS_BG_ALPHA),
            GetString(SI_RTH_SETTINGS_BG_ALPHA_TIP),
            "bgAlpha",
            0
        ),
        MakePercentSlider(
            GetString(SI_RTH_SETTINGS_BTN_ALPHA),
            GetString(SI_RTH_SETTINGS_BTN_ALPHA_TIP),
            "buttonAlpha",
            10
        ),
        MakePercentSlider(
            GetString(SI_RTH_SETTINGS_SCALE),
            GetString(SI_RTH_SETTINGS_SCALE_TIP),
            "scale",
            75,
            150
        ),
        {
            type    = "slider",
            name    = GetString(SI_RTH_SETTINGS_MAX_HUD),
            tooltip = GetString(SI_RTH_SETTINGS_MAX_HUD_TIP),
            min     = 3,
            max     = 30,
            step    = 1,
            getFunc = function() return RTH.sv.maxHudHouses end,
            setFunc = function(count)
                RTH.sv.maxHudHouses = count
                RTH.RebuildHUD()
            end,
        },
        {
            type    = "slider",
            name    = GetString(SI_RTH_SETTINGS_MAX_EDITOR),
            tooltip = GetString(SI_RTH_SETTINGS_MAX_EDITOR_TIP),
            min     = 3,
            max     = 30,
            step    = 1,
            getFunc = function() return RTH.sv.maxEditorHouses end,
            setFunc = function(count)
                RTH.sv.maxEditorHouses = count
                if ReturnToHouseEditWindow and not ReturnToHouseEditWindow:IsHidden() then
                    RTH.RebuildEditWindow()
                end
            end,
        },
    }
end

local function BuildBehaviorOptions()
    local function OnAutohideChanged()
        RTH.RefreshWindowVisibility(true)
    end

    return {
        {
            type = "header",
            name = GetString(SI_RTH_SETTINGS_BEHAVIOR_HDR),
        },
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_SHOW_ICONS),
            GetString(SI_RTH_SETTINGS_SHOW_ICONS_TIP),
            "showIcons",
            RTH.ApplyAppearance
        ),
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_SHOW_SHARE),
            GetString(SI_RTH_SETTINGS_SHOW_SHARE_TIP),
            "showShareButton",
            RTH.RebuildHUD
        ),
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_SHOW_BINDINGS),
            GetString(SI_RTH_SETTINGS_SHOW_BINDINGS_TIP),
            "showBindingLabels",
            RTH.RebuildHUD
        ),
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_AUTOHIDE_COMBAT),
            GetString(SI_RTH_SETTINGS_AUTOHIDE_COMBAT_TIP),
            "autohideInCombat",
            OnAutohideChanged
        ),
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_AUTOHIDE_PVP),
            GetString(SI_RTH_SETTINGS_AUTOHIDE_PVP_TIP),
            "autohideInPvpZones",
            OnAutohideChanged
        ),
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_AUTOHIDE_TRIAL),
            GetString(SI_RTH_SETTINGS_AUTOHIDE_TRIAL_TIP),
            "autohideInTrials",
            OnAutohideChanged
        ),
        MakeBehaviorCheckbox(
            GetString(SI_RTH_SETTINGS_AUTOHIDE_DUNGEON),
            GetString(SI_RTH_SETTINGS_AUTOHIDE_DUNGEON_TIP),
            "autohideInDungeons",
            OnAutohideChanged
        ),
        {
            type     = "slider",
            name     = GetString(SI_RTH_SETTINGS_TOOLTIP_DELAY),
            tooltip  = GetString(SI_RTH_SETTINGS_TOOLTIP_DELAY_TIP),
            min      = 0,
            max      = 2.5,
            step     = 0.1,
            decimals = 1,
            getFunc  = function() return RTH.sv.tooltipDelay / 1000 end,
            setFunc  = function(sec)
                RTH.sv.tooltipDelay = math.floor((sec * 1000) + 0.5)
            end,
        },
    }
end

local function BuildUsageNotesOptions()
    return {
        {
            type = "header",
            name = GetString(SI_RTH_SETTINGS_NOTES_HDR),
        },
        {
            type = "description",
            text = GetString(SI_RTH_SETTINGS_NOTES_TEXT),
        },
    }
end

--- Registers and populates the LibAddonMenu-2.0 settings panel.
function RTH.SetupSettingsMenu()
    local LAM = LibAddonMenu2
    if not LAM then return end

    RTH.optionsPanel = LAM:RegisterAddonPanel(PANEL_NAME, {
        type        = "panel",
        name        = "Return to House",
        displayName = "|cFFD700Return to House|r",
        author      = RTH.ADDON_AUTHOR,
        version     = RTH.ADDON_VERSION,
    })

    if CALLBACK_MANAGER then
        CALLBACK_MANAGER:RegisterCallback("LAM-PanelControlsCreated", function(panel)
            if panel ~= RTH.optionsPanel then return end
            local function NudgeControlTop(refName, deltaY)
                local ctrl = _G[refName]
                if ctrl then
                    local valid, point, relTo, relPoint, offsetX, offsetY = ctrl:GetAnchor(0)
                    if valid then
                        ctrl:ClearAnchors()
                        ctrl:SetAnchor(point, relTo, relPoint, offsetX, offsetY + deltaY)
                    end
                end
            end
            NudgeControlTop(ADDON_NAME .. "_LockWindowsBtn", -22)
            NudgeControlTop(ADDON_NAME .. "_AppearanceHeader", -18)
            RTH.RefreshSettingsPanel()
        end)
    end

    local options = {}
    for _, section in ipairs({
        BuildIntroOptions(),
        BuildAppearanceOptions(),
        BuildBehaviorOptions(),
        BuildUsageNotesOptions(),
        {
            { type = "header", name = GetString(SI_RTH_SETTINGS_BUGS_HDR) },
            {
                type = "description",
                text = GetString(SI_RTH_SETTINGS_BUGS_TEXT),
            },
            {
                type = "button",
                name = GetString(SI_RTH_SETTINGS_OPEN_DEBUG),
                tooltip = GetString(SI_RTH_SETTINGS_OPEN_DEBUG_TIP),
                width = "half",
                func = function() RTH.ToggleDebugWindow() end,
            },
        },
    }) do
        for _, opt in ipairs(section) do
            options[#options + 1] = opt
        end
    end

    LAM:RegisterOptionControls(PANEL_NAME, options)
end

