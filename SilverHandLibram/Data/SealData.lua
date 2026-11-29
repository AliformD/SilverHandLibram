-- Silver Hand Libram: the Seals, read from the game
--
-- Like SpellData.lua, no damage numbers are typed in here. The addon finds
-- each Seal in your spellbook and reads its tooltip. A Seal's tooltip has
-- two parts:
--   1. what it adds to your swings ("granting each melee attack ...")
--   2. "Unleashing this Seal's energy ..." = what Judgement does with it
--
-- The text for Righteousness, the Crusader and Command is the real Forever
-- text from Angel's export (2026-11-29). The other Seals aren't learned yet,
-- so the reader tries the usual wordings and shows the tooltip if it can't.

local _, ns = ...
local SD = ns.SpellData
local SEAL = {}
ns.SealData = SEAL

-- Every Paladin Seal, in the order the Seals tab shows them.
--   kind = "damage": adds damage, gets a number and can be "best"
--   kind = "utility": does something else (stun, heal, mana), text only
--   plain = what it does, in simple words (shown under the name)
SEAL.LIST = {
    { key = "SOR",  name = "Seal of Righteousness", kind = "damage",
      plain = "Extra Holy damage on every swing", icon = "Interface\\Icons\\Ability_ThunderBolt" },
    { key = "SOC",  name = "Seal of Command",       kind = "damage",
      plain = "Sometimes a big extra Holy hit (Ret talent)", icon = "Interface\\Icons\\Ability_Warrior_InnerRage" },
    { key = "SOF",  name = "Seal of Fury",          kind = "damage",
      plain = "Holy damage every swing + a small shield (tanks)", icon = "Interface\\Icons\\Spell_Holy_SealOfFury" },
    { key = "SOTC", name = "Seal of the Crusader",  kind = "damage",
      plain = "More attack power, faster swings", icon = "Interface\\Icons\\Spell_Holy_HolySmite" },
    { key = "SOJ",  name = "Seal of Justice",       kind = "utility",
      plain = "Chance to stun", icon = "Interface\\Icons\\Spell_Holy_SealOfWrath" },
    { key = "SOL",  name = "Seal of Light",         kind = "utility",
      plain = "Chance to heal yourself", icon = "Interface\\Icons\\Spell_Holy_HealingAura" },
    { key = "SOW",  name = "Seal of Wisdom",        kind = "utility",
      plain = "Chance to get mana back", icon = "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
}
SEAL.BY_KEY = {}
for _, s in ipairs(SEAL.LIST) do SEAL.BY_KEY[s.key] = s end

local num = SD.num

-- Splits a Seal's text into the swing part and the Judgement part.
function SEAL.Split(desc)
    if not desc then return nil, nil end
    local at = desc:find("Unleashing", 1, true)
    if not at then return desc, nil end
    return desc:sub(1, at - 1), desc:sub(at)
end

-- Reads a Seal's tooltip. Returns a table (any part can be missing):
--   swing    = { min, max }       extra Holy damage per swing (Righteousness)
--   weaponPct = 70                chance of an extra hit = 70% weapon damage (Command)
--   ap = 31, faster = 40          attack power and swing speed (Crusader)
--   duration = 30                 seconds the Seal lasts
--   judge    = { min, max }       Holy damage Judgement does
--   judgeStun = { min, max }      Judgement damage if the target is stunned (Command)
--   judgeTaken = 23               Judgement makes the target take +23 Holy damage (Crusader)
function SEAL.Parse(desc)
    local out = {}
    if not desc then return out end
    local swing, judge = SEAL.Split(desc)

    -- How long it lasts: "for 30 sec" or "Lasts 30 sec"
    local dur = swing:match("for ([%d%.]+) sec") or swing:match("[Ll]asts ([%d%.]+) sec")
    out.duration = tonumber(dur)

    -- Swing part
    local pct = swing:match("(%d+)%% of normal weapon damage") or swing:match("(%d+)%% of weapon damage")
    if pct then out.weaponPct = tonumber(pct) end
    local a, b = swing:match("additional ([%d,]+) to ([%d,]+) Holy damage")
    if not a then a, b = swing:match("([%d,]+) to ([%d,]+) Holy damage") end
    if a then
        out.swing = { min = num(a), max = num(b) }
    else
        a = swing:match("additional ([%d,]+) Holy damage") or swing:match("([%d,]+) Holy damage")
        if a then out.swing = { min = num(a), max = num(a) } end
    end
    local ap = swing:match("granting ([%d,]+) melee attack power") or swing:match("([%d,]+) melee attack power")
    if ap then out.ap = num(ap) end
    local faster = swing:match("(%d+)%% faster")
    if faster then out.faster = tonumber(faster) end

    -- Judgement part
    if judge then
        a, b = judge:match("([%d,]+) to ([%d,]+) Holy damage")
        if a then out.judge = { min = num(a), max = num(b) } end
        a, b = judge:match("([%d,]+) to ([%d,]+) if the target is stunned")
        if a then out.judgeStun = { min = num(a), max = num(b) } end
        if not out.judge then
            a = judge:match("([%d,]+) Holy damage to")
            if a then out.judge = { min = num(a), max = num(a) } end
        end
        local taken = judge:match("Holy damage taken by up to ([%d,]+)") or judge:match("Holy damage taken by ([%d,]+)")
        if taken then out.judgeTaken = num(taken) end
    end
    return out
end

-- Every Seal: your highest rank (or nil if you don't know it) and its numbers.
-- Returns { { seal, rank, parts } } in SEAL.LIST order.
function SEAL.Known()
    local out = {}
    for _, s in ipairs(SEAL.LIST) do
        local rank = SD.Top(s.name)
        out[#out + 1] = { seal = s, rank = rank, parts = rank and SEAL.Parse(rank.desc) or nil }
    end
    return out
end

-- Your Judgement spell (mana and cooldown), or nil.
function SEAL.Judgement()
    return SD.Top("Judgement")
end
