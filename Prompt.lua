-- Prompt.lua
-- Xal's Welcome Wagon - the floating "welcome waiting" alert icon.
--
-- Guild welcomes can't post on their own any more: the game blocks a guild
-- post that comes from an event or a timer (Greeter.lua's Send() prints the
-- game's own report when that happens). A post that comes from a real click
-- or keypress goes through, so the greeter queues each welcome here, and the
-- player sends it with a left-click on this icon (right-click skips it) or
-- with the keys bound under Options -> Key Bindings (one per icon). Same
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
BINDING_NAME_XALSWELCOMEWAGON_SEND = "Send next new-member welcome"
BINDING_NAME_XALSWELCOMEWAGON_SEND_BACK = "Send next welcome-back"
BINDING_NAME_XALSWELCOMEWAGON_SEND_GRATS = "Send next congratulation"

local ICON_SIZE = 40
local EXPIRE_SECONDS = 300
local TEX_DIR = "Interface\\AddOns\\XalsWelcomeWagon\\Textures\\"

-- Joins, logins and achievements each have their own icon and their own
-- queue, so a waiting achievement never sits behind a welcome. A congratulation
-- gets a gold glow instead of red so it's obvious at a glance it isn't a
-- welcome.
local KINDS = { "join", "back", "grats" }
local SPEC = {
    join  = { frame = "XalsWelcomeWagonAlertIcon",      art = TEX_DIR .. "MinimapIcon_v1.png",
              glow = nil, scaleKey = "iconScaleNew",   soundOn = "soundNew",   soundPick = "soundChoiceNew",
              pos = { x = -330, y = 220 } },
    back  = { frame = "XalsWelcomeWagonAlertIconBack",  art = TEX_DIR .. "MatIcon_v1.png",
              glow = nil, scaleKey = "iconScaleBack",  soundOn = "soundBack",  soundPick = "soundChoiceBack",
              pos = { x = -330, y = 160 } },
    grats = { frame = "XalsWelcomeWagonAlertIconGrats", art = TEX_DIR .. "GratsIcon_v1.png",
              glow = { 1.0, 0.82, 0.25 }, scaleKey = "iconScaleGrats", soundOn = "soundGrats", soundPick = "soundChoiceGrats",
              pos = { x = -330, y = 100 } },
}

local queues = {}  -- queues[kind] = { { key, kind, name, text, queuedAt }, ... }
local icons = {}   -- icons[kind] = the alert icon frame, built on first use
for _, kind in ipairs(KINDS) do queues[kind] = {} end

local function IconSize(kind)
    local pct = tonumber(Engine:GetDB()[SPEC[kind].scaleKey]) or 100
    return ICON_SIZE * pct / 100
end

-- Each kind of alert also remembers its own spot on screen.
local function PosFor(kind)
    local saved = Engine:GetDB().iconPos
    local pos = saved and saved[kind]
    if pos and pos.x and pos.y then return pos end
    return SPEC[kind].pos
end

local function ApplyPosition(kind)
    local f = icons[kind]
    if not f then return end
    local pos = PosFor(kind)
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y)
end

-- Puts one kind's icon dead center of the screen.
function Prompt:ResetPosition(kind)
    local db = Engine:GetDB()
    db.iconPos = db.iconPos or {}
    db.iconPos[kind] = { x = 0, y = 0 }
    ApplyPosition(kind)
end

-- Resizes the alert icons to their saved sizes. Sizes the frame and glow
-- rather than scaling the frame, so the saved drag position stays where it was.
function Prompt:ApplyScale()
    for _, kind in ipairs(KINDS) do
        local f = icons[kind]
        if f then
            local size = IconSize(kind)
            f:SetSize(size, size)
            f.glow:SetSize(size * 1.875, size * 1.875)
        end
    end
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

-- Plays the sound `key` (to preview one). Same call shape as Quest Compass's
-- and Roster Roundup's alerts, in a pcall so a sound problem can never get in
-- the way of the welcome itself.
function Prompt:PlayChoice(key)
    local entry = SoundEntry(key)
    pcall(PlaySound, entry.id, "Master")
end

