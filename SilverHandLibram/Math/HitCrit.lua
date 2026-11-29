-- Silver Hand Libram: chance to hit and crit
--
-- 🔶 IMPORTANT: Forever hasn't published its miss, dodge and crit-damage
-- rules. These are the old Classic numbers, kept in ONE place (RULES) so
-- they're easy to change once we test them in game. Your own hit and crit
-- chance come from the game; only the base numbers below are guesses.

local _, ns = ...
local H = {}
ns.HitCrit = H

H.RULES = {
    -- Against a monster your own level:
    meleeMiss = 5,      -- % of melee attacks that miss       🔶
    dodge = 5,          -- % the monster dodges (from behind it can't parry) 🔶
    spellMiss = 3,      -- % of spells that miss, that hit can remove 🔶
    spellAlwaysMiss = 1,-- + 1% that ALWAYS misses, even with lots of hit 🔶
                        --   (so 4% in total with no hit, like the Shaman addon)
    -- How much bigger a crit is:
    meleeCritBonus = 1.0,   -- melee and Holy Strike: +100% (double)  🔶
    spellCritBonus = 0.5,   -- spells: +50%                    🔶
    healCritBonus = 0.5,    -- heals: +50% (Holy Power adds to this) 🔶
    gcd = 1.5,              -- global cooldown, seconds
    apPerDps = 14,          -- 14 attack power = +1 damage per second 🔶
    commandPpm = 7,         -- Seal of Command goes off about 7 times a minute 🔶
}

-- Chance that a melee strike (like Holy Strike) lands. 0..1
function H.MeleeLand(p)
    local miss = math.max(0, H.RULES.meleeMiss - (p.meleeHit or 0))
    return math.max(0, 100 - miss - H.RULES.dodge) / 100
end

-- Chance that a damage spell lands. 0..1
-- Your spell hit lowers the miss chance, but the last 1% always misses.
function H.SpellLand(p)
    local miss = math.max(0, H.RULES.spellMiss - (p.spellHit or 0)) + H.RULES.spellAlwaysMiss
    return math.max(0, 100 - miss) / 100
end

-- Chance that Judgement lands. Since Nov 11 it's a RANGED attack in Forever,
-- so it uses your ranged hit. We count no dodge (you judge from 10 yards). 🔶
function H.RangedLand(p)
    local miss = math.max(0, H.RULES.meleeMiss - (p.rangedHit or p.meleeHit or 0))
    return math.max(0, 100 - miss) / 100
end

-- Average size of a hit compared to a normal one, counting crits.
-- crit = crit chance in %, bonus = 1.0 for +100%. Example: 5% crit, +100% = 1.05
function H.CritFactor(crit, bonus)
    return 1 + ((crit or 0) / 100) * bonus
end
