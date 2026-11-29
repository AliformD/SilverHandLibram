-- Silver Hand Libram: Paladin spells, read from the game
--
-- This file finds every rank of every Paladin spell in YOUR spellbook and
-- reads its numbers (mana, cast time, cooldown, damage or healing) from the
-- game's own tooltip. No numbers are typed in here: if Blizzard changes a
-- spell, the addon sees it the next time you open the window.
--
-- Forever's tooltips already include your spell power (Angel saw this on
-- the Shaman too), so the damage in a tooltip is the damage you really do.

local _, ns = ...
local SD = {}
ns.SpellData = SD

-- The spells the Spells and Healing tabs show.
--   key   = short name the code uses
--   kind  = "strike" (uses your weapon), "spell" (damage), "heal"
--   note  = a short reminder shown under the name
--   heal / damage = true when the spell does both (Holy Shock)
SD.SPELLS = {
    { key = "HS",   name = "Holy Strike",     kind = "strike" },
    { key = "EXO",  name = "Exorcism",        kind = "spell", note = "Undead and Demons only" },
    { key = "CONS", name = "Consecration",    kind = "spell", note = "1 enemy counted" },
    { key = "HOW",  name = "Hammer of Wrath", kind = "spell", note = "enemy below 20% health" },
    { key = "SHOCK",name = "Holy Shock",      kind = "spell", alsoHeal = true },
    { key = "HW",   name = "Holy Wrath",      kind = "spell", note = "Undead and Demons only, 1 counted" },

    { key = "HL",   name = "Holy Light",      kind = "heal" },
    { key = "FOL",  name = "Flash of Light",  kind = "heal" },
    { key = "SHOCKH", name = "Holy Shock",    kind = "heal", sameAs = "SHOCK" },
    { key = "VIGIL",name = "Light's Vigil",   kind = "heal", note = "heals the whole party; 1 person counted" },
    { key = "LOH",  name = "Lay on Hands",    kind = "heal", note = "uses all your mana" },
}
SD.BY_KEY = {}
for _, s in ipairs(SD.SPELLS) do SD.BY_KEY[s.key] = s end

---------------------------------------------------------------------------
-- Reading text
---------------------------------------------------------------------------

-- "1,234" -> 1234
local function num(s)
    if not s then return nil end
    return tonumber((s:gsub(",", "")))
end
SD.num = num

local function strip(s)
    if type(s) ~= "string" then return nil end
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\r", ""))
end

