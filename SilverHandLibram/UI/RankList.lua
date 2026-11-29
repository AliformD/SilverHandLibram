-- Silver Hand Libram: the shared page for the Spells and Healing tabs
--
-- Both tabs look the same: three number boxes at the top, then one list
-- grouped by spell, every rank you know, with a gold bar for "per mana".
-- Click a spell's title to fold its ranks away. Hover a row for the math.
-- This file builds that page once; SpellsTab.lua and HealingTab.lua just
-- say which spells and which math to use (like a base class in C#).

local _, ns = ...
local W = ns.Widgets
local RL = {}
ns.RankList = RL
local f = function(...) return ns.fmt(...) end
local DIM = { 0.45, 0.45, 0.45 }

-- cfg = {
--   tab = "spells",  kinds = { strike = true, spell = true },
--   calc = function(spell, rank, p) -> c,  per = "dpm" or "hpm",  rate = "dps" or "hps",
--   word = "Damage" or "Heal",  barColor = { r, g, b },
--   chips = function(page, p, entries, best, fastest),
--   explain = function(tt, e, p) adds the math lines to the hover tooltip,
--   note = "text at the bottom",  empty = "text when nothing is found",
-- }
function RL.New(cfg)
    local T = {}

    local COLS = {
        { title = "Mana", width = 46 },
        { title = "% Mana", width = 52 },
        { title = cfg.word, width = 60 },
        { title = "Per Mana", width = 62 },
        { title = cfg.rate:upper(), width = 52 },
    }

    function T.Build(page)
        local width = ns.UI.CONTENT_W
        page.chips = W.Chips(page, 3, width)
        page.list = W.List(page, width, 300, COLS, 4)
        page.list.frame:SetPoint("TOPLEFT", 0, -52)
        page.list:SetNameTitle(cfg.word == "Heal" and "Heal" or "Spell")

        page.note = W.OneLine(W.Text(page, "GameFontDisableSmall", nil, "LEFT"))
        page.note:SetPoint("BOTTOMLEFT", 0, 28)
        page.note:SetPoint("RIGHT", -120, 0)
        page.note:SetText(cfg.note)

        page.fold = W.Button(page, "Collapse all", 110)
        page.fold:SetPoint("BOTTOMRIGHT", 0, 22)
        page.fold:SetScript("OnClick", function()
            local groups = page.groups or {}
            W.FoldAll(cfg.tab, groups, W.AnyOpen(cfg.tab, groups))
            T.Update(page)
        end)
    end

    local function makeRow(e, p, best, maxPer)
        local spell, rank, c = e.spell, e.rank, e.c
        local dim = c and not c.useful
        local isBest = e == best
        local grey = dim and DIM or nil
        local timeText = (rank.cast or 0) > 0 and (f(rank.cast, 1) .. " sec cast") or "instant"
        local sub = "Rank " .. rank.rank .. " · " .. timeText
        if rank.cooldown then sub = sub .. " · " .. f(rank.cooldown) .. " sec cooldown" end
        if spell.note then sub = sub .. " · " .. spell.note end
        if c and not c.useful then sub = sub .. " · low rank" end
        if not c then sub = sub .. " · couldn't read the tooltip" end
        return {
            icon = rank.icon, badge = isBest, dim = dim,
            name = spell.name, nameColor = dim and DIM or (isBest and W.GREEN or nil),
            sub = sub,
            cols = {
                c and c.allMana and "all" or (c and f(c.mana)) or (rank.mana and f(rank.mana)) or "?",
                c and c.manaPct and (f(c.manaPct, 0) .. "%") or "?",
                c and f(c.expected) or "?",
                c and f(c[cfg.per], 2) or "?",
                c and f(c[cfg.rate], 1) or "?",
            },
            colColors = { grey, grey, grey or W.WHITE, isBest and W.GREEN or grey or W.WHITE, grey or W.WHITE },
            meter = c and maxPer > 0 and c[cfg.per] / maxPer or nil,
            meterColor = dim and DIM or cfg.barColor,
            tooltip = function(tt)
                tt:AddDoubleLine(spell.name, "Rank " .. rank.rank, 1, 1, 1, 0.6, 0.6, 0.6)
                tt:AddDoubleLine((rank.mana and f(rank.mana) or "?") .. " Mana", timeText, 1, 1, 1, 1, 1, 1)
                if rank.desc then tt:AddLine(rank.desc, 1, 0.82, 0, true) end
                tt:AddLine(" ")
                if c then
                    cfg.explain(tt, e, p)
                    tt:AddLine(" ")
                    tt:AddDoubleLine("% of your mana", f(c.manaPct or 0, 1) .. "%", 1, 0.82, 0, 1, 1, 1)
                    if p.mana and not c.allMana then
                        local casts = math.floor(p.mana / c.mana)
                        tt:AddDoubleLine("Casts per full mana bar", f(casts), 1, 0.82, 0, 1, 1, 1)
                        tt:AddDoubleLine(cfg.word .. " per full mana bar", f(casts * c.expected), 1, 0.82, 0, 0.12, 1, 0)
                    end
                else
                    tt:AddLine("The addon couldn't read this rank's numbers from the game. Type /shl check and send a screenshot.", 1, 0.3, 0.2, true)
                end
                W.AddNote(tt, "Mana, cast time, cooldown and the numbers in the tooltip come from the game (they already include your spell power). Miss, dodge and crit size are old Classic rules until we test them in Forever.")
            end,
        }
    end

    function T.Update(page)
        local p = ns.Profile.Player()
        local entries = {}
        for _, spell in ipairs(ns.SpellData.SPELLS) do
            if cfg.kinds[spell.kind] then
                for _, rank in ipairs(ns.SpellData.Ranks(spell.sameAs or spell.key)) do
                    entries[#entries + 1] = { spell = spell, rank = rank, c = cfg.calc(spell, rank, p) }
                end
            end
        end
        ns.SpellMath.MarkUseful(entries, cfg.rate)
        local best = ns.SpellMath.PickBest(entries, cfg.per)
        local maxPer, fastest = 0, nil
        for _, e in ipairs(entries) do
            if e.c and not e.c.allMana then
                maxPer = math.max(maxPer, e.c[cfg.per])
                if not fastest or e.c[cfg.rate] > fastest.c[cfg.rate] then fastest = e end
            end
        end
        cfg.chips(page, p, entries, best, fastest)

        local groups, byKey = {}, {}
        for _, e in ipairs(entries) do
            local g = byKey[e.spell.key]
            if not g then
                g = { key = e.spell.key, name = e.spell.name, icon = e.rank.icon, rows = {} }
                byKey[e.spell.key] = g
                groups[#groups + 1] = g
            end
            g.rows[#g.rows + 1] = makeRow(e, p, best, maxPer)
            if e == best then g.best = true end
        end
        page.groups = groups
        local rows = W.FoldedRows(cfg.tab, groups, function() T.Update(page) end)
        if #entries == 0 then rows[1] = { header = cfg.empty } end
        page.fold:SetShown(#entries > 0)
        page.fold:SetText(W.AnyOpen(cfg.tab, groups) and "Collapse all" or "Expand all")
        page.list:SetRows(rows)
    end

    return T
end

-- "Holy Strike R1: 1.78" for the chips at the top.
function RL.Label(e, field, decimals, suffix)
    if not e then return "-" end
    return ("%s R%d: %s%s"):format(e.spell.name, e.rank.rank, f(e.c[field], decimals), suffix or "")
end
