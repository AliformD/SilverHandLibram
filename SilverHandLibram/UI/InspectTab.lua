-- Silver Hand Libram: Inspect tab
--
-- Target another player and press "Inspect target". Shows their weapon,
-- which Seal works best with that weapon, the stats on their gear, each
-- item they wear, and their talents (if the game shares them).
-- "Post to chat" puts a short summary in YOUR chat box. You press Enter
-- to send it, so nothing is ever sent without you.
-- The reading part is in Inspect.lua.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.inspect = T
local f = function(...) return ns.fmt(...) end

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket",
    [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [18] = "Libram",
}

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.chips = W.Chips(page, 3, width)
    page.list = W.List(page, width, 296, { { title = "", width = 150 } })
    page.list.frame:SetPoint("TOPLEFT", 0, -52)
    page.list:SetNameTitle("")

    page.status = W.OneLine(W.Text(page, "GameFontHighlightSmall", nil, "LEFT"))
    page.status:SetPoint("TOPLEFT", page.list.frame, "BOTTOMLEFT", 0, -6)
    page.status:SetPoint("RIGHT", 0, 0)

    page.inspect = W.Button(page, "Inspect target", 140)
    page.inspect:SetPoint("BOTTOMRIGHT", -146, 22)
    page.inspect:SetScript("OnClick", function() ns.Inspect.Start("target") end)

    page.post = W.Button(page, "Post to chat", 140)
    page.post:SetPoint("BOTTOMRIGHT", 0, 22)
    page.post:SetScript("OnClick", function()
        if not page.message then return end
        -- Opens your chat box with the text in it. You press Enter to send.
        if ChatFrame_OpenChat then
            ChatFrame_OpenChat(page.message)
        else
            ns.say(page.message)
        end
    end)
end

function T.Update(page)
    local I = ns.Inspect
    page.status:SetText(I.status or "")
    local p = I.profile
    if not p then
        page.chips[1]:Set("Player", "-")
        page.chips[2]:Set("Best Seal for their weapon", "-")
        page.chips[3]:Set("Main hand", "-")
        page.list:SetRows({ { header = "Target a player and press Inspect target" } })
        page.message = nil
        if page.post.Disable then page.post:Disable() end
        return
    end
    local ret = I.BestSeal(p)
    page.chips[1]:Set("Player", ("%s (%s)%s"):format(p.name or "?", tostring(p.level or "?"), p.isPaladin and "" or " · not a Paladin"))
    page.chips[2]:Set("Best Seal for their weapon", ret and ret.seal and
        ((ret.seal.seal.name:gsub("^Seal of ", "")) .. ": " .. f(ret.seal.c.dps, 1) .. " DPS") or "-", ret and ret.seal and W.GREEN or nil)
    local w = p.weapon
    page.chips[3]:Set("Main hand", w and (f(w.min) .. "-" .. f(w.max) .. " @ " .. f(w.speed or 0, 1)) or "no weapon read")

    local rows = {}
    if ret and ret.seal then
        rows[#rows + 1] = { header = "Seals with their weapon (your Seal ranks and attack power)" }
        local list = ns.SealData.Known()
        local judgement = ns.SealData.Judgement()
        local q = ns.SimMath.Apply(ns.Profile.Player(), ns.SimMath.Empty(), p.weapon)
        for _, e in ipairs(list) do
            local c = e.seal.kind == "damage" and ns.SealMath.Calc(e, q, judgement)
            if c then
                local best = e.seal.key == ret.sealKey
                rows[#rows + 1] = {
                    icon = e.rank.icon or e.seal.icon, name = e.seal.name, badge = best,
                    nameColor = best and W.GREEN or nil, sub = e.seal.plain,
                    cols = { f(c.dps, 1) .. " DPS" }, colColors = { best and W.GREEN or W.WHITE },
                    tooltip = function(tt)
                        tt:AddLine(e.seal.name, 1, 1, 1)
                        tt:AddLine(("With a %s sec weapon: %s damage a minute from the Seal and Judgement."):format(f(w.speed, 1), f(c.perMin)), 1, 0.82, 0, true)
                        W.AddNote(tt, "Uses YOUR Seal ranks and attack power with THEIR weapon, because the game doesn't show another player's spells. Slow weapons favor Seal of Command.")
                    end,
                }
            end
        end
    end

    rows[#rows + 1] = { header = "Stats on their gear" }
    local gear = ns.Inspect.GearText(p.gear or {})
    rows[#rows + 1] = { name = gear ~= "" and gear or "No stats found on their gear", sub = "only what's written on the items",
        icon = "Interface\\Icons\\INV_Chest_Plate06", cols = { p.gear.armor and (f(p.gear.armor) .. " armor") or "" },
        tooltip = function(tt)
            tt:AddLine("Stats on their gear", 1, 1, 1)
            tt:AddLine(gear, 1, 0.82, 0, true)
            W.AddNote(tt, "The game doesn't tell addons another player's full stats (like their total spell power), so only the numbers written on their items are added up.")
        end }

    rows[#rows + 1] = { header = "Their talents" }
    if p.talents and #p.talents > 0 then
        for _, t in ipairs(p.talents) do
            rows[#rows + 1] = { name = t.name, sub = "", icon = "Interface\\Icons\\Ability_Paladin_ShieldoftheTemplar",
                cols = { t.rank .. (t.max and (" / " .. t.max) or "") } }
        end
    else
        rows[#rows + 1] = { name = p.talents and "No talent points" or "Couldn't read their talents", dim = true,
            sub = p.talents and "" or "the game may not share them with addons 🔶", cols = { "" } }
    end

    rows[#rows + 1] = { header = "What they wear" }
    for _, it in ipairs(p.items) do
        local text = ns.Inspect.GearText(it.stats)
        rows[#rows + 1] = {
            icon = it.icon, name = it.name or "?", sub = text ~= "" and text or "-",
            cols = { SLOT_NAMES[it.slot] or "" }, colColors = { W.GREY },
            tooltip = function(tt)
                if tt.SetHyperlink and it.link then tt:SetHyperlink(it.link) else tt:AddLine(it.name or "?", 1, 1, 1) end
            end,
        }
    end
    page.list:SetRows(rows)

    page.message = ns.Inspect.Message(p, ret)
    if page.post.Enable then page.post:Enable() end
end
