-- Silver Hand Libram: Spell Power Test
--
-- The question: how much of your spell power does each Seal, strike and
-- spell really get in Forever? (The "coefficient". 0.10 = 10%.)
--
-- The trick: Forever's tooltips already include your spell power. So:
--   1. Press "Read Before". The addon saves every tooltip number and your
--      spell power and bonus healing.
--   2. Put on (or take off) gear with spell power or healing.
--   3. Press "Read After". It reads everything again.
--   change in the tooltip ÷ change in spell power = the coefficient.
-- No fighting, no typing, no luck. The only fuzz is that tooltips round to
-- whole numbers, so a bigger spell power change gives a more exact answer.
--
-- Damage parts use your Holy spell power. Heal parts use your bonus healing.
-- C# comparison: a static class with a few methods and saved data in db.

local _, ns = ...
local T = {}
ns.SPTest = T
local f = function(...) return ns.fmt(...) end

T.RULES = {
    goodMargin = 0.01,   -- ± this or less = "good"
    okMargin = 0.03,     -- ± this or less = "ok", more = "rough"
}

-- What the game files say (🟡 one site, ForeverDiff). Shown next to your
-- result so you can see who's right. Seal of Righteousness rank 1:
-- "1 (+8.0325% of SP) to 5 (+12.6% of SP)" = 10.3% on average.
T.GAME_FILES = {
    ["Seal of Righteousness:swing"] = (0.080325 + 0.126) / 2,
}

-- One thing to measure.
--   id    = "Holy Light:2:heal"
--   name, rank, part ("damage", "heal", "swing", "judge"), uses = "spell" or "heal"
--   min, max = the tooltip numbers right now
local function target(name, rank, part, mm, icon)
    if not (mm and mm.min and mm.max) then return nil end
    return {
        id = name .. ":" .. rank .. ":" .. part, key = name .. ":" .. part,
        name = name, rank = rank, part = part, icon = icon,
        uses = part == "heal" and "heal" or "spell",
        min = mm.min, max = mm.max, avg = (mm.min + mm.max) / 2,
    }
end

T.PART_NAMES = { damage = "damage", heal = "healing", swing = "per swing", judge = "Judgement" }

-- Everything you can measure right now: your highest rank of each.
function T.Targets()
    local SD, list, seen = ns.SpellData, {}, {}
    local function add(t) if t and not seen[t.id] then seen[t.id] = true; list[#list + 1] = t end end
    for _, e in ipairs(ns.SealData.Known()) do
        if e.rank and e.parts then
            add(target(e.seal.name, e.rank.rank, "swing", e.parts.swing, e.rank.icon))
            add(target(e.seal.name, e.rank.rank, "judge", e.parts.judge, e.rank.icon))
        end
    end
    for _, s in ipairs(SD.SPELLS) do
        local ranks = SD.Ranks(s.sameAs or s.key)
        local r = ranks[#ranks]
        if r then
            if s.kind == "heal" then
                if r.heal and not r.heal.maxHealth then add(target(s.name, r.rank, "heal", r.heal, r.icon)) end
            else
                add(target(s.name, r.rank, "damage", r.damage, r.icon))
            end
        end
    end
    return list
end

-- Your spell power and bonus healing now (nil if the game hides them).
function T.Power()
    local p = ns.Profile.Player()
    if ns.inCombat() then return nil end
    return { spell = p.spellPower, heal = p.healing }
end

local function db()
    local d = ns.db()
    d.spTest = d.spTest or {}
    d.coefSaved = d.coefSaved or {}
    return d
end

-- Saves every tooltip number and your power as "before" or "after".
-- Returns how many numbers were saved, or nil + a message.
function T.Read(which)
    local power = T.Power()
    if not (power and power.spell) then
        return nil, "The game hides your spell power in combat. Try again after the fight."
    end
    ns.SpellData.Reset()   -- read fresh tooltips, not old ones
    local snap = { spell = power.spell, heal = power.heal or 0, values = {}, when = date and date("%H:%M") or "" }
    local n = 0
    for _, t in ipairs(T.Targets()) do
        snap.values[t.id] = { min = t.min, max = t.max }
        n = n + 1
    end
    db().spTest[which] = snap
    ns.refresh("sptest")
    return n
end

function T.Snapshot(which) return db().spTest[which] end

function T.Clear()
    db().spTest = {}
    ns.refresh("sptest")
end

local function isWhole(v) return math.abs(v - math.floor(v + 0.5)) < 1e-6 end

-- The result for one target. Returns r = { verdict = "wait" | "same" |
-- "good" | "ok" | "rough", coef, margin, dPower, before, after, why }.
function T.Result(t)
    local b, a = T.Snapshot("before"), T.Snapshot("after")
    local r = { before = b and b.values[t.id], after = a and a.values[t.id] }
    if not (r.before and r.after) then
        r.verdict = "wait"
        r.why = (b and a) and "Not in both readings (learned it in between?)" or "Needs a Before and an After reading"
        return r
    end
    local field = t.uses == "heal" and "heal" or "spell"
    r.dPower = (a[field] or 0) - (b[field] or 0)
    r.dAvg = ((r.after.min + r.after.max) - (r.before.min + r.before.max)) / 2
    if r.dPower == 0 then
        r.verdict = "same"
        r.why = t.uses == "heal" and "Your bonus healing didn't change between the readings"
            or "Your spell power didn't change between the readings"
        return r
    end
    r.coef = r.dAvg / r.dPower
    -- Each end of each tooltip can be rounded by 0.5, so the change in the
    -- average can be off by up to 1.
    local whole = isWhole(r.before.min) and isWhole(r.before.max) and isWhole(r.after.min) and isWhole(r.after.max)
    r.margin = (whole and 1 or 0.02) / math.abs(r.dPower)
    local R = T.RULES
    r.verdict = (r.margin <= R.goodMargin and "good") or (r.margin <= R.okMargin and "ok") or "rough"
    r.gameFiles = T.GAME_FILES[t.key]
    return r
end

-- Saves every good or ok result, so the Sim Lab can use it.
-- Returns how many were saved.
function T.SaveAll()
    local n = 0
    for _, t in ipairs(T.Targets()) do
        local r = T.Result(t)
        if r.verdict == "good" or r.verdict == "ok" then
            db().coefSaved[t.key] = {
                coef = r.coef, margin = r.margin, dPower = r.dPower, rank = t.rank,
                name = t.name, part = t.part, date = date and date("%Y-%m-%d") or nil,
            }
            n = n + 1
        end
    end
    if n > 0 then ns.say(("saved %d spell power result(s). The Sim Lab uses them now."):format(n)) end
    ns.refresh("sptest")
    return n
end

-- A saved coefficient for "Seal of Righteousness:swing" (or nil).
function T.Saved(key) return db().coefSaved[key] end

function T.Forget(key)
    db().coefSaved[key] = nil
    ns.refresh("sptest")
end

-- One line for chat, e.g. "Seal of Righteousness per swing: 0.103 ± 0.010".
function T.Line(t, r)
    return ("%s R%d %s: %s ± %s"):format(t.name, t.rank, T.PART_NAMES[t.part] or t.part, f(r.coef, 3), f(r.margin, 3))
end
