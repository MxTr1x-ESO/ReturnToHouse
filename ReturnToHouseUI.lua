local RTH = ReturnToHouse
RTH.EMPTY_HOUSES_MESSAGE = GetString(SI_RTH_EMPTY_HOUSES)
local MOVEMENT_CLOSE_EVENT = "ReturnToHouse_MovementClose"

--- Prints a prefixed chat message in the given hex color and mirrors it to Diagnostics when open.
--- @param colorHex string
--- @param fmt string
function RTH.Log(colorHex, fmt, ...)
    local msg = select("#", ...) > 0 and string.format(fmt, ...) or fmt
    d(string.format("|c%s[RTH]|r %s", colorHex, msg))
    if RTH.DebugLog then
        RTH.DebugLog("%s", msg)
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


local measureLabel

local function GetMeasureLabel(fontName)
    if not measureLabel then
        measureLabel = WINDOW_MANAGER:CreateControl("RTH_MeasureLabel", GuiRoot, CT_LABEL)
        measureLabel:SetHidden(true)
        measureLabel:SetMaxLineCount(1)
        measureLabel:SetWrapMode(TEXT_WRAP_MODE_ELLIPSIS)
    end
    measureLabel:SetFont(fontName or "ZoFontGame")
    return measureLabel
end

--- Measures the rendered pixel width of `text` in `fontName` using an unconstrained off-screen LabelControl.
--- @param fontName string|nil
--- @param text string|nil
--- @return number
function RTH.MeasureTextWidth(fontName, text)
    if not text or text == "" then return 0 end
    local label = GetMeasureLabel(fontName)
    label:SetText(text)
    return label:GetTextWidth()
end

--- Returns the scroll child container inside a window built from ReturnToHouseWindowTemplate.
--- @param frame Control
--- @return Control
function RTH.GetScrollChild(frame)
    local scroll = frame:GetNamedChild("Scroll")
    return scroll:GetNamedChild("ScrollChild")
end

--- Returns the HUD layout table (with safe defaults before HUD initialization).
--- @return table
function RTH.GetLayout()
    if ReturnToHouseHUD and ReturnToHouseHUD.layout then
        return ReturnToHouseHUD.layout
    end
    return {
        minWidth            = 235,
        maxWidth            = 560,
        buttonHeight        = 32,
        spacing             = 2,
        buttonHorizontalPad = 16,
        rowBasePad          = 18,
        scrollbarGutter     = 16,
        shareButtonWidth    = 28,
        dualArrivalWidth    = 56,
        topOffset           = 34,
        bottomPadding       = 10,
        minHeight           = 110,
        iconLeftPad         = 6,
        iconWidth           = 24,
        contentIconGap      = 8,
        contentEdgePad      = 10,
        contentRightPad     = -10,
        fallbackIcon        = "esoui/art/icons/poi/poi_group_house_owned.dds",
    }
end

--- Refreshes both the HUD and the Editor (when visible) after state or ordering mutations.
function RTH.RefreshAllWindows()
    RTH.RebuildHUD()
    if ReturnToHouseEditWindow and not ReturnToHouseEditWindow:IsHidden() then
        RTH.RebuildEditWindow()
    end
end

--- Centralizes house-list mutation synchronization (binding names, HUD/Editor rebuilds, and debug logging).
--- @param logMsg string|nil
--- @param opts { refreshBindings: boolean|nil, rebuildAll: boolean|nil }|nil
function RTH.NotifyDataChanged(logMsg, opts)
    if opts and opts.refreshBindings and RTH.RefreshBindingNames then
        RTH.RefreshBindingNames()
    end
    if opts and opts.rebuildAll == false then
        RTH.RebuildHUD()
    else
        RTH.RefreshAllWindows()
    end
    if RTH.RefreshDebugWindow then
        RTH.RefreshDebugWindow()
    end
    if logMsg and RTH.DebugLog then
        RTH.DebugLog("%s", logMsg)
    end
end

local function GetManagedWindows()
    return {
        { frame = ReturnToHouseHUD,         leftKey = "hudLeft",    topKey = "hudTop",    persistCenter = true  },
        { frame = ReturnToHouseEditWindow,  leftKey = "editorLeft", topKey = "editorTop", persistCenter = false },
        { frame = ReturnToHouseDebugWindow, leftKey = "debugLeft",  topKey = "debugTop",  persistCenter = false },
    }
