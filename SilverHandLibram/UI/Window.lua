-- Silver Hand Libram: the main window
--
-- Built like The Earthen Shrink: the game's own "portrait frame" (metal
-- frame, round portrait, red close button), with the sections as big
-- buttons down the left side, each with a round WoW icon.
-- Colors: gold and warm white (Holy), with the title in Paladin pink.

local _, ns = ...
local W = ns.Widgets
local UI = {}
ns.UI = UI
ns.Tabs = ns.Tabs or {}   -- each tab file adds itself here: ns.Tabs.seals = { Build = ..., Update = ... }

UI.SIDEBAR_W = 178
UI.CONTENT_W = 692                                  -- width every tab builds its page for
UI.WIDTH = UI.SIDEBAR_W + UI.CONTENT_W + 40
UI.HEIGHT = 542

-- The app's own icon (also in the AddOn list, the round portrait and the minimap button).
UI.APP_ICON = "Interface\\Icons\\Spell_Holy_HolyBolt"

-- The tabs, top to bottom.
--   icon  = a normal WoW icon file
--   step  = which build step fills this tab in (see docs/plan.md)
--   about = what the tab will show, for the "coming soon" page
local TAB_ORDER = {
    { id = "seals",   title = "Seals",       head = "Seals & Judgement", step = 5,
      icon = "Interface\\Icons\\Ability_ThunderBolt",
      about = "Every Seal you know: what your swings get, what Judging it does, mana per minute and damage per minute. Marks the best Seal for you." },
    { id = "spells",  title = "Spells",      head = "Damage Per Mana",   step = 4,
      icon = "Interface\\Icons\\Spell_Holy_Excorcism_02",
      about = "Every damage spell and rank (Holy Strike, Judgement, Exorcism, Consecration...): mana, damage, damage per mana and DPS." },
    { id = "healing", title = "Healing",     head = "Healing Per Mana",  step = 4,
      icon = "Interface\\Icons\\Spell_Holy_FlashHeal",
      about = "Every heal and rank (Holy Light, Flash of Light, Holy Shock...): mana, healing, heal per mana and heal per second." },
    { id = "tank",    title = "Tank",        head = "Tank",              step = 8,
      icon = "Interface\\Icons\\Spell_Holy_DevotionAura",
      about = "Your armor, defense, dodge, parry, block and total avoidance, read from the game. The Seal of Fury shield and your threat." },
    { id = "simlab",  title = "Sim Lab",     head = "Sim Lab",           step = 7,
      icon = "Interface\\Icons\\INV_Misc_Gear_01",
      about = "Try stats or items without wearing them, and see your own stat weights for Retribution, Holy or Protection." },
    { id = "coef",    title = "SP Test",     head = "Spell Power Test",  step = 6,
      icon = "Interface\\Icons\\Trade_Alchemy",
      about = "Measures how much of your spell power each Seal, strike and spell really gets in Forever, from your own tooltips." },
    { id = "inspect", title = "Inspect",     head = "Inspect",           step = 10,
      icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
      about = "Target another Paladin to read their gear and talents and see their best Seal and stat weights." },
    { id = "lessons", title = "Lessons",     head = "Lessons",           step = 5,
      icon = "Interface\\Icons\\INV_Misc_Book_11",
      about = "Short, simple guides: what a Seal is, what Judgement does, how seal twisting (Unsealed Wrath) works, and what each stat does for a Paladin." },
}
UI.TAB_ORDER = TAB_ORDER

local frame, current

-- How big the window can be made with the corner grip (1 = normal size).
UI.MIN_SCALE = 0.65
UI.MAX_SCALE = 1.6

---------------------------------------------------------------------------
-- One button on the left side: round icon in a bronze ring, gold name
---------------------------------------------------------------------------

local ICON = 34

