-- InviteMenu.lua
-- Xal's Welcome Wagon - "Invite to Guild" on player right-click menus.
--
-- Adds one entry to Blizzard's own unit menus via Menu.ModifyMenu (the
-- 11.0+ menu system). Menu tags are "MENU_UNIT_" .. which, where `which` is
-- one of the names registered in Blizzard_UnitPopupShared/
-- UnitPopupSharedMenus.lua - verified against Blizzard's real source
-- (Gethe/wow-ui-source, live branch) 2026-10-06. FRIEND is the menu chat
-- name right-clicks open. contextData.name/server are filled in by
-- UnitPopupShared.lua (server is nil for same-realm players).
--
-- The invite itself is C_GuildInfo.Invite (the old bare GuildInvite global
-- is an alias for it), gated on CanGuildInvite() so the entry only shows
-- for people whose rank can actually invite.

local addonName, addonTable = ...
local InviteMenu = addonTable.InviteMenu
local Engine     = addonTable.Engine

local MENU_TAGS = {
    "MENU_UNIT_PLAYER",
    "MENU_UNIT_PARTY",
    "MENU_UNIT_RAID_PLAYER",
    "MENU_UNIT_FRIEND",
    "MENU_UNIT_TARGET",
    "MENU_UNIT_FOCUS",
    "MENU_UNIT_COMMUNITIES_WOW_MEMBER",
    "MENU_UNIT_RECENT_ALLY",
}

local function TargetName(contextData)
    local name = contextData and contextData.name
    if type(name) ~= "string" or name == "" then return nil end
    if issecretvalue and issecretvalue(name) then return nil end

    local server = contextData.server
    if type(server) == "string" and server ~= "" and not name:find("-", 1, true) then
        local myRealm = GetNormalizedRealmName and GetNormalizedRealmName()
        if server ~= myRealm then
            name = name .. "-" .. server
        end
    end
    return name
end

local function ShouldShow(contextData)
    local db = Engine:GetDB()
    if not db.inviteMenu then return false end
    if not IsInGuild() or not (CanGuildInvite and CanGuildInvite()) then return false end

    local unit = contextData and contextData.unit
    if unit then
        if not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return false end
        if UnitIsInMyGuild(unit) then return false end
    end

    local name = TargetName(contextData)
    if not name then return false end
    if name == UnitName("player") then return false end
    if addonTable.Greeter:IsGuildmate(name) then return false end
    return true
end

local function AddInviteButton(owner, rootDescription, contextData)
    if not ShouldShow(contextData) then return end
    local name = TargetName(contextData)

    rootDescription:CreateDivider()
    rootDescription:CreateButton("Invite to Guild", function()
        C_GuildInfo.Invite(name)
    end)
end

function InviteMenu:Init()
    if not (Menu and Menu.ModifyMenu) then return end
    for _, tag in ipairs(MENU_TAGS) do
        Menu.ModifyMenu(tag, AddInviteButton)
    end
end
