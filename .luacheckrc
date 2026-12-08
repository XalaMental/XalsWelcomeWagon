-- .luacheckrc
-- Xal's Welcome Wagon
--
-- Scoped to the actual WoW API calls and globals this addon uses - add to
-- `globals`/`read_globals` as new API calls get added.
std = "lua51"

-- Third-party libraries (LibStub, CallbackHandler, LibDataBroker, LibDBIcon) are
-- bundled as-is and aren't ours to lint.
exclude_files = { "libs/" }

-- This addon's own globals: the SavedVariables table and the slash command
-- entries, all of which are genuinely written to.
globals = {
    "XalsWelcomeWagonDB",
    "SLASH_XALSWELCOMEWAGON1",
    "SlashCmdList",
    -- Key binding: the names the Key Bindings screen shows, and the function
    -- Bindings.xml calls.
    "BINDING_HEADER_XALSWELCOMEWAGON",
    "BINDING_NAME_XALSWELCOMEWAGON_SEND",
    "BINDING_NAME_XALSWELCOMEWAGON_SEND_BACK",
    "BINDING_NAME_XALSWELCOMEWAGON_SEND_GRATS",
    "XalsWelcomeWagon_SendNext",
    "XalsWelcomeWagon_SendNextBack",
    "XalsWelcomeWagon_SendNextGrats",
}

-- Read-only: real WoW client API/globals.
read_globals = {
    "CreateFrame",
    "UIParent",
    "PixelUtil",
    "Settings",
    "UISpecialFrames",
    "tinsert",
    "wipe",
    "time",
    "GetTime",
    "PlaySound",
    "GetAchievementInfo",
    "GameTooltip",
    "LibStub",
    "C_Timer",
    "C_AddOns",
    "C_ChatInfo",
    "C_EventUtils",
    "geterrorhandler",
    "C_GuildInfo",
    "SendChatMessage",
    "GetCursorPosition",
    "IsControlKeyDown",
    "IsInGuild",
    "GetNumGuildMembers",
    "GetGuildRosterInfo",
    "CanGuildInvite",
    "GetNormalizedRealmName",
    "UnitName",
    "UnitIsPlayer",
    "UnitIsUnit",
    "UnitIsInMyGuild",
    "issecretvalue",
    "IsInInstance",
    "C_RestrictedActions",
    "Enum",
    "Menu",
    "ERR_GUILD_JOIN_S",
    "ERR_FRIEND_ONLINE_SS",
}

max_line_length = false
unused_args = false
ignore = { "211/addonName" }
