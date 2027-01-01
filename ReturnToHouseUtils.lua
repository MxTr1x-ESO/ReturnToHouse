local RTH = ReturnToHouse
local MOVEMENT_CLOSE_EVENT = "ReturnToHouse_MovementClose"

--- Prints a prefixed chat message in the given hex color and mirrors it to Diagnostics when open.
--- @param colorHex string
--- @param fmt string
function RTH.Log(colorHex, fmt, ...)
    local msg = select("#", ...) > 0 and string.format(fmt, ...) or fmt
    d(string.format("|c%s[RTH]|r %s", colorHex, msg))
    if RTH.DiagLog then
        RTH.DiagLog("%s", msg)
    end
end

--- Performs a case-insensitive string equality check.
--- @param a string|nil
--- @param b string|nil
--- @return boolean
function RTH.EqualsIgnoreCase(a, b)
    if a == b then return true end
    if not a or not b then return false end
    return string.lower(a) == string.lower(b)
end

--- Switches to cursor mode ("hudui") whenever the game camera is not already in UI cursor mode.
function RTH.EnsureCursorMode()
    if IsGameCameraUIModeActive and not IsGameCameraUIModeActive() then
        if SCENE_MANAGER and SCENE_MANAGER.OnToggleHUDUIBinding then
            SCENE_MANAGER:OnToggleHUDUIBinding()
        elseif SCENE_MANAGER then
            SCENE_MANAGER:Show("hudui")
        end
    end
end

--- Formats an ESO housing link and inserts it into the chat input box (player presses Enter to send).
--- @param houseId number|nil
--- @param ownerName string|nil
function RTH.InsertHouseChatLink(houseId, ownerName)
    if not houseId or houseId == 0 then return end
    local resolvedOwner = (ownerName and ownerName ~= "") and ownerName or (GetDisplayName() or "")
    local link = string.format("|H%d:housing:%d:%s|h|h", LINK_STYLE_BRACKETS or 1, houseId, resolvedOwner)

    RTH.EnsureCursorMode()
    if ZO_LinkHandler_InsertLink then
        ZO_LinkHandler_InsertLink(link)
    elseif StartChatInput then
        StartChatInput(link)
    end
end

--- Unregisters active movement-close listeners.
function RTH.StopMovementClosePoll()
    EVENT_MANAGER:UnregisterForEvent(MOVEMENT_CLOSE_EVENT, EVENT_NEW_MOVEMENT_IN_UI_MODE)
    EVENT_MANAGER:UnregisterForUpdate(MOVEMENT_CLOSE_EVENT)
end

--- Closes `window` automatically via `onCloseFn` when the player moves in UI cursor mode or reticle mode.
--- @param window Control
--- @param onCloseFn fun()
function RTH.StartMovementClosePoll(window, onCloseFn)
    RTH.StopMovementClosePoll()
    local function CheckAndClose()
        if not window or window:IsHidden() then
            RTH.StopMovementClosePoll()
            return
        end
        onCloseFn()
    end
    EVENT_MANAGER:RegisterForEvent(MOVEMENT_CLOSE_EVENT, EVENT_NEW_MOVEMENT_IN_UI_MODE, CheckAndClose)
    EVENT_MANAGER:RegisterForUpdate(MOVEMENT_CLOSE_EVENT, 100, function()
        if IsPlayerMoving and IsPlayerMoving() then
            CheckAndClose()
        end
    end)
end

