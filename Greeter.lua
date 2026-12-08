-- Greeter.lua
-- Xal's Welcome Wagon - the actual welcomes.
--
-- Both triggers come from CHAT_MSG_SYSTEM, matched against Blizzard's own
-- localized global strings rather than hardcoded English, so it works on
-- any client language:
--   ERR_GUILD_JOIN_S      "%s has joined the guild."
--   ERR_FRIEND_ONLINE_SS  "|Hplayer:%s|h[%s]|h has come online."
-- The online notice is the same string for friends and guildmates, so a
-- name is only treated as a guildmate if it's in the cached guild roster.
--
-- Welcomes post to guild chat; new members can optionally get a whisper
-- too. Neither GUILD nor WHISPER is one of the chat types Blizzard
-- restricts to hardware events (SAY/YELL/CHANNEL are), so a timed post is
-- fine here.

local addonName, addonTable = ...
local Greeter = addonTable.Greeter
local Engine  = addonTable.Engine

local rosterFull  = {}   -- lower("Name-Realm") -> true
local rosterShort = {}   -- lower("Name") -> true

local joinPattern, onlinePattern

-- Turns a Blizzard format string into a Lua pattern: every magic character
-- is escaped, then each %s becomes a capture. Anchored for the join
-- message (a plain sentence); left unanchored for the online notice, which
-- can arrive wrapped in color codes.
local function PatternFrom(fmt, anchored)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%%%s", "(.-)")
    if anchored then return "^" .. p .. "$" end
    return p
end

-- Midnight (12.0) can hand addons "secret" chat values that can't be read
-- or compared - skip those outright.
local function IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v)
end

