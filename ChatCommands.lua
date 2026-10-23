-- ChatCommands.lua
-- Xal's Welcome Wagon - slash command handling.
--
-- This is the power-user fallback, not the main way in. Every setting has
-- a real control in the options window.

local addonName, addonTable = ...
local ChatCommands = addonTable.ChatCommands

local ACCENT = "|cff681417"
local WHITE  = "|cffffffff"
local RESET  = "|r"

local function Say(msg)
    print(ACCENT .. "Xal's Welcome Wagon:" .. RESET .. " " .. (msg or ""))
end

local function Line(msg)
    print("  " .. (msg or ""))
end

local function PrintHelp()
    Say("commands:")
    Line(WHITE .. "/xww" .. RESET .. " - open the settings window")
    Line(WHITE .. "/xww help" .. RESET .. " - show this help list")
end

function ChatCommands:Handle(input)
    input = (input or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd = (input:match("^(%S*)") or ""):lower()

    if cmd == "help" or cmd == "?" then
        PrintHelp()
    else
        addonTable.SettingsPanel:Open()
    end
end

SLASH_XALSWELCOMEWAGON1 = "/xww"
SlashCmdList["XALSWELCOMEWAGON"] = function(input)
    ChatCommands:Handle(input)
end
