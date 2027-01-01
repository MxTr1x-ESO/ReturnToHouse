local RTH = ReturnToHouse

local SUBCOMMANDS = { "add", "editor", "settings", "debug", "help" }

local function PrintSlashHelp()
    RTH.Log("FFD700", "Available slash commands:")
    d("  |cFFD700/rth|r (or |cFFD700/returntohouse|r) — Toggle RtH HUD window visibility")
    d("  |cFFD700/rth <nickname>|r — Teleport directly to the matching saved house")
    d("  |cFFD700/rth add|r — Add the current house to your list")
    d("  |cFFD700/rth editor|r — Open or close the RtH Editor window")
    d("  |cFFD700/rth settings|r — Open the RtH settings panel")
    d("  |cFFD700/rth debug|r — Open the copy-pasteable RtH Debug window")
    d("  |cFFD700/rth help|r — Show this command list")
end

local function HandleSlashCommand(arg)
    if not RTH.sv then return end
    local trimmed = arg and zo_strtrim(arg) or ""
    RTH.DiagLog("Slash command: /rth%s", trimmed ~= "" and (" " .. trimmed) or "")

    if trimmed == "" then
        RTH.ToggleWindow()
        return
    end

    local cmd = string.lower(trimmed)
    if cmd == "add" then
        RTH.AddCurrentHouse()
    elseif cmd == "edit" or cmd == "editor" then
        RTH.ToggleEditWindow()
    elseif cmd == "settings" or cmd == "config" then
        RTH.OpenConfig()
    elseif cmd == "debug" or cmd == "diagnostics" or cmd == "diag" then
        RTH.ToggleDiagnosticsWindow()
    elseif cmd == "help" or cmd == "info" or cmd == "?" then
        PrintSlashHelp()
    else
        local match = RTH.FindHouseByQuery(trimmed)
        if match then
            RTH.JumpToEntry(match)
        else
            RTH.Log("FF4444", "No saved house matches \"%s\".", trimmed)
        end
    end
end

local function GetCurrentChatQuery()
    local editCtrl = CHAT_SYSTEM and CHAT_SYSTEM.textEntry and CHAT_SYSTEM.textEntry.editControl
    if not editCtrl then return "" end
    local text = editCtrl:GetText() or ""
    local argText = text:match("^/[%a]+%s+(.*)$")
    return argText and zo_strtrim(argText) or ""
end

local function BuildAutocompleteResults()
    local results    = {}
    local query      = GetCurrentChatQuery()
    local lowerQuery = string.lower(query)
    local queryLen   = #lowerQuery

    local function AddIfPrefixMatches(label)
        if not label or label == "" then return end
        local lowerLabel = string.lower(label)
        if queryLen == 0 or string.sub(lowerLabel, 1, queryLen) == lowerQuery then
            results[lowerLabel] = label
        end
    end

    for _, sub in ipairs(SUBCOMMANDS) do
        AddIfPrefixMatches(sub)
    end

    if queryLen > 0 and RTH.sv and RTH.sv.houses then
        for _, entry in ipairs(RTH.sv.houses) do
            AddIfPrefixMatches(RTH.GetEntryLabel(entry))
        end
    end

    return results
end

local function RegisterWithLibSlashCommander()
    local LSC = LibSlashCommander
    if not LSC or not LSC.Register then return false end

    local cmd = LSC:Register({ "/rth", "/returntohouse" }, HandleSlashCommand, "Return to House commands and quick house teleport")
    if not cmd then return false end

    if LSC.AutoCompleteProvider and cmd.SetAutoComplete then
        local provider = LSC.AutoCompleteProvider:New()
        provider.GetResultList = function()
            return BuildAutocompleteResults()
        end
        provider.HasDynamicResultList = function()
            return true
        end
        cmd:SetAutoComplete(provider)
    elseif cmd.AddSubCommand then
        for _, sub in ipairs(SUBCOMMANDS) do
            local subCmd = cmd:AddSubCommand()
            subCmd:AddAlias(sub)
            subCmd:SetCallback(function()
                HandleSlashCommand(sub)
            end)
        end
    end

    return true
end

--- Registers /returntohouse and /rth chat slash commands (with optional LibSlashCommander autocomplete).
function RTH.SetupSlashCommands()
    if not RegisterWithLibSlashCommander() then
        SLASH_COMMANDS["/returntohouse"] = HandleSlashCommand
        SLASH_COMMANDS["/rth"] = HandleSlashCommand
    end
end

