local RTH = ReturnToHouse
RTH.EDIT_BOX_GAP = 8

--- Commits a single Edit window row's nickname into SavedVariables.
--- @param row Control
--- @param index number|nil
--- @param loseFocus boolean|nil
--- @return boolean changed
function RTH.CommitEditRow(row, index, loseFocus)
    local idx = index or (row and row.rowIndex)
    if not RTH.sv or not row or not row.editBox or not idx then return false end
    local entry = RTH.sv.houses[idx]
    if not entry then return false end

    local trimmed = zo_strtrim((row.editBox:GetText() or ""):gsub("|", ""))
    local defaultLabel = RTH.GetEntryLabel({
        houseId   = entry.houseId,
        houseName = entry.houseName,
        nickname  = "",
        ownerName = entry.ownerName,
        isOwned   = entry.isOwned,
    })
    local newNickname = (trimmed == entry.houseName or trimmed == defaultLabel) and "" or trimmed
    local changed = (entry.nickname ~= newNickname)
    if changed then
        entry.nickname = newNickname
        RTH.NotifyDataChanged(
            string.format("Nickname updated: %s -> %s", entry.houseName, RTH.GetEntryLabel(entry)),
            { refreshBindings = true, rebuildAll = false }
        )
    end
    if loseFocus then
        row.editBox:LoseFocus()
    end
    return changed
end

--- Wires up child references and handlers on a pooled Edit window row.
--- @param row Control
function RTH.InitializeEditRow(row)
    row.iconCtrl      = row:GetNamedChild("Icon")
    row.editBox       = row:GetNamedChild("EditBox")
    row.houseNameCtrl = row:GetNamedChild("HouseName")
    row.zoneLabel     = row:GetNamedChild("Zone")
    row.ownerLabel    = row:GetNamedChild("Owner")
    row.arrivalBtn    = row:GetNamedChild("Arrival")
    row.showInHudBtn  = row:GetNamedChild("ShowInHud")
    row.slotBtn       = row:GetNamedChild("Slot")
    row.hotkeyLabel   = row:GetNamedChild("Hotkey")
    row.shareBtn      = row:GetNamedChild("Share")
    row.moveUpBtn     = row:GetNamedChild("MoveUp")
    row.moveDownBtn   = row:GetNamedChild("MoveDown")
    row.deleteBtn     = row:GetNamedChild("Delete")

    local function CommitAndSync()
        local idx = row.rowIndex
        if idx and RTH.CommitEditRow(row, idx) then
            RTH.RebuildHUD()
        end
    end

    local function MutateEntry(mutateFn, refreshAll)
        local idx   = row.rowIndex
        local entry = idx and RTH.sv and RTH.sv.houses[idx]
        if not entry then return end
        local logMsg = mutateFn(entry)
        if refreshAll then
            RTH.NotifyDataChanged(logMsg, { rebuildAll = true })
        else
            RTH.RefreshEditRow(row, idx)
            RTH.NotifyDataChanged(logMsg, { rebuildAll = false })
        end
    end

    row.editBox:SetHandler("OnEnter", function(self)
        CommitAndSync()
        self:LoseFocus()
        if row.rowIndex then
            RTH.RefreshEditRow(row, row.rowIndex)
        end
    end)
    row.editBox:SetHandler("OnEscape", function(self)
        self:LoseFocus()
        if row.rowIndex then
            RTH.RefreshEditRow(row, row.rowIndex)
        end
    end)
    row.editBox:SetHandler("OnFocusLost", CommitAndSync)

    row.arrivalBtn:SetHandler("OnClicked", function()
        MutateEntry(function(entry)
            RTH.CycleArrivalMode(entry)
            return string.format("Arrival mode: %s -> %s", RTH.GetEntryLabel(entry), RTH.GetArrivalMode(entry))
        end, false)
    end)
    RTH.AttachTooltip(row.arrivalBtn, function()
        local idx   = row.rowIndex
        local entry = idx and RTH.sv.houses[idx]
        if not entry then return nil end
        local _, tooltipText = RTH.GetArrivalDisplay(entry)
        return tooltipText
    end)

    row.showInHudBtn:SetHandler("OnClicked", function()
        MutateEntry(function(entry)
            entry.showInHud = not RTH.IsShownInHud(entry)
            return string.format("HUD visibility for %s -> %s", RTH.GetEntryLabel(entry), entry.showInHud and "Show" or "Hide")
        end, false)
    end)
    RTH.AttachTooltip(row.showInHudBtn, function()
        local idx   = row.rowIndex
        local entry = idx and RTH.sv.houses[idx]
        if not entry then return nil end
        return RTH.IsShownInHud(entry)
            and "HUD Visibility: Shown (click to hide this house in HUD)"
            or  "HUD Visibility: Hidden (click to show this house in HUD)"
    end)

    if row.slotBtn then
        row.slotBtn:SetHandler("OnClicked", function()
            MutateEntry(function(entry)
                RTH.CycleEntryBindingSlot(entry)
                return string.format("Binding slot for %s -> %s", RTH.GetEntryLabel(entry), entry.bindingSlot and tostring(entry.bindingSlot) or "none")
            end, true)
        end)
        RTH.AttachTooltip(row.slotBtn, function()
            local idx   = row.rowIndex
            local entry = idx and RTH.sv.houses[idx]
            if not entry then return nil end
            local current = entry.bindingSlot or 0
            local nextSlot = RTH.GetNextAvailableBindingSlot(current)
            if current > 0 then
                return nextSlot
                    and string.format("Binding Slot %d (click for Slot %d)", current, nextSlot)
                    or  string.format("Binding Slot %d (click to clear)", current)
            end
            return nextSlot
                and string.format("Binding Slot: None (click to assign Slot %d)", nextSlot)
                or  "Binding Slot: None (all slots assigned)"
        end)
    end

    if row.shareBtn then
        row.shareBtn:SetHandler("OnClicked", function()
            local idx = row.rowIndex
            if idx then
                RTH.ShareHouseLink(RTH.sv.houses[idx])
            end
        end)
        RTH.AttachTooltip(row.shareBtn, "Link in Chat")
    end

    local function MoveRow(delta)
        local idx = row.rowIndex
        if not idx then return end
        RTH.CommitEditWindowChanges()
        RTH.SwapHouseEntries(idx, idx + delta)
    end

    row.moveUpBtn:SetHandler("OnClicked", function() MoveRow(-1) end)
    RTH.AttachTooltip(row.moveUpBtn, "Move Up")

    row.moveDownBtn:SetHandler("OnClicked", function() MoveRow(1) end)
    RTH.AttachTooltip(row.moveDownBtn, "Move Down")

    row.deleteBtn:SetHandler("OnClicked", function()
        local idx   = row.rowIndex
        local entry = idx and RTH.sv.houses[idx]
        if not entry then return end
        RTH.CommitEditWindowChanges()
        ZO_Dialogs_ShowDialog("RETURNTOHOUSE_CONFIRM_DELETE", { index = idx }, { mainTextParams = { RTH.GetEntryLabel(entry) } })
    end)
    RTH.AttachTooltip(row.deleteBtn, "Remove House")
