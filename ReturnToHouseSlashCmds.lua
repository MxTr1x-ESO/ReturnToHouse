local RTH = ReturnToHouse

local SUBCOMMANDS = { "add", "editor", "settings", "debug", "help" }

local function PrintSlashHelp()
    RTH.Log("FFD700", GetString(SI_RTH_HELP_HEADER))
    d(GetString(SI_RTH_HELP_TOGGLE))
    d(GetString(SI_RTH_HELP_NICKNAME))
    d(GetString(SI_RTH_HELP_ADD))
    d(GetString(SI_RTH_HELP_EDITOR))
    d(GetString(SI_RTH_HELP_SETTINGS))
    d(GetString(SI_RTH_HELP_DEBUG))
    d(GetString(SI_RTH_HELP_HELP))
end

local function HandleSlashCommand(arg)
    if not RTH.sv then return end
    local trimmed = arg and zo_strtrim(arg) or ""
    RTH.DebugLog("Slash command: /rth%s", trimmed ~= "" and (" " .. trimmed) or "")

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
        RTH.OpenSettings()
    elseif cmd == "debug" or cmd == "diagnostics" or cmd == "diag" then
        RTH.ToggleDebugWindow()
    elseif cmd == "help" or cmd == "info" or cmd == "?" then
        PrintSlashHelp()
    else
        local match = RTH.FindHouseByQuery(trimmed)
        if match then
            RTH.JumpToEntry(match)
        else
            RTH.Log("FF4444", GetString(SI_RTH_ERR_NO_HOUSE_MATCH), trimmed)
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

    local cmd = LSC:Register({ "/rth", "/returntohouse" }, HandleSlashCommand, GetString(SI_RTH_LSC_DESCRIPTION))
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

