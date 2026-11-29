-- Silver Hand Libram: your character's numbers
--
-- Reads your stats from the game into one table, so the math files don't
-- have to ask the game themselves. Like a C# class with only fields.
-- Anything the game hides (secret in combat) or doesn't have comes back nil.

local _, ns = ...
local P = {}
ns.Profile = P

local HOLY = 2   -- the game's number for the Holy school

local function first(fn, ...)
    local v = ns.clean(ns.try(fn, ...))
    return type(v) == "number" and v or nil
end

function P.Player()
    local p = { level = UnitLevel("player") or 1 }
    p.health = first(UnitHealthMax, "player")
    p.mana = first(UnitPowerMax, "player", 0)

    -- Weapon: UnitDamage gives the damage of one swing, with your attack power
    -- already added in (that's what the character sheet shows).
    local lo, hi = ns.try(UnitDamage, "player")
    p.weaponMin, p.weaponMax = ns.clean(lo), ns.clean(hi)
    p.weaponSpeed = first(UnitAttackSpeed, "player")
    local base, pos, neg = ns.try(UnitAttackPower, "player")
    base, pos, neg = ns.clean(base), ns.clean(pos), ns.clean(neg)
    if base then p.attackPower = base + (pos or 0) + (neg or 0) end

    p.spellPower = first(GetSpellBonusDamage, HOLY) or 0
    p.healing = first(GetSpellBonusHealing) or 0
    p.meleeCrit = first(GetCritChance)
    p.spellCrit = first(GetSpellCritChance, HOLY)
    p.meleeHit = first(GetHitModifier) or 0
    p.spellHit = first(GetSpellHitModifier) or 0
    p.rangedHit = first(GetRangedHitModifier) or p.meleeHit
    return p
end
