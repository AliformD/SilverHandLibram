# Silver Hand Libram: Research Notes (Step 1)

Written: November 29, 2026. Research only. No code yet.

> *"The Light shall guide us."* This file is the libram (the book of rules) the addon will be built on. Every fact has a tag so we know how much to trust it.

## How to read this document

**Rule we follow:** only information about **World of Warcraft: Forever** counts as a fact. Classic or retail information is never listed as a fact. If we must borrow an old Classic rule to make the math work, it is tagged 🔶 and will be tested in game first.

| Tag | Meaning |
|-----|---------|
| ✅ **Blizzard** | Blizzard said it about Forever (deep dive, patch notes, hotfix notes). |
| ☑️ **2 sources** | Two separate Forever sites agree. Likely right. |
| 🟡 **1 source** | Only one Forever site says it. Needs a tooltip check. |
| 🔶 **Classic rule** | NOT checked for Forever. Placeholder only. |
| ❓ **Unknown** | Nobody has published this. We measure it in game. |
| 🧪 **Angel to check** | A tooltip or screenshot from you would settle it. See [Section 9](#9-what-i-need-from-angel). |
| 🎮 **Angel saw it** | Angel saw it in game, in Forever (screenshot). The strongest proof we have after Blizzard's own words. |

**A tip about talent numbers.** Some sites show a talent at **rank 1** and others at **max rank**. That made many numbers look like they disagree when they don't. For example, Reverence is 15% at rank 1 and 30% at rank 2. Below I give max rank unless I say otherwise.

---

## 1. Where the game is now

- ☑️ WoW Forever **launched on November 4, 2026**. The beta started September 17.
- ✅ Blizzard is still making weekly hotfixes. The newest Paladin ones are from **November 25**.
- ☑️ Current patch: **1.60.1**. The client build number changes often (sites list 70938 and 71139).
- ☑️ The addon **interface number is 16001** (proven by The Earthen Shrink, which loads in Forever).
- 🟡 Raids open December 9, so most players are levelling to 60 now.

Big changes happened on **November 2** (last beta notes). Any guide older than that is partly out of date. I trusted the newest sources first.

### In-game checks from Angel (November 29)

Angel's Paladin: **level 6 Dwarf**, no talents yet (talents start at level 10). From the screenshots:

| What | Number | What it proves |
|------|--------|----------------|
| Holy Strike rank 1 | 5 mana, instant, 10 sec cooldown, 25% weapon damage + 2 to 4 Holy | 🎮 Matches the newest sites. The older "50% at rank 1" idea was wrong; 50% is the top rank. |
| Hit Chance | 1.0% with no hit gear | 🎮 The Dwarf racial (Artisan's Precision, +1% hit) is real. |
| Character panel | Shows one **Hit Chance** and one **Critical Strike** | 🎮 One hit stat and one crit stat for everything, like Blizzard said. |
| Defense | 25 / 30 | 🎮 Defense exists as its own number (skill / max for your level). |
| Also shown | Health 218, Mana 170, Str 29, Agi 19, Sta 34, Int 22, Spi 23, AP 70, Crit 4.9%, Dodge 4.1%, Armor 314, weapon 21 to 26 | Good test numbers for the Sim Lab later. |

### From Angel's game file (Libram Export, November 29, build 1.60.1.71139)

Angel ran the export helper at level 6. The game handed over **every Paladin talent in all 3 trees, with the tooltip for each rank**, plus the spells Angel knows. This is the best source we have. Everything below is 🎮. The raw file is kept in the project as `exports/LibramExport-2026-11-29-level6.lua`.

**Big lesson for the code:** a talent's plain description is sometimes **wrong or old**. Champion of the Light's plain text says "100% of your Intellect", but its rank tooltips say 12 / 24 / 36 / 48 / 60%. Vengeance says "5%" but its ranks say 1 / 2 / 3%. **The addon must read the tooltip for the rank you have, never the plain description.**

**Addon functions:**
- `UnitDefense` is **missing** in Forever. That was the one red line in `/shl check`. The Tank tab (Step 8) needs another way to read Defense.
- `GetRangedHitModifier` works (Judgement uses ranged hit since Nov 11).
- Melee crit and spell crit are **different numbers** (4.2% and 4.9% for Angel). So "one crit stat" isn't the whole story; the addon will read both. ❓
- Mana regen: 5.75 a second when not casting, 0 while casting (no Reverence yet).

**Spells at level 6:**

| Spell | Mana | What the tooltip says |
|-------|------|-----------------------|
| Judgement | 7 (6% of base mana) | 10 yd, 10 sec cooldown. "Does not consume the Seal." |
| Seal of Righteousness R1 | 20 | Each swing +2 to 8 Holy. **"Slower weapons cause more Holy damage per swing."** Judging it: 23 to 25 Holy. |
| Seal of the Crusader R1 | 25 | +31 attack power, attacks 40% faster but each hit does less. Judging it: target takes up to +23 Holy damage for 40 sec; your hits keep it going. |
| Holy Strike R1 | 5 | 25% weapon damage + 2 to 4 Holy. 10 sec cooldown. |
| Holy Light R1 / R2 | 35 / 60 | Heals 42 to 51 / 76 to 90. 2.5 sec cast. |
| Blessing of Might R1 | 20 | +14 melee attack power for 1 hour. |
| Devotion Aura R1 | 0 | +55 armor to the party. |
| Divine Protection R1 | 15 | 6 sec immune, 5 min cooldown, Forbearance. |

**Talent spells (rank 1, numbers at level 6):**
- **Seal of Command** (Ret talent): 65 mana. Chance for an extra hit of **70% weapon damage** as Holy. Judging it: 46 to 51 Holy, 93 to 101 if the target is stunned.
- **Holy Shock**: 160 mana, 10 sec cooldown. 129 to 139 damage or 110 to 118 healing.
- **Light's Vigil**: 730 mana (!), heals the target's party for 315 to 333.
- **Oath of Light**: lasts **1 hour** (not 5 min). Your heals on that ally get +40 (Holy Light), +11 (Flash of Light), +23 (Holy Shock).
- **Holy Shield**: 100 mana, 10 sec cooldown. +30% block for 10 sec, **75 Holy damage per block**, 4 charges.
- **Templar's Bulwark**: 110 mana, shield = 100% of max health for 8 sec, 5 min cooldown.
- **Swift Judgement**: 1 min cooldown, doesn't share Judgement's cooldown.
- **Repentance**: 60 mana, 6 sec incapacitate, 1 min cooldown.

**Talents, by rank (first rank → max rank):**

| Tree | Talent | Ranks |
|------|--------|-------|
| Holy | Spiritual Focus | 14% → 70% (5 ranks) no pushback |
| Holy | Divine Intellect | 2% → 10% Intellect |
| Holy | Healing Light | 4 / 8 / 12% more healing |
| Holy | Improved Seals | 3% → **15%** Seal and Judgement damage (5 ranks) |
| Holy | Purifying Power | Cleanse 10 / 20% cheaper, Exorcism and Holy Wrath cooldown 17 / 33% shorter |
| Holy | Reverence | 15 / 30% of mana regen while casting |
| Holy | Illumination | 20% → 100% chance, refund 50% of base cost on a heal crit |
| Holy | Divine Favor | next heal is a sure crit, 2 min cooldown |
| Holy | Infusion of Light | next Holy Light 0.5 / 1.0 sec faster |
| Holy | Divine Precision | 4 / 8% Holy spell hit |
| Holy | Consecrated Ground | 5 / 10% |
| Holy | Holy Power | crit heals +10% → +50% |
| Holy | Boundless Light | Holy Shock crit +15 / 30% (allies without your Oath) |
| Prot | Redoubt | +6% → **+30%** block chance (sites said 20%; the game says 30%) |
| Prot | Precision | 1 / 2 / 3% hit |
| Prot | Toughness | 2% → 10% armor from items |
| Prot | Guardian's Favor | Blessing of Protection 1 / 2 min shorter |
| Prot | Sacred Duty | 30 / 60 sec off Divine Shield, Divine Protection, Templar's Bulwark |
| Prot | Improved Hammer of Justice | 5 / 10 / 15 sec shorter |
| Prot | Improved Righteous Fury | 3 / 6 / 9% less damage taken |
| Prot | Anticipation | +4 → **+20 Defense** |
| Prot | Reckoning | 8% → 40% after a block, 20% → 100% after a crit; stores 4 attacks |
| Prot | Stoicism | 10 / 20% shorter stuns |
| Prot | Shield Specialization | 15 / 30% block value; 50 / 100% chance for 4% mana on block |
| Prot | Iron Creed | Holy Strike threat 10 / 20 / 30%; 2 / 4 / 6% less damage for 6 sec |
| Prot | Shieldsworn | Holy Strike 4 sec faster, hits with your shield |
| Ret | Deflection | 1% → 5% parry |
| Ret | Benediction | 2% → 10% cheaper instant spells |
| Ret | Improved Judgement | Judgement cooldown 1 / 2 sec shorter |
| Ret | Conviction | 2 / 4 / 6% crit, all spells and attacks |
| Ret | Holy Conduit | Consecration, Holy Wrath, Exorcism, Hammer of Wrath 20 / 40% cheaper |
| Ret | Divine Strength | 2% → 10% Strength |
| Ret | Sanctified Judgement | 33 / 66 / 100% chance to refund 20 / 40 / 60% of the Seal's cost |
| Ret | Vindication | target loses 5 / 10 / 15 attack power |
| Ret | Pursuit of Justice | 8 / 15% speed |
| Ret | Eye for an Eye | 5 / 10% of crit damage reflected |
| Ret | Two-Handed Weapon Spec | 2 / 4 / 6% Physical and Holy damage; 7 / 14 / 20% less threat |
| Ret | Sacred Arbiter | Holy Strike +20%, refreshes Judgements |
| Ret | Vengeance | +1 / 2 / 3% per stack after a crit, **5 stacks**, 30 sec |
| Ret | Champion of the Light | **12 / 24 / 36 / 48 / 60% of Intellect** as spell damage; Hammer of Wrath 0.2 → 1.0 sec faster |
| Ret | Unsealed Wrath | the text in Section 4 is exactly right |

This settles most of the open questions in Section 8: Vengeance is 5 stacks, Champion of the Light is 60% at max rank, and Unsealed Wrath stores "your active Seal" (any Seal).

---

## 2. Does spell power help Paladins in Forever? **Yes. For all 3 specs.**

You asked me to check this, not assume. Here is the proof, best first.

| Proof | Spec | Trust |
|-------|------|-------|
| Nov 17 hotfix: the tank dungeon set **Soulforge Armor now has Spell Power instead of Strength**. Blizzard wrote that they are *"leaning more into Paladin tanks favoring Spell Power as their primary stat for dealing damage."* | Protection | ✅ |
| **Champion of the Light** (Retribution talent) turns your Intellect into spell damage. Blizzard built it so Ret gets spell power. | Retribution | ✅ (the % changed many times, see Section 5) |
| The **Seal of Righteousness** tooltip in the Forever game files says *"1 (+ 8.0325% of your Spell Power) to 5 (+ 12.6% of your Spell Power) Holy damage"*. Classic's tooltip has no spell power in it. | All | 🟡 (one site read the game files, [ForeverDiff](https://foreverdiff.com/spells/seal-of-righteousness/)) 🧪 |
| **Consecration** gets 4.2% of your spell power per tick (was 9.5%, lowered October 15). | All | ☑️ |
| **Retribution Aura** gets 6% of your spell power (was 13.3%, lowered October 8). | All | ☑️ |
| Every healing item also gives about **one third as much spell damage**. | Holy | ✅ (said at BlizzCon, see The Earthen Shrink research) |
| Icy Veins says spell power *"buffs all your damage except your auto-attacks"* for Ret, and *"the overwhelming majority of Prot Paladin spells scale directly with Spell Power"*. | Ret, Prot | 🟡 (a guide's opinion, from October 26) |

**What this means for the addon:** almost every Paladin attack is **Holy damage**, and Holy damage gets a share of your spell power. Your white swings (auto-attacks) do not. So for Ret and Prot, spell power and Strength **compete**. The Sim Lab should work out which wins for **your** gear, the same way The Earthen Shrink does for Enhancement.

### How much spell power does each attack get? (the "coefficient")

Only one guide lists them ([Icy Veins](https://www.icy-veins.com/wow-forever/retribution-paladin-melee-dps-pve-stat-priority), October 26). All 🟡, and some disagree with the game files. The **SP Test tab** will measure the real ones.

| Ability | Spell power share | Note |
|---------|------------------|------|
| Seal of Righteousness | 10% (one-hand), 12% (two-hand) | Game files say **7.65%** one-hand. They disagree. 🧪 |
| Seal of Fury (tank seal) | 10% per swing | 🧪 |
| Seal of Command | 29% per proc | 🧪 |
| Holy Strike | 42.9% | 🧪 |
| Judgement | 42.9% | 🧪 |
| Hammer of Wrath, Exorcism, Holy Shock | 42.9% each | 🧪 |
| Holy Wrath | 19% | 🧪 |
| Consecration | 4.2% per tick | ☑️ |

Good news from the Shaman addon: **Forever tooltips already include your spell power.** So: read a tooltip, put on spell power gear, read it again. The change tells us the real share. That's exactly what the SP Test tab does.

---

## 3. Seals and Judgements, explained simply

### What a Seal is

A **Seal** is a buff you put on yourself. It lasts 30 seconds. While it is on, **every melee swing** gets an extra effect. You can only have **one Seal at a time**. Casting a new one replaces the old one.

Think of it like a stamp on your weapon. Each hit leaves the stamp's mark.

### What a Judgement is

**Judgement** is a separate button. It "releases" your Seal at the enemy for a big one-off effect, depending on which Seal you have on.

- ✅ **New in Forever: Judgement no longer uses up your Seal.** In Classic you had to re-cast the Seal after every Judgement. Now it stays. This saves a lot of mana and button presses.
- ✅ **Nov 11:** Judgement is now a **ranged attack**. It uses your ranged hit chance and doesn't trigger melee effects.
- ✅ **Nov 13:** except **Judgement of Command**, which counts as melee again.
- ✅ **Nov 25:** Judgement debuffs on enemies refresh from your attacks again.
- 🎮 Judgement has a 10 second cooldown, a 10 yard range, and costs 6% of your base mana.

### The Seals

| Seal | What your swings do | What Judging it does | Best for | Trust |
|------|---------------------|---------------------|----------|-------|
| **Righteousness** | Extra Holy damage every hit | Holy damage burst | Everyone, early on | ☑️ |
| **Command** (Ret talent) | Chance for a big extra Holy hit (works best with slow two-handers) | Holy damage, double if the target is stunned | Retribution | ☑️ |
| **Fury** (new, level 10) | Same extra Holy damage on **every** hit, no matter weapon speed. You get an **absorb shield worth 50%** of that damage (needs a shield equipped). | Holy damage **and taunts** the enemy from 10 yards | Protection | ✅ |
| **the Crusader** | More attack power | Enemy takes more Holy damage | Opener | 🟡 |
| **Justice** | Chance to stun | Stops enemies running away | Utility | 🟡 |
| **Light** | Chance to heal yourself | Enemy's attackers get healed | Solo, healing | 🟡 |
| **Wisdom** | Chance to get mana back | Enemy's attackers get mana back | Holy, mana | 🟡 |

The exact numbers for each rank come from the tooltips. The addon will **read them from the game**, like the Shaman addon does.

---

## 4. Seal twisting, explained simply

**Seal twisting** means swapping Seals at just the right moment so **one swing gets the effect of two Seals**. In Classic it was a hard timing trick.

What happened in Forever:

1. ✅ The old Classic trick is **gone**. It doesn't work by default.
2. ✅ Blizzard first announced **Twist of Light**, a 31-point Retribution talent to bring it back.
3. ☑️ On **November 2**, Twist of Light was **removed** and replaced by a new 31-point talent: **Unsealed Wrath**.

### How Unsealed Wrath works (☑️ three sites read the same game text)

> Your melee attacks **store a copy of your active Seal** for 15 seconds, **stacking up to 3 times**. Landing an attack with a **different** Seal uses up all the stacks, giving the stored Seal its normal chance to go off **once per stack**.

In plain words:

1. Put on Seal A (for example **Seal of Command**). Swing 3 times. You now hold 3 "copies" of Command.
2. Swap to Seal B (for example **Seal of Righteousness**).
3. Your next hit does Righteousness **plus** 3 more chances of Command.

It's like charging a battery with one Seal, then spending it all when you switch.

Things we still don't know:
- ❓ Does swapping cost too much mana to be worth it? The addon can calculate this.
- ❓ Exactly which Seals can be stored. The old Twist of Light named Command, Righteousness, Fury and Justice. The new text just says "your active Seal". 🧪
- ✅ Nov 11: Windfury Totem hits no longer make stacks.

**This is a perfect job for the addon:** a "Seal Twist" helper that shows your stacks, and a calculator that says if twisting beats just keeping one Seal on.

---

## 5. The three specs

Talent names and effects come from Blizzard's [Paladin deep dive](https://news.blizzard.com/en-us/article/24302099/world-of-warcraft-forever-class-deep-dives-paladin) (✅), then updated with the **November 2** changes (☑️, from [wofwforever](https://wofwforever.com/en/guides/wow-forever-paladin-changes/), [lfcarry](https://lfcarry.com/guides/wow-forever-paladin) and [ForeverChanges](https://foreverchanges.pro/class/paladin), which read the game files).

### Everyone (baseline)

- ✅ **Holy Strike** (level 6): instant Holy damage, a % of your weapon damage plus a bonus. 🎮 Rank 1: **5 mana, instant, melee range, 10 sec cooldown, 25% weapon damage plus 2 to 4 Holy damage**. ☑️ The weapon % grows with each rank: 25, 29, 32, 36, 39, 43, 46, 50% at ranks 1 to 8.
- ✅ **Consecration** is trained by everyone at level 20. Full damage to the first 4 enemies, very little to the rest.
- ✅ **Lay on Hands** cooldown is 20 minutes (was 1 hour).
- ✅ **Blessing of Kings** is trained, not a talent.
- ✅ Fire, Frost and Shadow Resistance Auras cover the whole raid.
- ☑️ **Righteous Fury** (tank threat) is trained at level 10. +33% threat, and 90% more threat from Holy damage.
- ☑️ Blessing of Salvation was added, then **removed** on November 2.
- ✅ Nov 25: Exorcism can now crit.

### Retribution (melee damage)

- ✅ **Sacred Arbiter** (16-point): Holy Strike does 20% more damage and refreshes all Judgements on the target.
- ☑️ **Champion of the Light**: Intellect becomes spell damage, **12 / 24 / 36 / 48 / 60%** at ranks 1 to 5 (Nov 2). Also makes Hammer of Wrath up to 1 sec faster. 🧪 (this number changed 5 times in the beta)
- ☑️ **Unsealed Wrath** (31-point): see Section 4.
- ☑️ **Vengeance**: up to 3% more damage per stack, **5 stacks**, 30 seconds (Nov 2). Needs Seal of Command.
- ☑️ **Conviction**: +2 / 4 / 6% crit for **all** spells and attacks (Nov 2).
- ✅ Nov 19: **Two-Handed Weapon Specialization** now boosts **all** Holy damage when you use a two-hander.
- ✅ **Sanctified Judgement**: Judgement can refund up to 60% of the Seal's mana.
- ✅ **Benediction**: all instant spells cost up to 10% less.

Stat priority (🟡 Icy Veins, Oct 26, before Nov 2): Weapon damage > Hit > Expertise > Spell Power > Strength > Crit > Agility > Intellect. **The addon will work this out from your gear instead.**

### Holy (healing)

- ✅ Blizzard says Flash of Light is Holy's main heal, and Holy Paladins are the strongest single-target healers.
- ✅ **Holy Shock** is the 21-point talent, 10 second cooldown (was 30).
- ☑️ **Light's Vigil** (31-point): 1.5 sec cast, lasts 30 sec. The next Holy Shock on that ally has no cooldown, and their party gets healed. Allies only since Nov 2.
- ✅ **Illumination**: heal crits refund 50% of the spell's **base** mana cost.
- ✅ **Infusion of Light**: crits from Holy Shock or Flash of Light make your next Holy Light up to 1 sec faster.
- ☑️ **Reverence**: up to 30% of your Spirit mana regen keeps going while casting.
- ☑️ **Holy Power** (Nov 2): no longer adds crit chance. It makes Holy crits heal up to **50% more**.
- ☑️ **Oath of Light** (new): put it on one ally (5 min). Your heals on them are stronger. 🧪 (no number published)
- ☑️ **Boundless Light** (new): +15 / 30% Holy Shock crit on allies without your Oath.
- 🟡 Spell rank numbers from the game files: Holy Light rank 9 heals 1495 to 1665, Flash of Light rank 6 heals 292 to 325. 🧪

Stat priority (🟡 MmonsteR, Nov 24): Healing > Intellect > Crit > MP5 > Spirit > Stamina. The Healing tab will show **heal per mana** for every rank.

### Protection (tanking)

- ✅ **Seal of Fury** is the tank Seal (Section 3).
- ✅ **Templar's Bulwark**: absorb shield equal to 100% of your max health for 8 sec, 5 min cooldown. Uses Forbearance.
- ☑️ **Holy Shield**: 30% more block chance for 10 sec. Needs Templar's Bulwark.
- 🎮 **Redoubt**: 10% chance when hit to raise block chance, up to **+30%** (game file; sites said 20%).
- ☑️ **Shield Specialization**: up to 30% more block value; blocks can restore 4% max mana (once per 3 sec).
- ✅ **Anticipation**: up to **+20 Defense** (Classic was 10).
- ☑️ **Improved Righteous Fury**: 3 / 6 / 9% less damage taken (no longer threat).
- ☑️ **Iron Creed**: Holy Strike threat +10 / 20 / 30%, and 2 / 4 / 6% less damage taken for 6 sec.
- ☑️ **Shieldsworn** (new, last row): Holy Strike cooldown 4 sec shorter, and it hits with your shield.
- ☑️ Improved Seal of Fury was **removed** on Nov 2.

Stat priority (🟡 Method, Nov 20): Defense up to 440 > Stamina > Hit up to 8% > Expertise > Spell Power > Block > Crit.

**Warning about tank numbers.** "440 Defense", "8% hit", "102.4% avoidance" and "0.04% per Defense point" are all **Classic rules** (🔶). No source proves them for Forever. The Tank tab will show your **real** numbers from the game (dodge, parry, block, armor) and only use these rules as a guide until we test them.

---

## 6. Stats that matter (all specs)

From The Earthen Shrink research (Forever, ✅ unless tagged):

- Hit chance and crit chance are **one stat each** for everything (melee, spells, ranged).
- Haste is **not on gear**.
- A new effect lowers enemy dodge and parry (guides call it "Expertise"; Blizzard hasn't confirmed the name).
- ☑️ The character panel tooltip explains each stat for your class. **This is the best way to check conversions.** 🧪

| Stat | What 1 point gives | Trust |
|------|-------------------|-------|
| Strength | 2 attack power | 🟡 🧪 |
| Agility | crit (1% per 20) and 2 armor | 🟡 🧪 |
| Intellect | 15 mana, spell crit (1% per 54) | ☑️ / 🟡 🧪 |
| Stamina | 15 health per point above the first 20 (was 10; hotfix Dec 1) | ✅ |
| Defense | 0.04% dodge, parry, block and miss | 🔶 🧪 |
| Strength | Block value (1 per 20 Strength) | 🔶 🧪 |

**Hotfix, Dec 1 2026** (✅ Blizzard patch notes, Angel's screenshot):
- Stamina gives 15 health per point above 20 (was 10). The Sim Lab uses this.
- Food, bandages and healing potions (including rejuvenation and discolored potions) heal 25% more. Drinks give 25% more mana. The addon doesn't use these numbers yet.
- 🎮 Angel's summary of the same hotfix: outdoor monsters hit 20% harder, monsters in level 50+ dungeons 10% harder, lower dungeons unchanged. The Tank tab's monster hit guess now includes the outdoor +20%.

Like the Shaman addon, we mostly **don't need these**. The game tells the addon your final totals. We only need them for "what if?" in the Sim Lab.

---

## 7. What carries over from The Earthen Shrink

I read the whole Shaman addon (read only, nothing changed). These parts are **not** Shaman-specific and can be rebuilt for Paladin:

| Earthen Shrink | Silver Hand Libram |
|----------------|-------------------|
| Window with round tab icons, resize grip | Same style, gold and white Holy colors |
| Minimap button, addon compartment | Same, with a Paladin icon (like Holy Light or a libram) |
| Spell Efficiency tab (damage per mana, every rank) | Same, for Paladin attacks and spells |
| Healing tab (heal per mana, every rank) | Same, for Holy Light, Flash of Light, Holy Shock, Lay on Hands |
| Sim Lab (sliders, shift-click items, stat weights, Pawn string) | Same, plus Defense, Block and Armor sliders for tanks |
| SP Test (measure spell power share from tooltips) | Same, very important here (Section 2) |
| Inspect tab | Same, reads another Paladin's gear and talents |
| Reading talent text from the game | Same method |
| Export helper addon (saves all tooltips to a file) | A "Libram Export" helper, so you don't need many screenshots |
| Fake-game test file (`tests/fake_game.lua`) | Same idea |

**Shaman-only parts we leave out:** totems, totem timer, weapon imbues, Windfury alert, Mana Spring log.

**New Paladin-only parts:**
- **Seals tab:** which Seal is best for you, what Judging it does, and mana cost per minute.
- **Seal Twist helper:** Unsealed Wrath stacks and "is twisting worth it?".
- **Tank tab:** armor, defense, dodge, parry, block, avoidance, Seal of Fury shield, threat.
- **Lore flavor:** small quotes and names from Uther and the Order of the Silver Hand in tooltips and headers. I'll write these in my own words in the spirit of the lore.

### Addon code facts (proven in Forever by The Earthen Shrink)

- Forever uses the **modern (retail) addon system**, not Classic. `C_Spell`, `C_Item`, `C_Traits` and so on.
- **No combat log for addons.** Damage is calculated from your stats, not recorded.
- Some numbers are **secret during combat**, so we do the math out of combat.
- Tooltips can be read by the addon, so spell numbers come from the game, not websites.

---

## 8. Open questions (things sites disagree on)

1. Seal of Righteousness: 7.65% or 10% spell power (one-hand)? 🧪
2. ~~Champion of the Light: 60% at max rank?~~ **Yes** 🎮 (rank tooltips, Nov 29).
3. ~~Vengeance: 3 stacks or 5?~~ **5 stacks, 1 / 2 / 3% each** 🎮.
4. ~~Unsealed Wrath: which Seals?~~ **"Your active Seal"**, so any 🎮.
5. Seal of Fury: how much damage per swing at your rank? (One site says 35, another says 6.) 🧪
6. Does the Defense / block / avoidance math work like Classic? ❓ Needs testing.
7. ~~Judgement cooldown and mana cost.~~ **10 sec, 6% of base mana (7 at level 6)** 🎮.
8. How to read Defense, since `UnitDefense` is missing in Forever. ❓ (for Step 8)

---

## 9. What I need from Angel

**Not right now.** Screenshots only help once you have a Paladin to look at. But here is the list for later. (In Step 2 I can build the small export helper instead, so you just type one command.)

1. ~~Your Paladin's level and spec~~ Done: level 6, no talents yet.
2. Tooltips for: **Seal of Righteousness**, **Seal of Command** (if you have it), **Seal of Fury**, **Judgement**, **Holy Strike**, **Consecration**.
3. The same **Seal of Righteousness** tooltip **with a spell power item taken off**. That shows the real spell power share.
4. Talent tooltips: **Champion of the Light**, **Unsealed Wrath**, **Vengeance** (any you can see, even unlearned).
5. Character panel tooltips on **Defense**, **Block**, **Dodge**, **Parry** and **Armor** (for the Tank tab).

---

## 10. Plan for the next steps (for you to approve)

1. **Step 2: Plan.** A short list of tabs and files (like Section 7), for you to say yes or change.
2. **Step 3: Starter addon.** Window, minimap button, a "Check" command that tests what the game lets us read, and the export helper.
3. **Step 4 onward:** one tab at a time: Seals, Spell Efficiency, Healing, Tank, Sim Lab, SP Test, Inspect.

I won't write any code until you say go.

---

## Glossary

- **Seal**: a 30 second self-buff that adds an effect to every melee swing. One at a time.
- **Judgement**: a button that releases your Seal at the enemy for a one-off effect.
- **Seal twisting**: swapping Seals so one hit gets two Seals' effects. In Forever this is done with the Unsealed Wrath talent.
- **Holy damage**: the magic damage type most Paladin attacks use. It gets a share of your spell power.
- **Spell power**: a stat that makes spells (and Holy attacks) stronger.
- **Coefficient**: how much of your spell power an ability gets. 0.1 means 10%.
- **Defense**: a tank stat that makes you get hit less and crit less.
- **Block**: your shield stops part of a hit. **Block value** is how much it stops.
- **Avoidance**: your total chance to not get hit (miss + dodge + parry + block).
- **Threat**: how much a monster wants to attack you. Tanks need the most.
- **Taunt**: forces a monster to attack you.
- **Forbearance**: a debuff that stops you using some big shields again too soon.
- **Mana per minute**: how fast something drains your mana bar.
- **Stat weight**: how much one point of a stat is worth to **you**.

---

## Sources

Blizzard first.

- ✅ [Blizzard: Forever Class Deep Dive, Paladin](https://news.blizzard.com/en-us/article/24302099/world-of-warcraft-forever-class-deep-dives-paladin)
- ✅ [Blizzard: WoW Forever Hotfixes (running list, newest Nov 25, 2026)](http://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-november-23-2026)
- [wofwforever: Paladin changes, verified Nov 19](https://wofwforever.com/en/guides/wow-forever-paladin-changes/)
- [ForeverChanges: Paladin, from game files, Nov 25](https://foreverchanges.pro/class/paladin)
- [lfcarry: Paladin guide, Nov 14](https://lfcarry.com/guides/wow-forever-paladin)
- [ForeverDiff: Seal of Righteousness tooltip from game files](https://foreverdiff.com/spells/seal-of-righteousness/)
- [talentsforever: Unsealed Wrath (was Twist of Light)](https://talentsforever.com/paladin/talents/unsealed-wrath)
- [wowforevertalents: Unsealed Wrath](https://wowforevertalents.com/paladin/talents/unsealed-wrath/)
- [Icy Veins: Retribution stat priority](https://www.icy-veins.com/wow-forever/retribution-paladin-melee-dps-pve-stat-priority) and [Protection stat priority](https://www.icy-veins.com/wow-forever/protection-paladin-tank-pve-stat-priority)
- [Method: Protection Paladin, Nov 20](https://www.method.gg/wow-forever/class-guides/protection-paladin)
- [MmonsteR: Holy Paladin, Nov 24](https://mmonster.co/wow-forever/guides/paladin/holy)
- [MMONerds: Paladin hotfix changes, Nov 27](https://mmonerds.com/wow-forever-paladin-changes/)
- [Wowhead: Retribution overview, Nov 23](https://www.wowhead.com/forever/guide/classes/paladin/retribution/overview-pve-dps)
- [Team OverPowered: Paladin guide, Oct 19](https://teamoverpowered.com/forever/guides/paladin/) (older, before Nov 2)
- [forg.gg: Paladin, Oct 16](https://forg.gg/en/forever/guides/paladin) (older, before Nov 2)
- Reference addon (read only): [The Earthen Shrink](https://github.com/AliformD/The-Earthen-Shrink)
