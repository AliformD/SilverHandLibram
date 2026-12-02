-- Silver Hand Libram: Tank tab
--
-- Your armor, defense, dodge, parry and block, read from the game, and what
-- they mean against a monster your level. The old Classic "boss" targets
-- (like 440 Defense) are shown next to them as a GUIDE only, clearly marked,
-- because nobody has proven them in Forever. Then your tank spells.
-- The math is in Math/Tank.lua.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.tank = T

local f = function(...) return ns.fmt(...) end

local COLS = {
    { title = "You", width = 70 },
    { title = "Classic guide", width = 92 },
}

-- Tank spells to list if you know them. why = plain words.
local SPELLS = {
    { name = "Righteous Fury", icon = "Interface\\Icons\\Spell_Holy_SealOfFury",
      why = "Turn it on to tank: more threat, so monsters stay on you. ☑️ +33% threat, and 90% more from Holy damage. Trained at level 10." },
    { name = "Seal of Fury", icon = "Interface\\Icons\\Spell_Holy_SealOfFury",
      why = "The tank Seal: Holy damage on every swing, and a small shield worth 50% of that damage (needs a shield). ✅ Judging it also taunts." },
    { name = "Devotion Aura", icon = "Interface\\Icons\\Spell_Holy_DevotionAura",
      why = "More armor for you and your party." },
    { name = "Holy Shield", icon = "Interface\\Icons\\Spell_Holy_BlessingOfProtection",
      why = "Prot talent: more block chance for 10 sec, and Holy damage each time you block." },
    { name = "Templar's Bulwark", icon = "Interface\\Icons\\Spell_Holy_DivineProtection",
      why = "Prot talent: a shield worth 100% of your health for 8 sec. 5 min cooldown." },
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width)
    page.list = W.List(page, width, 322, COLS)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Tank number")
    page.note = W.OneLine(W.Text(page, "GameFontDisableSmall", nil, "LEFT"))
    page.note:SetPoint("BOTTOMLEFT", 0, 28)
    page.note:SetPoint("RIGHT", 0, 0)
    page.note:SetText("Your numbers come from the game. 🔶 = old Classic rule, a guide only. Hover a row to learn more.")
end

local function row(icon, name, sub, you, guide, tip, color)
    return {
        icon = icon, name = name, sub = sub,
        cols = { you, guide or "" },
        colColors = { color or W.WHITE, W.GREY },
        tooltip = function(tt)
            tt:AddDoubleLine(name, you, 1, 1, 1, 1, 1, 1)
            tt:AddLine(tip, 1, 0.82, 0, true)
        end,
    }
end

