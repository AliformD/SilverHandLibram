-- Silver Hand Libram: tank math
--
-- Your armor, dodge, parry, block and block value come from the game.
-- From them we work out, against a monster your level:
--   armor         = how much of each hit your armor takes away
--   avoidance     = miss + dodge + parry: hits that never touch you
--   effective health = how much raw damage it takes to kill you, after
--                      armor, avoidance, block and crits
--
-- 🔶 Forever hasn't published its tank rules. These are the old Classic
-- ones, kept here in ONE place, and shown as a guide only:
--   * Armor takes away armor ÷ (armor + 400 + 85 × the monster's level).
--   * A monster your level misses you 5% of the time, and crits you 5%.
--   * Each Defense point over 5 × your level: +0.04% miss, dodge, parry and
--     block, and -0.04% chance to be crit. (The game's dodge/parry/block
--     numbers already include your Defense; we only use this for "what if".)
--   * A big raid boss needs 440 Defense to never crit you, and 102.4% miss +
--     dodge + parry + block to never land a full hit ("uncrushable").

local _, ns = ...
local T = {}
ns.TankMath = T
local f = function(...) return ns.fmt(...) end

T.RULES = {
    armorBase = 400, armorPerLevel = 85, armorCap = 75,  -- 🔶
    baseMiss = 5,          -- 🔶 % a monster your level misses you
    baseCrit = 5,          -- 🔶 % a monster your level crits you
    perDefense = 0.04,     -- 🔶 % per Defense point
    critBonus = 1.0,       -- 🔶 a monster's crit does double
    bossDefense = 440,     -- 🔶 Classic "crit immune" against a raid boss
    uncrushable = 102.4,   -- 🔶 Classic miss + dodge + parry + block against a raid boss
    agiPerDodge = 20,      -- 🔶 20 Agility = 1% dodge
    armorPerAgi = 2,       -- 🟡 1 Agility = 2 armor
    strPerBlock = 20,      -- 🔶 20 Strength = 1 block value
    hitPerLevel = 8,       -- 🔶 a monster your level hits for about 8 × level (only matters for block)
    outdoorHit = 1.2,      -- 🎮 Forever hotfix (Dec 1): outdoor monsters hit 20% harder.
                           --    (Level 50+ dungeons: 10% harder. Lower dungeons: no change.)
}

-- How hard we guess a monster hits (block value takes a flat amount off).
function T.MonsterHit(level)
    local mult = ns.db().tankHitMult or 1
    return math.max(20, (level or 1) * T.RULES.hitPerLevel) * T.RULES.outdoorHit * mult
end

-- % of a hit your armor takes away, against a monster of this level.
function T.ArmorReduction(armor, level)
    local R = T.RULES
    armor = math.max(0, armor or 0)
    local pct = armor / (armor + R.armorBase + R.armorPerLevel * (level or 1)) * 100
    return math.min(R.armorCap, pct)
end

-- All the tank numbers. p = your profile (or a Sim Lab copy).
function T.Calc(p)
    local R = T.RULES
    local L = p.level or 1
    local c = {}
    c.level = L
    c.defense = p.defense or 5 * L
    c.defDiff = c.defense - 5 * L
    c.armor = p.armor or 0
    c.armorPct = T.ArmorReduction(c.armor, L)
    c.miss = math.max(0, R.baseMiss + c.defDiff * R.perDefense)
    c.dodge = p.dodge or 0
    c.parry = p.parry or 0
    c.block = p.hasShield and (p.block or 0) or 0
    c.blockValue = p.hasShield and (p.blockValue or 0) or 0
    c.avoid = math.min(100, c.miss + c.dodge + c.parry)
    c.critAgainst = math.max(0, R.baseCrit - c.defDiff * R.perDefense)
    c.health = p.health or 0

    -- One swing from a monster your level, on average.
    c.hit = T.MonsterHit(L)
    c.afterArmor = c.hit * (1 - c.armorPct / 100)
    local landChance = 1 - c.avoid / 100
    local blocked = math.min(c.blockValue, c.afterArmor) * c.block / 100
    c.perSwing = landChance * (c.afterArmor * (1 + c.critAgainst / 100 * R.critBonus) - blocked)
    c.perSwing = math.max(0.01, c.perSwing)
    c.hitsToKill = c.health / c.perSwing
    -- Effective health: raw monster damage it takes to kill you.
    c.effHealth = c.hitsToKill * c.hit

    -- The Classic boss guides, for comparison only.
    c.bossDefNeed = R.bossDefense
    c.bossTable = c.miss + c.dodge + c.parry + c.block
    return c
end

-- Lines that explain the effective health (for a tooltip).
function T.Lines(c)
    return {
        ("A monster your level hits for about %s (guess 🔶)"):format(f(c.hit)),
        ("Armor takes away %s%% = %s"):format(f(c.armorPct, 1), f(c.afterArmor, 1)),
        ("%s%% of swings miss, are dodged or parried"):format(f(c.avoid, 1)),
        ("%s%% chance to be crit (double damage)"):format(f(c.critAgainst, 1)),
        c.block > 0 and ("%s%% of hits are blocked for %s"):format(f(c.block, 1), f(c.blockValue)) or "No shield: no blocks",
        ("= %s damage per swing on average"):format(f(c.perSwing, 1)),
        ("%s health ÷ %s = %s swings to kill you"):format(f(c.health), f(c.perSwing, 1), f(c.hitsToKill, 1)),
    }
end
