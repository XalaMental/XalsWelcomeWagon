-- Prompt.lua
-- Xal's Welcome Wagon - the floating "welcome waiting" alert icon.
--
-- Guild welcomes can't post on their own any more: the game blocks a guild
-- post that comes from an event or a timer (Greeter.lua's Send() prints the
-- game's own report when that happens). A post that comes from a real click
-- or keypress goes through, so the greeter queues each welcome here, and the
-- player sends it with a left-click on this icon (right-click skips it) or
-- with the key bound to "Send next welcome" (Options -> Key Bindings). Same
-- idea as GRIP's "Send Next Post".
--
-- Same look and behaviour as the family's zone alert icons (Emporium's
-- DecorZoneAlertIcon): a small bare icon with a bouncing additive glow
-- (Interface\Cooldown\star4, ADD blend, 1.875x the icon, 0.35-0.85 alpha over
-- 1.1s), draggable, position remembered. It stays small and out of the way
-- in a dungeon, instead of a full window. Hover it to see who the welcome is
-- for and the exact line it will post.
--
-- It only shows while at least one welcome is waiting. Welcomes nobody
-- answers expire after EXPIRE_SECONDS, so a stale "welcome back" never sits
-- there for someone who logged off long ago.

local addonName, addonTable = ...
local Prompt = addonTable.Prompt
local Brand  = addonTable.BrandStyle
local Engine = addonTable.Engine

-- Names the Key Bindings screen shows (see Bindings.xml - not listed in the
-- .toc, the client loads it by name).
BINDING_HEADER_XALSWELCOMEWAGON = "Xal's Welcome Wagon"
BINDING_NAME_XALSWELCOMEWAGON_SEND = "Send next welcome"

local ICON_SIZE = 40
local ICON_PATH = "Interface\\AddOns\\XalsWelcomeWagon\\Textures\\MinimapIcon_v1.png"
-- A congratulation gets its own look so it's obvious at a glance it isn't a
-- welcome: a gold glow instead of red, and its own trophy art.
-- A login greeting gets the welcome mat.
local BACK_ICON_PATH = "Interface\\AddOns\\XalsWelcomeWagon\\Textures\\MatIcon_v1.png"
local GRATS_ICON_PATH = "Interface\\AddOns\\XalsWelcomeWagon\\Textures\\GratsIcon_v1.png"
local GRATS_GLOW = { 1.0, 0.82, 0.25 }
local EXPIRE_SECONDS = 300

local queue = {}   -- { key, kind, name, text, queuedAt }
local icon

-- Each kind of alert (join, login, achievement) has its own size.
local SCALE_KEY = { join = "iconScaleNew", back = "iconScaleBack", grats = "iconScaleGrats" }

local function IconSize(kind)
    local pct = tonumber(Engine:GetDB()[SCALE_KEY[kind or "join"]]) or 100
    return ICON_SIZE * pct / 100
end

-- Each kind of alert also remembers its own spot on screen.
local DEFAULT_POS = {
    join  = { x = -330, y = 220 },
    back  = { x = -330, y = 160 },
    grats = { x = -330, y = 100 },
}

local function PosFor(kind)
    local saved = Engine:GetDB().iconPos
    local pos = saved and saved[kind]
    if pos and pos.x and pos.y then return pos end
    return DEFAULT_POS[kind or "join"]
end

local function ApplyPosition(kind)
    if not icon then return end
    local pos = PosFor(kind)
    icon:ClearAllPoints()
    icon:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y)
end

-- Puts one kind's icon dead center of the screen.
function Prompt:ResetPosition(kind)
    local db = Engine:GetDB()
    db.iconPos = db.iconPos or {}
    db.iconPos[kind] = { x = 0, y = 0 }
    if icon and queue[1] and queue[1].kind == kind then ApplyPosition(kind) end
end

-- Resizes the alert icon to the saved size for whatever is next in line.
-- Sizes the frame and glow rather than scaling the frame, so the saved drag
-- position stays where it was.
function Prompt:ApplyScale()
    if not icon or not queue[1] then return end
    local size = IconSize(queue[1].kind)
    icon:SetSize(size, size)
    icon.glow:SetSize(size * 1.875, size * 1.875)