end

--- Centers a window control on GuiRoot.
--- @param frame Control|nil
function RTH.CenterWindow(frame)
    if not frame then return end
    frame:ClearAnchors()
    frame:SetAnchor(CENTER, GuiRoot, CENTER, 0, 0)
end

--- Persists the current screen coordinates for any registered RtH window.
--- @param frame Control|nil
function RTH.SaveWindowPosition(frame)
    if not RTH.sv or not frame then return end
    for _, spec in ipairs(GetManagedWindows()) do
        if spec.frame == frame then
            RTH.sv[spec.leftKey] = frame:GetLeft()
            RTH.sv[spec.topKey]  = frame:GetTop()
            return
        end
    end
end

--- Restores and screen-clamps saved positions for all registered RtH windows on startup.
function RTH.RestoreAllWindowPositions()
    if not RTH.sv then return end
    for _, spec in ipairs(GetManagedWindows()) do
        local frame = spec.frame
        if frame then
            frame:ClearAnchors()
            if RTH.sv[spec.leftKey] and RTH.sv[spec.topKey] then
                RTH.ClampFramePositionToScreen(frame, RTH.sv, spec.leftKey, spec.topKey)
                frame:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, RTH.sv[spec.leftKey], RTH.sv[spec.topKey])
            else
                RTH.CenterWindow(frame)
                if spec.persistCenter then
                    RTH.sv[spec.leftKey] = frame:GetLeft()
                    RTH.sv[spec.topKey]  = frame:GetTop()
                end
            end
        end
    end
end

--- Centers all registered RtH windows and updates/clears their persisted coordinates.
function RTH.ResetAllWindowPositions()
    if not RTH.sv then return end
    for _, spec in ipairs(GetManagedWindows()) do
        local frame = spec.frame
        if frame then
            RTH.CenterWindow(frame)
            if spec.persistCenter then
                RTH.sv[spec.leftKey] = frame:GetLeft()
                RTH.sv[spec.topKey]  = frame:GetTop()
            else
                RTH.sv[spec.leftKey] = nil
                RTH.sv[spec.topKey]  = nil
            end
        end
    end
end

--- Attaches a delayed hover tooltip (static string or dynamic callback) to a control without overwriting existing handlers.
--- @param control Control|nil
--- @param textOrFn string|fun(self: Control):string|nil
function RTH.AttachTooltip(control, textOrFn)
    if not control then return end
    control:SetMouseEnabled(true)
    ZO_PreHookHandler(control, "OnMouseEnter", function(self)
        local text = (type(textOrFn) == "function") and textOrFn(self) or textOrFn
        if type(text) ~= "string" or text == "" then return end
        local delayMs = (RTH.sv and RTH.sv.tooltipDelay) or 1000
        zo_callLater(function()
            if MouseIsOver(self) then
                ZO_Tooltips_ShowTextTooltip(self, TOP, text)
            end
        end, delayMs)
    end)
    ZO_PreHookHandler(control, "OnMouseExit", function()
        ZO_Tooltips_HideTextTooltip()
    end)
end

--- Wires standard tooltips onto window header buttons (Add, Edit, Config, Close).
--- @param window Control|nil
--- @param addTooltip string|nil
function RTH.InitializeHeaderTooltips(window, addTooltip)
    local targets = window and { window } or { ReturnToHouseHUD, ReturnToHouseEditWindow, ReturnToHouseDebugWindow }
    for _, win in ipairs(targets) do
        if win and not win.headerTooltipsInitialized then
            win.headerTooltipsInitialized = true
            local addBtn    = win:GetNamedChild("Add")
            local editBtn   = win:GetNamedChild("Edit")
            local configBtn = win:GetNamedChild("Config")
            local closeBtn  = win:GetNamedChild("Close")

            if addBtn then
                RTH.AttachTooltip(addBtn, addTooltip or GetString(SI_RTH_TOOLTIP_ADD_HOUSE))
            end
            if editBtn then
                RTH.AttachTooltip(editBtn, GetString(SI_RTH_TOOLTIP_OPEN_EDITOR))
            end
            if configBtn then
                RTH.AttachTooltip(configBtn, GetString(SI_RTH_TOOLTIP_OPEN_SETTINGS))
            end
            if closeBtn then
                RTH.AttachTooltip(closeBtn, GetString(SI_RTH_TOOLTIP_CLOSE_WINDOW))
            end
        end
    end
