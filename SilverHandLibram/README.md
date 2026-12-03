# Silver Hand Libram (addon)

A Paladin helper for World of Warcraft: Forever. Type `/shl` in game to open it.

Status: **0.7.1 (Step 10 + Dec 1 Stamina hotfix).** Every tab works. Next: testing in game, then talents in the math (level 10+) and the Unsealed Wrath helper (level 40).
The other tabs say "Coming in Step N" until they are built. See [docs/plan.md](../docs/plan.md) for the order.

## Install

1. Copy the `SilverHandLibram` folder into `World of Warcraft\_forever_\Interface\AddOns\`
   (not `_classic_` or `_retail_`).
2. The final path should be `...\_forever_\Interface\AddOns\SilverHandLibram\SilverHandLibram.toc`.
   There's also a `SilverHandLibram_Forever.toc` next to it. Keep both; the game picks the one it wants.
3. Close the game fully and start it again (`/reload` doesn't find new addons).
4. On the character screen, open **AddOns**, set the dropdown at the top to **All characters**,
   and make sure **Silver Hand Libram** is ticked. If it says "out of date", tick **Load out of date AddOns**.

If it still doesn't show up, type `/dump select(4, GetBuildInfo())` in game. The number it prints must
match the `## Interface:` line at the top of both .toc files (currently 16001).

## Minimap button

A round Holy Light icon sits on the edge of your minimap.

- **Left-click**: open or close the window (same as `/shl`).
- **Right-click**: options: lock it in place, or hide it.
- **Drag** (left mouse button): slide it around the minimap. The spot is saved.
- Hidden it by mistake? Type `/shl minimap` to bring it back, or `/shl minimap reset` to put it back in its first spot.

## The window

The sections are the round icon buttons down the left side. Drag the grip in the bottom-right
corner to make the window bigger or smaller. Right-click the grip to go back to normal size.
Each page has one short line at the bottom in the spirit of the Silver Hand.

| Tab | What it shows | Built in |
|-----|-------------------|----------|
| **Seals** | Every Seal: what it adds per swing, what Judging it does, mana and damage per minute, and which is best for you ✅ | Step 5 |
| **Spells** | Damage per mana and damage per second for every attack and rank you know ✅ | Step 4 |
| **Healing** | Healing per mana and healing per second for every heal and rank you know ✅ | Step 4 |
| **Tank** | Armor, defense, dodge, parry, block, avoidance, effective health, tank spells ✅ | Step 8 |
| **Sim Lab** | Try stats and items; your own stat weights for Ret, Holy and Prot ✅ | Steps 7-9 |
| **SP Test** | How much spell power each Seal, strike, spell and heal really gets ✅ | Step 6 |
| **Inspect** | Another player's weapon, best Seal for it, gear stats, items and talents; post to chat ✅ | Step 10 |
| **Lessons** | Simple guides: Seals, Judgement, seal twisting, hit and crit, mana, stats ✅ | Step 5 |

## Spells and Healing tabs

- Three boxes at the top: your spell power (or bonus healing), the best per mana, and the fastest.
- Below: every spell, every rank you know. Columns: mana, % of your mana bar, average damage or
  healing per cast, **per mana** (the gold bar), and per second.
