-- Silver Hand Libram: Core
-- Starts the addon, holds shared helpers, saved settings, game events,
-- and the /shl slash command.
--
-- Every file in this addon gets the same "ns" table (short for namespace).
-- Think of it like a static class in C# that every file can add methods to.

local ADDON, ns = ...
ns.ADDON = ADDON
ns.VERSION = "0.7.1"

-- Colors as WoW color codes ("|cff" + red green blue in hex). "|r" ends a color.
ns.PINK = "|cfff58cba"   -- the Paladin class color
ns.GOLD = "|cffffd100"
ns.GREEN = "|cff1eff00"
ns.RED = "|cffff4a3a"
ns.GREY = "|cff9d9d9d"

---------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------

-- Prints a line in chat, starting with the addon's name in Paladin pink.
function ns.say(msg)
    print(ns.PINK .. "Silver Hand Libram:|r " .. tostring(msg))
end

-- Numbers can be "secret" in combat on this client. A secret number can be
-- shown but not used in math, so we treat it as missing.
function ns.clean(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

-- Calls a game function safely. Returns nil instead of throwing an error
-- if the function is missing or fails (like a try/catch in C#).
function ns.try(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g
end

-- Formats a number with a fixed number of decimals: ns.fmt(3.14159, 2) -> "3.14"
function ns.fmt(v, decimals)
    if type(v) ~= "number" then return "?" end
    decimals = decimals or 0
    local s = string.format("%." .. decimals .. "f", v)
    -- add thousands separators: 12345 -> 12,345
    local int, rest = s:match("^(-?%d+)(.*)$")
    if int then
        int = int:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^(-?),", "%1")
        s = int .. rest
    end
    return s
end

function ns.inCombat()
    return InCombatLockdown and InCombatLockdown() or false
end

---------------------------------------------------------------------------
-- Saved settings (kept by the game between sessions in SilverHandLibramDB)
---------------------------------------------------------------------------

local DEFAULTS = {
    -- Spells and Healing tabs: which spells are folded up, like collapsed.spells.HS = true.
    collapsed = {},
    -- Lessons tab: which lesson is open.
    lesson = "seals",
    -- Minimap button: where it sits (angle), and if it's hidden or locked.
    -- Change it by right-clicking the button, or with /shl minimap.
    minimap = {},
    -- Window size from the corner grip (1 = normal).
    windowScale = 1,
    -- The tab that was open last time.
    lastTab = "seals",
}

function ns.db()
    SilverHandLibramDB = SilverHandLibramDB or {}
    for k, v in pairs(DEFAULTS) do
        if SilverHandLibramDB[k] == nil then
            SilverHandLibramDB[k] = type(v) == "table" and {} or v
        end
    end
    return SilverHandLibramDB
end

---------------------------------------------------------------------------
-- Events: other files call ns.on("EVENT_NAME", function(...) end)
---------------------------------------------------------------------------

local handlers = {}
local eventFrame = CreateFrame("Frame")

function ns.on(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        -- Registering an event this client doesn't know throws an error.
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
    table.insert(handlers[event], fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(handlers[event] or {}) do
        local ok, err = pcall(fn, ...)
        if not ok then ns.say(ns.RED .. "error in " .. event .. ":|r " .. tostring(err)) end
    end
end)

-- "Something changed, redraw the window" signal. The window listens to it.
local listeners = {}
function ns.onRefresh(fn) table.insert(listeners, fn) end
function ns.refresh(reason)
    for _, fn in ipairs(listeners) do pcall(fn, reason) end
end

ns.on("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    ns.db()
    ns.say("loaded. Type " .. ns.GOLD .. "/shl|r to open.")
end)

-- Stats change when you level, change gear, or learn spells.
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED",
                      "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_REGEN_ENABLED",
                      "UNIT_MAXPOWER" }) do
    ns.on(ev, function(unit)
        if (ev == "UNIT_INVENTORY_CHANGED" or ev == "UNIT_MAXPOWER") and unit ~= "player" then return end
        ns.refresh(ev)
    end)
end

---------------------------------------------------------------------------
-- Slash command: /shl (or /libram)
---------------------------------------------------------------------------

-- Words you can type after /shl to open a tab straight away.
local TAB_WORDS = {
    seals = "seals", seal = "seals",
    spells = "spells", damage = "spells",
    healing = "healing", heal = "healing",
    tank = "tank",
    sim = "simlab", simlab = "simlab",
    test = "coef", sptest = "coef",
    inspect = "inspect",
    lessons = "lessons", lesson = "lessons",
}

local HELP = {
    { "/shl", "open or close the window" },
    { "/shl seals, spells, healing, tank, sim, test, inspect, lessons", "open that tab" },
    { "/shl check", "show what the addon can read from the game" },
    { "/shl minimap", "show or hide the minimap button" },
    { "/shl minimap reset", "put the minimap button back in its first spot" },
}

SLASH_SILVERHANDLIBRAM1 = "/shl"
SLASH_SILVERHANDLIBRAM2 = "/libram"
SlashCmdList.SILVERHANDLIBRAM = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" then
        ns.UI.Toggle()
    elseif TAB_WORDS[msg] then
        ns.UI.Show(TAB_WORDS[msg])
    elseif msg == "check" then
        ns.GameCheck.Print()
    elseif msg == "minimap" or msg:match("^minimap%s") then
        ns.Minimap.Slash(msg:match("^minimap%s+(%a+)"))
    else
        ns.say("commands:")
        for _, h in ipairs(HELP) do print("  " .. ns.GOLD .. h[1] .. "|r  " .. h[2]) end
    end
end