end

--- Creates a standard ZO_ControlPool for virtual row templates inside a scroll child.
--- @param templateName string
--- @param parent Control
--- @param prefix string
--- @param initCallback fun(ctrl: Control, index: number)
--- @return ZO_ControlPool
function RTH.CreateRowPool(templateName, parent, prefix, initCallback)
    local pool = ZO_ControlPool:New(templateName, parent, prefix)
    pool:SetCustomFactoryBehavior(function(ctrl)
        local idx = ctrl:GetName():match("(%d+)$")
        initCallback(ctrl, tonumber(idx))
    end)
    pool:SetCustomResetBehavior(function(ctrl)
        ctrl:SetHidden(true)
    end)
    return pool
end

--- Measures the widest text across `items` using an unconstrained off-screen LabelControl and computes clamped window width.
--- @param fontOrPool string|ZO_ControlPool
--- @param items table[]
--- @param getTextOrLabelFn (fun(itemOrCtrl: any): any)|nil
--- @param getExtraWidthFn (fun(item: table): number)|nil
--- @param basePadding number
--- @param buffer number
--- @param minW number
--- @param maxW number
--- @return number
function RTH.ComputeDynamicWindowWidth(fontOrPool, items, getTextOrLabelFn, getExtraWidthFn, basePadding, buffer, minW, maxW)
    if not items or #items == 0 then
        return minW
    end

    local fontName = (type(fontOrPool) == "string") and fontOrPool or "ZoFontGame"
    local label = GetMeasureLabel(fontName)

    local maxNeeded = minW
    for _, item in ipairs(items) do
        local text = (type(fontOrPool) == "string" and getTextOrLabelFn)
            and getTextOrLabelFn(item)
            or  RTH.GetEntryLabel(item)
        label:SetText(text or "")
        local textW  = label:GetTextWidth()
        local extraW = getExtraWidthFn and getExtraWidthFn(item) or 0
        local needed = textW + basePadding + extraW + buffer
        if needed > maxNeeded then
            maxNeeded = needed
        end
    end

    return zo_clamp(math.ceil(maxNeeded), minW, maxW)
end

--- Creates or updates a centered empty-state label on a frame when `count == 0`.
--- @param frame Control
--- @param message string
--- @param font string
--- @param count number
function RTH.UpdateEmptyPlaceholder(frame, message, font, count)
    local emptyLabel = frame:GetNamedChild("EmptyLabel")
    if not emptyLabel then
        emptyLabel = WINDOW_MANAGER:CreateControl(frame:GetName() .. "EmptyLabel", frame, CT_LABEL)
        emptyLabel:SetMouseEnabled(false)
        emptyLabel:SetFont(font)
        emptyLabel:SetColor(0.75, 0.75, 0.75, 1)
        emptyLabel:SetHorizontalAlignment(TEXT_ALIGN_CENTER)
        emptyLabel:SetVerticalAlignment(TEXT_ALIGN_CENTER)
        emptyLabel:SetAnchor(TOPLEFT, frame, TOPLEFT, 12, 42)
        emptyLabel:SetAnchor(BOTTOMRIGHT, frame, BOTTOMRIGHT, -12, -12)
    end
    emptyLabel:SetText(message)
    emptyLabel:SetHidden(count > 0)
end

