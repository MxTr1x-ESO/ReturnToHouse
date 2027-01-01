local RTH = ReturnToHouse
local ACTION_PREFIX = "Action"
local ROW_BASE_PAD = 18
local SCROLLBAR_GUTTER = 16

local buttonPool
local visibleHudHouses = {}
local currentHotkeyColWidth = 0
local measureBadgeLabel

local function MeasureBadgeWidth(badge)
    if not badge or badge == "" then return 0 end
    if not measureBadgeLabel then
        measureBadgeLabel = WINDOW_MANAGER:CreateControl("RTH_HUDMeasureBadgeLabel", GuiRoot, CT_LABEL)
        measureBadgeLabel:SetHidden(true)
        measureBadgeLabel:SetFont("ZoFontGameSmall")
    end
    measureBadgeLabel:SetText(badge)
    return math.ceil(measureBadgeLabel:GetTextWidth()) + 6
end

local function ComputeMaxHotkeyColumnWidth(showHotkeys)
    if not showHotkeys then return 0 end
    local maxW = 0
    for _, entry in ipairs(visibleHudHouses) do
        local w = MeasureBadgeWidth(RTH.GetEntryHotkeyBadge(entry))
        if w > maxW then
            maxW = w
        end
    end
    return maxW
end

--- Caches child references and wires up click/tooltip handlers on a pooled HUD button.
--- @param btn Control
local function InitializeHUDButton(btn)
    btn.iconCtrl    = btn:GetNamedChild("Icon")
    btn.textCtrl    = btn:GetNamedChild("Text")
    btn.hotkeyLabel = btn:GetNamedChild("Hotkey")
    btn.shareBtn    = btn:GetNamedChild("Share")
    btn.jumpInBtn   = btn:GetNamedChild("JumpIn")
    btn.jumpOutBtn  = btn:GetNamedChild("JumpOut")

    btn:SetHandler("OnClicked", function()
        local idx   = btn.rowIndex
        local entry = idx and visibleHudHouses[idx]
        RTH.DiagLog("HUD row clicked (index=%s, target=%s)", tostring(idx), entry and RTH.GetEntryLabel(entry) or "nil")
        RTH.JumpToEntry(entry)
    end)

    if btn.shareBtn then
        btn.shareBtn:SetHandler("OnClicked", function()
            local idx   = btn.rowIndex
            local entry = idx and visibleHudHouses[idx]
            RTH.DiagLog("HUD Share clicked (index=%s, target=%s)", tostring(idx), entry and RTH.GetEntryLabel(entry) or "nil")
            RTH.ShareHouseLink(entry)
        end)
        RTH.AttachTooltip(btn.shareBtn, "Link in Chat")
    end

    if btn.jumpInBtn then
        btn.jumpInBtn:SetHandler("OnClicked", function()
            local idx   = btn.rowIndex
            local entry = idx and visibleHudHouses[idx]
            RTH.DiagLog("HUD JumpIn clicked (index=%s, target=%s)", tostring(idx), entry and RTH.GetEntryLabel(entry) or "nil")
            RTH.JumpToEntry(entry, false)
        end)
        RTH.AttachTooltip(btn.jumpInBtn, "Travel Inside")
    end

    if btn.jumpOutBtn then
        btn.jumpOutBtn:SetHandler("OnClicked", function()
            local idx   = btn.rowIndex
            local entry = idx and visibleHudHouses[idx]
            RTH.DiagLog("HUD JumpOut clicked (index=%s, target=%s)", tostring(idx), entry and RTH.GetEntryLabel(entry) or "nil")
            RTH.JumpToEntry(entry, true)
        end)
        RTH.AttachTooltip(btn.jumpOutBtn, "Travel Outside")
    end

    RTH.AttachTooltip(btn, function()
        local idx   = btn.rowIndex
        local entry = idx and visibleHudHouses[idx]
        return entry and RTH.GetEntryTooltip(entry) or nil
    end)
end

--- Ensures the HUD row pool and title-bar tooltips are initialized.
local function EnsureHUDInitialized()
    if buttonPool or not ReturnToHouseHUD then return end
    local scrollChild = RTH.GetScrollChild(ReturnToHouseHUD)
    buttonPool = RTH.CreateRowPool("ReturnToHouseHUDButtonTemplate", scrollChild, ACTION_PREFIX, InitializeHUDButton)
    RTH.InitializeHeaderTooltips(ReturnToHouseHUD, "Add Current House")

    local editBtn = ReturnToHouseHUD:GetNamedChild("Edit")
    if editBtn then
        RTH.AttachTooltip(editBtn, "Open House Editor")
    end
end

