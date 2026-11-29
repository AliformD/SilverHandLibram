# Silver Hand Libram (addon)

A Paladin helper for World of Warcraft: Forever. Type `/shl` in game to open it.

Status: **0.1.0, the starter version (Step 3).** The window, tabs, minimap button and `/shl check` work.
The tabs say "Coming in Step N" until they are built. See [docs/plan.md](../docs/plan.md) for the order.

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

| Tab | What it will show | Built in |
|-----|-------------------|----------|
| **Seals** | Every Seal you know, what Judging it does, and which is best for you | Step 5 |
| **Spells** | Damage per mana for every attack and rank | Step 4 |
| **Healing** | Heal per mana for every heal and rank | Step 4 |
| **Tank** | Armor, defense, dodge, parry, block, avoidance | Step 8 |
| **Sim Lab** | Try stats and items; your own stat weights | Step 7 |
| **SP Test** | How much spell power each attack really gets | Step 6 |
| **Inspect** | Another Paladin's gear, talents and best Seal | Step 10 |
| **Lessons** | Simple guides to Seals, Judgement and seal twisting | Step 5 |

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