--- Sizes and populates a scrollable window from a pooled row list.
--- @param frame Control
--- @param scrollChild Control
--- @param pool ZO_ControlPool
--- @param count number
--- @param windowWidth number
--- @param rowWidth number
--- @param rowHeight number
--- @param spacing number
--- @param maxVisible number
--- @param topOffset number
--- @param bottomPadding number
--- @param refreshRowFn fun(ctrl: Control, index: number, rowWidth: number)
function RTH.FinalizeScrollableWindow(frame, scrollChild, pool, count, windowWidth, rowWidth, rowHeight, spacing, maxVisible, topOffset, bottomPadding, refreshRowFn)
    pool:ReleaseAllObjects()
    frame:SetWidth(windowWidth)

    if count == 0 then
        scrollChild:SetDimensions(rowWidth, 1)
        local emptyLabel = frame:GetNamedChild("EmptyLabel")
        local textH = 40
        if emptyLabel then
            frame:SetHeight(300)
            textH = emptyLabel:GetTextHeight()
        end
        frame:SetHeight(math.max(frame.layout.minHeight or 110, math.ceil(textH) + 64))
        return
    end

    local prevRow
    for i = 1, count do
        local row = pool:AcquireObject(i)
        row:ClearAnchors()
        if prevRow then
            row:SetAnchor(TOPLEFT, prevRow, BOTTOMLEFT, 0, spacing)
        else
            row:SetAnchor(TOPLEFT, scrollChild, TOPLEFT, 0, 0)
        end
        refreshRowFn(row, i, rowWidth)
        row:SetHidden(false)
        prevRow = row
    end

    local totalContentH  = (count * rowHeight) + ((count - 1) * spacing)
    local visibleRows    = math.min(count, maxVisible)
    local visibleScrollH = (visibleRows * rowHeight) + ((visibleRows - 1) * spacing)

    scrollChild:SetDimensions(rowWidth, totalContentH)
    frame:SetHeight(topOffset + visibleScrollH + bottomPadding)
end

--- Chains a list of right-side controls from right to left and returns the leftmost visible control.
--- @param parent Control
--- @param specs { ctrl: Control|nil, visible: boolean, gap: number|nil, edgeOffset: number|nil }[]
--- @return Control|nil leftmostVisible
function RTH.ChainRightControls(parent, specs)
    local prevRight
    for _, spec in ipairs(specs) do
        local ctrl = spec.ctrl
        if ctrl then
            ctrl:SetHidden(not spec.visible)
            if spec.visible then
                ctrl:ClearAnchors()
                if prevRight then
                    ctrl:SetAnchor(RIGHT, prevRight, LEFT, spec.gap or -4, 0)
                else
                    ctrl:SetAnchor(RIGHT, parent, RIGHT, spec.edgeOffset or -6, 0)
                end
                prevRight = ctrl
            end
        end
    end
    return prevRight
end

--- Anchors a row's primary content control between a left target (or icon/edge) and a right-side control.
--- @param contentCtrl Control
--- @param rowCtrl Control
--- @param iconCtrl Control|nil
--- @param showIcons boolean
--- @param rightTarget Control
--- @param rightOffset number
--- @param leftTarget Control|nil
--- @param leftOffset number|nil
function RTH.AnchorRowContent(contentCtrl, rowCtrl, iconCtrl, showIcons, rightTarget, rightOffset, leftTarget, leftOffset)
    if not contentCtrl or not rowCtrl then return end
    contentCtrl:ClearAnchors()
    if leftTarget then
        contentCtrl:SetAnchor(LEFT, leftTarget, RIGHT, leftOffset or 6, 0)
    elseif showIcons and iconCtrl then
        contentCtrl:SetAnchor(LEFT, iconCtrl, RIGHT, 8, 0)
    else
        contentCtrl:SetAnchor(LEFT, rowCtrl, LEFT, 10, 0)
    end
    contentCtrl:SetAnchor(RIGHT, rightTarget, rightTarget == rowCtrl and RIGHT or LEFT, rightOffset, 0)
end

--- Applies SavedVariables background opacity and scale to a window built from ReturnToHouseWindowTemplate.
--- @param frame Control|nil
function RTH.ApplyFrameStyle(frame)
if not frame or not RTH.sv then return end
local bg = frame:GetNamedChild("BG")
if bg then
bg:SetAlpha(RTH.sv.bgAlpha)
end
frame:SetScale(RTH.sv.scale)
end
--- Opens a standalone tool window in cursor mode and brings it to the top.
--- @param frame Control|nil
--- @param applyStyle boolean|nil
function RTH.ShowStandaloneWindow(frame, applyStyle)
if not frame or not RTH.sv then return end
RTH.EnsureCursorMode()
if applyStyle then
RTH.ApplyFrameStyle(frame)
end
frame:SetHidden(false)
frame:BringWindowToTop()
end
--- Releases any active EditBox focus and hides a standalone tool window.
--- @param frame Control|nil
--- @return boolean didClose
function RTH.HideStandaloneWindow(frame)
if not frame or frame:IsHidden() then return false end
local focused = WINDOW_MANAGER and WINDOW_MANAGER:GetFocusControl()
if focused then
focused:LoseFocus()
end
frame:SetHidden(true)
return true
end
