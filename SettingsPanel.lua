-- SettingsPanel.lua
-- Xal's Welcome Wagon - settings.
--
-- Two ways in, per the standard: a standalone floating window (the PRIMARY
-- one, opened by /xww) and an entry in Blizzard's own AddOns list
-- (secondary, so it's findable where people expect it).
--
-- Structure matches Xal's Warchest's real SettingsPanel.lua: header with a
-- centered title + divider and a Close link top-right, a left sidebar of
-- section links, content area to the right, Discord logo pinned to the
-- sidebar's bottom edge. One small page per section; every setting on a
-- page sits in its own bordered card (see NewCard).

local addonName, addonTable = ...
local SettingsPanel = addonTable.SettingsPanel
local Brand         = addonTable.BrandStyle
local Engine        = addonTable.Engine

local PANEL_NAME = "Xal's Welcome Wagon"

local SIDEBAR_W = 132
local CONTENT_W = 340
local WIN_W = 14 + SIDEBAR_W + 10 + 2 + 26 + CONTENT_W + 14
-- Height is dynamic: the window fits whichever page is open (FitWindow),
-- never shorter than the sidebar needs.
local MIN_H = 400

local RIGHT_MARGIN = 16
local PANEL_LABEL_FONT_SIZE = 14
local PANEL_DESC_FONT_SIZE  = 13

local window, rootPanel
local sidebar, content
local FitWindow -- defined below; message boxes call it when they grow
local ShowSection -- defined below; the Sound page re-opens itself when you switch alerts
local sectionButtons = {}
local activeSection = "Home"

-- ── Cards ────────────────────────────────────────────────────────
-- Every setting lives in its own card - a mini panel with the lighter card
-- fill and thin border (Brand.ApplyCardBackground + Brand.DrawBorder(card, 0),
-- the same pair Roster Roundup / Reins / Armoire use), a title, a short
-- divider under it, then the setting's controls. Cards stack down the page.
--
-- Everything inside a card chains off `card.anchor` (the last element
-- added), so FitCard can size the card from that element's real bottom
-- once the page has drawn - no GetStringHeight guessing.
local CARD_PAD = 10
local CARD_GAP = 12
local pageCards = {}

local function NewCard(parent, title)
    local card = CreateFrame("Frame", nil, parent)
    local prev = pageCards[#pageCards]
    if prev then
        card:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -CARD_GAP)
    else
        card:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    end
    card:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
    card:SetHeight(60) -- placeholder; FitCard sets the real height
    Brand.ApplyCardBackground(card)
    Brand.DrawBorder(card, 0)

    if title then
        local t = Brand.FS(card, title, Brand.BODY_FONT_PATH_SEMIBOLD, 14, nil,
            Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
        t:SetPoint("TOPLEFT", card, "TOPLEFT", CARD_PAD, -8)

        local div = card:CreateTexture(nil, "ARTWORK")
        div:SetColorTexture(Brand.DIVIDER_COLOR[1], Brand.DIVIDER_COLOR[2], Brand.DIVIDER_COLOR[3], 1)
        div:SetHeight(Brand.LINE_THICKNESS)
        div:SetPoint("TOPLEFT", card, "TOPLEFT", CARD_PAD, -30)
        div:SetPoint("TOPRIGHT", card, "TOPRIGHT", -CARD_PAD, -30)
        card.anchor = div
    else
        -- Untitled card (e.g. Home): content starts from an invisible top edge.
        local top = card:CreateTexture(nil, "ARTWORK")
        top:SetColorTexture(0, 0, 0, 0)
        top:SetHeight(1)
        top:SetPoint("TOPLEFT", card, "TOPLEFT", CARD_PAD, -2)
        top:SetPoint("TOPRIGHT", card, "TOPRIGHT", -CARD_PAD, -2)
        card.anchor = top
    end
    pageCards[#pageCards + 1] = card
    return card
end

-- Places `elem` under the card's last element, flush with the card's left
-- padding (xNudge shifts it, e.g. -4 for a text link's own inner padding).
local function Place(card, elem, gap, xNudge)
    elem:SetPoint("TOPLEFT", card.anchor, "BOTTOMLEFT", xNudge or 0, -gap)
    card.anchor = elem
end

local function FitCard(card)
    local top, bottom = card:GetTop(), card.anchor and card.anchor:GetBottom()
    if top and bottom then
        card:SetHeight(math.max(40, (top - bottom) + CARD_PAD + 2))
    end
end

-- Wrapped description text.
local function CardDesc(card, text, gap)
    local desc = Brand.FS(card, "", Brand.BODY_FONT_PATH, PANEL_DESC_FONT_SIZE, nil, 0.62, 0.62, 0.62)
    desc:SetPoint("RIGHT", card, "RIGHT", -CARD_PAD, 0)
    desc:SetJustifyH("LEFT")
    desc:SetWordWrap(true)
    desc:SetText(text)
    Place(card, desc, gap)
    return desc
end

-- Checkbox + label + description. `onChange(newValue)` is called when it's
-- clicked, so it can drive a plain setting or something with its own API.
local function CardCheck(card, label, description, isChecked, onChange)
    local cb = Brand.MakeCheckbox(card, 20)
    cb:SetChecked(isChecked and true or false)
    cb.OnToggle = function(self)
        onChange(self:GetChecked() and true or false)
    end
    Place(card, cb, 10)

    local text = Brand.FS(card, label, Brand.BODY_FONT_PATH, PANEL_LABEL_FONT_SIZE, nil,
        Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    text:SetPoint("LEFT", cb, "RIGHT", 8, 0)
    text:SetPoint("RIGHT", card, "RIGHT", -CARD_PAD, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)

    CardDesc(card, description, 4)
end

-- Checkbox + label + description, writing straight to one DB key.
local function CardToggle(card, label, description, settingKey)
    local db = Engine:GetDB()
    CardCheck(card, label, description, db[settingKey], function(value)
        db[settingKey] = value
    end)
end

local function CardLink(card, label, onClick)
    local link = Brand.MakeTextLink(card, label, onClick, 12)
    Place(card, link, 6, -4)
    -- Next element lines back up with the card padding, not the link's nudge.
    local spacer = card:CreateTexture(nil, "ARTWORK")
    spacer:SetSize(1, 1)
    spacer:SetColorTexture(0, 0, 0, 0)
    spacer:SetPoint("TOPLEFT", link, "BOTTOMLEFT", 4, 0)
    card.anchor = spacer
end

-- Message box: multi-line so the whole message wraps and stays visible,
-- growing taller as it wraps. Chat lines can't contain line breaks, so Enter
-- (or any pasted newline) saves instead of adding one. Saves on focus loss
-- too; blank resets to the default message.
local MSG_MIN_H = 24
local function CardMessageBox(card, settingKey)
    local db = Engine:GetDB()
    local width = CONTENT_W - CARD_PAD * 2
    local box = Brand.MakeEditBox(card, width, MSG_MIN_H)
    box:SetMultiLine(true)
    box:SetTextInsets(6, 6, 5, 5)
    box:SetMaxLetters(255) -- Blizzard's chat message length limit
    Place(card, box, 10)

    -- Measures the wrapped height with the box's own font and inner width.
    local measure = card:CreateFontString(nil, "OVERLAY")
    measure:SetFont(Brand.BODY_FONT_PATH, 13, "")
    measure:SetWidth(width - 12)
    measure:SetWordWrap(true)
    measure:SetAlpha(0)
    measure:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)

    local function Resize()
        measure:SetText(box:GetText() ~= "" and box:GetText() or " ")
        local h = math.max(MSG_MIN_H, math.ceil(measure:GetStringHeight()) + 10)
        if math.abs(box:GetHeight() - h) > 0.5 then
            box:SetHeight(h)
            if FitWindow then C_Timer.After(0, FitWindow) end
        end
    end

    local function Save(self)
        local text = (self:GetText() or ""):gsub("[\r\n]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
        if text == "" then text = Engine.DEFAULTS[settingKey] end
        db[settingKey] = text
        self:SetText(text)
        self:SetCursorPosition(0)
        Resize()
    end

    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput and (self:GetText() or ""):find("[\r\n]") then
            Save(self)
            self:ClearFocus()
            return
        end
        Resize()
    end)
    box:SetScript("OnEnterPressed", function(self) Save(self); self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText(db[settingKey] or "")
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", Save)

    box:SetText(db[settingKey] or "")
    box:SetCursorPosition(0)
    C_Timer.After(0, Resize) -- re-measure once the page has actually drawn
end

-- OptionsSliderTemplate's Low/High/Text sub-regions are only reachable via
-- the old global-name convention (_G[name.."Low"] etc) - needs a real frame
-- name. Same shape as Warchest's slider helper.
local sliderNameCounter = 0
local function CardSlider(card, label, min, max, step, settingKey, formatFn, onChange)
    local db = Engine:GetDB()
    local lbl = Brand.FS(card, label, Brand.BODY_FONT_PATH, PANEL_LABEL_FONT_SIZE, nil,
        Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    Place(card, lbl, 12)

    sliderNameCounter = sliderNameCounter + 1
    local sliderName = "XalsWelcomeWagonSlider" .. sliderNameCounter
    local slider = CreateFrame("Slider", sliderName, card, "OptionsSliderTemplate")
    slider:SetWidth(CONTENT_W - CARD_PAD * 2 - 16)
    slider:SetMinMaxValues(min, max)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    Place(card, slider, 22, 4)

    local value = tonumber(db[settingKey]) or Engine.DEFAULTS[settingKey]
    slider:SetValue(value)

    _G[sliderName .. "Low"]:SetText("")
    _G[sliderName .. "High"]:SetText("")
    _G[sliderName .. "Text"]:SetText(formatFn(value))
    -- Blizzard's template hardcodes these gold.
    for _, suffix in ipairs({ "Low", "High", "Text" }) do
        _G[sliderName .. suffix]:SetTextColor(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    end

    slider:SetScript("OnValueChanged", function(_, val)
        val = math.floor(val / step + 0.5) * step
        db[settingKey] = val
        _G[sliderName .. "Text"]:SetText(formatFn(val))
        if onChange then onChange(val) end
    end)
end

-- ── Sidebar link selection ───────────────────────────────────────
-- #323264, confirmed muted color for an unselected sidebar link.
local UNSELECTED_LINK_COLOR = Brand.SIDEBAR_UNSELECTED
local function SetLinkSelected(btn, selected)
    local c = selected and Brand.HEADER_COLOR or UNSELECTED_LINK_COLOR
    btn.label:SetTextColor(c[1], c[2], c[3], 1)
    btn.selected = selected
    btn:SetScript("OnLeave", function()
        local cc = btn.selected and Brand.HEADER_COLOR or UNSELECTED_LINK_COLOR
        btn.label:SetTextColor(cc[1], cc[2], cc[3], 1)
    end)
end

-- ── Home ─────────────────────────────────────────────────────────
-- One untitled card holding the icon, lead line, rule and body text, all
-- centered inside it.
local function BuildHome(parent)
    local card = NewCard(parent, nil)

    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetSize(100, 100)
    icon:SetPoint("TOP", card, "TOP", 0, -14)
    icon:SetTexture("Interface\\AddOns\\XalsWelcomeWagon\\Icon.png")

    local lead = Brand.FS(card, "Every new member deserves a hello.",
        Brand.TITLE_FONT_PATH, 16, nil, Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    lead:SetPoint("TOP", icon, "BOTTOM", 0, -14)
    lead:SetWidth(CONTENT_W - CARD_PAD * 2 - 10)
    lead:SetJustifyH("CENTER")
    lead:SetWordWrap(true)

    local rule = card:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3], 1)
    rule:SetPoint("TOP", lead, "BOTTOM", 0, -14)
    rule:SetSize(50, Brand.LINE_THICKNESS)

    local body = Brand.FS(card,
        "Xal's Welcome Wagon shows a small glowing icon the moment someone joins the "
        .. "guild or a guildmate logs in - one click sends the welcome to guild chat. A buffer "
        .. "stops the same person coming up every time they hop off and on. Pick "
        .. "from the built-in messages or write your own.",
        Brand.BODY_FONT_PATH, 12, nil, 0.85, 0.85, 0.85)
    body:SetPoint("TOP", rule, "BOTTOM", 0, -14)
    body:SetWidth(CONTENT_W - CARD_PAD * 2 - 10)
    body:SetJustifyH("CENTER")
    body:SetWordWrap(true)

    card.anchor = body -- FitCard sizes the card to clear the body text
end

-- ── New Members ──────────────────────────────────────────────────
local function BuildNewMembers(parent)
    local welcome = NewCard(parent, "Guild welcome")
    CardToggle(welcome, "Welcome new members",
        "When someone joins, a small glowing icon appears - hover it to see the "
            .. "welcome, left-click to post it in guild chat, right-click to skip, or "
            .. "bind a key under Options > Key Bindings. Picks at random from the "
            .. "built-in messages plus any you add.",
        "welcomeNew")
    CardLink(welcome, "Edit welcome messages", function()
        addonTable.MessageEditor:Open("join")
    end)

    local whisper = NewCard(parent, "Welcome whisper")
    CardToggle(whisper, "Also whisper new members",
        "Sends this message straight to the new member when they join. "
            .. "Press Enter to save it.",
        "whisperNew")
    CardMessageBox(whisper, "whisperMessage")
end

-- ── Welcome Back ─────────────────────────────────────────────────
local function BuildWelcomeBack(parent)
    local back = NewCard(parent, "Welcome back")
    CardToggle(back, "Welcome guildmates back",
        "When a guildmate logs in, the same icon shows a welcome-back - left-click "
            .. "to post it in guild chat. Picks at random from the built-in messages "
            .. "plus any you add.",
        "welcomeBack")
    CardLink(back, "Edit welcome-back messages", function()
        addonTable.MessageEditor:Open("back")
    end)

    local buffer = NewCard(parent, "Buffer")
    CardDesc(buffer, "Stops people who log off and back on from getting greeted every time.", 10)
    CardSlider(buffer, "Don't re-greet the same person for", 0, 120, 5, "bufferMinutes", function(v)
        if v == 0 then return "Off - greet every login" end
        return v .. " min"
    end)
end

-- ── Timing ───────────────────────────────────────────────────────
local function BuildTiming(parent)
    local delay = NewCard(parent, "Whisper delay")
    CardDesc(delay, "How long to wait before sending the welcome whisper to a new member. "
        .. "Guild welcomes wait for your click on the icon.", 10)
    CardSlider(delay, "Wait before whispering", 0, 30, 1, "delay", function(v)
        return v .. " sec"
    end)
end

-- ── Invites ──────────────────────────────────────────────────────
local function BuildInvites(parent)
    local invite = NewCard(parent, "Right-click invite")
    CardToggle(invite, "Add \"Invite to Guild\"",
        "Adds an Invite to Guild option when you right-click a player. Only "
            .. "shows if your guild rank is allowed to invite, and never for "
            .. "someone already in the guild.",
        "inviteMenu")
end

-- ── Minimap ──────────────────────────────────────────────────────
local function BuildMinimap(parent)
    local mm = NewCard(parent, "Minimap button")
    CardCheck(mm, "Show the minimap button",
        "Puts the Welcome Wagon icon on your minimap. Left-click it to open these settings.",
        addonTable.MinimapButton:IsShown(),
        function(value) addonTable.MinimapButton:SetShown(value) end)
end

-- ── Achievements ─────────────────────────────────────────────────
local function BuildAchievements(parent)
    local grats = NewCard(parent, "Congratulate achievements")
    CardToggle(grats, "Congratulate guildmates' achievements",
        "When a guildmate earns an achievement, the alert icon glows gold with a "
            .. "congratulation ready - left-click to post it in guild chat, right-click to "
            .. "skip. Picks at random from the built-in messages plus any you add. "
            .. "Off by default.",
        "gratsOn")
    CardLink(grats, "Edit congrats messages", function()
        addonTable.MessageEditor:Open("grats")
    end)

    local points = NewCard(parent, "Minimum points")
    CardDesc(points, "Guildmates earn a lot of achievements. Skip the small ones so the "
        .. "icon only lights up for the bigger ones.", 10)
    CardSlider(points, "Ignore achievements worth fewer than", 0, 50, 5, "gratsMinPoints", function(v)
        if v == 0 then return "Congratulate every achievement" end
        return v .. " points"
    end)
end

-- ── Alert Icon ───────────────────────────────────────────────────
-- Each alert has its own icon, so each gets its own size. Same switcher as
-- the Sound page.
local ICON_ALERTS = {
    { name = "New member joins (wagon)", scale = "iconScaleNew", kind = "join" },
    { name = "Guildmate logs in (mat)", scale = "iconScaleBack", kind = "back" },
    { name = "Achievement earned (trophy)", scale = "iconScaleGrats", kind = "grats" },
}
local iconTab = 1

local function BuildAlertIcon(parent)
    local which = NewCard(parent, "Set the size for")
    local firstTab = true
    for i, alert in ipairs(ICON_ALERTS) do
        local btn = Brand.MakeTextLink(which, alert.name, function()
            iconTab = i
            ShowSection("Alert Icon")
        end, 14, true)
        Place(which, btn, firstTab and 8 or 2, firstTab and -4 or 0)
        firstTab = false
        SetLinkSelected(btn, i == iconTab)
    end

    local alert = ICON_ALERTS[iconTab]
    local size = NewCard(parent, "Icon size")
    CardDesc(size, "Makes this alert's icon bigger or smaller. Drag the icon itself to move it - each icon remembers its own spot.", 10)
    CardSlider(size, "Icon size", 50, 200, 10, alert.scale, function(v)
        return v .. "%"
    end, function() addonTable.Prompt:ApplyScale() end)
    CardLink(size, "Show a test icon", function()
        addonTable.Prompt:ShowTest(alert.kind)
    end)
    CardLink(size, "Reset position (dead center)", function()
        addonTable.Prompt:ResetPosition(alert.kind)
    end)
end

-- ── Sound ────────────────────────────────────────────────────────
-- Each alert (join, login, achievement) has its own on/off and its own sound.
-- The first card picks which one the cards below are showing.
local SOUND_ALERTS = {
    { name = "New member joins", on = "soundNew", choice = "soundChoiceNew",
      desc = "Plays when a new member joins and a welcome is waiting." },
    { name = "Guildmate logs in", on = "soundBack", choice = "soundChoiceBack",
      desc = "Plays when a guildmate comes online and a welcome-back is waiting." },
    { name = "Achievement earned", on = "soundGrats", choice = "soundChoiceGrats",
      desc = "Plays when a congratulation is waiting." },
}
local soundTab = 1

local function BuildSound(parent)
    local which = NewCard(parent, "Set the sound for")
    local firstTab = true
    for i, alert in ipairs(SOUND_ALERTS) do
        local btn = Brand.MakeTextLink(which, alert.name, function()
            soundTab = i
            ShowSection("Sound")
        end, 14, true)
        Place(which, btn, firstTab and 8 or 2, firstTab and -4 or 0)
        firstTab = false
        SetLinkSelected(btn, i == soundTab)
    end

    local alert = SOUND_ALERTS[soundTab]
    local when = NewCard(parent, alert.name)
    CardToggle(when, "Play a sound", alert.desc .. " Off by default.", alert.on)

    local pick = NewCard(parent, "Choose the sound")
    CardDesc(pick, "Click a sound to pick it - you'll hear it right away.", 10)
    local buttons = {}
    local function ShowChoice()
        local chosen = Engine:GetDB()[alert.choice]
        for key, btn in pairs(buttons) do SetLinkSelected(btn, key == chosen) end
    end
    local first = true
    for _, s in ipairs(addonTable.Prompt.SOUNDS) do
        local btn = Brand.MakeTextLink(pick, s.name, function()
            Engine:GetDB()[alert.choice] = s.key
            addonTable.Prompt:PlayChoice(s.key)
            ShowChoice()
        end, 14, true)
        -- First link nudged left by the link's own inner padding; the rest chain
        -- off the one above, so they take no nudge (it would add up).
        Place(pick, btn, first and 8 or 2, first and -4 or 0)
        first = false
        buttons[s.key] = btn
    end
    ShowChoice()
end

local SECTIONS = {
    { name = "Home",         build = BuildHome },
    { name = "New Members",  build = BuildNewMembers },
    { name = "Welcome Back", build = BuildWelcomeBack },
    { name = "Achievements", build = BuildAchievements },
    { name = "Timing",       build = BuildTiming },
    { name = "Invites",      build = BuildInvites },
    { name = "Alert Icon",   build = BuildAlertIcon },
    { name = "Sound",        build = BuildSound },
    { name = "Minimap",      build = BuildMinimap },
}

local function ClearContent()
    wipe(pageCards)
    for _, child in ipairs({ content:GetChildren() }) do
        child:Hide()
        child:SetParent(nil)
    end
    for _, region in ipairs({ content:GetRegions() }) do
        region:Hide()
    end
end

-- Fits the window to the open page: sizes each card to its contents, then
-- (one frame later, once those new heights have laid out) finds the lowest
-- visible element in the content area and sizes the window to clear it.
local function MeasureWindow()
    if not window or not content then return end
    local top = window:GetTop()
    if not top then return end
    local lowest
    for _, child in ipairs({ content:GetChildren() }) do
        if child:IsShown() and child:GetBottom() then
            lowest = math.min(lowest or child:GetBottom(), child:GetBottom())
        end
    end
    for _, region in ipairs({ content:GetRegions() }) do
        if region:IsShown() and region:GetAlpha() > 0 and region:GetBottom() then
            lowest = math.min(lowest or region:GetBottom(), region:GetBottom())
        end
    end
    if not lowest then return end
    window:SetHeight(math.max(MIN_H, (top - lowest) + 24 + Brand.SAFE_MARGIN))
end

FitWindow = function()
    if not window or not content then return end
    for _, card in ipairs(pageCards) do FitCard(card) end
    C_Timer.After(0, MeasureWindow)
end

ShowSection = function(name)
    activeSection = name
    for key, btn in pairs(sectionButtons) do
        SetLinkSelected(btn, key == name)
    end
    ClearContent()
    for _, section in ipairs(SECTIONS) do
        if section.name == name then
            section.build(content)
            C_Timer.After(0, FitWindow)
            return
        end
    end
end

local function BuildWindow()
    if window then return window end

    local f = CreateFrame("Frame", "XalsWelcomeWagonOptionsWindow", UIParent)
    tinsert(UISpecialFrames, "XalsWelcomeWagonOptionsWindow")
    f:SetSize(WIN_W, MIN_H)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        Engine:GetDB().optionsPos = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    f:SetClampedToScreen(true)

    -- Distinct default offset so this can't land on top of another Xal's
    -- addon's window.
    local pos = Engine:GetDB().optionsPos
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", -240, 60)
    end

    Brand.ApplyBackground(f)
    Brand.DrawBorder(f, 1)

    Brand.Title(f, PANEL_NAME, 28, "TOP", f, "TOP", 0, -20)

    local headerDivider = f:CreateTexture(nil, "ARTWORK")
    headerDivider:SetColorTexture(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3], 1)
    headerDivider:SetHeight(Brand.LINE_THICKNESS)
    headerDivider:SetPoint("TOPLEFT", f, "TOPLEFT", Brand.SAFE_MARGIN, -70)
    headerDivider:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Brand.SAFE_MARGIN, -70)

    local close = Brand.MakeCloseButton(f, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Brand.SAFE_MARGIN, -Brand.SAFE_MARGIN)

    -- Sidebar
    sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetPoint("TOPLEFT", f, "TOPLEFT", Brand.SAFE_MARGIN, -88)
    sidebar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", Brand.SAFE_MARGIN, Brand.SAFE_MARGIN)
    sidebar:SetWidth(SIDEBAR_W)

    local vDivider = f:CreateTexture(nil, "ARTWORK")
    vDivider:SetColorTexture(Brand.DIVIDER_COLOR[1], Brand.DIVIDER_COLOR[2], Brand.DIVIDER_COLOR[3], 1)
    vDivider:SetWidth(Brand.LINE_THICKNESS)
    vDivider:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 10, 0)
    vDivider:SetPoint("BOTTOMLEFT", sidebar, "BOTTOMRIGHT", 10, 0)

    content = CreateFrame("Frame", nil, f)
    content:SetPoint("TOPLEFT", vDivider, "TOPRIGHT", 26, -32)
    content:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -Brand.SAFE_MARGIN, Brand.SAFE_MARGIN)
    content:SetWidth(CONTENT_W)

    local y = -32
    for _, section in ipairs(SECTIONS) do
        local btn = Brand.MakeTextLink(sidebar, section.name, function() ShowSection(section.name) end)
        -- Sidebar text bumped from the default GameFontHighlightSmall to Inter
        -- SemiBold 15, same fix as Roster Roundup's sidebar (real bold, not an
        -- OUTLINE flag). Left-justified in a fixed-width button so every entry
        -- starts at the same x instead of centering on its own text width.
        btn.label:SetFont(Brand.BODY_FONT_PATH_SEMIBOLD, 15, "")
        btn.label:ClearAllPoints()
        btn.label:SetPoint("LEFT", btn, "LEFT", 0, 0)
        btn.label:SetJustifyH("LEFT")
        btn:SetWidth(SIDEBAR_W - 8)
        btn:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 8, y)
        sectionButtons[section.name] = btn
        y = y - 28
    end

    -- Logo-only Discord link, pinned to the sidebar's own bottom edge so it
    -- stays put regardless of how many sections get added later.
    local discordLogo = Brand.MakeDiscordLogoLink(sidebar, SIDEBAR_W - 16)
    discordLogo:SetPoint("BOTTOMLEFT", sidebar, "BOTTOMLEFT", 8, 0)

    f:Hide()
    window = f
    ShowSection(activeSection)
    return f
