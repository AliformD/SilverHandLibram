-- Silver Hand Libram: Healing tab (healing per mana)
--
-- Every heal, every rank you know: mana, % of your mana bar, healing,
-- healing per mana and healing per second. The green tick = most healing
-- per mana among ranks that are still useful (low ranks that heal too slowly
-- are greyed out). Overhealing isn't counted.

local _, ns = ...
local W = ns.Widgets
local RL = ns.RankList
local f = function(...) return ns.fmt(...) end

local T = RL.New({
    tab = "healing",
    kinds = { heal = true },
    calc = function(spell, rank, p) return ns.SpellMath.CalcHeal(spell, rank, p) end,
    per = "hpm", rate = "hps", word = "Heal",
    barColor = { 1, 0.85, 0.45 },
    note = "Tick = most healing per mana. Grey = low rank. Hover a row for the math.",
    empty = "No heals found yet. Wait a few seconds, or type /shl check",

    chips = function(page, p, entries, best, fastest)
        page.chips[1]:Set("Bonus healing", f(p.healing or 0))
        page.chips[2]:Set("Most healing per mana", RL.Label(best, "hpm", 2), best and W.GREEN or nil)
        page.chips[3]:Set("Fastest healing", RL.Label(fastest, "hps", 1, "/s"))
    end,

    explain = function(tt, e, p)
        local c, h = e.c, e.rank.heal
        local lines = {}
        if c.allMana then
            lines[#lines + 1] = ("Heals for your max health: %s"):format(f(c.avg))
            lines[#lines + 1] = ("Uses all your mana (%s), so %s healing per mana"):format(f(c.mana), f(c.hpm, 2))
            lines[#lines + 1] = "Save it for emergencies. It isn't picked as \"best\"."
        else
            lines[#lines + 1] = ("Tooltip %s to %s = %s average"):format(f(h.min), f(h.max), f(c.avg, 1))
            lines[#lines + 1] = ("× crit (%s%% for +%d%%) = %s per cast"):format(f(c.crit, 1), c.critBonus * 100, f(c.expected, 1))
            lines[#lines + 1] = ("%s ÷ %s mana = %s healing per mana"):format(f(c.expected, 1), f(c.mana), f(c.hpm, 2))
            lines[#lines + 1] = ("%s ÷ %s sec = %s healing per second"):format(f(c.expected, 1), f(c.time, 1), f(c.hps, 1))
        end
        W.AddMath(tt, lines)
    end,
})

ns.Tabs = ns.Tabs or {}
ns.Tabs.healing = T