end

-- Sounds the player can pick for the "welcome waiting" cue (Sound page in the
-- settings). The IDs are Blizzard's own sound kit IDs - each one checked
-- against SoundKitConstants.lua in their published UI source, 2026-10-22.
Prompt.SOUNDS = {
    { key = "readycheck", name = "Ready check",    id = 8960 },
    { key = "toast",      name = "Friend toast",   id = 18019 },
    { key = "whisper",    name = "Whisper ping",   id = 3081 },
    { key = "mappin",     name = "Map ping",       id = 3175 },
    { key = "questlist",  name = "Quest complete", id = 878 },
    { key = "alarm",      name = "Alarm clock",    id = 12867 },
    { key = "invite",     name = "Group invite",   id = 880 },
    { key = "click",      name = "Soft click",     id = 850 },
}

local function SoundEntry(key)
    for _, s in ipairs(Prompt.SOUNDS) do
        if s.key == key then return s end
    end
    return Prompt.SOUNDS[1]
end

-- Each kind of alert has its own sound setting.
local SOUND_CHOICE_KEY = { join = "soundChoiceNew", back = "soundChoiceBack", grats = "soundChoiceGrats" }

-- Plays the sound `key` (to preview one). Same call shape as Quest Compass's
-- and Roster Roundup's alerts, in a pcall so a sound problem can never get in
-- the way of the welcome itself.
function Prompt:PlayChoice(key)
    local entry = SoundEntry(key)
    pcall(PlaySound, entry.id, "Master")
end

-- Drops welcomes nobody answered. Returns true if anything was dropped.
local function Prune()
    local now, dropped = GetTime(), false
    for i = #queue, 1, -1 do
        if now - queue[i].queuedAt > EXPIRE_SECONDS then
            table.remove(queue, i)
            dropped = true
        end
    end
    return dropped
end

local function ShowTooltip(self)
    local item = queue[1]
    if not item then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Xal's Welcome Wagon", 1, 1, 1)
    local who
    if item.kind == "join" then
        who = item.name .. " joined the guild"
    elseif item.kind == "grats" then
        who = item.name .. " earned " .. (item.achievement or "an achievement")
    else
        who = item.name .. " is online"
    end
    GameTooltip:AddLine(who, Brand.GOLD[1], Brand.GOLD[2], Brand.GOLD[3])
    GameTooltip:AddLine(item.text, 0.8, 0.8, 0.8, true)
    if #queue > 1 then
        GameTooltip:AddLine((#queue - 1) .. " more waiting", 0.5, 0.5, 0.5)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cff999999Left-click:|r send this " .. (item.kind == "grats" and "congratulation" or "welcome"))
    GameTooltip:AddLine("|cff999999Right-click:|r skip it")
    GameTooltip:Show()
end

local function Refresh() end -- defined below, after the icon exists

local function BuildIcon()
    if icon then return icon end

    local f = CreateFrame("Button", "XalsWelcomeWagonAlertIcon", UIParent)
    f:SetSize(ICON_SIZE, ICON_SIZE)
    f:SetFrameStrata("MEDIUM")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetClampedToScreen(true)

    -- Distinct default spots so they can't land on another Xal's alert icon;
    -- Refresh moves it to the right kind's spot.
    f:SetPoint("CENTER", UIParent, "CENTER", DEFAULT_POS.join.x, DEFAULT_POS.join.y)

    -- Glow sits behind the art, additive-blended so it reads as light.
    local glow = f:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture("Interface\\Cooldown\\star4")
    glow:SetBlendMode("ADD")
    glow:SetSize(ICON_SIZE * 1.875, ICON_SIZE * 1.875)
    glow:SetPoint("CENTER")
    glow:SetVertexColor(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
    f.glow = glow

    local glowAnim = glow:CreateAnimationGroup()
    glowAnim:SetLooping("BOUNCE")
    local glowAlpha = glowAnim:CreateAnimation("Alpha")
    glowAlpha:SetFromAlpha(0.35)
    glowAlpha:SetToAlpha(0.85)
    glowAlpha:SetDuration(1.1)
    glowAlpha:SetSmoothing("IN_OUT")
    f.glowAnim = glowAnim

    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    tex:SetTexture(ICON_PATH)
    f.tex = tex

    -- How many are waiting, bottom-right, only when there's more than one.
    local count = Brand.FS(f, "", Brand.BODY_FONT_PATH_SEMIBOLD, 14, "OUTLINE", 1, 1, 1)
    count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -2)
    count:SetJustifyH("RIGHT")
    f.count = count

    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local cx, cy = self:GetCenter()
        local ux, uy = UIParent:GetCenter()
        local db = Engine:GetDB()
        db.iconPos = db.iconPos or {}
        db.iconPos[self.kind or "join"] = { x = cx - ux, y = cy - uy }
    end)

    -- A real click: this is what lets the guild post through.
    f:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            Prompt:SkipCurrent()
        else
            Prompt:SendCurrent()
        end
    end)

    f:SetScript("OnEnter", ShowTooltip)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Expiry check a few times a minute; costs nothing while it's hidden.
    local acc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc >= 5 then
            acc = 0
            if Prune() then Refresh() end
        end
    end)

    f:Hide()
    icon = f
    return f