end

--- Populates a single Edit window row from SavedVariables.
--- @param row Control
--- @param index number
--- @param rowWidth number|nil
function RTH.RefreshEditRow(row, index, rowWidth)
    local entry = RTH.sv.houses[index]
    if not entry or not row then return end
    row.rowIndex = index

    local isOwnHouse = RTH.IsOwnHouse(entry)
    local shownInHud = RTH.IsShownInHud(entry)
    local targetW    = rowWidth or RTH.GetCurrentEditRowWidth()

    row:SetWidth(targetW)
    row:SetAlpha(RTH.sv.buttonAlpha)

    if row.iconCtrl then
        row.iconCtrl:SetTexture(RTH.GetEntryIcon(entry))
        row.iconCtrl:SetHidden(false)
    end

    if row.editBox then
        row.editBox:ClearAnchors()
        row.editBox:SetAnchor(LEFT, row.iconCtrl, RIGHT, RTH.EDIT_BOX_GAP, 0)
        local liveSpan = (row.houseNameCtrl:GetLeft() - row.iconCtrl:GetRight()) - (RTH.EDIT_BOX_GAP * 2)
        row.editBox:SetWidth(math.max(120, liveSpan))
        row.editBox:SetText(RTH.GetEntryLabel(entry))
        row.editBox:SetCursorPosition(0)
    end

    if row.houseNameCtrl then
        row.houseNameCtrl:SetText(entry.houseName or "—")
    end

    local zoneName = RTH.GetHouseZoneName(entry.houseId)
    if row.zoneLabel then
        row.zoneLabel:SetText(zoneName ~= "" and zoneName or "—")
    end

    if row.ownerLabel then
        if RTH.IsOtherPlayerHouse(entry) then
            row.ownerLabel:SetText(entry.ownerName)
        elseif isOwnHouse then
            row.ownerLabel:SetText("You")
        else
            row.ownerLabel:SetText("Preview")
        end
    end

    row.arrivalBtn:SetHidden(not isOwnHouse)
    if isOwnHouse then
        local shortLabel = RTH.GetArrivalDisplay(entry)
        row.arrivalBtn:SetWidth(56)
        row.arrivalBtn:SetText("")
        row.arrivalBtn:SetText(shortLabel)
    end

    if row.showInHudBtn then
        row.showInHudBtn:SetText("")
        row.showInHudBtn:SetText(shownInHud and "Shown" or "Hidden")
    end

    if row.slotBtn then
        row.slotBtn:SetText("")
        row.slotBtn:SetText(entry.bindingSlot and tostring(entry.bindingSlot) or "—")
    end

    if row.hotkeyLabel then
        row.hotkeyLabel:SetText(RTH.GetEntryBindingBadge(entry))
    end

    row.moveUpBtn:SetEnabled(index > 1)
    row.moveDownBtn:SetEnabled(index < #RTH.sv.houses)
end

local EDIT_NON_TEXT_WIDTH = 915
local editPool
local currentEditWidth

local HEADER_TO_ROW_FIELD = {
    { header = "HeaderName",      field = "editBox",       xOffset = -2, centered = false },
    { header = "HeaderHouseName", field = "houseNameCtrl", xOffset = 0,  centered = false },
    { header = "HeaderZone",      field = "zoneLabel",     xOffset = 0,  centered = false },
    { header = "HeaderOwner",     field = "ownerLabel",    xOffset = 0,  centered = false },
    { header = "HeaderArrival",   field = "arrivalBtn",    xOffset = 0,  centered = true  },
    { header = "HeaderShowInHud", field = "showInHudBtn",  xOffset = 0,  centered = true  },
    { header = "HeaderSlot",      field = "slotBtn",       xOffset = 0,  centered = true  },
    { header = "HeaderHotkey",    field = "hotkeyLabel",   xOffset = 0,  centered = false },
    { header = "HeaderShare",     field = "shareBtn",      xOffset = -2, centered = false },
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

local function ComputeEditWidthForCurrentData()
    local layout = ReturnToHouseEditWindow.layout
    return RTH.ComputeDynamicWindowWidth(
        "ZoFontGameSmall",
        RTH.sv.houses,
        RTH.GetEntryLabel,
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
    local scale    = win:GetScale()
    if not scale or scale <= 0 then
        scale = (RTH.sv and RTH.sv.scale) or 1.0
    end

    for _, spec in ipairs(HEADER_TO_ROW_FIELD) do
        local headerCtrl = win:GetNamedChild(spec.header)
        if headerCtrl then
            local targetCtrl = firstRow and firstRow[spec.field]
            if targetCtrl then
                local colOffsetX = ((targetCtrl:GetLeft() - winLeft) / scale) + spec.xOffset
                headerCtrl:ClearAnchors()
                headerCtrl:SetMaxLineCount(1)
                if spec.centered then
                    headerCtrl:SetAnchor(TOPLEFT, win, TOPLEFT, colOffsetX, 40)
                    headerCtrl:SetWidth(targetCtrl:GetWidth())
                    headerCtrl:SetHorizontalAlignment(TEXT_ALIGN_CENTER)
                else
                    headerCtrl:SetAnchor(TOPLEFT, win, TOPLEFT, colOffsetX, 40)
                    headerCtrl:SetWidth(0)
                    headerCtrl:SetHorizontalAlignment(TEXT_ALIGN_LEFT)
                end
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
        currentEditWidth = ComputeEditWidthForCurrentData()
    end

    local rowWidth = RTH.GetCurrentEditRowWidth()

    RTH.UpdateEmptyPlaceholder(
        ReturnToHouseEditWindow,
        RTH.EMPTY_HOUSES_MESSAGE,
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
    if RTH.DebugLog then
        RTH.DebugLog("RtH Editor opened")
    end
end

function RTH.CloseEditWindow()
    RTH.StopMovementClosePoll()
    if not ReturnToHouseEditWindow or ReturnToHouseEditWindow:IsHidden() then return end
    RTH.CommitEditWindowChanges()
    RTH.HideStandaloneWindow(ReturnToHouseEditWindow)
    if RTH.DebugLog then
        RTH.DebugLog("RtH Editor closed")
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

