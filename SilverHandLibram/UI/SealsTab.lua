-- Silver Hand Libram: Seals tab
--
-- Every Seal, with the highest rank you know. For each damage Seal: what it
-- adds to one swing, what Judging it does, mana per minute, damage per
-- minute and damage per mana. The green tick = most damage per minute.
-- Seals that do something else (stun, heal, mana) are listed below.
-- Hover any row for the math. The math is in Math/Seals.lua.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.seals = T

local f = function(...) return ns.fmt(...) end
local DIM = { 0.45, 0.45, 0.45 }
local BAR = { 0.95, 0.75, 0.15 }

local COLS = {
    { title = "Per Swing", width = 60 },
    { title = "Judge", width = 50 },
    { title = "Mana/Min", width = 62 },
    { title = "Dmg/Min", width = 58 },
    { title = "Per Mana", width = 60 },
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width)
    page.list = W.List(page, width, 300, COLS, 4)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Seal")

    page.note = W.OneLine(W.Text(page, "GameFontDisableSmall", nil, "LEFT"))
    page.note:SetPoint("BOTTOMLEFT", 0, 28)
    page.note:SetPoint("RIGHT", -150, 0)
    page.note:SetText("Tick = most damage per minute. Judgement every 10 sec is counted. Hover a row for the math.")

    page.lesson = W.Button(page, "What is a Seal?", 140)
    page.lesson:SetPoint("BOTTOMRIGHT", 0, 22)
    page.lesson:SetScript("OnClick", function()
        if ns.Tabs.lessons and ns.Tabs.lessons.Open then ns.Tabs.lessons.Open("seals") end
    end)
end

