# Libram Export (helper addon)

A small helper addon that saves your Paladin's real WoW Forever data to a file, so we
don't need screenshots of every tooltip. It only reads data. It never casts or changes anything.

Based on the Earthen Shrink Export helper, changed for Paladins.

## What it saves

- Every spell and rank in your spellbook, with the full tooltip text, mana cost and cast time
- The whole talent tree (all 3 specs), with the tooltip for **every rank** of every talent (from level 10)
- Your stats (Strength, Intellect, crit, hit, spell power, attack power, mana regen and more)
- Tank numbers: armor, defense, dodge, parry, block chance and block value
- Your gear, with each item's tooltip
- Buffs on you (your Seal, Aura and Blessings) with their tooltips
- The class trainer list (saved automatically when you open the trainer)

## Commands

| Type this | What it does |
|-----------|--------------|
| `/shlx` | Save everything |
| `/shlx nogear` | Save everything under the name "nogear" (any name works) |
| `/shlx status` | Show what's been saved |

The file is only written to disk when you type `/reload` or log out. It lands here:

```
World of Warcraft\_forever_\WTF\Account\<YOUR ACCOUNT>\SavedVariables\LibramExport.lua
```

See [docs/angel-checklist.md](../../docs/angel-checklist.md) for the step-by-step list.
