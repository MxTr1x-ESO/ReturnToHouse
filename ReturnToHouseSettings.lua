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
        lockCtrl.button:SetText(locked and "Unlock Windows" or "Lock Windows")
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
            text = "Return to House (RtH) is a lightweight add-on for saving and returning to houses you have visited — including your own homes, friend or guildmate residences, and unowned previews. Use the RtH Editor to set custom nicknames, arrival modes, keybindings, and HUD visibility.",
        },
        {
            type    = "button",
            name    = "Open HUD",
            tooltip = "Shows the RtH HUD window.",
            width   = "half",
            func    = function()
                RTH.overrideAutohide = true
                RTH.SetWindowHidden(false)
            end,
        },
        {
            type    = "button",
            name    = "Open Editor",
            tooltip = "Opens the RtH Editor window.",
            width   = "half",
            func    = function()
                RTH.OpenEditWindow()
            end,
        },
        {
            type      = "button",
            reference = ADDON_NAME .. "_LockWindowsBtn",
            name      = function()
                return (RTH.sv and RTH.sv.locked) and "Unlock Windows" or "Lock Windows"
            end,
            tooltip   = function()
                return (RTH.sv and RTH.sv.locked)
                    and "Unlocks the RtH HUD, Editor, and Debug windows so they can be repositioned."
                    or  "Locks the RtH HUD, Editor, and Debug windows in place."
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
            name      = "Recall Windows",
            tooltip   = "Unlocks and moves the RtH HUD, Editor, and Debug windows back to the center of your screen.",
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
            name      = "Window Appearance",
        },
        MakePercentSlider(
            "Background Opacity",
            "Adjusts the transparency of the RtH HUD and Editor window backgrounds (0% = fully transparent).",
            "bgAlpha",
            0
        ),
        MakePercentSlider(
            "Button Opacity",
            "Adjusts the transparency of the house row buttons in RtH.",
            "buttonAlpha",
            10
        ),
        MakePercentSlider(
            "Window Scale",
            "Scales the overall size of the RtH HUD and Editor windows.",
            "scale",
            75,
            150
        ),
        {
            type    = "slider",
            name    = "Maximum Visible Houses (HUD)",
            tooltip = "Sets how many houses are visible in the RtH HUD window before scrolling.",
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
            name    = "Maximum Visible Houses (Editor)",
            tooltip = "Sets how many houses are visible in the RtH Editor before scrolling.",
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
            name = "Behavior",
        },
        MakeBehaviorCheckbox(
            "Show House Icons in HUD",
            "Displays each house's collectible icon next to its name in the RtH HUD window.",
            "showIcons",
            RTH.ApplyAppearance
        ),
        MakeBehaviorCheckbox(
            "Show Share Button in HUD",
            "Displays the chat-link share icon button on each row in the RtH HUD window.",
            "showShareButton",
            RTH.RebuildHUD
        ),
        MakeBehaviorCheckbox(
            "Show Keybindings in HUD",
            "Displays the [Key] column to the left of house names in the RtH HUD window.",
            "showBindingLabels",
            RTH.RebuildHUD
        ),
        MakeBehaviorCheckbox(
            "Autohide in Combat",
            "Automatically hides the RtH HUD window while you are in combat.",
            "autohideInCombat",
            OnAutohideChanged
        ),
        MakeBehaviorCheckbox(
            "Autohide in PvP Zones",
            "Automatically hides the RtH HUD window in Cyrodiil, Imperial City, Battlegrounds, and other areas where teleporting is disabled.",
            "autohideInPvpZones",
            OnAutohideChanged
        ),
        MakeBehaviorCheckbox(
            "Autohide in Trials",
            "Automatically hides the RtH HUD window while you are inside a 12-player Trial.",
            "autohideInTrials",
            OnAutohideChanged
        ),
        MakeBehaviorCheckbox(
            "Autohide in Dungeons & Arenas",
            "Automatically hides the RtH HUD window while you are inside an instanced Dungeon or Arena.",
            "autohideInDungeons",
            OnAutohideChanged
        ),
        {
            type     = "slider",
            name     = "Tooltip Delay (seconds)",
            tooltip  = "Sets how long (in seconds) to hover over an RtH button before showing its tooltip (0 = instant).",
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
            name = "Usage Notes",
        },
        {
            type = "description",
            text = "• Keybindings are configured under |cFFD700Controls → Keybindings → Return to House|r and assigned to houses in the RtH Editor.\n• Traveling |cFFD700Outside (Out)|r of a house requires access to the surrounding overland zone (ESO Plus or owning the chapter/DLC); otherwise ESO opens its native store prompt. Use |cFFD700Inside (In)|r to enter directly.\n• Slash commands are available — type |cFFD700/rth help|r in chat for details.",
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
            { type = "header", name = "Reporting Bugs" },
            {
                type = "description",
                text = "Run |cFFD700/rth debug|r (or click below), reproduce the issue, click |cFFD700Select All|r, and press |cFFD700Ctrl+C|r to copy the log for GitHub or ESOUI.",
            },
            {
                type = "button",
                name = "Open Debug",
                tooltip = "Opens the RtH Debug window.",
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