local function sideButton(parent, t, i)
    local b = W.Create("Button", nil, parent, { "BackdropTemplate" })
    b:SetSize(UI.SIDEBAR_W - 8, 52)
    b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 56)
    if b.SetBackdrop then
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        b:SetBackdropColor(0.09, 0.07, 0.05, 0.95)
        b:SetBackdropBorderColor(0.3, 0.25, 0.15, 1)
    end

    -- Warm gold glow when this section is open.
    b.selected = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    b.selected:SetPoint("TOPLEFT", 1, -1)
    b.selected:SetPoint("BOTTOMRIGHT", -1, 1)
    b.selected:SetColorTexture(0.85, 0.65, 0.2, 0.35)
    b.selected:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", -1, 1)
    hl:SetColorTexture(1, 0.93, 0.7, 0.08)

    -- The icon, cut into a circle.
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(ICON, ICON)
    b.icon:SetPoint("LEFT", 12, 0)
    b.icon:SetTexture(t.icon)
    if not (b.icon.SetMask and pcall(b.icon.SetMask, b.icon, "Interface\\CharacterFrame\\TempPortraitAlphaMask")) then
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    -- The bronze ring that minimap buttons use, placed from the icon's centre.
    b.ring = b:CreateTexture(nil, "OVERLAY")
    b.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    b.ring:SetSize(ICON * 50 / 18, ICON * 50 / 18)
    b.ring:SetPoint("TOPLEFT", b.icon, "CENTER", -ICON * 15.5 / 18, ICON * 15.5 / 18)

    b.label = W.Text(b, "GameFontNormal", 14, "LEFT")
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 14, 0)
    b.label:SetPoint("RIGHT", -6, 0)
    b.label:SetText(t.title)

    function b:SetSelected(on)
        self.selected:SetShown(on)
        if on then self.label:SetTextColor(1, 1, 1) else self.label:SetTextColor(1, 0.82, 0) end
    end
    b:SetScript("OnClick", function() UI.Show(t.id) end)
    return b
end

---------------------------------------------------------------------------
-- "Coming soon" page, for tabs that aren't built yet
---------------------------------------------------------------------------

local function comingSoon(page, t)
    local big = W.Text(page, "GameFontNormalLarge", 18, "LEFT")
    big:SetPoint("TOPLEFT", 8, -16)
    big:SetText("Coming in Step " .. t.step)

    local about = W.Text(page, "GameFontHighlight", 14, "LEFT")
    about:SetPoint("TOPLEFT", 8, -50)
    about:SetWidth(UI.CONTENT_W - 40)
    about:SetText(t.about)

    local note = W.Text(page, "GameFontDisable", 12, "LEFT")
    note:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -18)
    note:SetWidth(UI.CONTENT_W - 40)
    note:SetText("Type " .. ns.GOLD .. "/shl check|r to see what the addon can already read from the game.")
    page.comingSoon = big
end

-- Lore line at the bottom of each page, in small grey text.
local function loreLine(page, id)
    local text = ns.LORE and ns.LORE[id]
    if not text then return end
    local fs = W.Text(page, "GameFontDisableSmall", 12, "CENTER")
    fs:SetPoint("BOTTOMLEFT", 0, 4)
    fs:SetPoint("BOTTOMRIGHT", 0, 4)
    fs:SetText("\"" .. text .. "\"  " .. ns.GREY .. "- " .. (ns.LORE_SIGN or "") .. "|r")
    page.lore = fs
end

---------------------------------------------------------------------------
-- The resize grip in the bottom-right corner
---------------------------------------------------------------------------
-- Drag it to make the whole window bigger or smaller. Everything inside
-- grows or shrinks together, so nothing moves around or overlaps.
-- Right-click (or double-click) the grip to go back to normal size.

local function clampScale(s)
    local maxS = UI.MAX_SCALE
    -- Never bigger than the screen.
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    if sw and sh and sw > 0 and sh > 0 then
        maxS = math.min(maxS, sw / UI.WIDTH, sh / UI.HEIGHT)
    end
    return math.max(UI.MIN_SCALE, math.min(maxS, s))
end

-- Changes the scale but keeps the top-left corner in the same spot.
local function setScale(s)
    s = clampScale(s)
    local old = frame:GetScale() or 1
    local left, top = frame:GetLeft(), frame:GetTop()
    frame:SetScale(s)
    if left and top then
        frame:ClearAllPoints()
        -- Positions are measured in the window's own scale, so convert.
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / s, top * old / s)
    end
    ns.db().windowScale = s
end
UI.SetScale = function(s) if frame then setScale(s) end end

