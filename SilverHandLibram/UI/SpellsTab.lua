-- Silver Hand Libram: Spells tab (damage per mana)
--
-- Every damage spell and strike, every rank you know: mana, % of your mana
-- bar, damage, damage per mana and DPS. The green tick = best per mana.
-- DPS = damage per second if you use it every time it's ready, so
-- cooldowns count (Holy Strike every 10 sec).

local _, ns = ...
local W = ns.Widgets
local RL = ns.RankList
local f = function(...) return ns.fmt(...) end

local T = RL.New({
    tab = "spells",
    kinds = { strike = true, spell = true },
    calc = function(spell, rank, p) return ns.SpellMath.CalcDamage(spell, rank, p) end,
    per = "dpm", rate = "dps", word = "Damage",
    barColor = { 0.95, 0.75, 0.15 },
    note = "Tick = most damage per mana. Grey = low rank. DPS counts cooldowns. Hover a row for the math.",
    empty = "No damage spells found yet. Wait a few seconds, or type /shl check",

    chips = function(page, p, entries, best, fastest)
        page.chips[1]:Set("Holy spell power", f(p.spellPower or 0))
        page.chips[2]:Set("Most damage per mana", RL.Label(best, "dpm", 2), best and W.GREEN or nil)
        page.chips[3]:Set("Most damage per second", RL.Label(fastest, "dps", 1))
    end,

    explain = function(tt, e, p)
        local c, d = e.c, e.rank.damage
        local lines = {}
        if d.weaponPct then
            lines[#lines + 1] = ("Weapon swing %s to %s (avg %s) × %d%% = %s"):format(
                f(p.weaponMin), f(p.weaponMax), f(c.weaponAvg, 1), d.weaponPct, f(c.weaponPart, 1))
            lines[#lines + 1] = ("+ Holy %s to %s (avg %s) = %s per hit"):format(f(d.min), f(d.max), f(c.spellPart, 1), f(c.avg, 1))
        else
            lines[#lines + 1] = ("Tooltip %s to %s = %s average"):format(f(d.min), f(d.max), f(c.avg, 1))
            if d.over then lines[#lines + 1] = ("(spread over %s sec)"):format(f(d.over)) end
        end
        lines[#lines + 1] = ("× %s%% chance to land × crit (%s%% for +%d%%) = %s per use"):format(
            f(c.land * 100, 0), f(c.crit, 1), c.critBonus * 100, f(c.expected, 1))
        lines[#lines + 1] = ("%s ÷ %s mana = %s damage per mana"):format(f(c.expected, 1), f(c.mana), f(c.dpm, 2))
        lines[#lines + 1] = ("%s ÷ %s sec = %s DPS"):format(f(c.expected, 1), f(c.time, 1), f(c.dps, 1))
        W.AddMath(tt, lines)
    end,
})

ns.Tabs = ns.Tabs or {}
ns.Tabs.spells = T