--- Computes the required HUD window width based on the widest visible house label and active row controls.
--- @return number
local function ComputeRequiredHUDWidth()
    local layout      = RTH.GetLayout()
    local showIcons   = RTH.sv and RTH.sv.showIcons ~= false
    local showShare   = RTH.sv and RTH.sv.showShareButton ~= false
    local showHotkeys = RTH.sv and RTH.sv.showHotkeyLabels ~= false

    local basePad = layout.buttonHorizontalPad
        + SCROLLBAR_GUTTER
        + (showIcons and (layout.iconLeftPad + layout.iconWidth + layout.contentIconGap) or layout.contentEdgePad)
        + ROW_BASE_PAD

    currentHotkeyColWidth = ComputeMaxHotkeyColumnWidth(showHotkeys)

    return RTH.ComputeDynamicWindowWidth(
        "ZoFontGame",
        visibleHudHouses,
        RTH.GetEntryLabel,
        function(entry)
            local extra = 0
            if currentHotkeyColWidth > 0 then
                extra = extra + currentHotkeyColWidth + 8
            end
            if showShare then
                extra = extra + 28
            end
            if RTH.IsOwnHouse(entry) and RTH.GetArrivalMode(entry) == "both" then
                extra = extra + 56
            end
            return extra
        end,
        basePad,
        16,
        layout.minWidth,
        layout.maxWidth
    )
end

--- Populates and lays out a single HUD house row button.
--- @param btn Control
--- @param index number
--- @param rowWidth number
function RTH.RefreshHUDButton(btn, index, rowWidth)
    local entry = visibleHudHouses[index]
    if not entry or not btn then return end
    btn.rowIndex = index

    local layout      = RTH.GetLayout()
    local showIcons   = RTH.sv and RTH.sv.showIcons ~= false
    local showShare   = RTH.sv and RTH.sv.showShareButton ~= false
    local showHotkeys = RTH.sv and RTH.sv.showHotkeyLabels ~= false
    local isOwnHouse  = RTH.IsOwnHouse(entry)
    local showBoth    = isOwnHouse and (RTH.GetArrivalMode(entry) == "both")

    btn:SetDimensions(rowWidth, layout.buttonHeight)
    btn:SetAlpha(RTH.sv and RTH.sv.buttonAlpha or 1.0)

    if btn.iconCtrl then
        if showIcons then
            btn.iconCtrl:SetTexture(RTH.GetEntryIcon(entry))
            btn.iconCtrl:SetHidden(false)
        else
            btn.iconCtrl:SetHidden(true)
        end
    end

    local leftTarget
    if btn.hotkeyLabel then
        local badge = showHotkeys and RTH.GetEntryHotkeyBadge(entry) or ""
        btn.hotkeyLabel:SetText(badge)
        btn.hotkeyLabel:SetHidden(badge == "")
        if currentHotkeyColWidth > 0 then
            btn.hotkeyLabel:ClearAnchors()
            btn.hotkeyLabel:SetWidth(currentHotkeyColWidth)
            if showIcons and btn.iconCtrl then
                btn.hotkeyLabel:SetAnchor(LEFT, btn.iconCtrl, RIGHT, 8, 0)
            else
                btn.hotkeyLabel:SetAnchor(LEFT, btn, LEFT, 10, 0)
            end
            leftTarget = btn.hotkeyLabel
        end
    end

    local rightmost = RTH.ChainRightControls(btn, {
        { ctrl = btn.shareBtn,   visible = showShare, gap = -4, edgeOffset = -6 },
        { ctrl = btn.jumpOutBtn, visible = showBoth,  gap = -4, edgeOffset = -6 },
        { ctrl = btn.jumpInBtn,  visible = showBoth,  gap = -4, edgeOffset = -6 },
    })

    local rightTarget = rightmost or btn
    local rightOffset = rightmost and -6 or layout.contentRightPad
    RTH.AnchorRowContent(btn.textCtrl, btn, btn.iconCtrl, showIcons, rightTarget, rightOffset, leftTarget, 6)
    if btn.textCtrl then
        btn.textCtrl:SetText(RTH.GetEntryLabel(entry))
    end
end

--- Rebuilds the HUD list from SavedVariables and sizes the window dynamically.
function RTH.RebuildHUD()
    if not RTH.sv or not ReturnToHouseHUD then return end
    EnsureHUDInitialized()

    visibleHudHouses = RTH.GetVisibleHudHouses()
    local layout      = RTH.GetLayout()
    local scrollChild = RTH.GetScrollChild(ReturnToHouseHUD)
    local count       = #visibleHudHouses
    local totalSaved  = #RTH.sv.houses

    local emptyMsg = (totalSaved > 0)
        and "All houses are hidden from the HUD."
        or  "Enter a house and click + above."
    RTH.UpdateEmptyPlaceholder(ReturnToHouseHUD, emptyMsg, "ZoFontGame", count)

    local winW = ComputeRequiredHUDWidth()
    local rowW = winW - layout.buttonHorizontalPad - SCROLLBAR_GUTTER
    RTH.FinalizeScrollableWindow(
        ReturnToHouseHUD,
        scrollChild,
        buttonPool,
        count,
        winW,
        rowW,
        layout.buttonHeight,
        layout.spacing,
        RTH.sv.maxHudHouses or 3,
        layout.topOffset,
        layout.bottomPadding,
        RTH.RefreshHUDButton
    )
end

--- Applies SavedVariables appearance settings (background opacity, scale, and row visuals) to all RtH windows.
function RTH.ApplyAppearance()
    if not RTH.sv then return end

    RTH.ApplyFrameStyle(ReturnToHouseHUD)
    RTH.ApplyFrameStyle(ReturnToHouseEditWindow)
    RTH.ApplyFrameStyle(ReturnToHouseDiagnosticsWindow)
    RTH.RefreshAllWindows()
    if RTH.RefreshDiagnosticsWindow then
        RTH.RefreshDiagnosticsWindow()
    end
end