-- The lines that explain one Seal's math (for the hover tooltip).
local function mathLines(c, parts, judgement)
    local R = ns.HitCrit.RULES
    local L = {}
    local swing = ("%s sec weapon = %s swings a minute"):format(f(c.speed, 2), f(60 / c.speed, 1))
    L[#L + 1] = swing
    if c.how == "flat" then
        L[#L + 1] = ("+%s to %s Holy per swing (avg %s) × %s%% land"):format(
            f(parts.swing.min), f(parts.swing.max), f(c.perSwing, 1), f(c.land * 100, 0))
    elseif c.how == "command" then
        L[#L + 1] = ("Extra hit = %d%% of your weapon (avg %s) = %s"):format(parts.weaponPct, f(c.weaponAvg, 1), f(c.procHit, 1))
        L[#L + 1] = ("Goes off %d times a minute 🔶 = %s%% of swings"):format(R.commandPpm, f(c.chance * 100, 0))
        L[#L + 1] = ("× crit (%s%% for double) × %s%% land"):format(f(c.crit or 0, 1), f(c.land * 100, 0))
    elseif c.how == "ap" then
        L[#L + 1] = ("+%s attack power ÷ %d = +%s damage per second 🔶"):format(f(parts.ap), R.apPerDps, f(c.dpsGain, 2))
        L[#L + 1] = ("%d%% faster swings that each do less = same damage 🔶"):format(parts.faster or 0)
    end
    L[#L + 1] = { "Seal damage per minute", f(c.sealPerMin, 1) }
    if judgement and parts.judge then
        L[#L + 1] = ("Judgement %s to %s (avg %s) × %s%% land × crit"):format(
            f(parts.judge.min), f(parts.judge.max), f(c.judgeAvg, 1), f(c.judgeLand * 100, 0))
        L[#L + 1] = ("= %s, %s times a minute"):format(f(c.judgeHit, 1), f(c.judgeTimes, 0))
        L[#L + 1] = { "Judgement damage per minute", f(c.judgePerMin, 1) }
    elseif not judgement then
        L[#L + 1] = "You don't have Judgement yet, so it isn't counted."
    else
        L[#L + 1] = "Judging this Seal doesn't do direct damage."
    end
    L[#L + 1] = ("Mana: Seal %s × %s a minute + Judgement %s × %s = %s"):format(
        f(c.sealMana), f(60 / c.duration, 0), f(c.judgeMana), f(judgement and c.judgeTimes or 0, 0), f(c.manaPerMin))
    L[#L + 1] = ("%s damage ÷ %s mana = %s per mana"):format(f(c.perMin, 1), f(c.manaPerMin), f(c.perMana, 2))
    return L
end

local function sealRow(e, best, top, judgement, p)
    local s, r, c = e.seal, e.rank, e.c
    local isBest = e == best
    local dim = not c
    local sub
    if not r then
        sub = s.plain .. " · not learned yet"
    else
        sub = "Rank " .. r.rank .. " · " .. f(r.mana or 0) .. " mana · " .. s.plain
        if s.kind == "damage" and not c then sub = sub .. " · " .. (e.why or "?") end
    end
    return {
        icon = (r and r.icon) or s.icon, badge = isBest, dim = dim,
        name = s.name, nameColor = dim and DIM or (isBest and W.GREEN or nil),
        sub = sub,
        cols = c and {
            "+" .. f(c.perSwing, 1),
            c.judgeHit > 0 and f(c.judgeHit) or "-",
            f(c.manaPerMin),
            f(c.perMin),
            f(c.perMana, 2),
        } or { "-", "-", "-", "-", "-" },
        colColors = c and { W.WHITE, W.WHITE, W.WHITE, isBest and W.GREEN or W.WHITE, W.WHITE } or { DIM, DIM, DIM, DIM, DIM },
        meter = c and top > 0 and c.perMin / top or nil,
        meterColor = BAR,
        tooltip = function(tt)
            tt:AddDoubleLine(s.name, r and ("Rank " .. r.rank) or "not learned", 1, 1, 1, 0.6, 0.6, 0.6)
            if r then
                tt:AddDoubleLine(f(r.mana or 0) .. " Mana", "lasts " .. f((e.parts and e.parts.duration) or 30) .. " sec", 1, 1, 1, 1, 1, 1)
                if r.desc then tt:AddLine(r.desc, 1, 0.82, 0, true) end
            else
                tt:AddLine(s.plain .. ".", 1, 0.82, 0, true)
                tt:AddLine("You haven't learned it yet. When you do, its numbers show up here.", 0.7, 0.7, 0.7, true)
            end
            if c then
                tt:AddLine(" ")
                W.AddMath(tt, mathLines(c, e.parts, judgement))
                tt:AddLine(" ")
                tt:AddDoubleLine("Damage per second added", f(c.dps, 1), 1, 0.82, 0, 0.12, 1, 0)
                if e.parts.judgeStun then
                    tt:AddDoubleLine("Judgement on a stunned target", f(e.parts.judgeStun.min) .. " to " .. f(e.parts.judgeStun.max), 1, 0.82, 0, 1, 1, 1)
                end
                if e.parts.judgeTaken then
                    tt:AddLine(("Judging it makes the target take up to +%s Holy damage from each of your Holy hits (not counted here)."):format(f(e.parts.judgeTaken)), 0.7, 0.7, 0.7, true)
                end
                if s.key == "SOR" then
                    W.AddNote(tt, "The tooltip says slower weapons get more per swing. The game files say 1 to 5 at rank 1, and your tooltip shows more, so it looks like the tooltip already counts your weapon speed. 🧪 Check: swap to a faster weapon and see if the numbers drop.")
                end
            elseif r and s.kind == "damage" then
                tt:AddLine(" ")
                tt:AddLine("Can't work it out: " .. (e.why or "?"), 1, 0.3, 0.2, true)
            end
            W.AddNote(tt, "Your plain weapon swings do the same damage with any Seal, so only what the Seal ADDS is shown. Miss chance, crit size, 14 attack power = 1 DPS and Seal of Command's 7 times a minute are old Classic rules 🔶 until we test them in Forever.")
        end,
    }
end

local function numberRows(p, judgement)
    local H = ns.HitCrit
    local rows = { { header = "Numbers used" } }
    local function add(icon, name, value, tip)
        rows[#rows + 1] = {
            icon = icon, name = name, sub = "read from the game",
            cols = { "", "", "", "", value },
            tooltip = function(tt)
                tt:AddDoubleLine(name, value, 1, 1, 1, 1, 1, 1)
                tt:AddLine(tip, 1, 0.82, 0, true)
            end,
        }
    end
    add(ns.try(GetInventoryItemTexture, "player", 16) or "Interface\\Icons\\INV_Mace_01", "Your weapon",
        p.weaponMin and (f(p.weaponMin) .. "-" .. f(p.weaponMax) .. " @ " .. f(p.weaponSpeed or 0, 1)) or "none",
        "One swing's damage (with your attack power) and the weapon's speed in seconds. Slow weapons swing less often but hit harder.")
    add("Interface\\Icons\\Ability_CriticalStrike", "Melee crit", f(p.meleeCrit or 0, 2) .. "%",
        "How often a swing or Judgement is a critical hit. Crits do double damage 🔶.")
    add("Interface\\Icons\\Ability_Marksmanship", "Chance to land", f(H.MeleeLand(p) * 100, 0) .. "%",
        ("Swings: %s%% miss (%d%% minus your %s%% hit) and %d%% dodge 🔶. Judgement is a ranged attack in Forever, so it uses your ranged hit: %s%% land."):format(
            f(math.max(0, H.RULES.meleeMiss - (p.meleeHit or 0)), 0), H.RULES.meleeMiss, f(p.meleeHit or 0, 0), H.RULES.dodge,
            f(H.RangedLand(p) * 100, 0)))
    if judgement then
        add(judgement.icon or "Interface\\Icons\\Spell_Holy_RighteousFury", "Judgement",
            f(judgement.mana or 0) .. " mana",
            ("Used every %s sec. In Forever it does NOT use up your Seal, so you keep your Seal on and judge every time it's ready."):format(f(judgement.cooldown or 10)))
    end
    return rows
end

function T.Update(page)
    local p = ns.Profile.Player()
    local list, best, judgement = ns.SealMath.All(p)
    local top = best and best.c.perMin or 0

    page.chips[1]:Set("Your weapon", p.weaponMin and (f(p.weaponMin) .. "-" .. f(p.weaponMax) .. " @ " .. f(p.weaponSpeed or 0, 1) .. " sec") or "none")
    page.chips[2]:Set("Best Seal", best and (best.seal.name:gsub("^Seal of ", ""):gsub("^the ", "") .. ": " .. f(best.c.perMin) .. "/min") or "-",
        best and W.GREEN or nil)
    page.chips[3]:Set("Judgement", judgement and (f(judgement.mana or 0) .. " mana, every " .. f(judgement.cooldown or 10) .. " sec") or "not learned")

    local rows = { { header = "Damage Seals" } }
    for _, e in ipairs(list) do
        if e.seal.kind == "damage" then rows[#rows + 1] = sealRow(e, best, top, judgement, p) end
    end
    rows[#rows + 1] = { header = "Other Seals (they help in other ways)" }
    for _, e in ipairs(list) do
        if e.seal.kind ~= "damage" then rows[#rows + 1] = sealRow(e, best, top, judgement, p) end
    end
    for _, r in ipairs(numberRows(p, judgement)) do rows[#rows + 1] = r end
    page.list:SetRows(rows)
end