function T.Update(page)
    local p = ns.Profile.Player()
    local c = ns.TankMath.Calc(p)
    local R = ns.TankMath.RULES

    page.chips[1]:Set("Armor takes off", f(c.armorPct, 1) .. "% of each hit")
    page.chips[2]:Set("Avoidance (miss + dodge + parry)", f(c.avoid, 1) .. "%")
    page.chips[3]:Set("Effective health", f(c.effHealth) .. " (" .. f(c.hitsToKill, 1) .. " hits)")

    local rows = { { header = "Your numbers" } }
    rows[#rows + 1] = row("Interface\\Icons\\INV_Chest_Plate06", "Armor", "from the game",
        f(c.armor), f(c.armorPct, 1) .. "% off",
        ("Armor takes away part of every physical hit. Against a monster your level (%d): %s ÷ (%s + %d + %d × %d) = %s%%. 🔶 Classic formula. Max %d%%."):format(
            c.level, f(c.armor), f(c.armor), R.armorBase, R.armorPerLevel, c.level, f(c.armorPct, 1), R.armorCap))
    rows[#rows + 1] = row("Interface\\Icons\\Ability_Defend", "Defense",
        p.defenseFrom == "game" and "from the game" or "|cffff8000estimate|r · the game doesn't show it to addons",
        f(c.defense), "440 for bosses 🔶",
        ("Defense makes monsters miss more and crit you less. Each point over %d (5 × your level) gives about 0.04%% more miss, dodge, parry and block 🔶. In Classic a big raid boss needed 440 to never crit you. Nobody has proven this for Forever."):format(5 * c.level)
            .. (p.defenseFrom ~= "game" and " Forever has no UnitDefense, so the addon can't read it yet. Check your character sheet." or ""),
        p.defenseFrom ~= "game" and W.ORANGE or nil)
    rows[#rows + 1] = row("Interface\\Icons\\Ability_Rogue_Feint", "Monster misses you", "🔶 5% + Defense over your level",
        f(c.miss, 1) .. "%", "", "The game doesn't tell addons this one, so it's worked out from your Defense with the Classic rule. 🔶")
    rows[#rows + 1] = row("Interface\\Icons\\Spell_Nature_Invisibilty", "Dodge", "from the game",
        f(c.dodge, 2) .. "%", "", "Your chance to dodge a melee attack completely. Agility and Defense raise it.")
    rows[#rows + 1] = row("Interface\\Icons\\Ability_Parry", "Parry", "from the game",
        f(c.parry, 2) .. "%", "", "Your chance to parry a melee attack from the front. 0% until you learn Parry.")
    rows[#rows + 1] = row("Interface\\Icons\\INV_Shield_05", "Block", p.hasShield and "from the game" or "you have no shield on",
        f(c.block, 2) .. "% for " .. f(c.blockValue), "",
        "With a shield, your chance to block a hit, and how much a block takes off. Strength adds a little block value 🔶 (1 per 20).")
    rows[#rows + 1] = row("Interface\\Icons\\Ability_Warrior_Revenge", "Chance to be crit", "🔶 5% minus Defense over your level",
        f(c.critAgainst, 2) .. "%", "0% for bosses 🔶", "A crit hits you for double. Defense lowers the chance.")
    rows[#rows + 1] = row("Interface\\Icons\\Spell_Holy_DivineProtection", "Miss + dodge + parry + block",
        "the Classic 'uncrushable' check", f(c.bossTable, 1) .. "%", "102.4% 🔶",
        "In Classic, against a raid boss, this had to reach 102.4% so no hit could be a 'crushing blow'. Only a guide here. 🔶")
    local eff = row(ns.UI.APP_ICON, "Effective health", "raw damage it takes to kill you",
        f(c.effHealth), "", "", W.GOLD)
    eff.tooltip = function(tt)
        tt:AddDoubleLine("Effective health", f(c.effHealth), 1, 1, 1, 1, 0.82, 0)
        W.AddMath(tt, ns.TankMath.Lines(c))
        W.AddNote(tt, "Try more Stamina, armor or Defense in the Sim Lab's Prot mode to see what helps you most.")
    end
    rows[#rows + 1] = eff
    local mult = ns.db().tankHitMult or 1
    rows[#rows + 1] = {
        icon = "Interface\\Icons\\INV_Misc_Gear_01", name = "Monster hit size (click to change)",
        sub = ("guess: %s per hit 🔶, outdoor +20%% · only changes how much a block is worth"):format(f(c.hit)),
        cols = { "×" .. f(mult, 1), "" },
        onClick = function()
            local nxt = { [0.5] = 1, [1] = 2, [2] = 0.5 }
            ns.db().tankHitMult = nxt[mult] or 1
            T.Update(page)
        end,
        tooltip = function(tt)
            tt:AddLine("How hard monsters hit", 1, 1, 1)
            tt:AddLine("Block takes a flat amount off a hit, so it's worth more against weak hits. Click to try half, normal or double.", 1, 0.82, 0, true)
            tt:AddLine("Since the Dec 1 hotfix, outdoor monsters hit 20% harder, so the guess includes that. Monsters in level 50+ dungeons hit 10% harder. Lower level dungeons didn't change.", 0.91, 0.89, 0.78, true)
        end,
    }

    rows[#rows + 1] = { header = "Tank spells" }
    local any = false
    for _, s in ipairs(SPELLS) do
        local r = ns.SpellData.Top(s.name)
        rows[#rows + 1] = {
            icon = (r and r.icon) or s.icon, name = s.name, dim = not r,
            sub = r and ("Rank " .. r.rank .. " · " .. f(r.mana or 0) .. " mana") or "not learned yet",
            cols = { r and "known" or "-", "" },
            colColors = { r and W.GREEN or W.GREY, nil },
            tooltip = function(tt)
                tt:AddLine(s.name, 1, 1, 1)
                if r and r.desc then tt:AddLine(r.desc, 1, 0.82, 0, true); tt:AddLine(" ") end
                tt:AddLine(s.why, 0.91, 0.89, 0.78, true)
            end,
        }
        any = any or r ~= nil
    end
    page.list:SetRows(rows)
end
