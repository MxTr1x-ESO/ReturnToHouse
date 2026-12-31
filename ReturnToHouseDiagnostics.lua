local RTH = ReturnToHouse
local MAX_LOG_LINES = 100
local logEntries = {}
local isInitialized = false

local function GetLibraryVersionText(globalLib, manifestName)
    if not globalLib then
        return "not loaded"
    end

    if type(globalLib) == "table" and globalLib.version then
        return "r" .. tostring(globalLib.version)
    end

    local mgr = GetAddOnManager and GetAddOnManager()
    if mgr and mgr.GetNumAddOns and mgr.GetAddOnInfo then
        for i = 1, mgr:GetNumAddOns() do
            local name, _, _, _, _, state = mgr:GetAddOnInfo(i)
            if name == manifestName then
                local ver = mgr.GetAddOnVersion and mgr:GetAddOnVersion(i)
                if ver and ver > 0 then
                    return "v" .. tostring(ver)
                end
                return (state == ADDON_STATE_ENABLED) and "loaded" or "disabled"
            end
        end
    end

    return "loaded"
end

local function BuildSnapshotText()
    local totalHouses   = (RTH.sv and RTH.sv.houses and #RTH.sv.houses) or 0
    local visibleHouses = #RTH.GetVisibleHudHouses()
    local zoneId        = GetZoneId(GetUnitZoneIndex("player")) or 0
    local houseId       = (GetCurrentZoneHouseId and GetCurrentZoneHouseId()) or 0
    local lamStatus     = GetLibraryVersionText(LibAddonMenu2, "LibAddonMenu-2.0")
    local lscStatus     = GetLibraryVersionText(LibSlashCommander, "LibSlashCommander")
    local sv            = RTH.sv

    return table.concat({
        string.format("RtH Version: %s | ESO API: %d | Server: %s", RTH.ADDON_VERSION, GetAPIVersion(), GetWorldName()),
        string.format("Zone ID: %d | Current House ID: %d | In Combat: %s", zoneId, houseId, tostring(IsUnitInCombat("player"))),
        string.format("Saved Houses: %d total (%d shown in HUD)", totalHouses, visibleHouses),
        string.format("HUD Hidden: %s | Locked: %s | Override Autohide: %s",
            tostring(sv and sv.hidden),
            tostring(sv and sv.locked),
            tostring(RTH.overrideAutohide)),
        string.format("Scale: %d%% | BG Alpha: %d%% | Row Alpha: %d%%",
            sv and math.floor((sv.scale * 100) + 0.5) or 100,
            sv and math.floor((sv.bgAlpha * 100) + 0.5) or 85,
            sv and math.floor((sv.buttonAlpha * 100) + 0.5) or 100),
        string.format("LibAddonMenu-2.0: %s | LibSlashCommander: %s", lamStatus, lscStatus),
    }, "\n")
end

--- Rebuilds the copy-pasteable snapshot + live event log inside ReturnToHouseDiagnosticsWindow.
function RTH.RefreshDiagnosticsWindow()
    local win = ReturnToHouseDiagnosticsWindow
    if not win or win:IsHidden() then return end

    local outputBox = win:GetNamedChild("Output")
    if not outputBox then return end

    local logBody = (#logEntries > 0)
        and table.concat(logEntries, "\n")
        or  "(No events recorded yet — perform actions in RtH while this window is open.)"

    outputBox:SetText(BuildSnapshotText() .. "\n\n--- Live Event Log ---\n" .. logBody)
end

--- Appends a timestamped diagnostic message only while the Diagnostics window is open (zero overhead when closed).
--- @param fmt string
function RTH.DiagLog(fmt, ...)
    local win = ReturnToHouseDiagnosticsWindow
    if not win or win:IsHidden() then return end

    local msg = select("#", ...) > 0 and string.format(fmt, ...) or fmt
    local timestamp = GetTimeString and GetTimeString() or ""
    logEntries[#logEntries + 1] = string.format("[%s] %s", timestamp, msg)
    if #logEntries > MAX_LOG_LINES then
        table.remove(logEntries, 1)
    end
    RTH.RefreshDiagnosticsWindow()
end

local function EnsureDiagnosticsInitialized()
    if isInitialized or not ReturnToHouseDiagnosticsWindow then return end
    isInitialized = true

    local win        = ReturnToHouseDiagnosticsWindow
    local scroll     = win:GetNamedChild("Scroll")
    local outputBox  = win:GetNamedChild("Output")
    local selectBtn  = win:GetNamedChild("SelectAll")
    local refreshBtn = win:GetNamedChild("Refresh")
    local clearBtn   = win:GetNamedChild("Clear")

    if scroll then
        scroll:SetHidden(true)
    end

    if outputBox then
        outputBox:SetHandler("OnEscape", function(self)
            self:LoseFocus()
        end)
    end

    if selectBtn and outputBox then
        selectBtn:SetHandler("OnClicked", function()
            RTH.RefreshDiagnosticsWindow()
            outputBox:TakeFocus()
            outputBox:SelectAll()
        end)
        RTH.AttachTooltip(selectBtn, "Highlights all diagnostic text (press Ctrl+C to copy)")
    end

    if refreshBtn then
        refreshBtn:SetHandler("OnClicked", function()
            RTH.RefreshDiagnosticsWindow()
        end)
        RTH.AttachTooltip(refreshBtn, "Refreshes current zone, house, and window snapshot")
    end

    if clearBtn then
        clearBtn:SetHandler("OnClicked", function()
            logEntries = {}
            RTH.RefreshDiagnosticsWindow()
        end)
        RTH.AttachTooltip(clearBtn, "Clears the live event log")
    end
end

function RTH.OpenDiagnosticsWindow()
    if not ReturnToHouseDiagnosticsWindow or not RTH.sv then return end
    EnsureDiagnosticsInitialized()
    RTH.ShowStandaloneWindow(ReturnToHouseDiagnosticsWindow, true)
    RTH.RefreshDiagnosticsWindow()
end

function RTH.CloseDiagnosticsWindow()
    RTH.HideStandaloneWindow(ReturnToHouseDiagnosticsWindow)
end

function RTH.ToggleDiagnosticsWindow()
    if not ReturnToHouseDiagnosticsWindow then return end
    if ReturnToHouseDiagnosticsWindow:IsHidden() then
        RTH.OpenDiagnosticsWindow()
    else
        RTH.CloseDiagnosticsWindow()
    end
end

