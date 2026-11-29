-- Silver Hand Libram: inspecting another player
--
-- Target someone, press "Inspect target". The game sends their gear (and
-- maybe their talents). We add up the stats on their gear and read their
-- weapon. The game won't tell addons another player's real stats, so only
-- what's ON their gear is shown. Same idea as The Earthen Shrink.
-- 🔶 The talent part is untested in Forever.

local _, ns = ...
local I = {}
ns.Inspect = I
local P = ns.Profile

I.profile = nil      -- the last player you inspected
I.status = "Target a player and press Inspect target."
local waitingFor     -- the GUID we asked the game to inspect

local function setStatus(s) I.status = s; ns.refresh("inspect") end

local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }

---------------------------------------------------------------------------
-- Talents (tries the old Classic way, then the new C_Traits way)
---------------------------------------------------------------------------

local INSPECT_CONFIG = Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1

local function spellName(id)
    if C_Spell and C_Spell.GetSpellName then return ns.try(C_Spell.GetSpellName, id) end
    local info = C_Spell and ns.try(C_Spell.GetSpellInfo, id)
    return type(info) == "table" and info.name or nil
end

-- Talents with points: list of { name, rank, max }, or nil if unreadable.
function I.Talents(unit)
    local out = {}
    if GetNumTalentTabs and GetNumTalents and GetTalentInfo then
        for tab = 1, (ns.try(GetNumTalentTabs, true) or 0) do
            for i = 1, (ns.try(GetNumTalents, tab, true) or 0) do
                local name, _, _, _, rank, maxRank = ns.try(GetTalentInfo, tab, i, true)
                if name and (rank or 0) > 0 then out[#out + 1] = { name = name, rank = rank, max = maxRank } end
            end
        end
        if #out > 0 then return out end
    end
    if not (C_Traits and C_Traits.GetConfigInfo) then return nil end
    if C_Traits.HasValidInspectData and not ns.try(C_Traits.HasValidInspectData) then return nil end
    local info = ns.try(C_Traits.GetConfigInfo, INSPECT_CONFIG)
    local trees = type(info) == "table" and info.treeIDs or nil
    if type(trees) ~= "table" then return nil end
    for _, tree in ipairs(trees) do
        for _, node in ipairs(ns.try(C_Traits.GetTreeNodes, tree) or {}) do
            local n = ns.try(C_Traits.GetNodeInfo, INSPECT_CONFIG, node)
            local rank = type(n) == "table" and (n.activeRank or n.currentRank or 0) or 0
            if rank > 0 and n.activeEntry then
                local e = ns.try(C_Traits.GetEntryInfo, INSPECT_CONFIG, n.activeEntry.entryID)
                local def = e and e.definitionID and ns.try(C_Traits.GetDefinitionInfo, e.definitionID)
                local name = def and def.spellID and spellName(def.spellID)
                if name then out[#out + 1] = { name = name, rank = rank, max = n.maxRanks } end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Building their numbers from their gear
---------------------------------------------------------------------------

function I.FromGear(unit, info)
    local p = { unit = unit, name = info.name, level = info.level, classFile = info.classFile, items = {} }
    p.isPaladin = info.classFile == "PALADIN"
    local g = {}
    for _, slot in ipairs(SLOTS) do
        local s, link = P.ItemStats(unit, slot)
        if link then
            p.items[#p.items + 1] = { slot = slot, link = link, name = s.name or link:match("%[(.-)%]"), stats = s,
                icon = ns.try(GetInventoryItemTexture, unit, slot) }
            for k, v in pairs(s) do
                if type(v) == "number" and k ~= "wMin" and k ~= "wMax" and k ~= "wSpeed" then g[k] = (g[k] or 0) + v end
            end
            if slot == 16 and s.wMin then
                p.weapon = { min = s.wMin, max = s.wMax, speed = s.wSpeed, name = s.name }
            end
        end
    end
    p.gear = g
    p.talents = I.Talents(unit)
    return p
end

-- Which Seal is best with THEIR weapon (your Seal ranks and attack power).
-- Returns the Ret result from the Sim Lab, or nil.
function I.BestSeal(p)
    if not (p and p.weapon and p.weapon.min and p.weapon.speed) then return nil end
    local SM = ns.SimMath
    local q = SM.Apply(ns.Profile.Player(), SM.Empty(), p.weapon)
    return SM.Ret(q)
end

---------------------------------------------------------------------------
-- Asking the game
---------------------------------------------------------------------------

function I.Start(unit)
    unit = unit or "target"
    if not UnitExists(unit) or not UnitIsPlayer(unit) then
        return setStatus("Target a player first, then press Inspect target.")
    end
    if UnitIsUnit and UnitIsUnit(unit, "player") then
        return setStatus("That's you! Your own numbers are on the other tabs.")
    end
    if CanInspect and not CanInspect(unit) then
        return setStatus("This player can't be inspected right now.")
    end
    if CheckInteractDistance and not CheckInteractDistance(unit, 1) then
        return setStatus("Get a bit closer to inspect them.")
    end
    local _, classFile = UnitClass(unit)
    I.info = { name = UnitName(unit), level = UnitLevel(unit), classFile = classFile, guid = UnitGUID(unit) }
    waitingFor = I.info.guid
    setStatus("Inspecting " .. (I.info.name or "?") .. "...")
    NotifyInspect(unit)
    if C_Timer and C_Timer.After then
        local guid = I.info.guid
        C_Timer.After(4, function()
            if waitingFor == guid then
                waitingFor = nil
                setStatus("No answer from the game. Get closer and try again.")
            end
        end)
    end
end

-- Item text can take a moment to load, so read a few times.
local function readWhenLoaded(unit, tries)
    local missing = 0
    for _, slot in ipairs(SLOTS) do
        local id = ns.try(GetInventoryItemID, unit, slot)
        local link = ns.try(GetInventoryItemLink, unit, slot)
        if id and not link then missing = missing + 1 end
    end
    if missing > 0 and tries > 0 and C_Timer and C_Timer.After then
        C_Timer.After(0.4, function() readWhenLoaded(unit, tries - 1) end)
        return
    end
    I.profile = I.FromGear(unit, I.info)
    if ClearInspectPlayer then pcall(ClearInspectPlayer) end
    local who = I.profile.name or "?"
    if not I.profile.isPaladin then
        setStatus(who .. " isn't a Paladin. Showing their gear, and which Seal you'd use with their weapon.")
    elseif not I.profile.weapon then
        setStatus("Inspected " .. who .. ". Couldn't read a weapon.")
    else
        setStatus("Inspected " .. who .. ".")
    end
end

ns.on("INSPECT_READY", function(guid)
    if not waitingFor or guid ~= waitingFor then return end
    waitingFor = nil
    local unit = "target"
    for _, u in ipairs({ "target", "mouseover", "focus", "party1", "party2", "party3", "party4" }) do
        if UnitGUID(u) == guid then unit = u; break end
    end
    readWhenLoaded(unit, 6)
end)

---------------------------------------------------------------------------
-- The chat message (WoW chat lines can be at most 255 letters)
---------------------------------------------------------------------------

local GEAR_WORDS = { { "str", "Str" }, { "agi", "Agi" }, { "sta", "Sta" }, { "int", "Int" }, { "sp", "SP" },
                     { "heal", "Healing" }, { "ap", "AP" }, { "crit", "% crit" }, { "hit", "% hit" }, { "def", "Def" } }

function I.GearText(g)
    local parts = {}
    for _, w in ipairs(GEAR_WORDS) do
        local v = g[w[1]]
        if v and v ~= 0 then
            parts[#parts + 1] = w[2]:sub(1, 1) == "%" and ("+" .. ns.fmt(v) .. w[2]) or ("+" .. ns.fmt(v) .. " " .. w[2])
        end
    end
    return table.concat(parts, ", ")
end

function I.Message(p, ret)
    if not p then return nil end
    local f = ns.fmt
    local msg = ("[Silver Hand Libram] %s (%s)"):format(p.name or "?", tostring(p.level or "?"))
    if p.weapon then msg = msg .. (": %s-%s @ %s weapon"):format(f(p.weapon.min), f(p.weapon.max), f(p.weapon.speed, 1)) end
    if ret and ret.seal then
        msg = msg .. (". Best Seal for it: %s (%s DPS with Judgement)"):format((ret.seal.seal.name:gsub("^Seal of ", "")), f(ret.seal.c.dps, 1))
    end
    local gear = I.GearText(p.gear or {})
    if gear ~= "" then
        local full = msg .. ". Gear: " .. gear .. "."
        if #full <= 255 then msg = full else msg = msg .. "." end
    else
        msg = msg .. "."
    end
    return msg:sub(1, 255)
end