local function StripCodes(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    return text
end

local function ShortName(name)
    return name:match("^([^%-]+)") or name
end

-- Roster ------------------------------------------------------------------
local function RebuildRoster()
    if not IsInGuild() then
        wipe(rosterFull); wipe(rosterShort)
        return
    end
    local total = GetNumGuildMembers()
    if not total or total == 0 or IsSecret(total) then return end

    wipe(rosterFull); wipe(rosterShort)
    for i = 1, total do
        local name = GetGuildRosterInfo(i)
        if name and not IsSecret(name) then
            rosterFull[name:lower()] = true
            rosterShort[ShortName(name):lower()] = true
        end
    end
end

local function IsGuildmate(name)
    local lower = name:lower()
    if lower:find("-", 1, true) then
        return rosterFull[lower] == true
    end
    return rosterShort[lower] == true
end

local function FullKey(name)
    if name:find("-", 1, true) then return name:lower() end
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    return (realm and (name .. "-" .. realm) or name):lower()
end

local function IsMe(name)
    local me = UnitName("player")
    return me ~= nil and FullKey(name) == FullKey(me)
end

-- Sending -----------------------------------------------------------------
-- Same call as the working reference addon: guild posts pass only the text
-- and "GUILD"; whispers add the target.
--
-- Diagnostic only (added 2026-10-22, after the 12.1.5 update, when guild
-- posts started being blocked): ADDON_ACTION_BLOCKED fires synchronously
-- during the blocked call, so Send() notes it, and once the call returns it
-- prints the game's own restriction state into chat. It never changes
-- whether or how a message is sent.
local inSend = false
local blockedInfo -- set by the event handler if the game blocked this send

local RESTRICTION_TYPES = { "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map", "Chat" }

local function DescribeRestrictions()
    local parts = {}
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
        parts[#parts + 1] = "chatLockdown=" .. tostring(C_ChatInfo.InChatMessagingLockdown())
    end
    -- Added in 12.0.5 (Warcraft Wiki, Patch 12.0.5 API changes): whether this
    -- realm lets addons send outgoing chat at all - controlled per realm, per
    -- Blizzard's own API docs (ChatInfoDocumentation.lua). Was missing from the
    -- first version of this report.
    if C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted then
        parts[#parts + 1] = "realmBlocksAddonChat=" .. tostring(C_ChatInfo.AreOutgoingAddonChatMessagesRestricted())
    end
    if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
        and Enum and Enum.AddOnRestrictionType then
        for _, name in ipairs(RESTRICTION_TYPES) do
            local value = Enum.AddOnRestrictionType[name]
            if value ~= nil then
                parts[#parts + 1] = name .. "=" .. tostring(C_RestrictedActions.IsAddOnRestrictionActive(value))
            end
        end
    end
    local _, instanceType = IsInInstance()
    parts[#parts + 1] = "instance=" .. tostring(instanceType)
    return table.concat(parts, ", ")
end

local function ReportBlock(chatType)
    -- pcall so the report itself can never throw an error into chat.
    local ok, line = pcall(function()
        return "the game blocked a " .. chatType .. " post - " .. DescribeRestrictions()
            .. " | " .. tostring(blockedInfo)
    end)
    print("|cff681417Xal's Welcome Wagon:|r " .. (ok and line or "the game blocked a post (could not read the restriction state)"))
end

local function Send(text, chatType, target)
    inSend, blockedInfo = true, nil
    if chatType == "WHISPER" then
        C_ChatInfo.SendChatMessage(text, "WHISPER", nil, target)
    else
        C_ChatInfo.SendChatMessage(text, "GUILD")
    end
    inSend = false
    if blockedInfo then ReportBlock(chatType) end
end

local function Fill(template, name, achievement)
    -- Function replacement, so a % in a name or message can't break gsub.
    local out = template:gsub("{name}", function() return name end)
    if achievement then
        out = out:gsub("{achievement}", function() return achievement end)
    end
    return out
end

local function WithinBuffer(db, key)
    local last = db.lastGreeted[key]
    local window = (tonumber(db.bufferMinutes) or 0) * 60
    return last and window > 0 and (time() - last) < window
end

-- Guild welcomes no longer post on their own: the game now blocks the guild
-- post when it comes from an event or a timer (see Send()'s report), so the
-- welcome goes to the Prompt window and posts when the player clicks Send or
-- presses the bound key - a real click is what lets the post through.
-- lastGreeted is stamped when the prompt is queued, so the buffer still stops
-- the same person coming back up again, whether or not it gets sent.
local function QueueGreeting(name, template, settingKey, kind)
    local db = Engine:GetDB()
    if not IsInGuild() or not db[settingKey] then return end
    local key = FullKey(name)
    db.lastGreeted[key] = time()
    addonTable.Prompt:Add({
        key  = key,
        kind = kind,
        name = ShortName(name),
        text = Fill(template, ShortName(name)),
    })
end

-- The optional join whisper - still waits the delay setting, with its own
-- pending set so it can't be queued twice for the same member.
local pendingWhisper = {}
local function QueueWhisper(name)
    local db = Engine:GetDB()
    local key = FullKey(name)
    if pendingWhisper[key] then return end
    pendingWhisper[key] = true

    C_Timer.After(tonumber(db.delay) or 0, function()
        pendingWhisper[key] = nil
        if not IsInGuild() or not db.whisperNew then return end
        Send(Fill(db.whisperMessage or Engine.DEFAULTS.whisperMessage, ShortName(name)), "WHISPER", name)
    end)
end

-- Random line from built-in + custom, never the same one twice in a row
-- (tracked per kind).
local lastPicked = {}
local function RandomMessage(kind)
    local pool = {}
    for _, line in ipairs(Engine:GetBuiltinList(kind)) do pool[#pool + 1] = line end
    for _, line in ipairs(Engine:GetCustomList(kind)) do pool[#pool + 1] = line end
    if #pool == 0 then return "Welcome, {name}!" end

    local pick = pool[math.random(#pool)]
    -- Capped retries, so a pool of identical lines can't loop forever.
    local tries = 0
    while #pool > 1 and pick == lastPicked[kind] and tries < 10 do
        pick = pool[math.random(#pool)]
        tries = tries + 1
    end
    lastPicked[kind] = pick
    return pick
end

-- Triggers ----------------------------------------------------------------
local function OnJoin(name)
    local db = Engine:GetDB()
    if IsMe(name) then return end
    if db.welcomeNew then
        QueueGreeting(name, RandomMessage("join"), "welcomeNew", "join")
    end
    if db.whisperNew then QueueWhisper(name) end
    -- Their roster entry won't exist yet - ask for a fresh one.
    C_GuildInfo.GuildRoster()
end

local function OnOnline(name)
    local db = Engine:GetDB()
    if not db.welcomeBack or IsMe(name) then return end
    if not IsGuildmate(name) then return end
    if WithinBuffer(db, FullKey(name)) then return end
    QueueGreeting(name, RandomMessage("back"), "welcomeBack", "back")
end

-- A guildmate earned an achievement (CHAT_MSG_GUILD_ACHIEVEMENT: text is the
-- broadcast, which carries the achievement's hyperlink; playerName is who).
-- Queued like a welcome, as a "grats" the player sends with a click. Off by
-- default; every achievement gets its own congratulation unless it's below
-- the points setting (0 by default = all of them).
local gratsCount = 0
local function HandleAchievement(text, playerName)
    local db = Engine:GetDB()
    if not db.gratsOn or not IsInGuild() then return end
    if type(text) ~= "string" or IsSecret(text) then return end
    if type(playerName) ~= "string" or IsSecret(playerName) or playerName == "" then return end
    if IsMe(playerName) then return end

    local id = tonumber(text:match("|Hachievement:(%d+)"))
    local achName = text:match("|Hachievement:[^|]*|h%[(.-)%]|h")
    if id and GetAchievementInfo then
        local _, infoName, points = GetAchievementInfo(id)
        achName = achName or infoName
        local minPoints = tonumber(db.gratsMinPoints) or 0
        if minPoints > 0 and points and points < minPoints then return end
    end

    -- Every achievement gets its own congratulation: no buffer, and a key that
    -- is different each time so the queue never drops one as a duplicate.
    gratsCount = gratsCount + 1
    local key = "grats:" .. FullKey(playerName) .. ":" .. (id or 0) .. ":" .. gratsCount

    local short = ShortName(playerName)
    achName = achName or "that achievement"
    addonTable.Prompt:Add({
        key         = key,
        kind        = "grats",
        name        = short,
        achievement = achName,
        text        = Fill(RandomMessage("grats"), short, achName),
    })
end

local function HandleSystemMessage(msg)
    if type(msg) ~= "string" or IsSecret(msg) then return end

    if joinPattern then
        local name = msg:match(joinPattern) or StripCodes(msg):match(joinPattern)
        if name and name ~= "" then
            name = name:match("|Hplayer:([^|:]+)") or StripCodes(name)
            OnJoin(name)
            return
        end
    end

    if onlinePattern and msg:match(onlinePattern) then
        local name = msg:match("|Hplayer:([^|:]+)")
        if name and name ~= "" then OnOnline(name) end
    end
end

-- Public ------------------------------------------------------------------
function Greeter:Init()
    joinPattern   = PatternFrom(ERR_GUILD_JOIN_S, true)
    onlinePattern = PatternFrom(ERR_FRIEND_ONLINE_SS)

    -- Drop greeting timestamps older than a day so the table can't grow forever.
    local db = Engine:GetDB()
    local cutoff = time() - 86400
    for key, t in pairs(db.lastGreeted) do
        if type(t) ~= "number" or t < cutoff then db.lastGreeted[key] = nil end
    end

    local f = CreateFrame("Frame")
    f:RegisterEvent("CHAT_MSG_SYSTEM")
    -- Registering an event a game version doesn't have is an error, and this
    -- one isn't confirmed on WoW: Forever.
    if not (C_EventUtils and C_EventUtils.IsEventValid)
        or C_EventUtils.IsEventValid("CHAT_MSG_GUILD_ACHIEVEMENT") then
        f:RegisterEvent("CHAT_MSG_GUILD_ACHIEVEMENT")
    end
    f:RegisterEvent("GUILD_ROSTER_UPDATE")
    f:RegisterEvent("PLAYER_GUILD_UPDATE")
    f:RegisterEvent("ADDON_ACTION_BLOCKED") -- diagnostic, see Send()
    f:RegisterEvent("ADDON_ACTION_FORBIDDEN")
    f:SetScript("OnEvent", function(_, event, ...)
        if event == "CHAT_MSG_SYSTEM" then
            -- pcall so an unexpected message shape can never throw into chat.
            pcall(HandleSystemMessage, ...)
        elseif event == "CHAT_MSG_GUILD_ACHIEVEMENT" then
            pcall(HandleAchievement, ...)
        elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
            if inSend then
                local first, second = ...
                local ok, info = pcall(function()
                    return event .. " " .. tostring(first) .. " / " .. tostring(second)
                end)
                blockedInfo = ok and info or event
            end
        else
            RebuildRoster()
        end
    end)

    if IsInGuild() then C_GuildInfo.GuildRoster() end
end

-- Called by the Prompt window from a real click or keypress.
function Greeter:PostGuild(text)
    if not IsInGuild() then return end
    Send(text, "GUILD")
end

function Greeter:IsGuildmate(name)
    return name and IsGuildmate(name)
end
