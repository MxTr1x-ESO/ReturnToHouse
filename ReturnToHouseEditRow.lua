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

    local trimmed = zo_strtrim(row.editBox:GetText() or "")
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
        RTH.RefreshKeybindingNames()
        RTH.DiagLog("Nickname updated: %s -> %s", entry.houseName, RTH.GetEntryLabel(entry))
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
        mutateFn(entry)
        if refreshAll then
            RTH.RefreshAllWindows()
        else
            RTH.RefreshEditRow(row, idx)
            RTH.RebuildHUD()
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
            RTH.DiagLog("Arrival mode: %s -> %s", RTH.GetEntryLabel(entry), RTH.GetArrivalMode(entry))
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
            RTH.DiagLog("HUD visibility for %s -> %s", RTH.GetEntryLabel(entry), entry.showInHud and "Show" or "Hide")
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
                RTH.CycleEntryHotkeySlot(entry)
                RTH.DiagLog("Hotkey slot for %s -> %s", RTH.GetEntryLabel(entry), entry.hotkeySlot and tostring(entry.hotkeySlot) or "none")
            end, true)
        end)
        RTH.AttachTooltip(row.slotBtn, function()
            local idx   = row.rowIndex
            local entry = idx and RTH.sv.houses[idx]
            if not entry then return nil end
            local current = entry.hotkeySlot or 0
            local nextSlot = RTH.GetNextAvailableHotkeySlot(current)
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
        row.slotBtn:SetText(entry.hotkeySlot and tostring(entry.hotkeySlot) or "—")
    end

    if row.hotkeyLabel then
        row.hotkeyLabel:SetText(RTH.GetEntryHotkeyBadge(entry))
    end

    row.moveUpBtn:SetEnabled(index > 1)
    row.moveDownBtn:SetEnabled(index < #RTH.sv.houses)
end

