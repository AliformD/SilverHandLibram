-- Silver Hand Libram: SP Test tab
--
-- Two buttons: "Read Before" and "Read After". Change your spell power or
-- healing gear in between. The list then shows, for every Seal, strike,
-- spell and heal, how much of your spell power it really gets.
-- The math is in Math/SPTest.lua.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.coef = T

local f = function(...) return ns.fmt(...) end
local DIM = { 0.45, 0.45, 0.45 }

local COLS = {
    { title = "Before", width = 64 },
    { title = "After", width = 64 },
    { title = "Change", width = 54 },
    { title = "Per SP", width = 54 },
    { title = "±", width = 46 },
}

local VERDICT = {
    good = { "good", W.GREEN },
    ok = { "ok", W.GOLD },
    rough = { "rough", W.ORANGE },
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width)
    page.list = W.List(page, width, 290, COLS, 4)
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("Seal, strike or spell")

    page.msg = W.OneLine(W.Text(page, "GameFontHighlightSmall", nil, "LEFT"))
    page.msg:SetPoint("TOPLEFT", 0, -348)
    page.msg:SetPoint("RIGHT", 0, 0)

    local function say(text) page.msg:SetText(text or "") end
    page.before = W.Button(page, "1. Read Before", 120)
    page.before:SetPoint("BOTTOMLEFT", 0, 22)
    page.before:SetScript("OnClick", function()
        local n, err = ns.SPTest.Read("before")
        say(n and ("Saved %d numbers. Now change your spell power gear, then press 2."):format(n) or err)
    end)
    page.after = W.Button(page, "2. Read After", 120)
    page.after:SetPoint("LEFT", page.before, "RIGHT", 6, 0)
    page.after:SetScript("OnClick", function()
        local n, err = ns.SPTest.Read("after")
        say(n and ("Saved %d numbers. The results are in the list."):format(n) or err)
    end)
    page.save = W.Button(page, "Save results", 110)
    page.save:SetPoint("LEFT", page.after, "RIGHT", 6, 0)
    page.save:SetScript("OnClick", function()
        local n = ns.SPTest.SaveAll()
        say(n > 0 and ("Saved %d result(s). The Sim Lab uses them now."):format(n)
            or "Nothing good enough to save yet. Change your spell power by more between the readings.")
    end)
    page.clear = W.Button(page, "Start over", 100)
    page.clear:SetPoint("BOTTOMRIGHT", 0, 22)
    page.clear:SetScript("OnClick", function()
        ns.SPTest.Clear()
        say("Cleared. Press 1 to start.")
    end)
end

local function snapText(s)
    if not s then return "not read yet" end
    return ("%s SP, %s healing (%s)"):format(f(s.spell), f(s.heal), s.when or "")
end

local function range(v)
    if not v then return "-" end
    if v.min == v.max then return f(v.min) end
    return f(v.min) .. "-" .. f(v.max)
end

local function row(t, r, top)
    local saved = ns.SPTest.Saved(t.key)
    local v = VERDICT[r.verdict]
    local sub = ("Rank %d · %s · uses your %s"):format(t.rank, ns.SPTest.PART_NAMES[t.part] or t.part,
        t.uses == "heal" and "bonus healing" or "spell power")
    if v then sub = sub .. " · " .. v[1]
    elseif r.why then sub = sub .. " · " .. r.why end
    if saved then sub = sub .. (" · saved %s"):format(f(saved.coef, 3)) end
    local dim = not v
    return {
        icon = t.icon, name = t.name, sub = sub, dim = dim and r.verdict ~= "wait",
        nameColor = v and v[2] or nil,
        cols = {
            range(r.before), range(r.after),
            r.dAvg and ((r.dAvg >= 0 and "+" or "") .. f(r.dAvg, 1)) or "-",
            r.coef and f(r.coef, 3) or "-",
            r.margin and f(r.margin, 3) or "-",
        },
        colColors = { W.WHITE, W.WHITE, W.WHITE, v and v[2] or DIM, W.GREY },
        meter = r.coef and top > 0 and math.max(0, r.coef) / top or nil,
        meterColor = { 0.95, 0.75, 0.15 },
        tooltip = function(tt)
            tt:AddDoubleLine(t.name, "Rank " .. t.rank .. " · " .. (ns.SPTest.PART_NAMES[t.part] or t.part), 1, 1, 1, 0.6, 0.6, 0.6)
            tt:AddLine(" ")
            if r.coef then
                local word = t.uses == "heal" and "bonus healing" or "spell power"
                W.AddMath(tt, {
                    ("Tooltip average went from %s to %s (%s%s)"):format(
                        f((r.before.min + r.before.max) / 2, 1), f((r.after.min + r.after.max) / 2, 1), r.dAvg >= 0 and "+" or "", f(r.dAvg, 1)),
                    ("Your %s changed by %s%s"):format(word, r.dPower >= 0 and "+" or "", f(r.dPower)),
                    ("%s ÷ %s = %s per point (%s%%)"):format(f(r.dAvg, 1), f(r.dPower), f(r.coef, 3), f(r.coef * 100, 1)),
                    ("Tooltips round to whole numbers, so it's %s, give or take %s"):format(f(r.coef, 3), f(r.margin, 3)),
                })
                if r.gameFiles then
                    tt:AddLine(" ")
                    tt:AddDoubleLine("The game files say (🟡 one site)", f(r.gameFiles, 3), 1, 0.82, 0, 1, 1, 1)
                    local agree = math.abs(r.coef - r.gameFiles) <= r.margin
                    tt:AddLine(agree and "Your result agrees." or "Your result is different. Yours is what the game really does.",
                        agree and 0.12 or 1, agree and 1 or 0.5, agree and 0 or 0, true)
                end
                if r.verdict == "rough" then
                    W.AddNote(tt, ("Rough: change your %s by more (%s or more) for an exact answer."):format(word, f(1 / ns.SPTest.RULES.okMargin, 0)))
                end
            else
                tt:AddLine(r.why or "", 1, 0.82, 0, true)
            end
            if saved then
                tt:AddLine(" ")
                tt:AddDoubleLine("Saved result", f(saved.coef, 3) .. " ± " .. f(saved.margin, 3) .. " (" .. (saved.date or "?") .. ")", 1, 0.82, 0, 0.12, 1, 0)
            end
            W.AddNote(tt, "In Forever the tooltip already includes your spell power. So the change in the tooltip IS what your spell power adds. Your normal weapon part (Holy Strike) isn't counted, only the Holy part.")
        end,
    }
end

function T.Update(page)
    local power = ns.SPTest.Power()
    page.chips[1]:Set("Now", power and (f(power.spell or 0) .. " SP, " .. f(power.heal or 0) .. " healing") or "hidden in combat")
    page.chips[2]:Set("1. Before", snapText(ns.SPTest.Snapshot("before")))
    page.chips[3]:Set("2. After", snapText(ns.SPTest.Snapshot("after")))

    local list = ns.SPTest.Targets()
    local results, top = {}, 0
    for i, t in ipairs(list) do
        results[i] = ns.SPTest.Result(t)
        if results[i].coef then top = math.max(top, results[i].coef) end
    end
    local rows = {}
    if #list == 0 then
        rows[1] = { header = "Nothing to measure yet. Wait a few seconds, or type /shl check" }
    else
        rows[1] = { header = "How to: press 1, change your spell power gear, press 2" }
        for i, t in ipairs(list) do rows[#rows + 1] = row(t, results[i], top) end
    end
    page.list:SetRows(rows)
end
