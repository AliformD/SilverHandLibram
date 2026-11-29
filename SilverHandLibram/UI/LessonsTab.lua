-- Silver Hand Libram: Lessons tab
--
-- A list of short lessons on the left. Click one to read it on the right.
-- The text lives in Data/Lessons.lua, so it's easy to change.

local _, ns = ...
local W = ns.Widgets
local T = {}
ns.Tabs = ns.Tabs or {}
ns.Tabs.lessons = T

local LIST_W = 230

-- "# Heading" lines become gold. Everything else stays as it is.
function T.Format(text)
    local out = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local head = line:match("^# (.*)")
        if head then
            out[#out + 1] = "\n|cffffd100" .. head .. "|r"
        else
            out[#out + 1] = line
        end
    end
    return table.concat(out, "\n")
end

function T.Build(page)
    local width = ns.UI.CONTENT_W
    page.list = W.List(page, LIST_W, 372, {})
    page.list.frame:SetPoint("TOPLEFT", 0, 0)
    page.list:SetNameTitle("Lesson")

    local box = W.Panel(page)
    box:SetPoint("TOPLEFT", LIST_W + 8, 0)
    box:SetSize(width - LIST_W - 8, 372)
    page.box = box

    page.title = W.Text(box, "GameFontNormalLarge", nil, "LEFT")
    page.title:SetPoint("TOPLEFT", 12, -10)
    page.title:SetPoint("RIGHT", -12, 0)
    page.loreText = W.Text(box, "GameFontDisableSmall", nil, "LEFT")
    page.loreText:SetPoint("TOPLEFT", 12, -32)
    page.loreText:SetPoint("RIGHT", -12, 0)

    local scroll = W.Create("ScrollFrame", nil, box, { "UIPanelScrollFrameTemplate", "ScrollFrameTemplate" })
    scroll:SetPoint("TOPLEFT", 8, -52)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    local child = CreateFrame("Frame", nil, scroll)
    local textW = width - LIST_W - 8 - 46
    child:SetSize(textW, 10)
    scroll:SetScrollChild(child)
    page.scroll, page.child = scroll, child

    page.body = W.Text(child, "GameFontHighlight", nil, "LEFT")
    page.body:SetPoint("TOPLEFT", 4, 0)
    page.body:SetWidth(textW - 8)
    if page.body.SetJustifyV then page.body:SetJustifyV("TOP") end
    if page.body.SetSpacing then page.body:SetSpacing(2) end
end

-- Which lesson is open (remembered between sessions).
local function currentId()
    local id = ns.db().lesson
    if not ns.LESSON_BY_ID[id] then id = ns.LESSONS[1].id end
    return id
end

function T.Show(page, id)
    local l = ns.LESSON_BY_ID[id] or ns.LESSONS[1]
    page.title:SetText(l.title)
    page.loreText:SetText(l.lore and ('"' .. l.lore .. '"') or "")
    page.body:SetText(T.Format(l.text))
    local h = page.body.GetStringHeight and page.body:GetStringHeight()
    page.child:SetHeight((tonumber(h) or 400) + 20)
    if page.scroll.SetVerticalScroll then page.scroll:SetVerticalScroll(0) end
    page.shown = l.id
end

function T.Update(page)
    local id = currentId()
    local rows = {}
    for _, l in ipairs(ns.LESSONS) do
        rows[#rows + 1] = {
            icon = l.icon, name = l.title, selected = l.id == id,
            sub = l.lore,
            cols = {},
            onClick = function()
                ns.db().lesson = l.id
                T.Update(page)
            end,
        }
    end
    page.list:SetRows(rows)
    T.Show(page, id)
end

-- Opens the Lessons tab on one lesson (the Seals tab's button uses this).
function T.Open(id)
    if ns.LESSON_BY_ID[id] then ns.db().lesson = id end
    ns.UI.Show("lessons")
end
