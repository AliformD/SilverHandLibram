-- A pretend WoW game, so the addon can be tested outside the game.
-- Run from the repo root:  lua5.1 tests/fake_game.lua
--
-- It loads Silver Hand Libram and Libram Export, presses their buttons and
-- slash commands, and stops with an error if anything breaks.
-- The stats below are copied from Angel's level 6 Dwarf Paladin character
-- sheet (2026-11-29), and the Holy Strike text from Angel's tooltip.
-- Other spell texts are MADE UP test values, not Forever data.

local frames = {}
local function newObj(kind)
  local o = { _kind = kind, _scripts = {}, _shown = true, _text = "", _events = {}, _points = 0 }
  return setmetatable(o, { __index = function(t, k)
    local special = {
      GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
      CreateFontString = function() return newObj("FontString") end,
      CreateTexture = function() return newObj("Texture") end,
      SetScript = function(self, n, fn) self._scripts[n] = fn end,
      GetScript = function(self, n) return self._scripts[n] end,
      Show = function(self) self._shown = true end,
      Hide = function(self) self._shown = false end,
      SetShown = function(self, v) self._shown = v and true or false end,
      IsShown = function(self) return self._shown end,
      SetText = function(self, s) self._text = s end,
      GetText = function(self) return self._text end,
      SetTexture = function(self, s) self._texture = s end,
      SetScale = function(self, s) self._scale = s end,
      GetScale = function(self) return self._scale or 1 end,
      GetWidth = function() return 1920 end,
      GetHeight = function() return 1080 end,
      GetEffectiveScale = function() return 1 end,
      GetFrameLevel = function() return 1 end,
      SetPoint = function(self) self._points = self._points + 1 end,
      RegisterEvent = function(self, e)
        if not rawget(self, "_reg") then self._reg = true; frames[#frames + 1] = self end
        self._events[e] = true
      end,
      StartMoving = function() end, StopMovingOrSizing = function() end,
    }
    if special[k] then return special[k] end
    if type(k) == "string" and k:match("^[a-z_]") then return nil end  -- unset fields are nil, like in the game
    return function() end
  end })
end

function CreateFrame(kind, name, parent, template)
  local o = newObj(kind)
  if name then _G[name] = o end
  return o
end
UISpecialFrames = {}
UIParent = newObj("Frame")
GameTooltip = newObj("GameTooltip")
Minimap = newObj("Frame")
Minimap.GetWidth = function() return 140 end
Minimap.GetCenter = function() return 1000, 700 end
function GetCursorPosition() return 1000, 800 end

-- Everything printed to chat is kept, so tests can look for words in it.
CHAT = {}
local realPrint = print
function print(...)
  local t = { ... }
  for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
  local line = table.concat(t, " ")
  CHAT[#CHAT + 1] = line
  realPrint((line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
end
local function chatHas(word)
  for _, l in ipairs(CHAT) do if l:find(word, 1, true) then return true end end
  return false
end

C_Timer = { After = function(s, fn) PENDING = PENDING or {}; PENDING[#PENDING + 1] = fn end }
function date() return "2026-11-29 12:00:00" end
function InCombatLockdown() return COMBAT or false end
function GetBuildInfo() return "1.60.1", "71139", "Nov 25 2026", 16001 end
function GetLocale() return "enUS" end
function GetRealmName() return "Test Realm" end
function UnitName(u) return u == "player" and "Cache Bringer" or "Trainer" end
function UnitLevel() return 6 end
function UnitClass() return "Paladin", "PALADIN" end
function UnitRace() return "Dwarf", "Dwarf" end

-- Angel's character sheet (level 6 Dwarf Paladin)
local STATS = { 29, 19, 34, 22, 23 }   -- Str, Agi, Sta, Int, Spi
function UnitStat(u, i) return STATS[i], STATS[i], 0, 0 end
function UnitHealthMax() return 218 end
function UnitPowerMax() return 170 end
function GetManaRegen() return 2.1, 0 end
function UnitAttackPower() return 70, 0, 0 end
function UnitDamage() return 21, 26, 0, 0, 0, 0, 1 end
function UnitAttackSpeed() return 2.9, 0 end
function GetSpellBonusDamage() return 0 end
function GetSpellBonusHealing() return 0 end
function GetCritChance() return 4.9 end
function GetSpellCritChance() return 4.9 end
function GetHitModifier() return 1 end
function GetSpellHitModifier() return 1 end
function GetRangedHitModifier() return 1 end
function GetExpertise() return 0 end
function UnitArmor() return 314, 314, 314, 0, 0 end
-- UnitDefense is left out on purpose: Forever doesn't have it (Angel's export,
-- 2026-11-29). The check must say "missing", not crash.
function GetDodgeChance() return 4.1 end
function GetParryChance() return 0 end
function GetBlockChance() return 0 end
function GetShieldBlock() return 0 end
function UnitResistance() return 0, 0, 0, 0 end
function GetWeaponEnchantInfo() return false end
function GetInventoryItemLink(u, slot) if slot == 16 then return "|Hitem:1|h[Hammer]|h" end end
function GetInventoryItemID(u, slot) if slot == 16 then return 1 end end
issecretvalue = function(v) return v == "SECRET" end

SPELLS = {
  [20271] = { name = "Judgement", rank = "", mana = 10, desc = "Unleashes the energy of a Seal on the enemy." },
  [21084] = { name = "Seal of Righteousness", rank = "Rank 1", mana = 20,
              desc = "Fills the Paladin with holy spirit for 30 sec. Melee attacks cause an additional 1 to 5 Holy damage." },
  [77100] = { name = "Holy Strike", rank = "Rank 1", mana = 5,
              desc = "An instant strike that causes 25% weapon damage plus an additional 2 to 4 as Holy damage." },
  [635]   = { name = "Holy Light", rank = "Rank 1", mana = 35, desc = "Heals a friendly target for 42 to 51." },
}
local BOOK = { 20271, 21084, 77100, 635 }
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK, name = "Holy" } end,
  GetSpellBookItemInfo = function(i) local id = BOOK[i]; return { spellID = id, name = SPELLS[id].name, subName = SPELLS[id].rank } end,
}
C_Spell = {
  GetSpellInfo = function(id) local s = SPELLS[id]; if s then return { name = s.name, castTime = 0 } end end,
  GetSpellSubtext = function(id) return SPELLS[id] and SPELLS[id].rank end,
  GetSpellDescription = function(id) return SPELLS[id] and SPELLS[id].desc end,
  GetSpellPowerCost = function(id) local s = SPELLS[id]; if s then return { { type = 0, name = "MANA", cost = s.mana } } end end,
  GetSpellCooldown = function() return { duration = 0 } end,
  RequestLoadSpellData = function() end,
}
C_TooltipInfo = {
  GetSpellByID = function(id)
    local s = SPELLS[id]; if not s then return nil end
    return { lines = { { leftText = s.name, rightText = s.rank }, { leftText = s.mana .. " Mana" }, { leftText = "|cffffd100" .. s.desc .. "|r" } } }
  end,
  GetInventoryItem = function() return { lines = { { leftText = "Hammer" }, { leftText = "21 - 26 Damage", rightText = "Speed 2.90" } } } end,
  GetUnitAura = function() return { lines = { { leftText = "Seal of Righteousness" } } } end,
}
C_UnitAuras = {
  GetAuraDataByIndex = function(u, i)
    if i == 1 then return { name = "Devotion Aura", spellId = 465, duration = 0, applications = 0 } end
    if i == 2 and SEAL_ON then return { name = "Seal of Righteousness", spellId = 21084, duration = 30, applications = 0 } end
  end,
}
C_Item = { GetItemStats = function() return {} end }
-- No talents before level 10: the talent reader answers "no config".
C_ClassTalents = { GetActiveConfigID = function() return nil end }
C_Traits = { GetConfigInfo = function() return nil end }
SlashCmdList = {}

local function fire(e, ...)
  for _, f in ipairs(frames) do if f._events[e] and f._scripts.OnEvent then f._scripts.OnEvent(f, e, ...) end end
end
local function runTimers()
  local p = PENDING or {}; PENDING = {}
  for _, fn in ipairs(p) do fn() end
end

-- Loads an addon the way the game does: every file listed in its .toc, in order.
local function loadAddon(dir, name, toc)
  local ns = {}
  for line in io.lines(dir .. "/" .. toc) do
    if not line:match("^##") and line:match("%S") then
      local chunk = assert(loadfile(dir .. "/" .. line:gsub("\\", "/")))
      chunk(name, ns)
    end
  end
  return ns
end

local passed = 0
local function check(cond, what)
  assert(cond, "FAILED: " .. what)
  passed = passed + 1
end

---------------------------------------------------------------------------
-- Silver Hand Libram
---------------------------------------------------------------------------

-- Both .toc files must list the same files, and say interface 16001.
local function tocFiles(path)
  local list, iface = {}, nil
  for line in io.lines(path) do
    iface = iface or line:match("^## Interface:%s*(%d+)")
    if not line:match("^##") and line:match("%S") then list[#list + 1] = line end
  end
  return table.concat(list, ","), iface
end
local a, ia = tocFiles("SilverHandLibram/SilverHandLibram.toc")
local b, ib = tocFiles("SilverHandLibram/SilverHandLibram_Forever.toc")
check(a == b and ia == "16001" and ib == "16001", "both .toc files match and say 16001")

local ns = loadAddon("SilverHandLibram", "SilverHandLibram", "SilverHandLibram.toc")
fire("ADDON_LOADED", "SilverHandLibram")
runTimers()
check(chatHas("loaded"), "says it loaded")
check(SilverHandLibramMinimapButton ~= nil, "minimap button made")

local shl = SlashCmdList.SILVERHANDLIBRAM
check(shl ~= nil, "/shl exists")
shl("")
local F = SilverHandLibramFrame
check(F and F:IsShown(), "/shl opens the window")
check(F.pages.seals:IsShown(), "first tab is Seals")

-- Every tab opens by its word, and shows only its own page.
local words = { seals = "seals", spells = "spells", healing = "healing", tank = "tank",
                sim = "simlab", test = "coef", inspect = "inspect", lessons = "lessons" }
for word, id in pairs(words) do
  shl(word)
  check(F.pages[id]:IsShown(), "/shl " .. word .. " opens " .. id)
  for other, page in pairs(F.pages) do
    if other ~= id then check(not page:IsShown(), id .. " hides " .. other) end
  end
  check(F.pages[id].comingSoon and F.pages[id].comingSoon._text:match("^Coming in Step %d+$"), id .. " says when it's coming")
  check(F.pages[id].lore and #F.pages[id].lore._text > 10, id .. " has a lore line")
end
check(ns.db().lastTab == "lessons" or ns.db().lastTab ~= nil, "last tab is saved")

-- Clicking a sidebar button works like the slash command.
F.buttons.tank._scripts.OnClick()
check(F.pages.tank:IsShown(), "clicking the Tank button opens Tank")

-- /shl again closes it; the minimap button opens it again.
shl("")
check(not F:IsShown(), "/shl closes the window")
SilverHandLibramMinimapButton._scripts.OnClick(SilverHandLibramMinimapButton, "LeftButton")
check(F:IsShown(), "minimap left-click opens the window")
check(F.pages.tank:IsShown(), "it remembers the last tab")

-- Minimap hide / show / reset
shl("minimap")
check(ns.db().minimap.hide == true, "/shl minimap hides the button")
shl("minimap")
check(ns.db().minimap.hide == false, "/shl minimap shows it again")
ns.db().minimap.angle = 10
shl("minimap reset")
check(ns.db().minimap.angle == 200, "/shl minimap reset moves it back")

-- Resize grip: right-click goes back to normal size.
ns.UI.SetScale(1.3)
check(ns.db().windowScale == 1.3, "window size is saved")
F.grip._scripts.OnClick(F.grip, "RightButton")
check(ns.db().windowScale == 1, "right-click on the grip resets the size")

-- Compartment functions exist (the .toc names them)
check(type(SilverHandLibram_OnCompartmentClick) == "function", "compartment click")

-- /shl check
CHAT = {}
shl("check")
check(chatHas("16001"), "check shows the interface number")
check(chatHas("level 6 Dwarf PALADIN"), "check shows level, race and class")
check(chatHas("Hit chance (ranged, for Judgement)") and chatHas("Dodge %") and chatHas("4.1"), "check reads ranged hit and dodge")
check(chatHas("Defense (base / bonus)") and chatHas("missing"), "a missing function (UnitDefense) says missing")
check(chatHas("Holy Strike Rank 1 (id 77100, 5 mana)"), "finds Holy Strike in the spellbook")
check(chatHas("25% weapon damage plus an additional 2 to 4"), "reads the Holy Strike tooltip")
check(chatHas("Seal of Fury:") and chatHas("not learned yet"), "spells you don't have say not learned")
check(chatHas("no talents yet"), "talents before level 10")
check(chatHas("Seal on you right now:") and chatHas("none"), "no Seal on")
SEAL_ON = true
CHAT = {}
shl("check")
check(chatHas("Seal of Righteousness|r") or chatHas("Seal of Righteousness"), "sees the Seal you have on")
check(ns.GameCheck.ActiveSeal() == "Seal of Righteousness", "ActiveSeal finds it")

-- In combat, check politely refuses.
COMBAT = true
CHAT = {}
shl("check")
check(chatHas("leave combat"), "check waits for the end of combat")
COMBAT = false

-- Unknown words print the help.
CHAT = {}
shl("what")
check(chatHas("/shl check"), "unknown command shows help")

---------------------------------------------------------------------------
-- Libram Export helper
---------------------------------------------------------------------------

local a2, i2 = tocFiles("tools/LibramExport/LibramExport.toc")
local b2, j2 = tocFiles("tools/LibramExport/LibramExport_Forever.toc")
check(a2 == b2 and i2 == "16001" and j2 == "16001", "export .toc files match and say 16001")

loadAddon("tools/LibramExport", "LibramExport", "LibramExport.toc")
fire("ADDON_LOADED", "LibramExport")
check(SlashCmdList.LIBRAMEXPORT ~= nil, "/shlx exists")
CHAT = {}
SlashCmdList.LIBRAMEXPORT("")
runTimers()
check(chatHas("all done"), "export finishes")
local ex = LibramExportDB.exports.default
check(ex and ex.player.class == "PALADIN" and ex.player.level == 6, "export saves the player")
check(#ex.spellbook == 4, "export saves 4 spells")
check(ex.stats.defense == nil and #ex.errors >= 1, "missing UnitDefense is noted, not a crash")
check(ex.stats.dodge[1] == 4.1, "export saves dodge")
check(ex.stats.armor[1] == 314, "export saves armor")
check(ex.stats.rangedHit[1] == 1, "export saves ranged hit")
local hs
for _, s in ipairs(ex.spellbook) do if s.name == "Holy Strike" then hs = s end end
check(hs and hs.costs[1].cost == 5, "Holy Strike mana saved")
check(hs.tooltip[3]:find("25%% weapon damage"), "Holy Strike tooltip saved without color codes")
SlashCmdList.LIBRAMEXPORT("nogear")
runTimers()
check(LibramExportDB.exports.nogear ~= nil, "/shlx nogear saves a second copy")

-- Trainer window
function GetNumTrainerServices() return 1 end
function GetTrainerServiceInfo() return "Seal of the Crusader", "Rank 1", "available" end
function GetTrainerServiceCost() return 100 end
function GetTrainerServiceLevelReq() return 6 end
C_TooltipInfo.GetTrainerService = function() return { lines = { { leftText = "Seal of the Crusader" } } } end
fire("TRAINER_SHOW")
runTimers()
check(LibramExportDB.trainers.Trainer and #LibramExportDB.trainers.Trainer.services == 1, "trainer list saved")

realPrint(("\nAll %d checks passed."):format(passed))