-- Drops welcomes nobody answered. Returns true if anything was dropped.
local function Prune(kind)
    local queue = queues[kind]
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
    local queue = queues[self.kind]
    local item = queue[1]
    if not item then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Xal's Welcome Wagon", 1, 1, 1)
    local who
    if item.kind == "join" then
        who = item.name .. " joined the guild"
    elseif item.kind == "grats" then
        who = item.name .. " earned an achievement"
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

local Refresh -- defined below, after the icons exist

local function BuildIcon(kind)
    if icons[kind] then return icons[kind] end
    local spec = SPEC[kind]

    local f = CreateFrame("Button", spec.frame, UIParent)
    f.kind = kind
    f:SetSize(ICON_SIZE, ICON_SIZE)
    f:SetFrameStrata("MEDIUM")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetClampedToScreen(true)
    icons[kind] = f
    ApplyPosition(kind)

    -- Glow sits behind the art, additive-blended so it reads as light.
    local glow = f:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture("Interface\\Cooldown\\star4")
    glow:SetBlendMode("ADD")
    glow:SetSize(ICON_SIZE * 1.875, ICON_SIZE * 1.875)
    glow:SetPoint("CENTER")
    local c = spec.glow or Brand.HEADER_COLOR
    glow:SetVertexColor(c[1], c[2], c[3])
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
    tex:SetTexture(spec.art)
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
        db.iconPos[self.kind] = { x = cx - ux, y = cy - uy }
    end)

    -- A real click: this is what lets the guild post through.
    f:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            Prompt:SkipCurrent(self.kind)
        else
            Prompt:SendCurrent(self.kind)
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
            if Prune(kind) then Refresh(kind) end
        end
    end)

    f:Hide()
    Prompt:ApplyScale()
    return f
end

Refresh = function(kind)
    Prune(kind)
    local queue = queues[kind]
    if #queue == 0 then
        local f = icons[kind]
        if f then
            f:Hide()
            f.glow:Hide()
            f.glowAnim:Stop()
            if GameTooltip:GetOwner() == f then GameTooltip:Hide() end
        end
        return
    end

    local f = BuildIcon(kind)
    f.count:SetText(#queue > 1 and tostring(#queue) or "")
    f:Show()
    f.glow:Show()
    if not f.glowAnim:IsPlaying() then f.glowAnim:Play() end
    if f:IsMouseOver() then ShowTooltip(f) end -- keep an open tooltip current
end

-- Queue a welcome. item = { key, kind = "join"|"back"|"grats", name, text }.
function Prompt:Add(item)
    local queue = queues[item.kind]
    if not queue then return end
    for _, queued in ipairs(queue) do
        if queued.key == item.key then return end -- already waiting
    end
    item.queuedAt = GetTime()
    queue[#queue + 1] = item
    Refresh(item.kind)

    local db = Engine:GetDB()
    local spec = SPEC[item.kind]
    if not item.test and db[spec.soundOn] then
        Prompt:PlayChoice(db[spec.soundPick])
    end
end

-- Runs from an icon's left-click or the bound key - a real input event,
-- which is what lets the guild post through.
function Prompt:SendCurrent(kind)
    Prune(kind)
    local item = table.remove(queues[kind], 1)
    if not item then return end
    if not item.test then addonTable.Greeter:PostGuild(item.text) end
    Refresh(kind)
end

-- Shows one kind's icon with a harmless test entry (it posts nothing) so the
-- size can be judged from the settings window.
function Prompt:ShowTest(kind)
    local queue = queues[kind]
    for i = #queue, 1, -1 do
        if queue[i].test then table.remove(queue, i) end
    end
    table.insert(queue, 1, { key = "test", kind = kind, name = "Test", test = true,
        text = "This is a test - nothing is posted.", queuedAt = GetTime() })
    Refresh(kind)
end

function Prompt:SkipCurrent(kind)
    table.remove(queues[kind], 1)
    Refresh(kind)
end

-- Globals the Bindings.xml entries call - one key for each kind of alert.
function XalsWelcomeWagon_SendNext()
    Prompt:SendCurrent("join")
end

function XalsWelcomeWagon_SendNextBack()
    Prompt:SendCurrent("back")
end

function XalsWelcomeWagon_SendNextGrats()
    Prompt:SendCurrent("grats")
end
