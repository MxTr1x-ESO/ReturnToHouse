local RTH = ReturnToHouse
local EDIT_NON_TEXT_WIDTH = 915
local editPool
local currentEditWidth

local HEADER_TO_ROW_FIELD = {
    { header = "HeaderName",      field = "editBox",       xOffset = -2 },
    { header = "HeaderHouseName", field = "houseNameCtrl", xOffset = 0 },
    { header = "HeaderZone",      field = "zoneLabel",     xOffset = 0 },
    { header = "HeaderOwner",     field = "ownerLabel",    xOffset = 0 },
    { header = "HeaderArrival",   field = "arrivalBtn",    xOffset = 0 },
    { header = "HeaderShowInHud", field = "showInHudBtn",  xOffset = 0 },
    { header = "HeaderSlot",      field = "slotBtn",       xOffset = 0 },
    { header = "HeaderHotkey",    field = "hotkeyLabel",   xOffset = 0 },
    { header = "HeaderShare",     field = "shareBtn",      xOffset = -2 },
}

local function GetEditPool(scrollChild)
    if not editPool then
        editPool = RTH.CreateRowPool("ReturnToHouseEditRowTemplate", scrollChild, "Row", RTH.InitializeEditRow)
    end
    return editPool
end

--- Returns the current active inner row width for the Editor window.
--- @return number
function RTH.GetCurrentEditRowWidth()
    local layout = ReturnToHouseEditWindow.layout
    local winW   = currentEditWidth or layout.minWidth or 1060
    return winW - layout.rowHorizontalPad
end

local function ComputeEditWidthForCurrentData(pool)
    local layout = ReturnToHouseEditWindow.layout
    return RTH.ComputeDynamicWindowWidth(
        pool,
        RTH.sv.houses,
        function(firstRow) return firstRow.houseNameCtrl end,
        nil,
        EDIT_NON_TEXT_WIDTH,
        9,
        layout.minWidth or 1060,
        layout.maxWidth or 1510
    )
end

local function AnchorHeadersToFirstRow(pool, count)
    local win = ReturnToHouseEditWindow
    if not win then return end

    local firstRow = (count > 0) and pool:GetActiveObject(1) or nil
    local winLeft  = win:GetLeft() or 0

    for _, spec in ipairs(HEADER_TO_ROW_FIELD) do
        local headerCtrl = win:GetNamedChild(spec.header)
        if headerCtrl then
            local targetCtrl = firstRow and firstRow[spec.field]
            if targetCtrl then
                local colOffsetX = (targetCtrl:GetLeft() - winLeft) + spec.xOffset
                headerCtrl:ClearAnchors()
                headerCtrl:SetAnchor(TOPLEFT, win, TOPLEFT, colOffsetX, 40)
                headerCtrl:SetHidden(false)
            else
                headerCtrl:SetHidden(true)
            end
        end
    end
end

--- Commits all active Edit window rows into SavedVariables and refreshes the HUD if any changed.
function RTH.CommitEditWindowChanges()
    if not RTH.sv or not editPool then return end
    local anyChanged = false
    for index, row in pairs(editPool:GetActiveObjects()) do
        if RTH.CommitEditRow(row, index, true) then
            anyChanged = true
        end
    end
    if anyChanged then
        RTH.RebuildHUD()
    end
end

--- Rebuilds and resizes the standalone Edit window.
--- @param recalculateWidth boolean|nil
function RTH.RebuildEditWindow(recalculateWidth)
    if not ReturnToHouseEditWindow or not RTH.sv then return end
    local layout      = ReturnToHouseEditWindow.layout
    local scrollChild = RTH.GetScrollChild(ReturnToHouseEditWindow)
    local pool        = GetEditPool(scrollChild)
    local count       = #RTH.sv.houses

    if recalculateWidth or not currentEditWidth then
        currentEditWidth = ComputeEditWidthForCurrentData(pool)
    end

    local rowWidth = RTH.GetCurrentEditRowWidth()

    RTH.UpdateEmptyPlaceholder(
        ReturnToHouseEditWindow,
        "No houses added yet — enter any player house and click the green + button above.",
        "ZoFontGame",
        count
    )

    RTH.FinalizeScrollableWindow(
        ReturnToHouseEditWindow,
        scrollChild,
        pool,
        count,
        currentEditWidth,
        rowWidth,
        layout.rowHeight,
        layout.spacing,
        RTH.sv.maxEditorHouses,
        layout.topOffset,
        layout.bottomPadding,
        RTH.RefreshEditRow
    )

    AnchorHeadersToFirstRow(pool, count)
end

function RTH.OpenEditWindow()
    if not ReturnToHouseEditWindow or not RTH.sv then return end
    RTH.ShowStandaloneWindow(ReturnToHouseEditWindow, false)
    RTH.RebuildEditWindow(true)
    RTH.StartMovementClosePoll(ReturnToHouseEditWindow, RTH.CloseEditWindow)
    if RTH.DiagLog then
        RTH.DiagLog("RtH Editor opened")
    end
end

function RTH.CloseEditWindow()
    RTH.StopMovementClosePoll()
    if not ReturnToHouseEditWindow or ReturnToHouseEditWindow:IsHidden() then return end
    RTH.CommitEditWindowChanges()
    RTH.HideStandaloneWindow(ReturnToHouseEditWindow)
    if RTH.DiagLog then
        RTH.DiagLog("RtH Editor closed")
    end
end

function RTH.ToggleEditWindow()
    if not ReturnToHouseEditWindow then return end
    if ReturnToHouseEditWindow:IsHidden() then
        RTH.OpenEditWindow()
    else
        RTH.CloseEditWindow()
    end
end