end

Refresh = function()
    Prune()
    if #queue == 0 then
        if icon then
            icon:Hide()
            icon.glow:Hide()
            icon.glowAnim:Stop()
            GameTooltip:Hide()
        end
        return
    end

    local f = BuildIcon()
    -- Looks follow whatever is next in line.
    if queue[1].kind == "grats" then
        f.glow:SetVertexColor(GRATS_GLOW[1], GRATS_GLOW[2], GRATS_GLOW[3])
        f.tex:SetTexture(GRATS_ICON_PATH)
    else
        f.glow:SetVertexColor(Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
        f.tex:SetTexture(queue[1].kind == "back" and BACK_ICON_PATH or ICON_PATH)
    end
    if f.kind ~= queue[1].kind then
        f.kind = queue[1].kind
        ApplyPosition(f.kind)
    end
    Prompt:ApplyScale()
    f.count:SetText(#queue > 1 and tostring(#queue) or "")
    f:Show()
    f.glow:Show()
    if not f.glowAnim:IsPlaying() then f.glowAnim:Play() end
    if f:IsMouseOver() then ShowTooltip(f) end -- keep an open tooltip current
end

-- Queue a welcome. item = { key, kind = "join"|"back"|"grats", name, text }.
function Prompt:Add(item)
    for _, queued in ipairs(queue) do
        if queued.key == item.key then return end -- already waiting
    end
    item.queuedAt = GetTime()
    queue[#queue + 1] = item
    Refresh()

    local db = Engine:GetDB()
    if not item.test and ((item.kind == "join" and db.soundNew) or (item.kind == "back" and db.soundBack)
        or (item.kind == "grats" and db.soundGrats)) then
        Prompt:PlayChoice(db[SOUND_CHOICE_KEY[item.kind]])
    end
end

-- Runs from the icon's left-click or the bound key - a real input event,
-- which is what lets the guild post through.
function Prompt:SendCurrent()
    Prune()
    local item = table.remove(queue, 1)
    if not item then return end
    if not item.test then addonTable.Greeter:PostGuild(item.text) end
    Refresh()
end

-- Shows the icon with a harmless test entry (it posts nothing) so the size
-- can be judged from the settings window.
function Prompt:ShowTest(kind)
    for i = #queue, 1, -1 do
        if queue[i].test then table.remove(queue, i) end
    end
    table.insert(queue, 1, { key = "test", kind = kind, name = "Test", test = true,
        text = "This is a test - nothing is posted.", queuedAt = GetTime() })
    Refresh()
end

function Prompt:SkipCurrent()
    table.remove(queue, 1)
    Refresh()
end

-- Global the Bindings.xml entry calls.
function XalsWelcomeWagon_SendNext()
    Prompt:SendCurrent()
end