local function buildGrip()
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local startX, startY, startW, startH
    local function cursor()
        local x, y = GetCursorPosition()
        local ui = UIParent:GetEffectiveScale() or 1
        return x / ui, y / ui
    end
    grip:SetScript("OnMouseDown", function(self, mouse)
        if mouse ~= "LeftButton" then return end
        startX, startY = cursor()
        local startScale = frame:GetScale() or 1
        startW, startH = UI.WIDTH * startScale, UI.HEIGHT * startScale
        self:SetScript("OnUpdate", function()
            local x, y = cursor()
            -- Use whichever of width or height grew more, so it keeps its shape.
            setScale(math.max((startW + x - startX) / UI.WIDTH, (startH + startY - y) / UI.HEIGHT))
        end)
    end)
    grip:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    grip:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then setScale(1) end
    end)
    grip:SetScript("OnDoubleClick", function() setScale(1) end)
    grip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Resize", 1, 1, 1)
        GameTooltip:AddLine("Drag to make the window bigger or smaller.", 1, 0.82, 0, true)
        GameTooltip:AddLine("Right-click: back to normal size.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.grip = grip
end

---------------------------------------------------------------------------
-- Building the window (only the first time it opens)
---------------------------------------------------------------------------

local function build()
    frame = W.Create("Frame", "SilverHandLibramFrame", UIParent,
        { "PortraitFrameTemplate", "ButtonFrameTemplate", "BasicFrameTemplateWithInset" })
    frame:SetSize(UI.WIDTH, UI.HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    -- Escape closes it, like other game windows.
    table.insert(UISpecialFrames, "SilverHandLibramFrame")

    -- Title in Paladin pink.
    local title = ns.PINK .. "Silver Hand Libram|r"
    if frame.SetTitle then pcall(frame.SetTitle, frame, title)
    elseif frame.TitleText then frame.TitleText:SetText(title) end
    -- The app's icon in the round portrait (top left).
    if frame.SetPortraitToAsset then pcall(frame.SetPortraitToAsset, frame, UI.APP_ICON)
    elseif frame.portrait and SetPortraitToTexture then SetPortraitToTexture(frame.portrait, UI.APP_ICON) end

    -- Dark warm background behind everything, then a darker strip for the sidebar.
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetPoint("TOPLEFT", 8, -60)
    bg:SetPoint("BOTTOMRIGHT", -6, 6)
    bg:SetColorTexture(0.07, 0.06, 0.05, 0.95)

    local side = CreateFrame("Frame", nil, frame)
    side:SetPoint("TOPLEFT", 10, -62)
    side:SetPoint("BOTTOMLEFT", 10, 8)
    side:SetWidth(UI.SIDEBAR_W)
    local sbg = side:CreateTexture(nil, "BACKGROUND", nil, 2)
    sbg:SetAllPoints()
    sbg:SetColorTexture(0.04, 0.03, 0.02, 0.9)
    local edge = side:CreateTexture(nil, "BORDER")
    edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)
    edge:SetColorTexture(0.45, 0.38, 0.2, 1)
    frame.side = side

    -- Gold heading over the page, with a thin gold line under it.
    local left = UI.SIDEBAR_W + 24
    frame.head = W.Text(frame, "GameFontNormalLarge", 16, "LEFT")
    frame.head:SetPoint("TOPLEFT", left, -68)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", left, -88)
    rule:SetPoint("TOPRIGHT", -14, -88)
    rule:SetHeight(1)
    rule:SetColorTexture(1, 0.82, 0, 0.3)

    frame.pages = {}
    frame.buttons = {}
    for i, t in ipairs(TAB_ORDER) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", left, -94)
        page:SetPoint("BOTTOMRIGHT", -12, 22)   -- 22: keeps the resize grip clear of the page
        page:Hide()
        frame.pages[t.id] = page
        if ns.Tabs[t.id] then ns.Tabs[t.id].Build(page) else comingSoon(page, t) end
        loreLine(page, t.id)
        frame.buttons[t.id] = sideButton(side, t, i)
    end

    buildGrip()
    -- The size you picked last time.
    local saved = tonumber(ns.db().windowScale)
    if saved and saved ~= 1 then frame:SetScale(clampScale(saved)) end

    -- Version, bottom of the sidebar.
    local ver = W.Text(side, "GameFontDisableSmall", nil, "CENTER")
    ver:SetPoint("BOTTOM", 0, 6)
    ver:SetText("v" .. ns.VERSION .. "  ·  /shl")

    ns.onRefresh(function()
        if frame:IsShown() then UI.Update() end
    end)
end

function UI.Update()
    if not frame or not current then return end
    if ns.inCombat() then return end   -- numbers are hidden in combat; update after
    local tab = ns.Tabs[current]
    if tab and tab.Update then
        local ok, err = pcall(tab.Update, frame.pages[current])
        if not ok then ns.say(ns.RED .. "window error:|r " .. tostring(err)) end
    end
end

-- Opens the window on a tab (or the last one you had open).
function UI.Show(id)
    if not frame then build() end
    if id and not frame.pages[id] then id = nil end
    current = id or current or ns.db().lastTab or "seals"
    if not frame.pages[current] then current = "seals" end
    ns.db().lastTab = current
    for _, t in ipairs(TAB_ORDER) do
        local on = t.id == current
        frame.pages[t.id]:SetShown(on)
        frame.buttons[t.id]:SetSelected(on)
        if on then frame.head:SetText(t.head:upper()) end
    end
    frame:Show()
    UI.Update()
end

-- True when the window is open on this section.
function UI.IsShowing(id)
    return frame and frame:IsShown() and current == id or false
end

function UI.Toggle()
    if frame and frame:IsShown() then frame:Hide() else UI.Show() end
end
