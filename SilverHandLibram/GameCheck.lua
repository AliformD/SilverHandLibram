-- Silver Hand Libram: "/shl check"
--
-- Asks the game for every number the later tabs will need, and prints
-- what came back. Green "ok" = the game gave us a number. Red "missing" =
-- this client doesn't have that function (or it failed).
--
-- Why: Forever plays like old WoW, but its addon code is like modern WoW,
-- and some functions are missing or hidden. This tells us which ones work
-- on YOUR client before we build the math on top of them.
--
-- It only reads. It never casts, buys or changes anything.

local _, ns = ...
local G = {}
ns.GameCheck = G

-- Magic schools, as the game numbers them. Most Paladin damage is Holy (2).
local HOLY = 2

-- Spells we look for in your spellbook (by name, highest rank you know).
-- At level 6 you'll only have some of them; the rest say "not learned yet".
G.SPELLS = {
    "Holy Strike", "Seal of Righteousness", "Judgement", "Holy Light",
    "Seal of the Crusader", "Seal of Fury", "Flash of Light", "Consecration",
}

local function ok(v) return ns.GREEN .. tostring(v) .. "|r" end
local function bad(why) return ns.RED .. (why or "missing") .. "|r" end

-- Calls a game function and returns every result packed in a list,
-- or nil (+ a reason) if it's missing, failed, or the value is secret.
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil, "missing" end
    local r = { pcall(fn, ...) }
    if not r[1] then return nil, "error" end
    table.remove(r, 1)
    for i, v in ipairs(r) do
        if issecretvalue and issecretvalue(v) then return nil, "secret (in combat?)" end
        r[i] = v
    end
    return r
end

-- Turns a list of results into "a / b / c", rounding long decimals.
local function show(list, decimals)
    local parts = {}
    for _, v in ipairs(list) do
        if type(v) == "number" and v ~= math.floor(v) then v = ns.fmt(v, decimals or 1) end
        parts[#parts + 1] = tostring(v)
    end
    return table.concat(parts, " / ")
end

---------------------------------------------------------------------------
-- The list of checks. Each one is { group, label, function that returns text }.
---------------------------------------------------------------------------

local function num(fn, ...)
    local args = { ... }
    return function()
        local r, why = ask(fn, unpack(args))
        if not r or #r == 0 then return bad(why or "nothing") end
        return ok(show(r))
    end
end

local CHECKS = {
    { "Game", "Version / build / interface", function()
        local r = ask(GetBuildInfo)
        if not r then return bad() end
        return ok(("%s / %s / %s"):format(tostring(r[1]), tostring(r[2]), tostring(r[4])))
    end },
    { "Game", "You", function()
        local _, classFile = UnitClass("player")
        local race = UnitRace and UnitRace("player")
        return ok(("level %s %s %s"):format(tostring(UnitLevel("player")), tostring(race or "?"), tostring(classFile or "?")))
    end },
    { "Game", "Stats hidden right now?", function()
        if not (C_Secrets and C_Secrets.ShouldUnitStatsBeSecret) then return ok("no secret rules on this client") end
        local r = ask(C_Secrets.ShouldUnitStatsBeSecret, "player")
        if not r then return bad() end
        return r[1] and bad("yes (leave combat and try again)") or ok("no")
    end },

    { "Stats", "Strength", num(UnitStat, "player", 1) },
    { "Stats", "Agility", num(UnitStat, "player", 2) },
    { "Stats", "Stamina", num(UnitStat, "player", 3) },
    { "Stats", "Intellect", num(UnitStat, "player", 4) },
    { "Stats", "Spirit", num(UnitStat, "player", 5) },
    { "Stats", "Max mana", num(UnitPowerMax, "player", 0) },
    { "Stats", "Mana regen (out of / while casting)", num(GetManaRegen) },

    { "Damage", "Attack power (base / bonus / penalty)", num(UnitAttackPower, "player") },
    { "Damage", "Weapon damage (min / max ...)", num(UnitDamage, "player") },
    { "Damage", "Weapon speed", num(UnitAttackSpeed, "player") },
    { "Damage", "Holy spell power", num(GetSpellBonusDamage, HOLY) },
    { "Damage", "Bonus healing", num(GetSpellBonusHealing) },
    { "Damage", "Crit chance (melee)", num(GetCritChance) },
    { "Damage", "Crit chance (Holy spells)", num(GetSpellCritChance, HOLY) },
    { "Damage", "Hit chance (melee)", num(GetHitModifier) },
    { "Damage", "Hit chance (spells)", num(GetSpellHitModifier) },
    -- Judgement is a ranged attack since the Nov 11 hotfix, so it uses ranged hit.
    { "Damage", "Hit chance (ranged, for Judgement)", num(GetRangedHitModifier) },
    { "Damage", "Expertise (less dodge/parry)", num(GetExpertise) },

    { "Tank", "Armor (base / total ...)", num(UnitArmor, "player") },
    { "Tank", "Defense (base / bonus)", num(UnitDefense, "player") },
    { "Tank", "Dodge %", num(GetDodgeChance) },
    { "Tank", "Parry %", num(GetParryChance) },
    { "Tank", "Block %", num(GetBlockChance) },
    { "Tank", "Block value (shield)", num(GetShieldBlock) },

    { "Talents", "Talent reader", function()
        if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits) then return bad() end
        local r = ask(C_ClassTalents.GetActiveConfigID)
        if not r or not r[1] then return ok("works, no talents yet (they start at level 10)") end
        return ok("works (config " .. tostring(r[1]) .. ")")
    end },
}

