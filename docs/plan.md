# Silver Hand Libram: The Plan (Step 2)

Written: November 29, 2026. **No code yet.** This is the blueprint.

## What "Step 2: Plan" means

Before building a house, you draw the rooms. This is that drawing. It says:

1. **What the addon will show** (the tabs, like rooms).
2. **Which files we'll make** (the bricks).
3. **What order we build it in** (one room at a time).

You read it and say **yes**, or tell me what to change. Then Step 3 starts the real building.

> *"Remember, the Light is in all of us."* We'll build the addon the way the Silver Hand trains a squire: one lesson at a time.

---

## 1. How you use it

- Type **`/libram`** (or the short **`/shl`**) to open or close the window.
- Or click the **minimap button** (a round Holy icon on the edge of the minimap). Right-click it for options. Drag it to move it.
- The window looks like The Earthen Shrink: round tab icons down the left side, a resize grip in the corner, and gold and white Holy colors instead of blue.

---

## 2. The tabs

Each tab is one "room". Tabs marked ⭐ **work at your level right now** (level 6), so you can test them first.

| # | Tab | What it shows | Spec | Works at level 6? |
|---|-----|---------------|------|-------------------|
| 1 | **Seals** | Every Seal you know. For each: what your swings get, what Judging it does, mana cost per minute, and damage per minute with your weapon. Marks the best Seal for you. Explains each one in plain words. | All | ⭐ (Seal of Righteousness) |
| 2 | **Spell Efficiency** | Every damage spell and every rank: mana, damage, **damage per mana**, DPS. The best per mana is green. (Holy Strike, Judgement, Exorcism, Consecration, Hammer of Wrath, Holy Shock, Holy Wrath.) | Ret, Prot | ⭐ (Holy Strike) |
| 3 | **Healing** | Every heal and every rank: mana, healing, **heal per mana**, heal per second. The best useful rank gets a tick. (Holy Light, Flash of Light, Holy Shock, Lay on Hands, Light's Vigil.) | Holy | ⭐ (Holy Light) |
| 4 | **Tank** | Your armor, defense, dodge, parry, block, block value and total avoidance, all **read from the game**. How much of a hit armor removes. The Seal of Fury shield. Threat from Righteous Fury. Classic rules (like "440 Defense") are shown as a **guide only**, clearly marked "not proven in Forever". | Prot | ⭐ (armor, defense, dodge) |
| 5 | **Sim Lab** | Try stats or items without wearing them. Sliders for Strength, Agility, Intellect, Spell Power, Healing, Attack Power, Crit, Hit, and for tanks: Stamina, Defense, Armor, Block. Shift-click an item to compare it. Shows **stat weights** (how much 1 point is worth to **you**), with a Pawn string to copy. Three modes: **Ret** (damage), **Holy** (healing and mana), **Prot** (damage taken and threat). | All | ⭐ (Ret mode) |
| 6 | **SP Test** | Measures how much spell power each attack really gets in Forever. Read a tooltip, put on spell power gear, read it again. The change is the answer. This is how we settle the "7.65% or 10%" question from the research. | All | Once you have spell power gear |
| 7 | **Inspect** | Target another Paladin, read their gear and talents, and show their best Seal and stat weights. "Post to chat" button. | All | ⭐ |
| 8 | **Lessons** | Short, simple guides inside the game: what a Seal is, what Judgement does, how Unsealed Wrath (seal twisting) works, what each stat does for a Paladin. Each lesson opens with a line in the spirit of Uther and the Silver Hand. | All | ⭐ |

**Later, at level 40:** a small **Unsealed Wrath helper** inside the Seals tab. It shows your stored stacks (0 to 3) and works out if switching Seals is worth the mana.

### Left out on purpose (Shaman only)

Totems, totem timer, weapon imbues, Windfury sound alert, Mana Spring log.

---

## 3. Where the numbers come from

Same rule as The Earthen Shrink: **the game first, websites never.**

- Spell damage, mana cost, cooldowns: **read from each tooltip** in your game.
- Your stats, gear, talents: **read from the game**.
- Ranks and the level you learn them: from your spellbook, and from the Paladin trainer once you open it.
- Talent numbers: **read from the talent's own text**.
- Anything we have to guess (like the spell power share before you test it) is a clearly marked setting you can change, tagged 🔶.

---

## 4. The files

This is the folder that goes in your `AddOns` folder. You don't need to understand each file. The idea is: **one job per file**, so it's easy to find things.

```
SilverHandLibram/
  SilverHandLibram.toc          -- tells WoW about the addon (name, version, file list)
  SilverHandLibram_Forever.toc  -- same, for the Forever client (keep both, like the Shaman addon)
  Core.lua          -- starts the addon, saved settings, the /libram command
  Profile.lua       -- reads YOUR stats and gear (or an inspected player's)
  Talents.lua       -- reads talents from the game
  GameCheck.lua     -- "/libram check": prints what the game lets the addon read
  Chat.lua          -- "Post to chat" buttons

  Data/
    SpellData.lua   -- the list of Paladin spells and their ID numbers
    Ranks.lua       -- which rank you learn at which level
    Lessons.lua     -- the text for the Lessons tab (and the lore lines)

  Math/             -- all the calculations, no screen stuff
    HitCrit.lua     -- chance to hit and crit
    Spells.lua      -- damage per mana for attacks and spells
    Seals.lua       -- Seal and Judgement math
    Twist.lua       -- Unsealed Wrath (seal twisting) math
    Healing.lua     -- heal per mana
    Tank.lua        -- armor, avoidance, Seal of Fury shield, threat
    TalentMods.lua  -- how talents change the numbers
    SimLab.lua      -- the "what if?" engine and stat weights
    CoefTest.lua    -- the SP Test math

  UI/               -- everything you see on screen
    Widgets.lua     -- shared buttons, rows, sliders
    Window.lua      -- the main window and the round tab icons
    Minimap.lua     -- the minimap button
    SealsTab.lua, SpellsTab.lua, HealingTab.lua, TankTab.lua,
    SimLabTab.lua, CoefTab.lua, InspectTab.lua, LessonsTab.lua

tools/LibramExport/   -- small helper addon: saves all your tooltips to one file (no screenshots needed)
tests/fake_game.lua   -- a pretend game, so I can test the addon here before you try it
docs/                 -- research.md, plan.md, and your checklist
```

**Reusing The Earthen Shrink:** I'll **copy the ideas and the general parts** (window, widgets, minimap button, Sim Lab engine, SP Test, fake game) **into this new repo** and change them for Paladin. The Shaman repo itself is **never touched**.

---

## 5. Build order (Steps 3 onward)

One step at a time. After each step you try it in game and say go for the next.

| Step | What gets built | What you can try in game |
|------|-----------------|--------------------------|
| **3** | Starter addon: window with empty tabs, minimap button, `/libram`, `/libram check`. Plus the **LibramExport** helper. | Does it load? What does `/libram check` say? Run the export once and upload the file. |
| **4** | **Spell Efficiency** and **Healing** tabs. | Holy Strike and Holy Light numbers vs your tooltips. |
| **5** | **Seals** tab and **Lessons** tab. | Seal of Righteousness numbers; read the lessons. |
| **6** | **SP Test** tab. | Measure Seal of Righteousness and Holy Strike when you find spell power gear. |
| **7** | **Sim Lab**, Ret mode first. | Stat weights for your gear. |
| **8** | **Tank** tab, and Sim Lab Prot mode. | Your armor, dodge, defense, block. |
| **9** | Sim Lab Holy mode (mana, heal per mana). | Healing weights. |
| **10** | **Inspect** tab. | Inspect a friend's Paladin. |
| **Later** | Talents in the math (level 10+), Unsealed Wrath helper (level 40). | As you level. |

Each step ends with a **pull request** (a "change request" on GitHub) that you look at and merge. Nothing goes in without you.

---

## 6. Small choices I made for you (say if you want them different)

- **Slash command:** `/libram` and `/shl`.
- **Colors:** gold and white (Holy), with the Paladin pink for the title.
- **Minimap icon:** a Holy-looking spell icon from the game.
- **Lessons tab:** included, because you're new to Paladin.
- **Lore lines:** short and in my own words, in the spirit of Uther and the Silver Hand. One per tab or lesson, never in the way.

---

## 7. What I'll do as soon as you say yes

- Save `docs/research.md` and `docs/plan.md` into the SilverHandLibram repo (already done in Step 2, see below).
- Start Step 3: the starter addon and the export helper.
