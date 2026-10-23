-- MinimapButton.lua
-- Xal's Welcome Wagon
--
-- The minimap launcher icon, via LibDataBroker + LibDBIcon - the same
-- combination almost every WoW addon with a minimap button uses, wired the
-- same way as Xal's Emporium's (confirmed working).
--
-- Left-click opens the settings window. Right-click does nothing on purpose:
-- this addon has no secondary panel to open.
local addonName, addonTable = ...
local MinimapButton = addonTable.MinimapButton

-- Full custom-shaped icon rather than Blizzard's circular border/mask, using
-- LibDBIcon's SetButtonSize/RemoveButtonBorder/RemoveButtonBackground/
-- SetButtonIcon. Explicit .png extension - an extensionless path leaves it
-- ambiguous which file to resolve to if a stale .tga ever sits alongside a
-- newer .png with the same base name.
local MINIMAP_ICON = "Interface\\AddOns\\XalsWelcomeWagon\\Textures\\MinimapIcon_v1.png"
local MINIMAP_ICON_SIZE = 34
local NAME = "XalsWelcomeWagon"

function MinimapButton:Register()
    local ldb = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
        type = "launcher",
        text = "Xal's Welcome Wagon",
        icon = MINIMAP_ICON,
        OnClick = function(_, button)
            if button ~= "RightButton" and addonTable.SettingsPanel and addonTable.SettingsPanel.Open then
                addonTable.SettingsPanel:Open()
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("Xal's Welcome Wagon")
            tooltip:AddLine("|cff999999Left-click|r to open settings")
        end,
    })

    local db = addonTable.Engine:GetDB()
    db.minimap = db.minimap or { hide = false }
    local icon = LibStub("LibDBIcon-1.0")
    icon:Register(NAME, ldb, db.minimap)

    if icon.SetButtonSize then
        icon:SetButtonSize(NAME, MINIMAP_ICON_SIZE)
        icon:RemoveButtonBorder(NAME)
        icon:RemoveButtonBackground(NAME)
        icon:SetButtonIcon(NAME, MINIMAP_ICON, MINIMAP_ICON_SIZE, "CENTER", 0, 0)
    end
end

-- Whether the button is showing right now (read by the settings checkbox).
function MinimapButton:IsShown()
    local db = addonTable.Engine:GetDB()
    return not (db.minimap and db.minimap.hide)
end

-- Backing the settings checkbox - LibDBIcon's own Show/Hide API, not a manual
-- texture toggle, so it stays consistent with how the library expects its
-- icon's visibility to be controlled.
function MinimapButton:SetShown(shown)
    local db = addonTable.Engine:GetDB()
    db.minimap = db.minimap or { hide = false }
    db.minimap.hide = not shown

    local icon = LibStub("LibDBIcon-1.0", true)
    if not icon then return end

    if shown then
        icon:Show(NAME)
    else
        icon:Hide(NAME)
    end
end