---------------------------------------------------------------------------
-- Spells: find each one in your spellbook and read its tooltip
---------------------------------------------------------------------------

-- Walks your spellbook. Returns { ["Holy Strike"] = { id, rank text }, ... }
-- keeping the last (highest) rank of each name.
function G.Spellbook()
    local found = {}
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return found, "missing" end
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local lines = ns.try(C_SpellBook.GetNumSpellBookSkillLines) or 0
    for line = 1, lines do
        local info = ns.try(C_SpellBook.GetSpellBookSkillLineInfo, line)
        if type(info) == "table" and info.itemIndexOffset and info.numSpellBookItems then
            for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = ns.try(C_SpellBook.GetSpellBookItemInfo, i, bank)
                if type(item) == "table" and item.spellID and item.name then
                    found[item.name] = { id = item.spellID, rank = item.subName }
                end
            end
        end
    end
    return found
end

-- The tooltip of a spell as one line of plain text (colors taken out).
function G.TooltipText(spellID)
    local lines = {}
    local data = C_TooltipInfo and ns.try(C_TooltipInfo.GetSpellByID, spellID)
    if type(data) == "table" and type(data.lines) == "table" then
        for _, l in ipairs(data.lines) do
            local left, right = ns.clean(l.leftText), ns.clean(l.rightText)
            if type(left) == "string" and left ~= "" then
                lines[#lines + 1] = (type(right) == "string" and right ~= "") and (left .. " (" .. right .. ")") or left
            end
        end
    end
    if #lines == 0 and C_Spell then
        local d = ns.try(C_Spell.GetSpellDescription, spellID)
        if type(d) == "string" and d ~= "" then lines[1] = d end
    end
    local text = table.concat(lines, " · ")
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- Mana cost from the game (not from the tooltip).
local function manaCost(spellID)
    local costs = C_Spell and ns.try(C_Spell.GetSpellPowerCost, spellID)
    if type(costs) ~= "table" then return nil end
    for _, c in ipairs(costs) do
        if c.name == "MANA" or c.type == 0 then return ns.clean(c.cost) end
    end
end

-- Seals are buffs on you. Finds the one you have on right now (if any).
function G.ActiveSeal()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil, "missing" end
    for i = 1, 40 do
        local a = ns.try(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if type(a) ~= "table" then break end
        local name = ns.clean(a.name)
        if type(name) == "string" and name:match("^Seal of") then return name end
    end
    return nil
end

---------------------------------------------------------------------------
-- Printing
---------------------------------------------------------------------------

function G.Print()
    if ns.inCombat() then
        ns.say("please leave combat first. Some numbers are hidden during a fight.")
        return
    end
    ns.say("what the game lets the addon read:")
    local group
    local good, total = 0, 0
    for _, c in ipairs(CHECKS) do
        if c[1] ~= group then
            group = c[1]
            print(ns.GOLD .. group .. "|r")
        end
        local okRun, text = pcall(c[3])
        if not okRun then text = bad("error") end
        total = total + 1
        if not tostring(text):find(ns.RED, 1, true) then good = good + 1 end
        print("  " .. c[2] .. ": " .. tostring(text))
    end

    print(ns.GOLD .. "Spells|r")
    local book, why = G.Spellbook()
    if why then print("  spellbook: " .. bad(why)) end
    for _, name in ipairs(G.SPELLS) do
        local s = book[name]
        if s then
            local rank = (s.rank and s.rank ~= "") and (" " .. s.rank) or ""
            local cost = manaCost(s.id)
            print(("  %s%s (id %s, %s mana): %s"):format(name, rank, tostring(s.id),
                cost and tostring(cost) or "?", ns.GREY .. G.TooltipText(s.id) .. "|r"))
        else
            print("  " .. name .. ": " .. ns.GREY .. "not learned yet|r")
        end
    end
    local seal, sealWhy = G.ActiveSeal()
    print("  Seal on you right now: " .. (seal and ok(seal) or (sealWhy and bad(sealWhy) or ns.GREY .. "none|r")))

    ns.say(("%d of %d checks gave a number. Please send a screenshot of this to the thread."):format(good, total))
end
