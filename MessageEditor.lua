-- MessageEditor.lua
-- Xal's Welcome Wagon - add/remove your own welcome and welcome-back lines.
--
-- One window, reused for both lists: MessageEditor:Open("join") or
-- MessageEditor:Open("back"). The built-in lines ship with the addon and
-- can't be removed; anything added here is mixed in with them, and the
-- greeter picks from the combined pool at random.
--
-- Scrolling uses the suite's thin custom accent scrollbar (ported from
-- Xal's Armoire's MainTracker.lua), not UIPanelScrollFrameTemplate, whose
-- arrow-button scrollbar was rejected across the suite.

local addonName, addonTable = ...
local MessageEditor = addonTable.MessageEditor
local Brand         = addonTable.BrandStyle
local Engine        = addonTable.Engine

local WIN_W, WIN_H = 540, 480
local ROW_H = 24

local TITLES = {
    join = "Welcome Messages",
    back = "Welcome-Back Messages",
    grats = "Congrats Messages",
}

local window, scrollFrame, scrollChild, scrollTrack, scrollThumb, scrollThumbTex
local addBox, titleFS, titleShadowFS, hintFS
local currentKind = "join"
local rows = {}
local suppressScrollCallback = false

-- Rows -------------------------------------------------------------------
local function GetRow(i)
    local row = rows[i]
    if row then return row end

    row = CreateFrame("Frame", nil, scrollChild)
    row:SetHeight(ROW_H)

    row.text = Brand.FS(row, "", Brand.BODY_FONT_PATH, 13, nil, 0.85, 0.85, 0.85)
    row.text:SetWordWrap(false)

    row.remove = Brand.MakeLinkButton(row)
    row.remove:SetSize(60, ROW_H)
    row.remove:SetLabel("Remove", Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    row.remove:SetPoint("RIGHT", row, "RIGHT", 0, 0)

    rows[i] = row
    return row
end

local function UpdateScrollRange()
    local w = scrollFrame:GetWidth()
    if w and w > 0 and math.abs((scrollChild:GetWidth() or 0) - w) > 0.5 then
        scrollChild:SetWidth(w)
    end

    local visibleHeight = scrollFrame:GetHeight()
    local contentHeight = scrollChild:GetHeight()
    local maxScroll = math.max(0, contentHeight - visibleHeight)
    suppressScrollCallback = true
    scrollThumb:SetMinMaxValues(0, maxScroll)
    local cur = scrollFrame:GetVerticalScroll() or 0
    if cur > maxScroll then
        cur = maxScroll
        scrollFrame:SetVerticalScroll(cur)
    end
    scrollThumb:SetValue(cur)
    suppressScrollCallback = false

    if maxScroll > 0 then
        scrollTrack:Show()
        local ratio = math.min(1, visibleHeight / contentHeight)
        scrollThumbTex:SetHeight(math.max(20, visibleHeight * ratio))
    else
        scrollTrack:Hide()
        scrollFrame:SetVerticalScroll(0)
    end
end

-- Lays out: "Your messages" + each custom line (removable), then
-- "Built-in" + each shipped line (read-only, dimmed).
local function Refresh()
    if not window then return end
    local custom = Engine:GetCustomList(currentKind)
    local builtin = Engine:GetBuiltinList(currentKind)

    local entries = {}
    entries[#entries + 1] = { header = "Your messages (" .. #custom .. ")" }
    if #custom == 0 then
        entries[#entries + 1] = { text = "None yet - add one above.", dim = true }
    end
    for i, line in ipairs(custom) do
        entries[#entries + 1] = { text = line, removeIndex = i }
    end
    entries[#entries + 1] = { header = "Built-in (" .. #builtin .. ")", gapAbove = true }
    for _, line in ipairs(builtin) do
        entries[#entries + 1] = { text = line, dim = true }
    end

    local y = 0
    for i, entry in ipairs(entries) do
        local row = GetRow(i)
        if entry.gapAbove then y = y + 12 end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, -y)
        row:SetPoint("RIGHT", scrollChild, "RIGHT", 0, 0)

        row.text:ClearAllPoints()
        row.text:SetPoint("LEFT", row, "LEFT", entry.header and 0 or 8, 0)
        if entry.removeIndex then
            row.text:SetPoint("RIGHT", row.remove, "LEFT", -8, 0)
        else
            row.text:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        end

        if entry.header then
            row.text:SetFont(Brand.BODY_FONT_PATH_SEMIBOLD, 14, "")
            row.text:SetTextColor(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3], 1)
            row.text:SetText(entry.header)
        else
            row.text:SetFont(Brand.BODY_FONT_PATH, 13, "")
            if entry.dim then
                row.text:SetTextColor(0.6, 0.6, 0.6, 1)
            else
                row.text:SetTextColor(Brand.GOLD[1], Brand.GOLD[2], Brand.GOLD[3], 1)
            end
            row.text:SetText(entry.text)
        end

        if entry.removeIndex then
            local index = entry.removeIndex
            row.remove:SetScript("OnClick", function()
                Engine:RemoveCustom(currentKind, index)
                Refresh()
            end)
            row.remove:Show()
        else
            row.remove:Hide()
        end

        row:Show()
        y = y + ROW_H
    end
    for i = #entries + 1, #rows do rows[i]:Hide() end

    scrollChild:SetHeight(math.max(y, 1))
    UpdateScrollRange()

    titleFS:SetText(TITLES[currentKind])
    titleShadowFS:SetText(TITLES[currentKind])
end

local function AddFromBox()
    local text = (addBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text ~= "" then
        Engine:AddCustom(currentKind, text)
        addBox:SetText("")
        Refresh()
    end
end

-- Window -----------------------------------------------------------------
local function BuildWindow()
    if window then return window end

    local f = CreateFrame("Frame", "XalsWelcomeWagonMessageEditor", UIParent)
    f:SetSize(WIN_W, WIN_H)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        Engine:GetDB().editorPos = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    f:SetClampedToScreen(true)
    tinsert(UISpecialFrames, "XalsWelcomeWagonMessageEditor")

    local pos = Engine:GetDB().editorPos
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 260, -20)
    end

    Brand.ApplyBackground(f)
    Brand.DrawBorder(f, 1)

    -- Brand.Title draws a shadow + front layer; grab both so the title can
    -- swap between the two lists. The shadow is the region created first.
    titleFS = Brand.Title(f, TITLES.join, 22, "TOP", f, "TOP", 0, -Brand.SAFE_MARGIN - 6)
    for _, region in ipairs({ f:GetRegions() }) do
        if region ~= titleFS and region.GetText and region:GetText() == TITLES.join then
            titleShadowFS = region
        end
    end

    Brand.DrawHeaderDivider(f, Brand.SAFE_MARGIN, 60, WIN_W - (Brand.SAFE_MARGIN * 2))

    -- Two cards, same card style as the settings window (card fill + thin
    -- border, SemiBold title + short divider): "Add a message" on top, the
    -- message list in its own card below.
    local CARD_PAD = 10
    local addCard = CreateFrame("Frame", nil, f)
    addCard:SetPoint("TOPLEFT", f, "TOPLEFT", Brand.SAFE_MARGIN, -76)
    addCard:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Brand.SAFE_MARGIN, -76)
    addCard:SetHeight(120)
    Brand.ApplyCardBackground(addCard)
    Brand.DrawBorder(addCard, 0)

    local addTitle = Brand.FS(addCard, "Add a message", Brand.BODY_FONT_PATH_SEMIBOLD, 14, nil,
        Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    addTitle:SetPoint("TOPLEFT", addCard, "TOPLEFT", CARD_PAD, -8)

    local addDiv = addCard:CreateTexture(nil, "ARTWORK")
    addDiv:SetColorTexture(Brand.DIVIDER_COLOR[1], Brand.DIVIDER_COLOR[2], Brand.DIVIDER_COLOR[3], 1)
    addDiv:SetHeight(Brand.LINE_THICKNESS)
    addDiv:SetPoint("TOPLEFT", addCard, "TOPLEFT", CARD_PAD, -30)
    addDiv:SetPoint("TOPRIGHT", addCard, "TOPRIGHT", -CARD_PAD, -30)

    local cardW = WIN_W - Brand.SAFE_MARGIN * 2
    addBox = Brand.MakeEditBox(addCard, cardW - CARD_PAD * 2 - 70, 24)
    addBox:SetPoint("TOPLEFT", addCard, "TOPLEFT", CARD_PAD, -40)
    addBox:SetMaxLetters(255) -- Blizzard's chat message length limit
    addBox:SetScript("OnEnterPressed", function(self) AddFromBox(); self:ClearFocus() end)
    addBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local addBtn = Brand.MakeButton(addCard, "Add", 60, 24, AddFromBox)
    addBtn:SetPoint("LEFT", addBox, "RIGHT", 10, 0)

    hintFS = Brand.FS(addCard, "", Brand.BODY_FONT_PATH, 13, nil, 0.6, 0.6, 0.6)
    hintFS:SetWidth(cardW - CARD_PAD * 2)
    hintFS:SetWordWrap(true)
    hintFS:SetText("{name} is replaced with the member's name. Your messages are mixed "
        .. "in with the built-in ones, and one is picked at random each time.")
    hintFS:SetPoint("TOPLEFT", addBox, "BOTTOMLEFT", 0, -8)

    local listCard = CreateFrame("Frame", nil, f)
    listCard:SetPoint("TOPLEFT", addCard, "BOTTOMLEFT", 0, -12)
    listCard:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -Brand.SAFE_MARGIN, 44)
    Brand.ApplyCardBackground(listCard)
    Brand.DrawBorder(listCard, 0)

    scrollFrame = CreateFrame("ScrollFrame", "XalsWelcomeWagonMessageScroll", listCard)
    scrollFrame:SetPoint("TOPLEFT", listCard, "TOPLEFT", CARD_PAD, -CARD_PAD)
    scrollFrame:SetPoint("BOTTOMRIGHT", listCard, "BOTTOMRIGHT", -CARD_PAD - 12, CARD_PAD)

    scrollTrack = CreateFrame("Frame", nil, f, "BackdropTemplate")
    scrollTrack:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", 10, 0)
    scrollTrack:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", 10, 0)
    scrollTrack:SetWidth(8)
    scrollTrack:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    scrollTrack:SetBackdropColor(1, 1, 1, 0.08)
    scrollTrack:Hide()

    scrollThumb = CreateFrame("Slider", nil, scrollTrack)
    scrollThumb:SetOrientation("VERTICAL")
    scrollThumb:SetPoint("TOP", scrollTrack, "TOP", 0, 0)
    scrollThumb:SetPoint("BOTTOM", scrollTrack, "BOTTOM", 0, 0)
    scrollThumb:SetWidth(8)
    scrollThumb:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
    scrollThumbTex = scrollThumb:GetThumbTexture()
    scrollThumbTex:SetVertexColor(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3], 1)
    scrollThumbTex:SetWidth(8)
    scrollThumb:SetScript("OnValueChanged", function(_, value)
        if suppressScrollCallback then return end
        scrollFrame:SetVerticalScroll(value)
    end)

    scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    scrollChild:SetWidth(WIN_W - Brand.SAFE_MARGIN * 2 - 20 - 12) -- list card inner width, minus scrollbar
    scrollChild:SetHeight(1)
    scrollFrame:SetScrollChild(scrollChild)
    scrollFrame:SetScript("OnSizeChanged", function(_, width) scrollChild:SetWidth(width) end)

    -- Wheel scrolling isn't automatic for a ScrollFrame built in Lua.
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        scrollThumb:SetValue(scrollThumb:GetValue() - delta * 40)
    end)

    local close = Brand.MakeCloseButton(f, function() f:Hide() end)
    close:SetPoint("BOTTOM", f, "BOTTOM", 0, Brand.SAFE_MARGIN)

    -- Re-measure against the real on-screen size once shown.
    f:SetScript("OnShow", function()
        C_Timer.After(0, Refresh)
    end)

    f:Hide()
    window = f
    return f
end

-- kind: "join", "back" or "grats"
function MessageEditor:Open(kind)
    local f = BuildWindow()
    currentKind = (kind == "back" or kind == "grats") and kind or "join"
    hintFS:SetText(currentKind == "grats"
        and "{name} is replaced with the guildmate's name and {achievement} with the achievement. Your messages are mixed in with the built-in ones, and one is picked at random each time."
        or "{name} is replaced with the member's name. Your messages are mixed in with the built-in ones, and one is picked at random each time.")
    scrollFrame:SetVerticalScroll(0)
    addBox:SetText("")
    if f:IsShown() then Refresh() else f:Show() end
end
