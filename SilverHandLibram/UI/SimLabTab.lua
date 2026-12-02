-- Silver Hand Libram: Sim Lab tab
--
-- Left: sliders. Move one to add (or take away) a stat, or shift-click an
-- item anywhere (bags, chat, loot) to try it on.
-- Right: your damage (Ret), healing (Holy) or toughness (Prot) now and with the changes,
-- what changed in plain words, and your stat weights with a Pawn scale.
-- The math is in Math/SimLab.lua.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.simlab = T

local f = function(...) return ns.fmt(...) end
local LEFT_W = 250

local COLS = {
    { title = "Now", width = 62 },
    { title = "With", width = 62 },
    { title = "+/-", width = 62 },
}

local function mode() return ns.SimMath.MODE_BY_ID[ns.db().simMode] and ns.db().simMode or "ret" end

function T.Build(page)
    local width = ns.UI.CONTENT_W
    T.page = page
    page.add = ns.SimMath.Empty()

    -- Mode buttons.
    page.modeButtons = {}
    local x = 0
    for _, m in ipairs(ns.SimMath.MODES) do
        local b = W.Button(page, m.name, 58)
        b:SetPoint("TOPLEFT", x, 0)
        b:SetScript("OnClick", function()
            ns.db().simMode = m.id
            T.Update(page)
        end)
        page.modeButtons[m.id] = b
        x = x + 62
    end
    page.reset = W.Button(page, "Reset", LEFT_W - x)
    page.reset:SetPoint("TOPLEFT", x, 0)
    page.reset:SetScript("OnClick", function() T.Reset(page) end)

    -- Sliders.
    page.sliders = {}
    local y = -28
    for _, st in ipairs(ns.SimMath.STATS) do
        local s = W.StatSlider(page, LEFT_W, {
            label = st.label, min = st.min, max = st.max, step = st.step, unit = st.unit, compact = true,
            labelWidth = 86,
            onChange = function(v)
                page.add[st.key] = v
                T.Update(page)
            end,
        })
        page.sliders[st.key] = s
    end
    y = -28 - 24 * 7   -- room for 7 sliders (the most any mode shows)

    -- Trying an item.
    page.item = W.Text(page, "GameFontHighlightSmall", nil, "LEFT")
    page.item:SetPoint("TOPLEFT", 0, y - 6)
    page.item:SetWidth(LEFT_W)
    page.itemClear = W.Button(page, "Take item off", 110)
    page.itemClear:SetPoint("TOPLEFT", 0, y - 44)
    page.itemClear:SetScript("OnClick", function() T.Reset(page) end)

    page.list = W.List(page, width - LEFT_W - 8, 372, COLS)
    page.list.frame:SetPoint("TOPLEFT", LEFT_W + 8, 0)
    page.list:SetNameTitle("What")

    page.copy = W.CopyBox(page, width - LEFT_W - 8)
    page.copy:SetPoint("BOTTOMLEFT", page.list.frame, "BOTTOMLEFT", 0, 0)

    -- Shift-click an item anywhere while the Sim Lab is open: try it on.
    local function onLink(link)
        if type(link) == "string" and link:find("|Hitem:", 1, true) and ns.UI.IsShowing("simlab") then
            T.TryItem(page, link)
        end
    end
    if hooksecurefunc then
        if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", function(link)
            if IsModifiedClick and IsModifiedClick("CHATLINK") then onLink(link) end
        end) end
    end
end

function T.Reset(page)
    page.add = ns.SimMath.Empty()
    page.weapon, page.tried = nil, nil
    for _, s in pairs(page.sliders) do s:Set(0) end
    T.Update(page)
end

-- Puts an item's stats (minus the one you wear there) on the sliders.
function T.TryItem(page, link)
    local SM, P = ns.SimMath, ns.Profile
    local new, loaded = P.LinkStats(link)
    if not loaded then
        page.item:SetText("The game is still loading that item. Shift-click it again in a second.")
        return false
    end
    local slots = SM.SlotsFor(link)
    if not slots then
        page.item:SetText("That item can't be worn.")
        return false
    end
    local slot = slots[1]
    local old = P.ItemStats("player", slot)
    local add, weapon, other = SM.ItemDelta(new, old, slot)
    page.add, page.weapon = add, weapon
    page.tried = { name = new.name or "item", slot = slot, old = old.name, other = other }
    for key, s in pairs(page.sliders) do s:Set(add[key] or 0) end
    T.Update(page)
    return true
end

local function money(v, unit)
    if unit == "DPS" then return f(v, 1) end
    return f(v)
end

local function diffText(a, b, unit)
    local d = b - a
    if math.abs(d) < 0.05 then return "0" end
    local pct = a > 0 and (" (" .. (d >= 0 and "+" or "") .. f(d / a * 100, 1) .. "%)") or ""
    return (d >= 0 and "+" or "") .. money(d, unit) .. pct