end

-- The AddOns-list entry. Points people at the standalone window rather than
-- duplicating controls in two places.
local function BuildCanvasPanel()
    if rootPanel then return rootPanel end

    local panel = CreateFrame("Frame")
    panel.name = PANEL_NAME

    local title = Brand.FS(panel, PANEL_NAME, Brand.TITLE_FONT_PATH, 22, nil,
        Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)

    local blurb = Brand.FS(panel, "Automatically welcomes new guild members and greets "
        .. "guildmates when they come back online.", Brand.BODY_FONT_PATH, 13, nil, 0.85, 0.85, 0.85)
    blurb:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    blurb:SetPoint("RIGHT", panel, "RIGHT", -RIGHT_MARGIN, 0)
    blurb:SetJustifyH("LEFT")
    blurb:SetWordWrap(true)

    local open = Brand.MakeButton(panel, "Open Xal's Welcome Wagon options", 260, 28, function()
        SettingsPanel:Open()
    end)
    open:SetPoint("TOPLEFT", blurb, "BOTTOMLEFT", 0, -20)

    rootPanel = panel
    return panel
end

function SettingsPanel:Init()
    BuildCanvasPanel()

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(rootPanel, rootPanel.name)
        category.ID = rootPanel.name
        Settings.RegisterAddOnCategory(category)
        SettingsPanel.category = category
    end
end

-- The primary entry point: the standalone window.
function SettingsPanel:Open()
    local f = BuildWindow()
    if f:IsShown() then f:Hide() else f:Show() end
end
