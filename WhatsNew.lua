-- WhatsNew.lua
-- Xal's Welcome Wagon
--
-- Shows a "what's new" splash automatically the FIRST time a player logs in
-- after the addon has been updated to a new version - never during normal,
-- unchanged play. Compares the addon's real installed version (read from the
-- .toc at runtime) against the last version this player actually saw, and
-- only pops up when they differ.
--
-- CHANGELOG.md already gets written by hand before every release, in Dev,
-- before Jason ever commits/pushes anything - same moment, update WHATS_NEW
-- below (the "date" field and the intro/sections content) to match. The
-- version NUMBER shown on the splash does NOT need updating here - it's
-- read live from the real installed .toc version, same value used for the
-- update-check itself, so there's only ever one place that can go stale.
local addonName, addonTable = ...
addonTable.WhatsNew = {}
local W = addonTable.WhatsNew
local Brand = addonTable.BrandStyle

-- ── Update this block every release to match CHANGELOG.md ──────
-- (no "version" field here on purpose - see note above)
W.WHATS_NEW = {
    date = "December 8, 2026",
    intro = "Welcome Wagon now works in WoW: Forever too, and visual updates are in the works.",
    sections = {
        { heading = "New", items = {
            "WoW: Forever support, right alongside Retail.",
            "Joins, logins and achievements each have their own waiting line, so a trophy never waits behind a welcome.",
            "A key for each icon under Options > Key Bindings - welcomes, welcome-backs and congratulations.",
        } },
        { heading = "Changed", items = {
            "The achievement congratulation is just \"Grats\" and their name. You can still add your own lines.",
            "Hovering the trophy icon no longer names the achievement.",
        } },
        { heading = "Fixed", items = {
            "This window now grows to fit its text, and has a Got it button. It comes back at login until you click it.",
        } },
    },
}

-- ── Version check ────────────────────────────────────────────
-- C_AddOns.GetAddOnMetadata is the current namespaced API (available on
-- Retail, MoP Classic, and Classic Era alike since Dragonflight); the bare
-- global is kept as a fallback only, same defensive pattern used elsewhere
-- in Jason's addons for other C_* namespaces.
local function GetInstalledVersion()
    local v
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        v = C_AddOns.GetAddOnMetadata(addonName, "Version")
    elseif _G.GetAddOnMetadata then
        v = _G.GetAddOnMetadata(addonName, "Version")
    end
    -- The .toc's "@project-version@" token only gets replaced with a real
    -- number by the packager, which only runs on an actual tagged release.
    -- Testing straight from local files (no tag pushed) leaves it as this
    -- literal, unsubstituted text - show a friendly fallback instead of the
    -- broken-looking placeholder string.
    if v == "@project-version@" then
        return "dev"
    end
    return v
end

local FW = 460