end

-- Shows only the sliders this mode uses, top to bottom.
local function placeSliders(page, m)
    local on = {}
    for _, key in ipairs(m.sliders) do on[key] = true end
    local y = -28
    for _, st in ipairs(ns.SimMath.STATS) do
        local s = page.sliders[st.key]
        s:ClearAllPoints()
        if on[st.key] then
            s:SetPoint("TOPLEFT", 0, y)
            s:Show()
            y = y - 24
        else
            s:Hide()
        end
    end
end

function T.Update(page)
    local SM = ns.SimMath
    local m = SM.MODE_BY_ID[mode()]
    placeSliders(page, m)
    for id, b in pairs(page.modeButtons) do
        if b.LockHighlight then if id == m.id then b:LockHighlight() else b:UnlockHighlight() end end
        if b.SetEnabled then b:SetEnabled(id ~= m.id) end
    end
    if page.tried then
        local t = page.tried
        local text = ("Trying |cff1eff00%s|r in %s"):format(t.name, SM.SLOT_NAMES[t.slot] or "?")
        if t.old then text = text .. " (instead of " .. t.old .. ")" end
        if #t.other > 0 then text = text .. ". Not counted: " .. table.concat(t.other, ", ") end
        page.item:SetText(text)
    else
        page.item:SetText("Tip: shift-click any item (bags, chat, loot) to try it on.")
    end
    page.itemClear:SetShown(page.tried ~= nil)

    local p = ns.Profile.Player()
    local q, why = SM.Apply(p, page.add, page.weapon)
    local nowScore, now = SM.Score((SM.Apply(p, SM.Empty())), m.id)
    local withScore, with = SM.Score(q, m.id, now and now.sealKey)
    local rows = {}

    if m.id == "ret" then
        rows[#rows + 1] = { header = "Damage per second, one monster your level" }
        local byKey = {}
        for _, part in ipairs(with.parts) do byKey[part.key] = part end
        local seen = {}
        for _, part in ipairs(now.parts) do
            local w = byKey[part.key]
            seen[part.key] = true
            rows[#rows + 1] = {
                name = part.name, sub = part.how, icon = part.key == "white" and "Interface\\Icons\\INV_Mace_01"
                    or (part.key == "hs" and "Interface\\Icons\\Spell_Holy_HolySmite") or "Interface\\Icons\\Ability_ThunderBolt",
                cols = { f(part.dps, 1), f(w and w.dps or 0, 1), diffText(part.dps, w and w.dps or 0, "DPS") },
            }
        end
        for _, part in ipairs(with.parts) do
            if not seen[part.key] then
                rows[#rows + 1] = { name = part.name, sub = part.how, cols = { "0", f(part.dps, 1), "+" .. f(part.dps, 1) } }
            end
        end
        rows[#rows + 1] = { name = "Total", sub = "everything added up", nameColor = W.GOLD, icon = ns.UI.APP_ICON,
            cols = { f(nowScore, 1), f(withScore, 1), diffText(nowScore, withScore, "DPS") },
            colColors = { W.WHITE, W.WHITE, withScore >= nowScore and W.GREEN or W.RED } }
    elseif m.id == "prot" then
        local c, cw = now, with
        rows[#rows + 1] = { header = "Against a monster your level (🔶 Classic rules)" }
        local function line(name, sub, icon, a, b, dec, unit)
            unit = unit or ""
            rows[#rows + 1] = { name = name, sub = sub, icon = icon,
                cols = { f(a, dec) .. unit, f(b, dec) .. unit, diffText(a, b) } }
        end
        line("Health", "Stamina gives 15 each above 20 ✅", "Interface\\Icons\\Spell_Holy_WordFortitude", c.health, cw.health, 0)
        line("Armor", "takes this much off each hit", "Interface\\Icons\\INV_Shield_06", c.armorPct, cw.armorPct, 1, "%")
        line("Avoidance", "miss + dodge + parry", "Interface\\Icons\\Spell_Nature_Invisibilty", c.avoid, cw.avoid, 1, "%")
        line("Chance to be crit", "Defense lowers it", "Interface\\Icons\\Ability_Defend", c.critAgainst, cw.critAgainst, 1, "%")
        line("Swings to kill you", "from a monster your level", "Interface\\Icons\\Ability_Warrior_Revenge", c.hitsToKill, cw.hitsToKill, 1)
        rows[#rows + 1] = { name = "Effective health", sub = "raw damage it takes to kill you", nameColor = W.GOLD, icon = ns.UI.APP_ICON,
            cols = { f(nowScore), f(withScore), diffText(nowScore, withScore) },
            colColors = { W.WHITE, W.WHITE, withScore >= nowScore and W.GREEN or W.RED },
            tooltip = function(tt)
                tt:AddLine("Effective health", 1, 1, 1)
                W.AddMath(tt, ns.TankMath.Lines(cw))
                W.AddNote(tt, "🔶 Old Classic tank rules and a guessed monster hit size, until we test them in Forever. Your armor, dodge, parry and block come from the game.")
            end }
    else
        local h, hw = now, with
        rows[#rows + 1] = { header = ("Healing in one %s fight"):format(f((h.secs or 180) / 60) .. " min") }
        if h.heal then
            rows[#rows + 1] = { name = h.heal .. " rank " .. h.rank, icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                sub = ("best for your mana · %s per cast · %s casts%s"):format(f(h.perCast), f(h.casts, 1), h.oom and " · mana runs out" or " · time runs out first"),
                cols = { f(h.perCast), f(hw.perCast or 0), diffText(h.perCast, hw.perCast or 0) } }
            rows[#rows + 1] = { name = "Mana for the fight", sub = "your mana bar + mana per 5 sec + mana back while casting",
                icon = "Interface\\Icons\\INV_Potion_76",
                cols = { f(h.mana), f(hw.mana or 0), diffText(h.mana, hw.mana or 0) } }
        else
            rows[#rows + 1] = { name = "No heals found yet", sub = "wait a few seconds, or type /shl check", cols = { "-", "-", "-" } }
        end
        rows[#rows + 1] = { name = "Total healing", sub = hw.heal and ("with changes: " .. hw.heal .. " rank " .. hw.rank) or "",
            nameColor = W.GOLD, icon = ns.UI.APP_ICON,
            cols = { f(nowScore), f(withScore), diffText(nowScore, withScore) },
            colColors = { W.WHITE, W.WHITE, withScore >= nowScore and W.GREEN or W.RED } }
    end

    if #why > 0 then
        rows[#rows + 1] = { header = "What changed" }
        for _, line in ipairs(why) do rows[#rows + 1] = { name = line, cols = { "", "", "" } } end
    end

    -- Stat weights (measured with your changes on).
    local w = SM.Weights(p, m.id, page.add, page.weapon)
    local mainLabel = SM.STAT_BY_KEY[m.main].label
    rows[#rows + 1] = { header = ("Stat weights: %s per point · 1 %s = 1.00"):format(m.unit, mainLabel) }
    local top = 0
    for _, r in ipairs(w.rows) do top = math.max(top, r.weight or 0) end
    for _, r in ipairs(w.rows) do
        local st = r.stat
        rows[#rows + 1] = {
            icon = st.icon, name = st.label .. (st.unit and " (per 1%)" or ""),
            sub = r.weight and ("+%s %s for %s more"):format(f(r.gain * st.wstep, 2), m.unit, f(st.wstep) .. (st.unit or "")) or "no effect on this",
            cols = { "", f(r.gain, 3), r.weight and f(r.weight, 2) or "-" },
            colColors = { nil, W.WHITE, r.stat.key == m.main and W.GOLD or W.WHITE },
            meter = r.weight and top > 0 and math.max(0, r.weight) / top or nil,
            tooltip = function(tt)
                tt:AddDoubleLine(st.label, r.weight and f(r.weight, 2) or "-", 1, 1, 1, 1, 0.82, 0)
                tt:AddLine(("Adding %s%s gives %s%s %s."):format(f(st.wstep), st.unit or "", r.gain >= 0 and "+" or "", f(r.gain * st.wstep, 2), m.unit), 1, 0.82, 0, true)
                if st.key == "hit" and r.gain <= 0 then tt:AddLine("You don't miss anymore, so more hit does nothing (the 'hit cap').", 0.7, 0.7, 0.7, true) end
                W.AddNote(tt, "Stat weights are YOUR numbers: they change with your gear, Seal, level and spells. 🔶 The conversions (2 attack power per Strength, crit per Agility...) are guesses until checked; spell power uses your SP Test results if you saved any.")
            end,
        }
    end
    local pawn = SM.PawnString(w)
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\INV_Misc_Note_01", name = "Pawn scale (click to copy)", sub = pawn,
        cols = { "", "", "copy" }, colColors = { nil, nil, W.GOLD },
        onClick = function() page.copy:Open("Pawn scale", pawn) end,
        tooltip = function(tt)
            tt:AddLine("Pawn scale", 1, 1, 1)
            tt:AddLine("Click, then press Ctrl+C. In the Pawn addon: Scale tab, Import, paste with Ctrl+V.", 1, 0.82, 0, true)
            tt:AddLine(pawn, 0.91, 0.89, 0.78, true)
            W.AddNote(tt, "🔶 This is Pawn's Classic-era format. We haven't checked that Pawn reads Forever's items the same way.")
        end,
    }
    page.list:SetRows(rows)
end
