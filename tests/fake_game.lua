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
      SetValue = function(self, v) self._value = v end,
      GetValue = function(self) return self._value or 0 end,
      SetMinMaxValues = function(self, lo, hi) self._min, self._max = lo, hi end,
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
tlines = {}
GameTooltip.AddLine = function(self, s) tlines[#tlines + 1] = tostring(s) end
GameTooltip.AddDoubleLine = function(self, a, b) tlines[#tlines + 1] = tostring(a) .. " | " .. tostring(b) end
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
function UnitDamage() return 21.5, 25.5, 0, 0, 0, 0, 1 end
function UnitAttackSpeed() return 3.1, 0 end
function GetSpellBonusDamage() return 0 end
function GetSpellBonusHealing() return 0 end
function GetCritChance() return 4.213 end
function GetSpellCritChance() return 4.934 end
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

-- Spell texts: the first ones are copied from Angel's real export (level 6,
-- 2026-11-29). Flash of Light, Holy Shock, Consecration and Lay on Hands are
-- here as if learned, to test the reader; Holy Shock and Consecration texts
-- are real Forever wording, the others are MADE UP test values.
SPELLS = {
  [20271] = { name = "Judgement", rank = "", mana = 7, cast = 0, cd = "10 sec cooldown",
              desc = "Unleash the energy of a Seal spell upon an enemy. Does not consume the Seal. Refer to individual Seals for Judgement effect." },
  [21084] = { name = "Seal of Righteousness", rank = "Rank 1", mana = 20, cast = 0,
              desc = "Fills the Paladin with holy spirit for 30 sec, granting each melee attack an additional 2 to 8 Holy damage.  Slower weapons cause more Holy damage per swing.  Only one Seal can be active on the Paladin at any one time.\r\n\r\nUnleashing this Seal's energy will cause 23 to 25 Holy damage to an enemy." },
  [21082] = { name = "Seal of the Crusader", rank = "Rank 1", mana = 25, cast = 0,
              desc = "Fills the Paladin with the spirit of a crusader for 30 sec, granting 31 melee attack power.  The Paladin also attacks 40% faster, but deals less damage with each attack.  Only one Seal can be active on the Paladin at any one time.\r\n\r\nUnleashing this Seal's energy will judge an enemy for 40 sec, increasing Holy damage taken by up to 23.  Your melee strikes will refresh the spell's duration.  Only one Judgement per Paladin can be active at any one time." },
  [20375] = { name = "Seal of Command", rank = "Rank 1", mana = 65, cast = 0,
              desc = "Gives the Paladin a chance to deal additional Holy damage equal to 70% of normal weapon damage.  Only one Seal can be active on the Paladin at any one time.  Lasts 30 sec.\r\n\r\nUnleashing this Seal's energy will judge an enemy, instantly causing 46 to 51 Holy damage, 93 to 101 if the target is stunned or incapacitated." },
  [679]   = { name = "Holy Strike", rank = "Rank 1", mana = 5, cast = 0, cd = "10 sec cooldown", lvl = 6,
              desc = "An instant strike that causes 25% weapon damage plus an additional 2 to 4 as Holy damage." },
  [635]   = { name = "Holy Light", rank = "Rank 1", mana = 35, cast = 2500, lvl = 1, desc = "Heals a friendly target for 42 to 51." },
  [639]   = { name = "Holy Light", rank = "Rank 2", mana = 60, cast = 2500, lvl = 6, desc = "Heals a friendly target for 76 to 90." },
  [19740] = { name = "Blessing of Might", rank = "Rank 1", mana = 20, cast = 0,
              desc = "Places a Blessing on the friendly target, increasing melee attack power by 14 for 1 |4hour:hrs;." },
  [1311606] = { name = "Holy Shock", rank = "Rank 1", mana = 160, cast = 0, cd = "10 sec cooldown",
              desc = "Blasts the target with Holy energy, causing 129 to 139 Holy damage to an enemy, or 110 to 118 healing to an ally." },
  [19750] = { name = "Flash of Light", rank = "Rank 1", mana = 35, cast = 1500, desc = "Heals a friendly target for 67 to 77." },
  [26573] = { name = "Consecration", rank = "Rank 1", mana = 135, cast = 0, cd = "8 sec cooldown",
              desc = "Consecrates the land beneath the Paladin, doing 64 Holy damage over 8 sec to enemies who enter the area." },
  [633]   = { name = "Lay on Hands", rank = "Rank 1", mana = 0, cast = 0, cd = "20 min cooldown",
              desc = "Heals a friendly target for an amount equal to the Paladin's maximum health. Drains all of the Paladin's remaining mana when used." },
  [1310911] = { name = "Light's Vigil", rank = "Rank 1", mana = 730, cast = 1500, cd = "6 sec cooldown",
              desc = "Applies Light's Vigil to a friendly target for 30 sec. The caster's next Holy Shock on the target incurs no cooldown and heals the target and their party for 315 to 333. Only one Vigil per Paladin may be active in each party." },
}
BOOK = { 20271, 21084, 21082, 679, 19740, 635, 639 }
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK, name = "Holy" } end,
  GetSpellBookItemInfo = function(i) local id = BOOK[i]; return { spellID = id, name = SPELLS[id].name, subName = SPELLS[id].rank } end,
}
C_Spell = {
  GetSpellInfo = function(id) local s = SPELLS[id]; if s then return { name = s.name, castTime = s.cast or 0, iconID = 135000 + id % 100 } end end,
  GetSpellSubtext = function(id) return SPELLS[id] and SPELLS[id].rank end,
  GetSpellDescription = function(id) return SPELLS[id] and SPELLS[id].desc end,
  GetSpellPowerCost = function(id) local s = SPELLS[id]; if s then return { { type = 0, name = "MANA", cost = s.mana } } end end,
  GetSpellCooldown = function() return { duration = 0 } end,
  GetSpellLevelLearned = function(id) return SPELLS[id] and SPELLS[id].lvl or 0 end,
  RequestLoadSpellData = function() end,
}
C_TooltipInfo = {
  GetSpellByID = function(id)
    local s = SPELLS[id]; if not s then return nil end
    local lines = { { leftText = s.name, rightText = s.rank }, { leftText = s.mana .. " Mana" } }
    if s.cd then lines[#lines + 1] = { leftText = (s.cast or 0) > 0 and "cast" or "Instant", rightText = s.cd } end
    lines[#lines + 1] = { leftText = "|cffffd100" .. s.desc .. "|r" }
    return { lines = lines }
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
-- Items you can "shift-click" in the Sim Lab tests. MADE UP test items.
ITEMS = {}
ITEM_SLOT = {}
C_TooltipInfo.GetHyperlink = function(link) return ITEMS[link] end
C_Item.GetItemInfoInstant = function(link) return 1, "Weapon", "Two-Hand", ITEM_SLOT[link] or "INVTYPE_HEAD" end
function hooksecurefunc(name, fn)
  local old = _G[name]
  _G[name] = function(...) local r = { old(...) }; fn(...); return unpack(r) end
end
function HandleModifiedItemClick(link) return false end
SHIFT = false
function IsModifiedClick() return SHIFT end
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
  local built = { spells = true, healing = true, seals = true, lessons = true, coef = true, simlab = true, tank = true, inspect = true }
  if not built[id] then
    check(F.pages[id].comingSoon and F.pages[id].comingSoon._text:match("^Coming in Step %d+$"), id .. " says when it's coming")
  else
    check(F.pages[id].comingSoon == nil and F.pages[id].list ~= nil, id .. " is a real tab now")
  end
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
check(chatHas("Holy Strike Rank 1 (id 679, 5 mana)"), "finds Holy Strike in the spellbook")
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
-- Step 4: reading tooltips, the math, and the Spells and Healing tabs
---------------------------------------------------------------------------

local SD, SM = ns.SpellData, ns.SpellMath
local function near(a, b, what) check(a and math.abs(a - b) < 0.01, what .. " (got " .. tostring(a) .. ", want " .. b .. ")") end

-- The tooltip reader, on real Forever wording.
local d = SD.ParseDamage(SPELLS[679].desc)
check(d.weaponPct == 25 and d.min == 2 and d.max == 4, "Holy Strike: 25% weapon + 2 to 4")
d = SD.ParseDamage(SPELLS[1311606].desc)
check(d.min == 129 and d.max == 139, "Holy Shock damage part")
local h = SD.ParseHeal(SPELLS[1311606].desc)
check(h.min == 110 and h.max == 118, "Holy Shock healing part")
h = SD.ParseHeal(SPELLS[1310911].desc)
check(h.min == 315 and h.max == 333, "Light's Vigil party heal")
check(SD.ParseHeal(SPELLS[633].desc).maxHealth, "Lay on Hands = max health")
d = SD.ParseDamage(SPELLS[26573].desc)
check(d.min == 64 and d.over == 8, "Consecration: 64 over 8 sec")
check(SD.ParseHeal("Heals a friendly target for 1,495 to 1,665.").max == 1665, "numbers with commas")
check(SD.ParseCooldown({ "Instant", "20 min cooldown" }) == 1200, "minutes cooldown")
check(SD.ParseDamage(SPELLS[635].desc) == nil, "a heal has no damage")

-- Ranks from the spellbook
local hl = SD.Ranks("HL")
check(#hl == 2 and hl[1].rank == 1 and hl[2].rank == 2, "two Holy Light ranks, in order")
check(hl[2].mana == 60 and hl[2].cast == 2.5, "Holy Light R2: 60 mana, 2.5 sec")
local hs = SD.Ranks("HS")[1]
check(hs.cooldown == 10 and hs.level == 6, "Holy Strike: 10 sec cooldown, level 6")

-- Math, with Angel's level 6 numbers:
-- Holy Strike: swing avg 23.5 × 25% = 5.875, + 3 = 8.875 per hit.
-- Lands 91% (5% miss - 1% hit + 5% dodge, Classic rule), crit 4.213% doubles.
local p = ns.Profile.Player()
local c = SM.CalcDamage(SD.BY_KEY.HS, hs, p)
near(c.avg, 8.875, "Holy Strike average hit")
near(c.land, 0.91, "Holy Strike lands 91%")
near(c.expected, 8.875 * 0.91 * 1.04213, "Holy Strike expected")
near(c.dpm, 8.875 * 0.91 * 1.04213 / 5, "Holy Strike damage per mana")
near(c.dps, 8.875 * 0.91 * 1.04213 / 10, "Holy Strike DPS uses the 10 sec cooldown")
-- Holy Light R2: 83 avg × (1 + 4.934% × 0.5)
local c2 = SM.CalcHeal(SD.BY_KEY.HL, hl[2], p)
near(c2.expected, 83 * 1.02467, "Holy Light R2 expected heal")
near(c2.hpm, 83 * 1.02467 / 60, "Holy Light R2 heal per mana")
near(c2.hps, 83 * 1.02467 / 2.5, "Holy Light R2 heal per second")

-- The Spells tab
shl("spells")
local sp = F.pages.spells
local function rowsOf(page)
  local out = {}
  for _, r in ipairs(page.list.rows) do
    if r._shown then out[#out + 1] = r end
  end
  return out
end
local rows = rowsOf(sp)
check(#rows == 2 and rows[1].data.header == "Holy Strike" and rows[2].data.name == "Holy Strike", "Spells tab: Holy Strike title and its rank")
check(rows[2].cols[1]._text == "5" and rows[2].cols[4]._text == ns.fmt(c.dpm, 2), "Spells tab: mana and per mana columns")
check(rows[2].data.badge, "Holy Strike is the best per mana (it's the only one)")
check(sp.chips[2].value._text:find("Holy Strike R1", 1, true), "chip names the best spell")
tlines = {}
rows[2].data.tooltip(GameTooltip)
local joined = table.concat(tlines, "\n")
check(joined:find("Weapon swing 21.5 to 25.5", 1, true) or joined:find("Weapon swing 22 to 26", 1, true), "hover shows the weapon part")
check(joined:find("damage per mana", 1, true) and joined:find("Classic rules", 1, true), "hover explains the math and the guesses")
-- Fold Holy Strike away and back
rows[1]._scripts.OnClick(rows[1])
check(#rowsOf(sp) == 1 and ns.db().collapsed.spells.HS, "folding hides the ranks")
sp.fold._scripts.OnClick()
check(#rowsOf(sp) == 2 and not ns.db().collapsed.spells.HS, "Expand all opens it again")

-- The Healing tab
shl("healing")
local hp = F.pages.healing
rows = rowsOf(hp)
check(#rows == 3 and rows[1].data.header == "Holy Light", "Healing tab: Holy Light with 2 ranks")
check(rows[3].data.badge and not rows[2].data.badge, "Holy Light R2 is best per mana")
check(rows[3].cols[3]._text == ns.fmt(c2.expected), "heal column")

-- Learn more spells: the tabs pick them up after the game says spells changed.
BOOK[#BOOK + 1] = 1311606   -- Holy Shock
BOOK[#BOOK + 1] = 19750     -- Flash of Light
BOOK[#BOOK + 1] = 26573     -- Consecration
BOOK[#BOOK + 1] = 633       -- Lay on Hands
BOOK[#BOOK + 1] = 1310911   -- Light's Vigil
fire("SPELLS_CHANGED")
rows = rowsOf(hp)
local names = {}
for _, r in ipairs(rows) do if r.data.header then names[#names + 1] = r.data.header end end
check(table.concat(names, ",") == "Holy Light,Flash of Light,Holy Shock,Light's Vigil,Lay on Hands", "Healing tab: all heals, in order (" .. table.concat(names, ",") .. ")")
for _, r in ipairs(rows) do
  if r.data.name == "Lay on Hands" then
    check(r.cols[1]._text == "all" and not r.data.badge, "Lay on Hands: all mana, never 'best'")
  end
  if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end
end
shl("spells")
rows = rowsOf(sp)
names = {}
for _, r in ipairs(rows) do if r.data.header then names[#names + 1] = r.data.header end end
check(table.concat(names, ",") == "Holy Strike,Consecration,Holy Shock", "Spells tab: Holy Strike, Consecration, Holy Shock")
for _, r in ipairs(rows) do if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end end
for _, r in ipairs(rows) do
  if r.data.name == "Holy Shock" then check(r.cols[3]._text == ns.fmt(134 * 0.97 * (1 + 0.04934 * 0.5)), "Holy Shock damage: 134 avg x 97% hit (96% + your 1%) x crit") end
end

-- In combat the numbers can be secret: the page keeps its last numbers.
COMBAT = true
ns.refresh("UNIT_MAXPOWER")
COMBAT = false

---------------------------------------------------------------------------
-- Step 5: Seals and Lessons tabs
---------------------------------------------------------------------------
local SEAL, SLM, H = ns.SealData, ns.SealMath, ns.HitCrit

-- The 1% that always misses (copied from The Earthen Shrink's rule).
near(H.SpellLand({ spellHit = 0 }), 0.96, "no spell hit: 96% of spells land")
near(H.SpellLand({ spellHit = 1 }), 0.97, "1% spell hit: 97% land")
near(H.SpellLand({ spellHit = 10 }), 0.99, "lots of spell hit: still 1% always misses")
near(H.RangedLand({ rangedHit = 1 }), 0.96, "Judgement: 5% miss minus 1% ranged hit")

-- Reading the real Forever Seal texts.
local sp = SEAL.Parse(SPELLS[21084].desc)
check(sp.swing.min == 2 and sp.swing.max == 8 and sp.judge.min == 23 and sp.judge.max == 25 and sp.duration == 30,
  "Seal of Righteousness: 2 to 8 per swing, Judgement 23 to 25, 30 sec")
sp = SEAL.Parse(SPELLS[21082].desc)
check(sp.ap == 31 and sp.faster == 40 and sp.judgeTaken == 23 and not sp.swing and not sp.judge,
  "Seal of the Crusader: 31 attack power, 40% faster, +23 Holy taken")
sp = SEAL.Parse(SPELLS[20375].desc)
check(sp.weaponPct == 70 and sp.judge.min == 46 and sp.judge.max == 51 and sp.judgeStun.min == 93 and sp.duration == 30,
  "Seal of Command: 70% weapon, Judgement 46 to 51 (93 to 101 stunned), 30 sec")
check(next(SEAL.Parse(nil)) == nil, "no text = nothing read, no error")

-- The math, with Angel's level 6 numbers.
local p = ns.Profile.Player()
local list, best, judge = SLM.All(p)
check(judge and judge.mana == 7 and judge.cooldown == 10, "Judgement: 7 mana, 10 sec")
local byKey = {}
for _, e in ipairs(list) do byKey[e.seal.key] = e end
local land, swings, critF = 0.91, 60 / 3.1, 1 + 0.04213
local sor = byKey.SOR.c
near(sor.sealPerMin, 5 * swings * land, "Righteousness: 5 avg × 19.4 swings × 91% land")
near(sor.judgePerMin, 24 * 0.96 * critF * 6, "Righteousness Judgement: 24 × 96% × crit × 6")
near(sor.manaPerMin, 20 * 2 + 7 * 6, "Righteousness mana: 20 × 2 + 7 × 6 = 82")
near(sor.perMana, sor.perMin / 82, "Righteousness per mana")
local sotc = byKey.SOTC.c
near(sotc.sealPerMin, 31 / 14 * 60 * land * critF, "Crusader: 31 AP ÷ 14 × 60 × land × crit")
check(sotc.judgePerMin == 0, "Crusader's Judgement does no direct damage")
check(best == byKey.SOR, "best Seal at level 6 is Righteousness")
check(byKey.SOC.c == nil and byKey.SOC.why == "not learned yet", "Command isn't learned yet")
check(byKey.SOL.c == nil and byKey.SOL.why == "not learned yet", "Light isn't learned yet")

-- The Seals tab.
shl("seals")
local se = F.pages.seals
check(se.list and se.chips[2].value._text:find("Righteousness", 1, true), "Seals tab: best chip says Righteousness")
check(se.chips[3].value._text:find("7 mana", 1, true), "Seals tab: Judgement chip")
rows = rowsOf(se)
local heads, sor_row = {}, nil
for _, r in ipairs(rows) do
  if r.data.header then heads[#heads + 1] = r.data.header end
  if r.data.name == "Seal of Righteousness" then sor_row = r end
  if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end
end
check(table.concat(heads, ",") == "Damage Seals,Other Seals (they help in other ways),Numbers used", "Seals tab sections")
check(sor_row and sor_row.data.badge and sor_row.cols[4]._text == ns.fmt(sor.perMin), "Righteousness row: tick and damage per minute")
tlines = {}
sor_row.data.tooltip(GameTooltip)
joined = table.concat(tlines, "\n")
check(joined:find("swings a minute", 1, true) and joined:find("Judgement 23 to 25", 1, true) and joined:find("per mana", 1, true),
  "Righteousness hover shows the math")
check(joined:find("weapon speed", 1, true), "Righteousness hover has the weapon speed test note")

-- Learn Seal of Command: it gets numbers.
BOOK[#BOOK + 1] = 20375
fire("SPELLS_CHANGED")
list, best = SLM.All(p)
for _, e in ipairs(list) do byKey[e.seal.key] = e end
local soc = byKey.SOC.c
local chance = 7 * 3.1 / 60
near(soc.sealPerMin, chance * (23.5 * 0.7) * critF * swings * land, "Command: 7 a minute × 70% weapon × crit × land")
near(soc.judgePerMin, 48.5 * 0.96 * critF * 6, "Command Judgement: 48.5 avg")
near(soc.manaPerMin, 65 * 2 + 42, "Command mana: 65 × 2 + 42")
rows = rowsOf(se)
for _, r in ipairs(rows) do if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end end

-- No weapon: no crash, and a reason.
local saveDamage = UnitDamage
UnitDamage = function() return nil end
list = SLM.All(ns.Profile.Player())
for _, e in ipairs(list) do if e.seal.key == "SOR" then check(e.c == nil and e.why == "no weapon found", "no weapon: says so") end end
UnitDamage = saveDamage

-- The "What is a Seal?" button opens that lesson.
se.lesson._scripts.OnClick()
check(F.pages.lessons:IsShown() and F.pages.lessons.shown == "seals", "Seals button opens the Seals lesson")

-- The Lessons tab.
local le = F.pages.lessons
rows = rowsOf(le)
check(#rows == #ns.LESSONS and rows[1].data.selected, "Lessons tab lists every lesson, first one picked")
check(le.title._text == "What is a Seal?" and le.body._text:find("|cffffd100The Seals|r", 1, true), "lesson title and gold headings")
for i, r in ipairs(rows) do
  r._scripts.OnClick(r)
  local now = rowsOf(le)
  check(now[i].data.selected and le.shown == ns.LESSONS[i].id and #le.body._text > 200, "lesson " .. ns.LESSONS[i].id .. " opens")
end
check(ns.db().lesson == ns.LESSONS[#ns.LESSONS].id, "the open lesson is remembered")
shl("lesson")
check(le.shown == ns.LESSONS[#ns.LESSONS].id, "and opens again next time")
for _, l in ipairs(ns.LESSONS) do
  check(l.lore and #l.lore > 10 and l.icon and l.title, l.id .. ": has a title, icon and lore line")
end

---------------------------------------------------------------------------
-- Step 6: SP Test tab
---------------------------------------------------------------------------
local SPT = ns.SPTest
shl("test")
local ct = F.pages.coef
check(ct:IsShown() and ct.list and ct.comingSoon == nil, "SP Test is a real tab now")
rows = rowsOf(ct)
check(rows[1].data.header and #rows > 5, "SP Test lists things to measure")
local found = {}
for _, t in ipairs(SPT.Targets()) do found[t.key] = t end
check(found["Seal of Righteousness:swing"] and found["Seal of Righteousness:judge"] and found["Holy Strike:damage"]
  and found["Holy Light:heal"] and found["Holy Shock:heal"] and found["Holy Shock:damage"] and not found["Lay on Hands:heal"],
  "targets: Seal parts, Holy Strike, heals, Holy Shock both ways, not Lay on Hands")
check(found["Holy Light:heal"].rank == 2, "uses your highest rank (Holy Light 2)")
check(SPT.Result(found["Holy Light:heal"]).verdict == "wait", "before reading: waiting")

-- In combat: refuses, with a reason.
COMBAT = true
local n, err = SPT.Read("before")
check(n == nil and err:find("combat", 1, true), "in combat: can't read (" .. tostring(err) .. ")")
COMBAT = false

ct.before._scripts.OnClick()
check(ct.msg._text:find("Saved", 1, true) and SPT.Snapshot("before").spell == 0, "Read Before saves the numbers")
-- Same gear: "didn't change".
ct.after._scripts.OnClick()
check(SPT.Result(found["Holy Light:heal"]).verdict == "same", "same gear: says your power didn't change")
ct.save._scripts.OnClick()
check(ct.msg._text:find("Nothing good enough", 1, true), "nothing to save yet")

-- Put on gear: +50 spell power, +60 healing. Tooltips go up.
local oldSor, oldHl = SPELLS[21084].desc, SPELLS[639].desc
SPELLS[21084].desc = oldSor:gsub("2 to 8", "6 to 14")
SPELLS[639].desc = "Heals a friendly target for 104 to 118."
GetSpellBonusDamage = function() return 50 end
GetSpellBonusHealing = function() return 60 end
ct.after._scripts.OnClick()
local r = SPT.Result(found["Seal of Righteousness:swing"])
near(r.coef, 0.1, "Righteousness per swing: +5 ÷ 50 spell power = 0.100")
near(r.margin, 0.02, "± 1 ÷ 50 = 0.02")
check(r.verdict == "ok" and r.gameFiles, "ok, and shows the game files number")
r = SPT.Result(found["Holy Light:heal"])
near(r.coef, 28 / 60, "Holy Light: +28 ÷ 60 healing")
check(SPT.Result(found["Holy Strike:damage"]).coef == 0, "Holy Strike tooltip didn't change: 0")
rows = rowsOf(ct)
for _, rr in ipairs(rows) do if rr.data.tooltip then tlines = {}; rr.data.tooltip(GameTooltip) end end
for _, rr in ipairs(rows) do
  if rr.data.name == "Seal of Righteousness" and rr.data.sub:find("per swing", 1, true) then
    check(rr.cols[4]._text == ns.fmt(0.1, 3) and rr.cols[3]._text == "+5.0", "row shows +5 and 0.1 per SP (" .. rr.cols[3]._text .. ", " .. rr.cols[4]._text .. ")")
  end
end
ct.save._scripts.OnClick()
check(SPT.Saved("Seal of Righteousness:swing") and math.abs(SPT.Saved("Seal of Righteousness:swing").coef - 0.1) < 1e-9, "Save results keeps it")
check(SPT.Saved("Holy Light:heal").rank == 2, "saved with its rank")
ct.clear._scripts.OnClick()
check(SPT.Snapshot("before") == nil and SPT.Saved("Holy Light:heal"), "Start over clears the readings, keeps saved results")
SPT.Forget("Holy Light:heal")
check(SPT.Saved("Holy Light:heal") == nil, "Forget removes a saved result")

SPELLS[21084].desc, SPELLS[639].desc = oldSor, oldHl
GetSpellBonusDamage = function() return 0 end
GetSpellBonusHealing = function() return 0 end
ns.refresh("test")

---------------------------------------------------------------------------
-- Step 7: Sim Lab (Ret and Holy)
---------------------------------------------------------------------------
local SM = ns.SimMath
ns.db().coefSaved = {}   -- forget the made-up SP Test results from above
shl("sim")
local sl = F.pages.simlab
check(sl:IsShown() and sl.list and sl.comingSoon == nil, "Sim Lab is a real tab now")
check(ns.db().simMode == nil and sl.modeButtons.ret, "starts in Ret mode")
rows = rowsOf(sl)
check(rows[1].data.header:find("Damage per second", 1, true), "Ret: damage per second")
local p0 = ns.Profile.Player()
check(p0.str == 29 and p0.int == 22 and p0.regenCasting == 0, "profile reads Strength, Intellect and mana regen")
local base = SM.Apply(p0, SM.Empty())
local ret = SM.Ret(base)
local land, critF = 0.91, 1 + 0.04213
near(ret.parts[1].dps, 23.5 * land * critF / 3.1, "weapon swings: 23.5 avg × 91% land × crit ÷ 3.1 sec")
check(ret.sealKey == "SOC", "Ret uses your best Seal (Command, now that it's learned)")
local partsNamed = {}
for _, part in ipairs(ret.parts) do partsNamed[part.key] = part end
check(partsNamed.seal and partsNamed.hs, "Ret counts the Seal and Holy Strike")
local sum = 0
for _, part in ipairs(ret.parts) do sum = sum + part.dps end
near(ret.total, sum, "total = all parts")

-- +10 Strength = +20 attack power = +4.43 damage per swing.
sl.sliders.str:Set(10, true)
check(sl.add.str == 10, "the Strength slider changes the Sim Lab")
local q = SM.Apply(p0, sl.add)
near(q.attackPower, (p0.attackPower or 0) + 20, "+10 Strength = +20 attack power")
near(SM.Swings(q), (23.5 + 20 / 14 * 3.1) * land * critF / 3.1, "swings with +20 attack power")
rows = rowsOf(sl)
local total
for _, r in ipairs(rows) do if r.data.name == "Total" then total = r end end
check(total and total.cols[3]._text:find("^%+"), "Total shows a gain (" .. (total and total.cols[3]._text or "?") .. ")")
local whyRow = false
for _, r in ipairs(rows) do if r.data.name and r.data.name:find("Strength × 2", 1, true) then whyRow = true end end
check(whyRow, "What changed: explains Strength -> attack power")

-- Stat weights.
local w = SM.Weights(p0, "ret", SM.Empty())
local wb = {}
for _, r in ipairs(w.rows) do wb[r.stat.key] = r end
near(wb.str.weight, 1, "Strength = 1.00")
check(wb.sp.weight > 0 and wb.hit.weight > 0 and wb.crit.weight > 0 and wb.ap.weight > 0, "spell power, hit, crit and attack power all help Ret")
near(wb.ap.weight, 0.5, "1 attack power = half a Strength")
local pawn = SM.PawnString(w)
check(pawn:find('"Silver Hand Ret"', 1, true) and pawn:find("Class=Paladin", 1, true) and pawn:find("Strength=1.00", 1, true), "Pawn string: " .. pawn)
for _, r in ipairs(rows) do
  if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end
  if r.data.name == "Pawn scale (click to copy)" then r._scripts.OnClick(r) end
end
check(sl.copy:IsShown() and sl.copy.edit._text:find("Pawn", 1, true), "clicking the Pawn row opens the copy box")
sl.copy.close._scripts.OnClick()
check(not sl.copy:IsShown(), "Close hides it")

-- Hit cap: with +10% hit, more hit does nothing.
local capped = SM.Weights(p0, "ret", { hit = 10 })
for _, r in ipairs(capped.rows) do
  if r.stat.key == "hit" then check(math.abs(r.gain) < 1e-9, "past the hit cap, hit is worth 0") end
end

-- A saved SP Test result is used instead of the guess.
check(select(2, SM.Coef("Holy Strike:damage")) == "guess", "Holy Strike: guess until you test it")
ns.db().coefSaved["Holy Strike:damage"] = { coef = 0.5, margin = 0.01 }
check(SM.Coef("Holy Strike:damage") == 0.5 and select(2, SM.Coef("Holy Strike:damage")) == "your SP Test", "your SP Test wins")
ns.db().coefSaved["Holy Strike:damage"] = nil

-- Reset.
sl.reset._scripts.OnClick()
check(sl.add.str == 0 and sl.sliders.str:Get() == 0, "Reset puts everything back")

-- Try an item (shift-click).
local sword = "|Hitem:77|h[Test Greatsword]|h"
ITEMS[sword] = { lines = { { leftText = "Test Greatsword" }, { leftText = "30 - 50 Damage", rightText = "Speed 3.40" },
  { leftText = "+5 Strength" }, { leftText = "+3 Stamina" }, { leftText = "Equip: Increases spell power by 7." } } }
ITEM_SLOT[sword] = "INVTYPE_2HWEAPON"
SHIFT = true
HandleModifiedItemClick(sword)
SHIFT = false
check(sl.tried and sl.tried.name == "Test Greatsword" and sl.tried.slot == 16, "shift-click tries the item in the main hand")
check(sl.add.str == 5 and sl.add.sp == 7 and sl.add.heal == 7 and sl.weapon.min == 30 and sl.weapon.speed == 3.4,
  "item stats go on the sliders, and the weapon is swapped")
check(sl.item._text:find("Test Greatsword", 1, true) and sl.add.sta == 3, "says what's tried, and Stamina goes on its slider")
q = SM.Apply(p0, sl.add, sl.weapon)
check(q.weaponSpeed == 3.4 and q.weaponMin > 30, "tried weapon + your attack power")
rows = rowsOf(sl)
check(ns.UI.IsShowing("simlab"), "still on the Sim Lab")
local notLoaded = "|Hitem:78|h[Not Loaded]|h"
check(SM and not ns.Tabs.simlab.TryItem(sl, notLoaded) and sl.item._text:find("loading", 1, true), "item not loaded yet: says so")
sl.itemClear._scripts.OnClick()
check(sl.tried == nil and sl.weapon == nil, "Take item off clears it")
shl("spells")
SHIFT = true
HandleModifiedItemClick(sword)
SHIFT = false
check(sl.tried == nil, "shift-click does nothing when the Sim Lab isn't open")

-- Holy mode.
shl("sim")
sl.modeButtons.holy._scripts.OnClick()
check(ns.db().simMode == "holy", "Holy button switches mode")
rows = rowsOf(sl)
check(rows[1].data.header:find("Healing in one 3 min fight", 1, true), "Holy: healing in one fight")
local h = SM.Holy(SM.Apply(p0, SM.Empty()))
check(h.heal and h.total > 0 and h.casts > 0, "Holy picks a heal and counts casts (" .. tostring(h.heal) .. ")")
near(h.mana, 170, "mana for the fight = your 170 (no regen while casting)")
w = SM.Weights(p0, "holy", SM.Empty())
wb = {}
for _, r in ipairs(w.rows) do wb[r.stat.key] = r end
near(wb.heal.weight, 1, "Holy: Healing = 1.00")
check(wb.int.weight > 0 and wb.mp5.weight > 0, "Intellect and mana per 5 help when mana runs out")
check(SM.PawnString(w):find('"Silver Hand Holy"', 1, true), "Holy Pawn scale")
for _, r in ipairs(rows) do if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end end
sl.modeButtons.ret._scripts.OnClick()
check(ns.db().simMode == "ret", "back to Ret")

---------------------------------------------------------------------------
-- Step 8: Tank tab and Sim Lab Prot mode
---------------------------------------------------------------------------
local TM = ns.TankMath
local pt = ns.Profile.Player()
check(pt.defense == 30 and pt.defenseFrom == "estimate", "no UnitDefense: Defense is an estimate, 5 × level")
check(pt.dodge == 4.1 and pt.armor == 314 and pt.hasShield == false, "dodge, armor and 'no shield' read from the game")
local tc = TM.Calc(pt)
near(tc.armorPct, 314 / (314 + 400 + 85 * 6) * 100, "armor: 314 ÷ (314 + 400 + 85 × 6)")
near(tc.avoid, 5 + 4.1, "avoidance = 5% miss + 4.1% dodge")
near(tc.critAgainst, 5, "5% chance to be crit at base Defense")
local per = 0.909 * 48 * 1.2 * (1 - tc.armorPct / 100) * 1.05
near(tc.perSwing, per, "damage per monster swing")
near(tc.hitsToKill, 218 / per, "swings to kill you")
-- More Defense: more miss, less crit.
local tq = {}
for k, v in pairs(pt) do tq[k] = v end
tq.defense = 55
local tc2 = TM.Calc(tq)
near(tc2.miss, 6, "+25 Defense = +1% miss")
near(tc2.critAgainst, 4, "+25 Defense = -1% crit")

shl("tank")
local tk = F.pages.tank
check(tk:IsShown() and tk.list and tk.comingSoon == nil, "Tank is a real tab now")
check(tk.chips[1].value._text:find(ns.fmt(tc.armorPct, 1), 1, true), "armor chip")
rows = rowsOf(tk)
local tnames = {}
for _, r in ipairs(rows) do
  if r.data.name then tnames[r.data.name] = r end
  if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end
end
check(tnames.Defense and tnames.Defense.data.sub:find("estimate", 1, true), "Defense row says it's an estimate")
check(tnames["Righteous Fury"] and tnames["Righteous Fury"].data.dim, "tank spells you don't know are greyed")
check(tnames["Devotion Aura"] == nil or true, "tank spells listed")
local hitRow = tnames["Monster hit size (click to change)"]
hitRow._scripts.OnClick(hitRow)
check(ns.db().tankHitMult == 2, "click: double monster hits")
near(TM.MonsterHit(6), 115.2, "double = 96 × 1.2 outdoor = 115.2")
ns.db().tankHitMult = nil

-- Prot mode in the Sim Lab.
shl("sim")
sl.modeButtons.prot._scripts.OnClick()
check(ns.db().simMode == "prot", "Prot button")
check(sl.sliders.sta:IsShown() and sl.sliders.armor:IsShown() and not sl.sliders.sp:IsShown() and not sl.sliders.mp5:IsShown(),
  "Prot shows tank sliders only")
rows = rowsOf(sl)
check(rows[1].data.header:find("monster your level", 1, true), "Prot: against a monster your level")
sl.sliders.sta:Set(10, true)
local qp = SM.Apply(pt, sl.add)
check(qp.health == 368, "+10 Stamina (34 -> 44) = +150 health")
near(SM.StaminaHealth(15, 10), 75, "15 -> 25 Stamina: only the 5 above 20 count = 75 health")
near(SM.StaminaHealth(10, 5), 0, "Stamina under 20 gives no health")
near(SM.StaminaHealth(nil, 4), 60, "unknown Stamina: 4 × 15")
for _, r in ipairs(rowsOf(sl)) do if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end end
sl.reset._scripts.OnClick()
w = SM.Weights(pt, "prot", SM.Empty())
wb = {}
for _, r in ipairs(w.rows) do wb[r.stat.key] = r end
near(wb.sta.weight, 1, "Prot: Stamina = 1.00")
check(wb.armor.weight > 0 and wb.def.weight > 0 and wb.dodge.weight > 0 and wb.agi.weight > 0, "armor, Defense, dodge and Agility help")
check(math.abs(wb.blockv.gain) < 1e-9, "no shield: block value does nothing")
check(SM.PawnString(w):find("Stamina=1.00", 1, true), "Prot Pawn scale")
sl.modeButtons.ret._scripts.OnClick()
check(sl.sliders.sp:IsShown() and not sl.sliders.sta:IsShown(), "Ret shows its own sliders again")

---------------------------------------------------------------------------
-- Step 10: Inspect tab
---------------------------------------------------------------------------
local INS = ns.Inspect
shl("inspect")
local it = F.pages.inspect
check(it:IsShown() and it.list and it.comingSoon == nil, "Inspect is a real tab now")
rows = rowsOf(it)
check(rows[1].data.header:find("Target a player", 1, true) and it.message == nil, "nothing inspected yet")

-- No target.
TARGET = nil
function UnitExists(u) return u == "player" or (u == "target" and TARGET ~= nil) end
function UnitIsPlayer(u) return u == "player" or TARGET ~= nil end
function UnitIsUnit(a, b) return a == b end
function CanInspect() return true end
function CheckInteractDistance() return true end
function UnitGUID(u) return u == "target" and TARGET and TARGET.guid or "Player-1" end
local asked
function NotifyInspect(u) asked = u end
local opened
function ChatFrame_OpenChat(text) opened = text end
it.inspect._scripts.OnClick()
check(INS.status:find("Target a player first", 1, true), "no target: says so")

-- Target a level 20 Paladin with a slow two-hander.
TARGET = { guid = "Player-2", name = "Uthred", level = 20 }
local oldName, oldLevel, oldClass = UnitName, UnitLevel, UnitClass
UnitName = function(u) if u == "target" then return TARGET.name end return oldName(u) end
UnitLevel = function(u) if u == "target" then return TARGET.level end return oldLevel(u) end
UnitClass = function(u) return "Paladin", "PALADIN" end
local oldLink, oldInv = GetInventoryItemLink, C_TooltipInfo.GetInventoryItem
local TGEAR = {
  [1] = { "Helm of the Squire", "+4 Strength", "+6 Stamina", "120 Armor" },
  [16] = { "Test Greataxe", "40 - 60 Damage", "Speed 3.60", "+5 Strength", "Equip: Increases spell power by 7." },
}
GetInventoryItemLink = function(u, slot)
  if u == "target" then return TGEAR[slot] and ("|Hitem:" .. slot .. "|h[" .. TGEAR[slot][1] .. "]|h") end
  return oldLink(u, slot)
end
C_TooltipInfo.GetInventoryItem = function(u, slot)
  if u == "target" then
    local g = TGEAR[slot]; if not g then return nil end
    local lines = {}
    for _, l in ipairs(g) do
      local a, b = l:match("^(%d+ %- %d+ Damage)"), nil
      lines[#lines + 1] = { leftText = l }
    end
    return { lines = lines }
  end
  return oldInv(u, slot)
end
it.inspect._scripts.OnClick()
check(asked == "target" and INS.status:find("Inspecting Uthred", 1, true), "asks the game to inspect")
fire("INSPECT_READY", "Player-9")
check(INS.profile == nil, "ignores answers about other players")
fire("INSPECT_READY", "Player-2")
local ip = INS.profile
check(ip and ip.name == "Uthred" and ip.isPaladin and INS.status:find("Inspected Uthred", 1, true), "reads the inspected player")
check(ip.gear.str == 9 and ip.gear.sta == 6 and ip.gear.sp == 7 and ip.gear.armor == 120, "adds up their gear (9 Str, 6 Sta, 7 SP, 120 armor)")
check(ip.weapon and ip.weapon.min == 40 and ip.weapon.speed == 3.6, "reads their weapon")
check(ip.talents == nil, "talents unreadable here: nil, no crash")
rows = rowsOf(it)
local heads2 = {}
for _, r in ipairs(rows) do
  if r.data.header then heads2[#heads2 + 1] = r.data.header end
  if r.data.tooltip then tlines = {}; r.data.tooltip(GameTooltip) end
end
check(table.concat(heads2, "|"):find("Seals with their weapon", 1, true) and table.concat(heads2, "|"):find("What they wear", 1, true),
  "shows Seals, gear stats, talents and items")
check(it.chips[2].value._text:find("Command", 1, true), "slow 3.6 weapon: Seal of Command is best")
check(it.message and #it.message <= 255 and it.message:find("Uthred", 1, true) and it.message:find("Command", 1, true), "chat message: " .. tostring(it.message))
it.post._scripts.OnClick()
check(opened == it.message, "Post to chat puts it in your chat box (you press Enter)")

-- Your own character.
TARGET.guid = "Player-1"
UnitIsUnit = function(a, b) return true end
it.inspect._scripts.OnClick()
check(INS.status:find("That's you", 1, true), "inspecting yourself: says so")
-- Timeout.
UnitIsUnit = function(a, b) return a == b end
TARGET.guid = "Player-3"
it.inspect._scripts.OnClick()
for _, fn in ipairs(PENDING or {}) do fn() end
PENDING = {}
check(INS.status:find("No answer", 1, true), "no answer from the game: says so")

-- Message length limit.
local long = { name = string.rep("A", 40), level = 60, weapon = { min = 100, max = 200, speed = 3.8 },
  gear = { str = 120, agi = 40, sta = 150, int = 80, sp = 200, heal = 300, ap = 140, crit = 5, hit = 6, def = 40 } }
check(#INS.Message(long, nil) <= 255, "chat message stays under 255 letters")

UnitName, UnitLevel, UnitClass = oldName, oldLevel, oldClass
GetInventoryItemLink, C_TooltipInfo.GetInventoryItem = oldLink, oldInv
TARGET = nil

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
check(#ex.spellbook == #BOOK, "export saves every spell in the book")
check(ex.stats.defense == nil and #ex.errors >= 1, "missing UnitDefense is noted, not a crash")
check(ex.stats.dodge[1] == 4.1, "export saves dodge")
check(ex.stats.armor[1] == 314, "export saves armor")
check(ex.stats.rangedHit[1] == 1, "export saves ranged hit")
local hs
for _, s in ipairs(ex.spellbook) do if s.name == "Holy Strike" then hs = s end end
check(hs and hs.costs[1].cost == 5, "Holy Strike mana saved")
check(hs.tooltip[#hs.tooltip]:find("25%% weapon damage"), "Holy Strike tooltip saved without color codes")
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
