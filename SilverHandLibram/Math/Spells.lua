-- Silver Hand Libram: damage and healing per mana
--
-- For every rank of every spell:
--   average hit     = middle of the tooltip's range (Holy Strike also adds a
--                     share of your weapon swing)
--   expected        = average hit × chance to land × crit factor
--   per mana        = expected ÷ mana cost
--   per second      = expected ÷ the time it takes before you can cast it again
--                     (cast time, the 1.5 sec global cooldown, or the cooldown,
--                     whichever is longest)
--
-- The tooltip numbers already include your spell power in Forever, so no
-- spell power is added on top.

local _, ns = ...
local M = {}
ns.SpellMath = M
local H = ns.HitCrit

-- How long one cast "costs" you before you can do it again, in seconds.
function M.RepeatTime(rank)
    return math.max(rank.cast or 0, H.RULES.gcd, rank.cooldown or 0)
end

-- Damage. Returns nil if the tooltip couldn't be read.
function M.CalcDamage(spell, rank, p)
    local d = rank.damage
    if not d or not rank.mana or rank.mana <= 0 then return nil end
    local c = { mana = rank.mana }
    c.spellPart = ((d.min or 0) + (d.max or 0)) / 2
    c.weaponPart = 0
    if d.weaponPct then
        if not (p.weaponMin and p.weaponMax) then return nil end
        c.weaponAvg = (p.weaponMin + p.weaponMax) / 2
        c.weaponPart = c.weaponAvg * d.weaponPct / 100
    end
    c.avg = c.spellPart + c.weaponPart
    if spell.kind == "strike" then
        c.land = H.MeleeLand(p)
        c.crit = p.meleeCrit or 0
        c.critBonus = H.RULES.meleeCritBonus
    else
        c.land = H.SpellLand(p)
        c.crit = p.spellCrit or 0
        c.critBonus = H.RULES.spellCritBonus
    end
    c.critFactor = H.CritFactor(c.crit, c.critBonus)
    c.expected = c.avg * c.land * c.critFactor
    c.dpm = c.expected / c.mana
    c.time = M.RepeatTime(rank)
    c.dps = c.expected / c.time
    if p.mana and p.mana > 0 then c.manaPct = c.mana / p.mana * 100 end
    return c
end

-- Healing. Heals never miss. Returns nil if the tooltip couldn't be read.
function M.CalcHeal(spell, rank, p)
    local h = rank.heal
    if not h then return nil end
    local c = {}
    if h.maxHealth then
        -- Lay on Hands: heals for your max health and uses ALL your mana.
        if not (p.health and p.mana and p.mana > 0) then return nil end
        c.avg = p.health
        c.mana = p.mana
        c.allMana = true
        c.crit, c.critFactor = 0, 1
    else
        if not rank.mana or rank.mana <= 0 then return nil end
        c.mana = rank.mana
        c.avg = ((h.min or 0) + (h.max or 0)) / 2
        c.crit = p.spellCrit or 0
        c.critBonus = H.RULES.healCritBonus
        c.critFactor = H.CritFactor(c.crit, c.critBonus)
    end
    c.expected = c.avg * c.critFactor
    c.hpm = c.expected / c.mana
    c.time = M.RepeatTime(rank)
    c.hps = c.expected / c.time
    if p.mana and p.mana > 0 then c.manaPct = c.mana / p.mana * 100 end
    return c
end

-- A low rank is "useful" if it gives at least half the per-second output of
-- that spell's top rank. Otherwise it's cheap but too slow to matter.
-- entries = { { spell, rank, c } }, field = "dps" or "hps"
function M.MarkUseful(entries, field)
    local top = {}
    for _, e in ipairs(entries) do
        if e.c and not e.locked then
            local k = e.spell.key
            if not top[k] or e.rank.rank > top[k].rank.rank then top[k] = e end
        end
    end
    for _, e in ipairs(entries) do
        if e.c then
            local t = top[e.spell.key]
            e.c.useful = not t or e.c[field] >= t.c[field] * 0.5
        end
    end
end

-- The best per mana among useful ranks. If two are within 3% per mana, the
-- one that does more per cast wins. ok(e) can skip entries.
function M.PickBest(entries, field, ok)
    local best
    for _, e in ipairs(entries) do
        if e.c and e.c.useful and not e.c.allMana and (not ok or ok(e)) then
            if not best then
                best = e
            else
                local a, b = e.c[field], best.c[field]
                if a > b * 1.03 or (a >= b * 0.97 and e.c.expected > best.c.expected) then best = e end
            end
        end
    end
    return best
end