local function BuildFrame(installedVersion)
    local f = CreateFrame("Frame", "XalsWelcomeWagonWhatsNewFrame", UIParent)
    f:SetSize(FW, 360) -- placeholder height; set for real below once content is laid out
    -- Distinct default offset + SetToplevel + saved position, per the
    -- suite-wide window rule: a bare SetPoint("CENTER") makes this land on
    -- top of another Xal's addon's window whenever two are open at once.
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if type(XalsWelcomeWagonDB) == "table" then
            local point, _, relPoint, x, y = self:GetPoint()
            XalsWelcomeWagonDB.whatsNewPos = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)
    f:SetClampedToScreen(true)

    local pos = type(XalsWelcomeWagonDB) == "table" and XalsWelcomeWagonDB.whatsNewPos or nil
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 300, 120)
    end

    -- Outer border flush against the window's true edge (inset 1) - the
    -- current family standard, same as Roster Roundup's splash.
    Brand.ApplyBackground(f)
    Brand.DrawBorder(f, 1)

    local data = W.WHATS_NEW
    Brand.Title(f, "What's New", 26, "TOP", f, "TOP", 0, -24)

    local discord = Brand.MakeDiscordLogoLink(f, 84)
    discord:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Brand.SAFE_MARGIN, -Brand.SAFE_MARGIN)

    -- "installedVersion" is the REAL live version (from CheckAndShow), not a
    -- hand-typed field - it always matches whatever actually got tagged.
    local verLine = Brand.FS(f, "Version " .. installedVersion .. (data.date and ("  ·  " .. data.date) or ""),
        Brand.BODY_FONT_PATH, 12, "", Brand.GOLD[1], Brand.GOLD[2], Brand.GOLD[3])
    verLine:SetPoint("TOP", f, "TOP", 0, -58)
    verLine:SetJustifyH("CENTER")

    Brand.DrawHeaderDivider(f, 30, 78, FW - 60)

    -- Same in-game-confirmed fix as Roster Roundup / Common Tongue: no
    -- GetStringHeight() math (it comes back a line short before the first
    -- draw and stacks bullets on top of each other). Each element anchors
    -- its TOPLEFT to the PREVIOUS element's real BOTTOMLEFT, so the game's
    -- own layout places every line under the true wrapped height.
    local function WrappedFS(text, width, size, r, g, b)
        local fs = Brand.FS(f, "", Brand.BODY_FONT_PATH, size, "", r, g, b)
        fs:SetWidth(width)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(true)
        fs:SetText(text)
        return fs
    end

    local prev, prevIndent = nil, 30
    local function place(elem, indent, gap)
        if prev then
            elem:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", indent - prevIndent, -gap)
        else
            elem:SetPoint("TOPLEFT", f, "TOPLEFT", indent, -92)
        end
        prev, prevIndent = elem, indent
    end

    if data.intro and data.intro ~= "" then
        place(WrappedFS(data.intro, FW - 60, 12, 0.85, 0.85, 0.85), 30, 0)
    end

    for _, section in ipairs(data.sections or {}) do
        local head = Brand.FS(f, section.heading, Brand.BODY_FONT_PATH, 13, "OUTLINE",
            Brand.HEADER_COLOR[1], Brand.HEADER_COLOR[2], Brand.HEADER_COLOR[3])
        place(head, 30, 16)

        for _, item in ipairs(section.items or {}) do
            place(WrappedFS("-  " .. item, FW - 76, 12, Brand.GOLD[1], Brand.GOLD[2], Brand.GOLD[3]), 36, 8)
        end
    end

    -- Blizzard's own button, so it can't be missed; Escape closes it too.
    local closeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    closeBtn:SetSize(100, 24)
    closeBtn:SetText("Got it")
    closeBtn:SetScript("OnClick", function()
        if f.onRead then f.onRead() end
        f:Hide()
    end)
    closeBtn:SetPoint("BOTTOM", f, "BOTTOM", 0, 16)
    tinsert(UISpecialFrames, "XalsWelcomeWagonWhatsNewFrame")

    -- Relative anchors only resolve to real screen positions after the first
    -- draw - measure one frame after Show() and size the frame from the last
    -- element's TRUE bottom.
    local function FitHeight()
        local top = f:GetTop()
        local lastBottom = prev and prev:GetBottom()
        if top and lastBottom then
            f:SetHeight(math.max((top - lastBottom) + 64, 180))
        end
    end
    f:SetScript("OnShow", function()
        C_Timer.After(0, FitHeight)
    end)
    -- A new frame is already shown, so Show() wouldn't fire OnShow and the
    -- window would stay at its placeholder height.
    f:Hide()

    return f
end

-- Call this from Engine's Init - checks the version and shows the splash
-- only when it's genuinely changed since this player last saw it.
function W:CheckAndShow()
    local installed = GetInstalledVersion()
    if not installed then return end -- metadata unavailable, don't error, just skip

    -- Uses the addon's account-wide DB - XalsWelcomeWagonDB - same table every
    -- other saved setting lives in, so no extra SavedVariables entry needs
    -- registering in the .toc.
    local db = _G["XalsWelcomeWagonDB"]
    if not db then return end

    -- Every test copy reports "dev", so the notes' date tells them apart.
    local seenKey = installed == "dev" and ("dev " .. (W.WHATS_NEW.date or "")) or installed

    if db.lastSeenVersion ~= seenKey then
        -- pcall so a bad edit to WHATS_NEW (typo, missing field) can never
        -- break the rest of the addon's login; the error still goes to the
        -- game's error handler so a missing window is never a mystery.
        local ok, frame = pcall(BuildFrame, installed)
        if not ok then
            geterrorhandler()(frame)
        elseif frame then
            -- Counts as read only when "Got it" is clicked; closed any other
            -- way, it comes back next login.
            frame.onRead = function() db.lastSeenVersion = seenKey end
            -- Wait until the world has loaded: the game closes every
            -- Escape-closable window on the way in, this one included.
            C_Timer.After(2, function() frame:Show() end)
        end
    end
end