- **Green tick** = most per mana. **Grey** = a low rank that is cheap but too slow (under half the
  per-second of that spell's top rank), so it can't be "best".
- **Hover a row** to see the math step by step, plus how many casts one full mana bar gives you.
- **Click a spell's name** to fold its ranks away. "Collapse all" / "Expand all" at the bottom.
- The numbers come from the spell tooltips, which already include your spell power in Forever.
  Miss, dodge and crit size are old Classic rules 🔶 for now (in `Math/HitCrit.lua`, easy to change).
- Lay on Hands is shown but never picked as "best", because it uses all your mana.

## Seals tab

- Three boxes at the top: your weapon, the best Seal, and your Judgement.
- **Damage Seals**: what each adds to one swing, its Judgement hit, mana per minute, damage per minute
  (the gold bar) and damage per mana. Judgement every 10 sec is counted.
- **Other Seals** (Justice, Light, Wisdom) are listed with what they do.
- **Numbers used**: your weapon, crit, and chance to land.
- Only what the Seal ADDS is counted, because your plain swings are the same with any Seal.
- 🔶 Guesses for now: 14 attack power = 1 DPS, Seal of Command goes off 7 times a minute, Seal damage
  can't crit, Judgement crits for double.
- The **What is a Seal?** button opens the lesson.

## Tank tab

- Your armor, Defense, dodge, parry, block and block value, from the game.
- What they mean against a monster your level: how much armor takes off, miss + dodge + parry,
  chance to be crit, swings to kill you, and **effective health** (raw damage it takes to kill you).
- The old Classic boss targets (440 Defense, 102.4%) are shown grey as a **guide only** 🔶.
- Forever has no `UnitDefense`, so Defense is an estimate (5 × your level) until we find another way.
- Your tank spells (Righteous Fury, Seal of Fury, Holy Shield...) with what they do.

## Inspect tab

1. Target another player (best: a Paladin) and press **Inspect target**.
2. You see their weapon, which Seal works best with it (using your Seal ranks), the stats on their
   gear, each item they wear, and their talents if the game shares them 🔶.
3. **Post to chat** puts a short summary in your chat box. You press Enter to send it.

The game doesn't tell addons another player's full stats, so only what's written on their items is added up.

## Sim Lab tab

- Pick **Ret** (damage), **Holy** (healing) or **Prot** (toughness) at the top. Each shows its own sliders.
- Move a slider to add or take away a stat. Or **shift-click any item** (bags, chat, loot) while the
  Sim Lab is open: its stats go on the sliders (minus the item you wear there), and a weapon is swapped in.
- Ret shows damage per second on one monster: weapon swings + your best Seal with Judgement + Holy Strike.
- Holy shows healing in one 3 minute fight: your best heal for your mana, until time or mana runs out.
- Prot shows effective health (Tank tab math), with Stamina = 1.00 in the weights.
- **Stat weights**: how much 1 point of each stat is worth to YOU (Strength = 1.00 for Ret,
  Healing = 1.00 for Holy). Click the **Pawn scale** row to copy it for the Pawn addon.
- Spell power uses your **SP Test** results if you saved any, otherwise a guess 🟡.

## SP Test tab

Measures how much of your spell power (or bonus healing) each thing really gets in Forever.

1. Press **1. Read Before**. It saves every tooltip number and your spell power.
2. Put on (or take off) gear with spell power or healing. The bigger the change, the more exact.
3. Press **2. Read After**. Each row shows the change in the tooltip ÷ the change in spell power.
4. Press **Save results** to keep the good ones. The Sim Lab uses them for stat weights.

It works because Forever's tooltips already include your spell power. No fighting needed.
Seal of Righteousness also shows what the game files say (🟡) so you can see if they're right.

## Lessons tab

Click a lesson on the left to read it. The text is in `Data/Lessons.lua`, easy to change.

## Commands

| Type | What it does |
|------|--------------|
| `/shl` (or `/libram`) | Open or close the window |
| `/shl seals`, `spells`, `healing`, `tank`, `sim`, `test`, `inspect`, `lessons` | Open that tab |
| `/shl check` | Print what the addon can read from the game: stats, tank numbers, hit and crit, talents, and the tooltips of your Paladin spells. Green = works, red = missing |
| `/shl minimap` | Show or hide the minimap button |
| `/shl minimap reset` | Put the minimap button back in its first spot and unlock it |

## Testing outside the game

From the repo root: `lua5.1 tests/fake_game.lua`. It loads the addon in a pretend game
(using Angel's level 6 character sheet), presses every button and command, and stops if anything breaks.