-- All tooltip lines of a spell as plain text, plus the description.
-- Returns lines (list) and desc (the long text).
function SD.Tooltip(spellID)
    local lines = {}
    local data = C_TooltipInfo and ns.try(C_TooltipInfo.GetSpellByID, spellID)
    if type(data) == "table" and type(data.lines) == "table" then
        for _, l in ipairs(data.lines) do
            local left, right = strip(ns.clean(l.leftText)), strip(ns.clean(l.rightText))
            if left and left ~= "" then lines[#lines + 1] = left end
            if right and right ~= "" then lines[#lines + 1] = right end
        end
    end
    local desc = C_Spell and strip(ns.clean(ns.try(C_Spell.GetSpellDescription, spellID)))
    if (not desc or desc == "") and #lines > 0 then desc = lines[#lines] end
    return lines, desc
end

-- Cooldown in seconds from lines like "10 sec cooldown" or "20 min cooldown".
function SD.ParseCooldown(lines)
    for _, l in ipairs(lines or {}) do
        local n, unit = l:match("([%d%.]+) (%a+) cooldown")
        n = tonumber(n)
        if n then
            if unit == "min" then return n * 60 end
            if unit == "sec" then return n end
            if unit == "hr" or unit == "hour" then return n * 3600 end
        end
    end
    return nil
end

-- Reads damage numbers from a tooltip text. Returns a table or nil:
--   { min, max }                         plain damage ("129 to 139 Holy damage")
--   { weaponPct = 25, min = 2, max = 4 } Holy Strike style
--   { min, max, over = 8 }               damage spread over 8 sec (Consecration)
function SD.ParseDamage(desc)
    if not desc then return nil end
    -- Holy Strike: "causes 25% weapon damage plus an additional 2 to 4 as Holy damage"
    local pct, a, b = desc:match("(%d+)%% weapon damage plus an additional ([%d,]+) to ([%d,]+)")
    if pct then return { weaponPct = tonumber(pct), min = num(a), max = num(b) } end
    pct, a = desc:match("(%d+)%% weapon damage plus an additional ([%d,]+)")
    if pct then return { weaponPct = tonumber(pct), min = num(a), max = num(a) } end
    -- "X to Y Holy damage" (first one; for Holy Shock that's the enemy part)
    a, b = desc:match("([%d,]+) to ([%d,]+) Holy damage")
    if a then return { min = num(a), max = num(b) } end
    -- "X Holy damage over N sec"
    a, b = desc:match("([%d,]+) Holy damage over ([%d%.]+) sec")
    if a then return { min = num(a), max = num(a), over = tonumber(b) } end
    a = desc:match("([%d,]+) Holy damage")
    if a then return { min = num(a), max = num(a) } end
    return nil
end

-- Reads healing numbers. Returns { min, max } or { maxHealth = true } (Lay on Hands).
function SD.ParseHeal(desc)
    if not desc then return nil end
    if desc:find("maximum health", 1, true) and desc:lower():find("heals", 1, true) then
        return { maxHealth = true }
    end
    -- Holy Shock: "... or 110 to 118 healing to an ally"
    local a, b = desc:match("or ([%d,]+) to ([%d,]+) healing")
    if a then return { min = num(a), max = num(b) } end
    -- "Heals a friendly target for 42 to 51", "heals the target and their party for 315 to 333"
    a, b = desc:match("[Hh]eals? [^%d]-for ([%d,]+) to ([%d,]+)")
    if a then return { min = num(a), max = num(b) } end
    a, b = desc:match("([%d,]+) to ([%d,]+) healing")
    if a then return { min = num(a), max = num(b) } end
    return nil
end

---------------------------------------------------------------------------
-- Your spellbook
---------------------------------------------------------------------------

-- Walks the spellbook. Returns { [name] = { list of spellIDs in book order } }
local function spellbook()
    local found = {}
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return found end
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local lines = ns.try(C_SpellBook.GetNumSpellBookSkillLines) or 0
    for line = 1, lines do
        local info = ns.try(C_SpellBook.GetSpellBookSkillLineInfo, line)
        if type(info) == "table" and info.itemIndexOffset and info.numSpellBookItems then
            for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = ns.try(C_SpellBook.GetSpellBookItemInfo, i, bank)
                if type(item) == "table" and item.spellID and item.name and not item.isPassive then
                    found[item.name] = found[item.name] or {}
                    table.insert(found[item.name], { id = item.spellID, sub = item.subName })
                end
            end
        end
    end
    return found
end

local function manaCost(spellID, lines)
    local costs = C_Spell and ns.try(C_Spell.GetSpellPowerCost, spellID)
    if type(costs) == "table" then
        for _, c in ipairs(costs) do
            if c.name == "MANA" or c.type == 0 then
                local v = ns.clean(c.cost)
                if v then return v end
            end
        end
    end
    for _, l in ipairs(lines or {}) do
        local m = l:match("^([%d,]+) Mana")
        if m then return num(m) end
    end
    return nil
end

-- Reads one rank. Returns a table with everything the math needs.
function SD.ReadRank(spellID, sub)
    local r = { id = spellID }
    local info = C_Spell and ns.try(C_Spell.GetSpellInfo, spellID)
    if type(info) == "table" then
        r.name = ns.clean(info.name)
        r.cast = (tonumber(ns.clean(info.castTime)) or 0) / 1000
        r.icon = ns.clean(info.iconID)
    end
    r.rank = tonumber(tostring(sub or ""):match("(%d+)")) or 1
    r.lines, r.desc = SD.Tooltip(spellID)
    r.mana = manaCost(spellID, r.lines)
    r.cooldown = SD.ParseCooldown(r.lines)
    r.level = C_Spell and ns.clean(ns.try(C_Spell.GetSpellLevelLearned, spellID))
    if r.level == 0 then r.level = nil end
    r.damage = SD.ParseDamage(r.desc)
    r.heal = SD.ParseHeal(r.desc)
    return r
end

-- Every rank you know of a spell (by its name), lowest rank first.
local cache
function SD.RanksOf(name)
    cache = cache or {}
    if cache[name] then return cache[name] end
    local book = SD.book or spellbook()
    SD.book = book
    local list = {}
    for _, e in ipairs(book[name] or {}) do
        list[#list + 1] = SD.ReadRank(e.id, e.sub)
    end
    table.sort(list, function(a, b) return a.rank < b.rank end)
    cache[name] = list
    return list
end

-- Same, by the short key from SD.SPELLS ("HS", "HL"...).
function SD.Ranks(key)
    local spell = SD.BY_KEY[key]
    if not spell then return {} end
    return SD.RanksOf(spell.name)
end

-- Your highest rank of a spell, or nil if you don't know it.
function SD.Top(name)
    local list = SD.RanksOf(name)
    return list[#list]
end

-- Forget what was read (after you learn a spell, level up, or change gear).
function SD.Reset()
    cache = nil
    SD.book = nil
end

-- Tooltips change with gear (spell power), level and new spells, so read
-- them again whenever the game says something changed. This runs before
-- the window redraws, because it's registered first.
ns.onRefresh(function(reason)
    if reason ~= "settings" then SD.Reset() end
end)
