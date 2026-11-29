-- Silver Hand Libram: your character's numbers
--
-- Reads your stats from the game into one table, so the math files don't
-- have to ask the game themselves. Like a C# class with only fields.
-- Anything the game hides (secret in combat) or doesn't have comes back nil.

local _, ns = ...
local P = {}
ns.Profile = P

local HOLY = 2   -- the game's number for the Holy school

local function first(fn, ...)
    local v = ns.clean(ns.try(fn, ...))
    return type(v) == "number" and v or nil
end

function P.Player()
    local p = { level = UnitLevel("player") or 1 }
    p.health = first(UnitHealthMax, "player")
    p.mana = first(UnitPowerMax, "player", 0)

    -- Weapon: UnitDamage gives the damage of one swing, with your attack power
    -- already added in (that's what the character sheet shows).
    local lo, hi = ns.try(UnitDamage, "player")
    p.weaponMin, p.weaponMax = ns.clean(lo), ns.clean(hi)
    p.weaponSpeed = first(UnitAttackSpeed, "player")
    local base, pos, neg = ns.try(UnitAttackPower, "player")
    base, pos, neg = ns.clean(base), ns.clean(pos), ns.clean(neg)
    if base then p.attackPower = base + (pos or 0) + (neg or 0) end

    p.spellPower = first(GetSpellBonusDamage, HOLY) or 0
    p.healing = first(GetSpellBonusHealing) or 0
    p.meleeCrit = first(GetCritChance)
    p.spellCrit = first(GetSpellCritChance, HOLY)
    p.meleeHit = first(GetHitModifier) or 0
    p.spellHit = first(GetSpellHitModifier) or 0
    p.rangedHit = first(GetRangedHitModifier) or p.meleeHit

    -- Strength, Agility, Stamina, Intellect, Spirit as the sheet shows them.
    for key, i in pairs({ str = 1, agi = 2, sta = 3, int = 4, spi = 5 }) do
        local _, eff = ns.try(UnitStat, "player", i)
        p[key] = ns.clean(eff)
    end
    -- Mana back per second: when not casting, and while casting.
    local rb, rc = ns.try(GetManaRegen)
    p.regenBase, p.regenCasting = ns.clean(rb), ns.clean(rc)
    p.armor = select(2, ns.try(UnitArmor, "player"))
    p.armor = ns.clean(p.armor)

    -- Tank numbers.
    p.dodge = first(GetDodgeChance)
    p.parry = first(GetParryChance)
    p.block = first(GetBlockChance)
    p.blockValue = first(GetShieldBlock)
    p.defense, p.defenseFrom = P.Defense(p.level)
    p.hasShield = P.HasShield()
    return p
end

-- Your Defense skill. Forever has no UnitDefense (Angel's export), so we try
-- other ways. Returns the number and where it came from:
--   "game"     = read from the game
--   "estimate" = 5 × your level (the most a skill can be without gear) 🔶
function P.Defense(level)
    if UnitDefense then
        local base, mod = ns.try(UnitDefense, "player")
        base, mod = ns.clean(base), ns.clean(mod)
        if type(base) == "number" then return base + (mod or 0), "game" end
    end
    -- Old style skill list ("Defense 30/30").
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, (ns.try(GetNumSkillLines) or 0) do
            local name, _, _, rank, _, mod = ns.try(GetSkillLineInfo, i)
            if name == DEFENSE or name == "Defense" then
                rank = ns.clean(rank)
                if type(rank) == "number" then return rank + (ns.clean(mod) or 0), "game" end
            end
        end
    end
    return 5 * (level or 1), "estimate"
end

-- True if you have a shield in your off hand (INVTYPE_SHIELD).
function P.HasShield()
    local link = ns.try(GetInventoryItemLink, "player", 17)
    if not link or not (C_Item and C_Item.GetItemInfoInstant) then return false end
    local loc = select(4, ns.try(C_Item.GetItemInfoInstant, link))
    return loc == "INVTYPE_SHIELD"
end

---------------------------------------------------------------------------
-- Items (for the Sim Lab's "try an item")
---------------------------------------------------------------------------

local function strip(s)
    if type(s) ~= "string" then return nil end
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function linesOf(data)
    local out = {}
    if type(data) == "table" and type(data.lines) == "table" then
        for _, l in ipairs(data.lines) do
            local left, right = strip(ns.clean(l.leftText)), strip(ns.clean(l.rightText))
            if left and left ~= "" then out[#out + 1] = left end
            if right and right ~= "" then out[#out + 1] = right end
        end
    end
    return out
end

local PRIMARY = { Strength = "str", Agility = "agi", Stamina = "sta", Intellect = "int", Spirit = "spi" }

-- Adds up the stats on one item's tooltip lines. Returns e.g. { str = 5, sp = 12 }.
-- Same reader as The Earthen Shrink, plus tank stats.
function P.ReadItemLines(lines, into)
    into = into or {}
    local function add(k, v) if v then into[k] = (into[k] or 0) + tonumber(v) end end
    for _, l in ipairs(lines or {}) do
        local low = l:lower()
        local n, stat = l:match("^%+(%d+) (%a+)$")
        if n and PRIMARY[stat] then add(PRIMARY[stat], n) end
        add("sp", low:match("spell power by (%d+)") or low:match("^%+(%d+) spell power")
            or low:match("magical spells and effects by up to (%d+)") or low:match("spell damage by up to (%d+)")
            or low:match("holy spells and effects by up to (%d+)"))
        add("heal", low:match("healing done by spells and effects by up to (%d+)") or low:match("^%+(%d+) healing")
            or low:match("increases healing done by up to (%d+)"))
        add("ap", low:match("attack power by (%d+)") or low:match("^%+(%d+) attack power"))
        add("crit", low:match("critical strike[%a ]-by (%d+)%%"))
        add("hit", low:match("chance to hit[%a ]-by (%d+)%%"))
        add("mp5", low:match("restores (%d+) mana per 5 sec") or low:match("^%+(%d+) mana per 5"))
        add("def", low:match("defense by (%d+)") or low:match("^%+(%d+) defense"))
        add("block", low:match("block value of your shield by (%d+)") or low:match("^(%d+) block$"))
        add("blockPct", low:match("chance to block attacks with a shield by (%d+)%%"))
        add("dodge", low:match("chance to dodge an attack by (%d+)%%"))
        add("parry", low:match("chance to parry an attack by (%d+)%%"))
        local arm = l:match("^(%d+) Armor$")
        if arm and not into.armor then into.armor = tonumber(arm) end
        local a, b = l:match("^(%d+) %- (%d+)%s+%a*%s*Damage")
        if a and not into.wMin then into.wMin, into.wMax = tonumber(a), tonumber(b) end
        local sp = l:match("Speed (%d+%.%d+)")
        if sp and not into.wSpeed then into.wSpeed = tonumber(sp) end
    end
    return into
end

-- The game's own stat list fills in what the text didn't give.
local STAT_KEYS = {
    ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta",
    ITEM_MOD_INTELLECT_SHORT = "int", ITEM_MOD_SPIRIT_SHORT = "spi",
    ITEM_MOD_SPELL_POWER_SHORT = "sp", ITEM_MOD_ATTACK_POWER_SHORT = "ap",
}
local function fillFromGameStats(link, s)
    if not (C_Item and C_Item.GetItemStats) then return end
    local t = ns.try(C_Item.GetItemStats, link)
    if type(t) ~= "table" then return end
    for key, k in pairs(STAT_KEYS) do
        local v = tonumber(ns.clean(t[key]))
        if v and not s[k] then s[k] = v end
    end
end

-- Stats of any item link. Returns the stats, and false if the game hasn't
-- loaded the item yet.
function P.LinkStats(link)
    local data = C_TooltipInfo and C_TooltipInfo.GetHyperlink and ns.try(C_TooltipInfo.GetHyperlink, link)
    local lines = linesOf(data)
    local s = P.ReadItemLines(lines)
    fillFromGameStats(link, s)
    s.name = link and link:match("%[(.-)%]")
    return s, #lines > 0
end

-- Stats of the item you wear in one slot ({} if empty), and its link.
function P.ItemStats(unit, slot)
    local link = ns.try(GetInventoryItemLink, unit, slot)
    if not link then return {}, nil end
    local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and ns.try(C_TooltipInfo.GetInventoryItem, unit, slot)
    local lines = linesOf(data)
    if #lines == 0 then return P.LinkStats(link), link end
    local s = P.ReadItemLines(lines)
    fillFromGameStats(link, s)
    s.name = link:match("%[(.-)%]")
    return s, link
end
