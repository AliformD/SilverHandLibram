-- Silver Hand Libram: the Sim Lab engine ("what if?")
--
-- Takes your real numbers from the game, adds the changes you pick on the
-- sliders (or an item you try on), and works out your damage or healing
-- again. The difference shows what the change is worth. Stat weights are
-- the same trick, one stat at a time.
--
-- Modes:
--   Ret  = damage per second on one monster: weapon swings + your best Seal
--          + Judgement every 10 sec + Holy Strike every time it's ready.
--   Holy = healing in one fight (3 min): your best heal for your mana,
--          cast until the fight ends or your mana runs out.
--   Prot = effective health: how much raw monster damage it takes to kill
--          you, after armor, avoidance, blocks and crits (Math/Tank.lua).
--
-- Your real numbers always come from the game. Only the "what if" rules
-- below are guesses (🔶 Classic, 🟡 one site), and the SP Test replaces the
-- spell power ones with YOUR measured numbers.
--
-- C# comparison: a static class. Apply() makes a changed copy of your stats
-- (like a record "with" expression), Ret()/Holy() compute a score.

local _, ns = ...
local S = {}
ns.SimMath = S
local f = function(...) return ns.fmt(...) end

S.RULES = {
    apPerStr = 2,          -- 🟡 1 Strength = 2 attack power (Paladin)
    agiPerCrit = 20,       -- 🟡 20 Agility = 1% melee crit (used if the game can't tell us)
    intPerCrit = 54,       -- 🟡 54 Intellect = 1% spell crit (used if the game can't tell us)
    manaPerInt = 15,       -- ☑️ 1 Intellect = 15 mana
    healthPerSta = 15,     -- ✅ Forever hotfix (Dec 1): 1 Stamina = 15 health (was 10)
    staNoHealth = 20,      -- ✅ ...but only Stamina above the first 20 gives health
    fightSeconds = 180,    -- 🔶 Holy mode: one fight is 3 minutes
}

-- How much of your spell power (or healing) each thing gets. Used until the
-- SP Test measures your own. 🟡 Icy Veins (Oct 26) unless marked.
S.DEFAULT_COEF = {
    ["Seal of Righteousness:swing"] = 0.103,  -- 🟡 game files (ForeverDiff): 8.0% to 12.6%
    ["Seal of Righteousness:judge"] = 0.429,
    ["Seal of Fury:swing"] = 0.10,
    ["Seal of Fury:judge"] = 0.429,
    ["Seal of Command:proc"] = 0.29,
    ["Seal of Command:judge"] = 0.429,
    ["Holy Strike:damage"] = 0.429,
    ["Holy Shock:damage"] = 0.429,
    ["Exorcism:damage"] = 0.429,
    ["Hammer of Wrath:damage"] = 0.429,
    ["Holy Light:heal"] = 0.714,              -- 🔶 Classic rule: cast time ÷ 3.5
    ["Flash of Light:heal"] = 0.429,          -- 🔶 Classic rule: 1.5 ÷ 3.5
    ["Holy Shock:heal"] = 0.429,
}

-- The coefficient to use, and where it came from ("your SP Test" or "guess").
function S.Coef(key)
    local saved = ns.SPTest and ns.SPTest.Saved(key)
    if saved then return saved.coef, "your SP Test" end
    return S.DEFAULT_COEF[key] or 0, "guess"
end

-- The sliders, top to bottom. mode = which modes show it (nil = all).
S.STATS = {
    { key = "str",  label = "Strength",     min = -50, max = 100, step = 1, pawn = "Strength", wstep = 10,
      icon = "Interface\\Icons\\Spell_Nature_Strength" },
    { key = "agi",  label = "Agility",      min = -50, max = 100, step = 1, pawn = "Agility", wstep = 10,
      icon = "Interface\\Icons\\Ability_Rogue_Sprint" },
    { key = "int",  label = "Intellect",    min = -50, max = 100, step = 1, pawn = "Intellect", wstep = 10,
      icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" },
    { key = "sp",   label = "Spell Power",  min = -50, max = 150, step = 1, pawn = "SpellDamage", wstep = 10,
      icon = "Interface\\Icons\\Spell_Holy_HolyBolt" },
    { key = "heal", label = "Healing",      min = -50, max = 150, step = 1, pawn = "Healing", wstep = 10,
      icon = "Interface\\Icons\\Spell_Holy_FlashHeal" },
    { key = "ap",   label = "Attack Power", min = -100, max = 200, step = 2, pawn = "Ap", wstep = 20,
      icon = "Interface\\Icons\\Ability_Warrior_BattleShout" },
    { key = "crit", label = "Crit chance",  min = -5, max = 10, step = 1, unit = "%", pawn = "CritRating", wstep = 1,
      icon = "Interface\\Icons\\Ability_CriticalStrike" },
    { key = "hit",  label = "Hit chance",   min = -5, max = 10, step = 1, unit = "%", pawn = "HitRating", wstep = 1,
      icon = "Interface\\Icons\\Ability_Marksmanship" },
    { key = "mp5",  label = "Mana per 5 sec", min = 0, max = 30, step = 1, pawn = "Mp5", wstep = 5,
      icon = "Interface\\Icons\\INV_Potion_76" },
    { key = "sta",  label = "Stamina",      min = -50, max = 100, step = 1, pawn = "Stamina", wstep = 10,
      icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
    { key = "armor", label = "Armor",       min = -300, max = 1000, step = 10, pawn = "Armor", wstep = 100,
      icon = "Interface\\Icons\\INV_Shield_06" },
    { key = "def",  label = "Defense",      min = -20, max = 60, step = 1, pawn = "DefenseRating", wstep = 5,
      icon = "Interface\\Icons\\Ability_Defend" },
    { key = "dodge", label = "Dodge chance", min = -5, max = 10, step = 1, unit = "%", pawn = "DodgeRating", wstep = 1,
      icon = "Interface\\Icons\\Spell_Nature_Invisibilty" },
    { key = "blockv", label = "Block value", min = -20, max = 60, step = 1, pawn = "BlockValue", wstep = 10,
      icon = "Interface\\Icons\\INV_Shield_05" },
}
S.STAT_BY_KEY = {}
for _, st in ipairs(S.STATS) do S.STAT_BY_KEY[st.key] = st end

S.MODES = {
    { id = "ret",  name = "Ret", short = "Ret",  unit = "DPS",   main = "str",
      weights = { "str", "agi", "int", "sp", "ap", "crit", "hit" },
      sliders = { "str", "agi", "int", "sp", "ap", "crit", "hit" } },
    { id = "holy", name = "Holy", short = "Holy", unit = "healing", main = "heal",
      weights = { "heal", "int", "mp5", "crit" },
      sliders = { "heal", "int", "mp5", "crit", "sp" } },
    { id = "prot", name = "Prot", short = "Prot", unit = "eff. health", main = "sta",
      weights = { "sta", "armor", "agi", "def", "dodge", "blockv", "str" },
      sliders = { "sta", "armor", "agi", "def", "dodge", "blockv", "str" } },
}
S.MODE_BY_ID = {}
for _, m in ipairs(S.MODES) do S.MODE_BY_ID[m.id] = m end

function S.Empty()
    local add = {}
    for _, st in ipairs(S.STATS) do add[st.key] = 0 end
    add.spi = 0
    return add
end

-- How much Agility / Intellect = 1% crit. Asks the game first.
function S.Conversions(p)
    local out = { agi = S.RULES.agiPerCrit, int = S.RULES.intPerCrit }
    local fromAgi = ns.clean(ns.try(GetCritChanceFromAgility, "player"))
    if p.agi and fromAgi and fromAgi > 0.05 then out.agi, out.agiFromGame = p.agi / fromAgi, true end
    local fromInt = ns.clean(ns.try(GetSpellCritChanceFromIntellect, "player"))
    if p.int and fromInt and fromInt > 0.05 then out.int, out.intFromGame = p.int / fromInt, true end
    return out
end

-- A copy of your numbers with the changes added. Returns q and a list of
-- plain-words lines explaining what changed.
--   add    = { str = 10, crit = 1, ... } (any key from S.STATS, plus sta, spi)
--   weapon = optional { min, max, speed } to try a different weapon
-- Health from changing your Stamina by "add". Only Stamina above the first
-- 20 gives health (15 each). If we don't know your Stamina, every point counts.
function S.StaminaHealth(sta, add)
    local R = S.RULES
    if not sta then return add * R.healthPerSta end
    local function hp(s) return math.max(0, s - R.staNoHealth) * R.healthPerSta end
    return hp(sta + add) - hp(sta)
end

function S.Apply(p, add, weapon)
    local R = S.RULES
    local q, why = {}, {}
    for k, v in pairs(p) do q[k] = v end
    add = add or {}
    local function note(s) why[#why + 1] = s end
    local conv = S.Conversions(p)

    for _, k in ipairs({ "str", "agi", "sta", "int", "spi" }) do
        if p[k] then q[k] = p[k] + (add[k] or 0) end
    end

    -- Attack power -> bigger swings (14 attack power = 1 DPS).
    local apAdd = (add.str or 0) * R.apPerStr + (add.ap or 0)
    q.attackPower = (p.attackPower or 0) + apAdd
    if (add.str or 0) ~= 0 then note(("%s Strength × %d = %s attack power"):format(f(add.str), R.apPerStr, f(add.str * R.apPerStr))) end
    local speed = p.weaponSpeed
    if weapon and weapon.min and weapon.speed then
        -- A different weapon: its damage + your attack power.
        local apBonus = q.attackPower / ns.HitCrit.RULES.apPerDps * weapon.speed
        q.weaponMin, q.weaponMax, q.weaponSpeed = weapon.min + apBonus, weapon.max + apBonus, weapon.speed
        note(("Trying %s: %s-%s @ %s, + your attack power"):format(weapon.name or "a weapon", f(weapon.min), f(weapon.max), f(weapon.speed, 2)))
    elseif speed and p.weaponMin and apAdd ~= 0 then
        local d = apAdd / ns.HitCrit.RULES.apPerDps * speed
        q.weaponMin, q.weaponMax = p.weaponMin + d, p.weaponMax + d
        note(("%s attack power ÷ 14 × %s sec = %s damage per swing"):format(f(apAdd), f(speed, 1), f(d, 1)))
    end

    -- Crit: Forever uses one crit stat for melee and spells.
    local critAgi = (add.agi or 0) / conv.agi
    local critInt = (add.int or 0) / conv.int
    q.meleeCrit = math.max(0, (p.meleeCrit or 0) + (add.crit or 0) + critAgi)
    q.spellCrit = math.max(0, (p.spellCrit or 0) + (add.crit or 0) + critInt)
    if critAgi ~= 0 then note(("%s Agility ÷ %s = %s%% melee crit"):format(f(add.agi), f(conv.agi, 1), f(critAgi, 2))) end
    if critInt ~= 0 then note(("%s Intellect ÷ %s = %s%% spell crit"):format(f(add.int), f(conv.int, 1), f(critInt, 2))) end

    -- Hit: one stat for melee, spells and ranged (Judgement).
    q.meleeHit = (p.meleeHit or 0) + (add.hit or 0)
    q.spellHit = (p.spellHit or 0) + (add.hit or 0)
    q.rangedHit = (p.rangedHit or 0) + (add.hit or 0)

    -- Spell power and healing. The tooltips already include what you have,
    -- so only the CHANGE is added (× each spell's coefficient).
    q.dSpell = add.sp or 0
    q.dHeal = (add.heal or 0)
    q.spellPower = (p.spellPower or 0) + q.dSpell
    q.healing = (p.healing or 0) + q.dHeal

    -- Mana and health.
    local manaAdd = (add.int or 0) * R.manaPerInt
    q.mana = (p.mana or 0) + manaAdd
    if manaAdd ~= 0 then note(("%s Intellect × %d = %s mana"):format(f(add.int), R.manaPerInt, f(manaAdd))) end
    local hpAdd = S.StaminaHealth(p.sta, add.sta or 0)
    q.health = (p.health or 0) + hpAdd
    if (add.sta or 0) ~= 0 then note(("%s Stamina = %s health (15 per point above the first 20)"):format(f(add.sta), f(hpAdd))) end
    q.mp5 = (p.mp5 or 0) + (add.mp5 or 0)

    -- Tank numbers (🔶 Classic rules, in Math/Tank.lua).
    local TR = ns.TankMath.RULES
    local armorAgi = (add.agi or 0) * TR.armorPerAgi
    q.armor = math.max(0, (p.armor or 0) + (add.armor or 0) + armorAgi)
    if armorAgi ~= 0 then note(("%s Agility × %d = %s armor"):format(f(add.agi), TR.armorPerAgi, f(armorAgi))) end
    local defAdd = add.def or 0
    q.defense = (p.defense or 5 * (p.level or 1)) + defAdd
    local fromDef = defAdd * TR.perDefense
    local dodgeAgi = (add.agi or 0) / TR.agiPerDodge
    q.dodge = math.max(0, (p.dodge or 0) + (add.dodge or 0) + dodgeAgi + fromDef)
    if (p.parry or 0) > 0 then q.parry = math.max(0, p.parry + fromDef) end
    if p.hasShield then q.block = math.max(0, (p.block or 0) + fromDef) end
    if defAdd ~= 0 then note(("%s Defense × %s%% = %s%% more miss, dodge, parry and block"):format(f(defAdd), f(TR.perDefense, 2), f(fromDef, 2))) end
    if dodgeAgi ~= 0 then note(("%s Agility ÷ %d = %s%% dodge"):format(f(add.agi), TR.agiPerDodge, f(dodgeAgi, 2))) end
    local bvStr = (add.str or 0) / TR.strPerBlock
    q.blockValue = math.max(0, (p.blockValue or 0) + (add.blockv or 0) + bvStr)
    return q, why
end

---------------------------------------------------------------------------
-- Ret: damage per second
---------------------------------------------------------------------------

-- Plain weapon swings.
function S.Swings(q)
    if not (q.weaponMin and q.weaponMax and q.weaponSpeed and q.weaponSpeed > 0) then return nil end
    local H = ns.HitCrit
    local avg = (q.weaponMin + q.weaponMax) / 2
    local exp = avg * H.MeleeLand(q) * H.CritFactor(q.meleeCrit, H.RULES.meleeCritBonus)
    return exp / q.weaponSpeed
end

local function shifted(mm, by)
    if not mm then return nil end
    local out = {}
    for k, v in pairs(mm) do out[k] = v end
    out.min, out.max = (mm.min or 0) + by, (mm.max or 0) + by
    return out
end

-- Returns { total, parts = { { key, name, dps, how } }, sealKey }.
--   sealKey = keep this Seal (so a stat change doesn't flip the Seal)
function S.Ret(q, sealKey)
    local out = { total = 0, parts = {} }
    local function part(key, name, dps, how)
        if dps and dps > 0 then
            out.parts[#out.parts + 1] = { key = key, name = name, dps = dps, how = how }
            out.total = out.total + dps
        end
    end
    part("white", "Weapon swings", S.Swings(q), "your weapon, attack power, hit and crit")

    -- The Seal (with Judgement).
    local list = ns.SealData.Known()
    local judgement = ns.SealData.Judgement()
    local best
    for _, e in ipairs(list) do
        local name = e.seal.name
        local extra = {
            swing = q.dSpell * S.Coef(name .. ":swing"),
            judge = q.dSpell * S.Coef(name .. ":judge"),
            proc = q.dSpell * S.Coef(name .. ":proc"),
        }
        e.c = ns.SealMath.Calc(e, q, judgement, extra)
        if e.c and ((sealKey and e.seal.key == sealKey) or (not sealKey and (not best or e.c.perMin > best.c.perMin))) then
            best = e
        end
    end
    if best then
        part("seal", best.seal.name .. " + Judgement", best.c.dps, "Seals tab math")
        out.sealKey = best.seal.key
        out.seal = best
    end

    -- Holy Strike every time it's ready.
    local hs = ns.SpellData.Top("Holy Strike")
    if hs and hs.damage then
        local rank = {}
        for k, v in pairs(hs) do rank[k] = v end
        rank.damage = shifted(hs.damage, q.dSpell * S.Coef("Holy Strike:damage"))
        local c = ns.SpellMath.CalcDamage(ns.SpellData.BY_KEY.HS, rank, q)
        if c then part("hs", "Holy Strike", c.dps, ("every %s sec"):format(f(c.time))) end
    end
    return out
end

---------------------------------------------------------------------------
-- Holy: healing in one fight
---------------------------------------------------------------------------

-- Returns { total, heal = name, rank, casts, perCast, oom (true if mana ran out), mana }.
function S.Holy(q)
    local secs = ns.db().simFight or S.RULES.fightSeconds
    -- Mana: your bar, + mana per 5 sec, + what comes back while casting.
    local mana = (q.mana or 0) + (q.mp5 or 0) * secs / 5 + (q.regenCasting or 0) * secs
    local best
    for _, s in ipairs(ns.SpellData.SPELLS) do
        if s.kind == "heal" then
            for _, r in ipairs(ns.SpellData.Ranks(s.sameAs or s.key)) do
                if r.heal and not r.heal.maxHealth and r.mana and r.mana > 0 then
                    local rank = {}
                    for k, v in pairs(r) do rank[k] = v end
                    rank.heal = shifted(r.heal, q.dHeal * S.Coef(s.name .. ":heal"))
                    local c = ns.SpellMath.CalcHeal(s, rank, q)
                    if c then
                        local byTime = secs / c.time
                        local byMana = mana / c.mana
                        local casts = math.min(byTime, byMana)
                        local total = casts * c.expected
                        if not best or total > best.total then
                            best = { total = total, heal = s.name, rank = r.rank, casts = casts, perCast = c.expected,
                                     oom = byMana < byTime, mana = mana, secs = secs, cost = c.mana, time = c.time }
                        end
                    end
                end
            end
        end
    end
    return best or { total = 0, mana = mana, secs = secs }
end

-- One number for a mode.
function S.Score(q, mode, keep)
    if mode == "prot" then
        local c = ns.TankMath.Calc(q)
        return c.effHealth, c
    end
    if mode == "holy" then
        local h = S.Holy(q)
        return h.total, h
    end
    local r = S.Ret(q, keep)
    return r.total, r
end

---------------------------------------------------------------------------
-- Stat weights
---------------------------------------------------------------------------

-- For each stat in the mode: how much the score goes up for +1 point, and
-- that compared to the mode's main stat (= 1.00).
-- Returns { rows = { { stat, gain, weight } }, base, main }.
function S.Weights(p, mode, add, weapon)
    local m = S.MODE_BY_ID[mode] or S.MODES[1]
    local q = S.Apply(p, add, weapon)
    local base, detail = S.Score(q, m.id)
    local keep = detail and detail.sealKey
    local out = { rows = {}, base = base, mode = m }
    local mainGain
    for _, key in ipairs(m.weights) do
        local st = S.STAT_BY_KEY[key]
        local a = {}
        for k, v in pairs(add or {}) do a[k] = v end
        a[key] = (a[key] or 0) + st.wstep
        local score = S.Score((S.Apply(p, a, weapon)), m.id, keep)
        local gain = (score - base) / st.wstep
        out.rows[#out.rows + 1] = { stat = st, gain = gain }
        if key == m.main then mainGain = gain end
    end
    out.mainGain = mainGain
    for _, r in ipairs(out.rows) do
        if mainGain and mainGain > 0 then r.weight = r.gain / mainGain end
    end
    return out
end

local function round2(v) return math.floor(v * 100 + 0.5) / 100 end

-- Copy-ready text for the Pawn addon. 🔶 Pawn's Classic-era format; not
-- checked in Forever.
function S.PawnString(w)
    local parts = {}
    for _, r in ipairs(w.rows) do
        if r.weight and round2(r.weight) > 0 then parts[#parts + 1] = ("%s=%s"):format(r.stat.pawn, f(round2(r.weight), 2)) end
    end
    return ('( Pawn: v1: "Silver Hand %s": Class=Paladin, %s )'):format(w.mode.short, table.concat(parts, ", "))
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------

S.SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RELIC = { 18 },
}
S.SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt", [5] = "Chest", [6] = "Waist", [7] = "Legs",
    [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring 1", [12] = "Ring 2", [13] = "Trinket 1",
    [14] = "Trinket 2", [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [18] = "Libram",
}

function S.SlotsFor(link)
    local loc
    if C_Item and C_Item.GetItemInfoInstant then loc = select(4, ns.try(C_Item.GetItemInfoInstant, link)) end
    return loc and S.SLOTS[loc], loc
end

-- Item stat -> sliders. "Spell power" on gear helps damage AND healing.
local ITEM_TO_SLIDER = { str = { "str" }, agi = { "agi" }, int = { "int" }, sp = { "sp", "heal" }, heal = { "heal" },
                         ap = { "ap" }, crit = { "crit" }, hit = { "hit" }, mp5 = { "mp5" }, sta = { "sta" }, spi = { "spi" },
                         armor = { "armor" }, def = { "def" }, block = { "blockv" }, dodge = { "dodge" } }

-- new = stats of the item you try, old = the item it would replace.
-- Returns the slider changes, the weapon to try (main hand only), and
-- notes about stats that aren't in the math.
function S.ItemDelta(new, old, slot)
    local add = S.Empty()
    for k, sliders in pairs(ITEM_TO_SLIDER) do
        local d = (new[k] or 0) - (old[k] or 0)
        for _, key in ipairs(sliders) do add[key] = (add[key] or 0) + d end
    end
    local weapon
    if slot == 16 and new.wMin then weapon = { min = new.wMin, max = new.wMax, speed = new.wSpeed, name = new.name } end
    local other = {}
    for _, k in ipairs({ { "spi", "Spirit" }, { "parry", "% parry" }, { "blockPct", "% block" } }) do
        local d = (new[k[1]] or 0) - (old[k[1]] or 0)
        if d ~= 0 then other[#other + 1] = (d > 0 and "+" or "") .. d .. " " .. k[2] end
    end
    return add, weapon, other
end
