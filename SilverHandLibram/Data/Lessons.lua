-- Silver Hand Libram: the Lessons tab text
--
-- Short, simple guides for a new Paladin. Each lesson starts with a line in
-- the spirit of Uther and the Silver Hand (our own words, not quotes).
-- Facts are WoW Forever facts, with the same trust marks as docs/research.md:
--   ✅ Blizzard said it   ☑️ 2+ sites read the game files   🟡 one site
--   🔶 old Classic rule, not proven in Forever   🧪 still to test   🎮 Angel saw it
--
-- Want to change a lesson? Edit the text between the [[ and ]].
-- A line starting with "# " becomes a gold heading.

local _, ns = ...

ns.LESSONS = {
{ id = "seals", title = "What is a Seal?", icon = "Interface\\Icons\\Ability_ThunderBolt",
  lore = "A Seal is a vow. Every swing you make keeps it.",
  text = [[
A Seal is a buff you put on yourself. It lasts 30 seconds. While it's on, every melee swing gets something extra.

You can only have ONE Seal on at a time. Casting a new Seal replaces the old one.

# The Seals
• Righteousness: a little Holy damage on every swing. Your first Seal, and good for everyone early on.
• Command (Retribution talent): sometimes a big extra Holy hit. Best with a slow two-handed weapon.
• Fury (level 10, for tanks): Holy damage on every swing, the same no matter how fast your weapon is. You also get a small shield worth half that damage (needs a shield). ✅
• the Crusader: more attack power and faster swings. Its Judgement makes the enemy take more Holy damage.
• Justice: a chance to stun. Light: a chance to heal yourself. Wisdom: a chance to get mana back.

# Which one should I use?
Look at the Seals tab. The green tick is the one that adds the most damage for you, with your weapon and your stats.

Tip: keep a Seal on all the time when you fight. A swing with no Seal is a wasted chance.]] },

{ id = "judgement", title = "What does Judgement do?", icon = "Interface\\Icons\\Spell_Holy_RighteousFury",
  lore = "Judge with a clear eye, and strike with a steady hand.",
  text = [[
Judgement is its own button. It "throws" your Seal's power at the enemy for a one-time effect. What it does depends on which Seal you have on.

• With Righteousness on: a burst of Holy damage.
• With Command on: more Holy damage, about double if the enemy is stunned.
• With the Crusader on: the enemy takes extra Holy damage from you for 40 sec.

# New in Forever
✅ Judgement does NOT use up your Seal anymore. In old Classic you had to cast your Seal again after every Judgement. Now it stays on. That saves a lot of mana.
✅ Since Nov 11, Judgement is a ranged attack (10 yards). It uses your ranged hit chance.
✅ Since Nov 13, Judgement of Command counts as melee again.
🎮 It costs 6% of your base mana (7 mana at level 6) and has a 10 second cooldown.

# How to use it
Put your Seal on, then press Judgement every time it's ready. That's it. The Seals tab already counts one Judgement every 10 seconds.]] },

{ id = "twist", title = "Seal twisting", icon = "Interface\\Icons\\Spell_Holy_SealOfWrath",
  lore = "Patience in the fight is its own kind of strength.",
  text = [[
"Seal twisting" means swapping Seals at the right moment, so you get the effect of TWO Seals from your swings.

In old Classic this was a hard timing trick. In Forever it's done with a Retribution talent instead.

# Unsealed Wrath (the last Retribution talent) ☑️
While you fight, your swings store a copy of your Seal. It lasts 15 sec and stacks up to 3 times.
When you then hit with a DIFFERENT Seal on, all the stored copies go off at once (each one gets its normal chance).

Think of it like charging a battery:
1. Put on Seal of Command. Swing 3 times. You now hold 3 copies of Command.
2. Switch to Seal of Righteousness.
3. Your next hit uses up the 3 Command copies, each with a chance for the big Command hit, AND you now have Righteousness on.

# When does this matter?
Only once you have the talent (31 points in Retribution, around level 40). Until then, keep one Seal on and judge every 10 seconds.

🧪 Blizzard changed this talent a lot in the beta (it was "Twist of Light" before Nov 2). Read the talent's own tooltip in game.]] },

{ id = "hit", title = "Hit, miss and crit", icon = "Interface\\Icons\\Ability_Marksmanship",
  lore = "A blow that never lands protects no one.",
  text = [[
# Hit chance
Every attack has a small chance to MISS. Your hit chance (from gear, talents or your race) makes that chance smaller. The addon reads your own melee hit and spell hit from the game.

What the game does NOT show is the miss chance you start with. The addon uses the old Classic numbers for now 🔶:
• Melee (swings, Holy Strike): 5% miss against a monster your level, minus your hit.
• Spells: 4% miss. Your hit can remove 3% of that, but the last 1% always misses.
• Judgement: a ranged attack in Forever, so it uses your ranged hit.

# Dodge and parry
Monsters can also dodge your melee swings (about 5% 🔶) and parry them if you stand in front 🔶. Stand behind them when you can.

# Crit chance
How often a hit is a critical hit (the big number). The game tells the addon your melee crit and spell crit.

# Crit size
How BIG a crit is isn't shown anywhere. Old Classic: melee crits do double, spell and heal crits do +50% 🔶. The Holy talent Holy Power makes heal crits bigger ☑️.

All these guesses live in one small file (Math/HitCrit.lua), so they're easy to fix once we test them in game.]] },

{ id = "mana", title = "Mana and 'per mana'", icon = "Interface\\Icons\\INV_Potion_76",
  lore = "Spend your mana like a quartermaster spends coin: never on nothing.",
  text = [[
Paladins run out of mana. So the big question is often not "what hits hardest?" but "what gives the most for my mana?"

# Per mana
"Damage per mana" = damage ÷ mana cost. If a spell does 100 damage for 50 mana, that's 2 damage per mana.
The Spells, Healing and Seals tabs all show this with a gold bar. Longer bar = better value.

# Per second
"Per second" is how fast you do it. A cheap spell with a long cooldown can be great per mana but slow.
When you have lots of mana, think per second. When you're running low, think per mana.

# Low ranks
Lower ranks of a spell cost less. Sometimes they're better per mana! The Healing tab greys out ranks that are too weak to be worth it.

# Getting mana back
🎮 At level 6 you get about 5.75 mana a second when you're NOT casting, and none while casting. So pausing between casts helps.
Drinks give 25% more mana since the Dec 1 hotfix ✅, so sitting to drink is quicker now. Food, bandages and healing potions heal 25% more too ✅.
Later: Seal of Wisdom, the Holy talent Illumination (heal crits give mana back ✅), and the Ret talent Sanctified Judgement (Judgement can give back up to 60% of your Seal's cost ✅).]] },

{ id = "stats", title = "Stats for a Paladin", icon = "Interface\\Icons\\INV_Misc_Book_11",
  lore = "Know your strengths, and you'll know where to grow.",
  text = [[
Almost every Paladin attack is Holy damage, and Holy damage gets stronger with spell power. Your plain weapon swings don't.

# Spell power helps all three specs ✅
• Blizzard changed the tank armor set Soulforge Armor from Strength to Spell Power (Nov 17), and said Paladin tanks should lean on spell power for damage.
• Champion of the Light (Retribution talent) turns part of your Intellect into spell damage ☑️.
• Forever's tooltips already include your spell power, so the numbers in the addon are what you really do.

# What each stat does (🟡 sites, 🧪 not tested yet)
• Strength: attack power (bigger swings, bigger Holy Strike).
• Agility: a bit of melee crit and armor.
• Stamina: health. Since the Dec 1 hotfix, each point above your first 20 gives 15 health (it was 10) ✅. Outdoor monsters also hit 20% harder now, so Stamina matters more.
• Intellect: mana, and a bit of spell crit.
• Spirit: mana back over time when you're not casting.
• Hit and crit: see the "Hit, miss and crit" lesson. In Forever, hit and crit from gear count for melee AND spells ✅.

# By spec (what guides say 🟡; the Sim Lab will work it out for YOUR gear later)
• Retribution: weapon damage, hit, spell power, Strength, crit.
• Holy: healing power, Intellect, crit, mana per 5 sec.
• Protection: Defense, Stamina, hit, spell power, block.]] },
}

ns.LESSON_BY_ID = {}
for _, l in ipairs(ns.LESSONS) do ns.LESSON_BY_ID[l.id] = l end
