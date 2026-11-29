-- Silver Hand Libram: Seal and Judgement math
--
-- For every Seal you know, per MINUTE of fighting:
--   swings      = 60 ÷ your weapon speed (the Crusader makes you swing faster)
--   seal damage = what the Seal adds to each swing × swings that land
--   judgement   = Judgement's damage × 6 (one every 10 sec cooldown) × chance to land
--   mana        = the Seal 2 times (it lasts 30 sec) + Judgement 6 times
--   per mana    = (seal damage + judgement) ÷ mana
--
-- Your plain weapon swings do the same damage whatever Seal you have on,
-- so they aren't counted. Only what the Seal ADDS is counted.
--
-- 🔶 Guesses (Classic rules, kept in Math/HitCrit.lua):
--   * Seal of Righteousness and Fury damage on a swing can't crit.
--   * Seal of Command goes off 7 times a minute, whatever your weapon speed.
--   * Seal of the Crusader: faster swings that each do less = same damage,
--     so only its attack power counts (14 attack power = 1 damage per second).
--   * Judgement crits for double, using your melee crit.

local _, ns = ...
local H = ns.HitCrit
local M = {}
ns.SealMath = M

-- How often you cast Judgement in a minute, from its cooldown.
local function judgeTimes(judgement)
    local cd = judgement and judgement.cooldown or 10
    if cd <= 0 then cd = 10 end
    return 60 / cd
end

-- Works out one Seal. Returns c (a table of numbers) or nil, why.
--   e = { seal, rank, parts } from SealData.Known()
--   judgement = the Judgement rank (or nil if you don't know it yet)
--   extra = (Sim Lab only) damage to add from more spell power:
--           { swing = +x per swing, judge = +y per Judgement, proc = +z per Command hit }
function M.Calc(e, p, judgement, extra)
    extra = extra or {}
    local seal, rank, parts = e.seal, e.rank, e.parts
    if not rank then return nil, "not learned yet" end
    if seal.kind ~= "damage" then return nil, "doesn't add damage" end
    if not (p.weaponSpeed and p.weaponSpeed > 0 and p.weaponMin and p.weaponMax) then
        return nil, "no weapon found"
    end
    local R = H.RULES
    local c = { lines = {} }
    c.speed = p.weaponSpeed
    c.swings = 60 / c.speed
    c.land = H.MeleeLand(p)
    c.weaponAvg = (p.weaponMin + p.weaponMax) / 2
    c.crit = p.meleeCrit or 0
    c.meleeCritFactor = H.CritFactor(c.crit, R.meleeCritBonus)

    -- 1. What the Seal adds to your swings, per minute.
    if parts.weaponPct then
        -- Seal of Command: a chance on each swing for an extra hit.
        c.chance = math.min(1, R.commandPpm * c.speed / 60)
        c.procHit = c.weaponAvg * parts.weaponPct / 100 + (extra.proc or 0)
        c.perSwing = c.chance * c.procHit * c.meleeCritFactor
        c.sealPerMin = c.perSwing * c.swings * c.land
        c.how = "command"
    elseif parts.swing then
        -- Righteousness / Fury: a little Holy damage on every swing.
        c.perSwing = ((parts.swing.min or 0) + (parts.swing.max or 0)) / 2 + (extra.swing or 0)
        c.sealPerMin = c.perSwing * c.swings * c.land
        c.how = "flat"
    elseif parts.ap then
        -- The Crusader: more attack power, and faster swings that each do less.
        c.dpsGain = parts.ap / R.apPerDps
        c.sealPerMin = c.dpsGain * 60 * c.land * c.meleeCritFactor
        c.swings = c.swings * (1 + (parts.faster or 0) / 100)
        c.perSwing = c.sealPerMin / c.swings / c.land
        c.how = "ap"
    else
        return nil, "couldn't read the tooltip"
    end

    -- 2. Judgement, used every time it's ready.
    c.judgeTimes = judgeTimes(judgement)
    c.judgeMana = judgement and judgement.mana or 0
    c.judgeLand = H.RangedLand(p)
    if parts.judge then
        c.judgeAvg = ((parts.judge.min or 0) + (parts.judge.max or 0)) / 2 + (extra.judge or 0)
        c.judgeHit = c.judgeAvg * c.judgeLand * c.meleeCritFactor
    else
        c.judgeAvg, c.judgeHit = 0, 0
    end
    c.judgePerMin = judgement and (c.judgeHit * c.judgeTimes) or 0

    -- 3. Mana per minute.
    c.duration = parts.duration or 30
    c.sealMana = rank.mana or 0
    c.sealManaPerMin = c.sealMana * 60 / c.duration
    c.judgeManaPerMin = judgement and (c.judgeMana * c.judgeTimes) or 0
    c.manaPerMin = c.sealManaPerMin + c.judgeManaPerMin

    -- 4. Totals.
    c.perMin = c.sealPerMin + c.judgePerMin
    c.dps = c.perMin / 60
    c.perMana = c.manaPerMin > 0 and c.perMin / c.manaPerMin or 0
    return c
end

-- Works out every Seal you know. Returns the list and the best one
-- (most damage per minute among damage Seals).
function M.All(p)
    local list = ns.SealData.Known()
    local judgement = ns.SealData.Judgement()
    local best
    for _, e in ipairs(list) do
        e.c, e.why = M.Calc(e, p, judgement)
        if e.c and (not best or e.c.perMin > best.c.perMin) then best = e end
    end
    return list, best, judgement
end
