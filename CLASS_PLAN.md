# CLASS_PLAN: primary classes, subclasses, factions

> **Update (2026-12-27): the Martial's four paths and their skill trees are built.** See "The Martial paths" just below. Rebuilt as branching trees on 2026-12-28. It replaces the old three (Warrior / Rogue / Ranger) and the level 10/15/20 automatic abilities for the Martial. Vanguard and Mystic are unchanged.

## The Martial paths (owner, 2026-12-27)
**Owner's words:** "for the DPS class, the specs you can choose at lvl 10 are Knight, Warrior (like barbarian), Ranger, Assassin (stealth), create their abilities and their skill tree just like Champions of Norrath" (with two screenshots of that game's skill page). Then, on 2026-12-28: "build all the skill trees just like champions of norrath skills", "use the newer [...] call to arms if u need to", "you can use the actual name of the skills and everything". So the skills, their names and what unlocks what now follow *Champions of Norrath* and *Champions: Return to Arms*, as told by players' guides. **This replaces "everything stays original" for skill names only.** Pictures, descriptions and numbers are ours.

**How the trees work** *(rebuilt 2026-12-28 to branch like the owner's reference; tried first on `docs/skill_trees/skill_tree_tester.html`)*
- Choosing a path at level 10 opens its tree on the menu's **Skill Tree** tab (T). The Martial's own 12 talents stay on the Talents tab, unchanged.
- **Skill points per level: 2 (levels 10-14), 3 (15-19), 4 (20-30): 69 at level 30.** A tree holds 130-150 ranks, so a build covers about half.
- 13 to 15 skills a tree. A skill has 10 ranks (theirs 20) and **each rank needs one character level more** than the one before.
- A skill needs a point in the skill above it; some need two (Holy Armor, Bind Wound, Harm Touch).
- **Abilities are bought, not given**, and gain something at rank 5 and at rank 10.
- Points come back for free at a shrine. The path itself is still permanent.
- Saves from before keep every rank the new tree allows; the rest comes back as points.

| Path | Follows | Left | Middle | Right |
|---|---|---|---|---|
| **Knight** | High Elf Cleric, plus a shield and a charge | Blunt Weapons > **Shield Bash** > Endurance > Natural Resistance; also > **Hammer of Wrath** > **Blinding Light** | **Holy Armor** (both sides) > **Healing** > Blessed > **Charge** | Slashing Weapons > **Holy Strike** > Strong Stance > Riposte; also > Bind Wound |
| **Warrior** | Barbarian Warrior (Berserker Rage from Return to Arms) | Blunt Weapons > **Slam** > Endurance > **Ground Pound** and **Charge** | Bind Wound (both sides) > **Shield Bash** > **Ancestral Call** > Berserker Rage | Slashing Weapons > Dodge > Critical Hit > **Cyclone** > Riposte; also > Stunning Strike |
| **Ranger** | Wood Elf Ranger | Slashing Weapons > Endurance > **Entangle** > Penetrating Arrows | Archery > **Multi Fire** > **Cold Arrow** > **Poison Arrow**; also > **Fire Arrow** > **Explode Arrow** | Blunt Weapons > Critical Hit > Regeneration > **Healing** |
| **Assassin** | Dark Elf Shadowknight, plus the stealth the owner asked for | **Vanish** > Backstab > **Engulfing Darkness** > From the Dark | Disease Blade > **Disease Bolt** > **Disease Trail** + **Disease Shield** > **Harm Touch** | Slashing Weapons > Life Tap > Critical Hit > Riposte |

- **Edit the trees in one place:** `tools/skill_trees/build_trees.py` writes the four `.tres` files and the tester page's table (then run `docs/skill_trees/build_tester.py`). Don't edit the skills in the `.tres` files by hand; lore texts there are kept.
- **Not copied, because the game has nothing for it yet:** Dual Wield (no fighting with two weapons), Summon Skeleton, Convert Undead and Raise Army (no allies that follow you), Summon Arrows and Light Quiver (arrows don't run out).
- **Gaps:** the guides disagree here and there, and none gives every number. Vanish, Backstab and From the Dark are not theirs.
- Disease = the game's poison. Slashing Weapons counts for every blade, axe and spear; Blunt Weapons for maces, hammers and staves.
- **Skills that left the trees** (their code stays): Heartseeker, Arrow Storm, Hunter's Snare, Twin Nock, War Cry, Red Mist, Throat Cut, Ghost Lunge, Fan of Knives and the old passives.
- A path has up to 7 abilities, so there are 10 ability keys: 1 to 9, then 0 (gamepad: LT + D-pad up / left for the last two).

(Bold = abilities.) All numbers, texts and rank bonuses are in the `.tres` files; what a rank 5 or 10 bonus does is in `ability_caster.gd` (`_rank`).
- "Smaller enemies" = not a boss and under 1.4 times normal size.
- Blessed counts for you too, not only friends.

- **Vanish and enemies:** ordinary enemies lose you at once and stand looking (or turn on a friend they can see), so your next blow is a real sneak attack (x3 with a dagger). Bosses are not fooled. Striking gives you away.
- **In co-op** the host decides who killed what and tells the killer (`Player.killed_one`), so kill skills also count deaths by your bleed or poison.
  War Cry, the Mystic's Hex and the bonus against bleeding enemies now work fully for players who join, too; before, only the host got them.
- Inside the code the Assassin is still `subclass_rogue`, so saves and links keep working.
- **Knight and Vanguard** are kept apart on purpose: the Knight has no taunts and no extra threat (but does heal and bless friends).
- Lore texts for the Knight (a knight without a lord, tied to the Outcasts, "The Unsworn Oath") are **proposed**, not canon.
- **Files:** `data/subclasses/subclass_{knight,warrior,ranger,rogue}.tres` (all numbers and texts), `game/classes/skill_data.gd`, `game/ui/talent_panel.gd` (both pages), `game/ui/stone_style.gd`, icons in `assets/ui/skills/`. Check: `paths_check`; pictures: `visual_skill_tree`.

### Tier 2 weapons (owner, 2026-12-28)
**Owner's words:** "for tier two, we need to make stuff for each spec. so for DPS we have Knight, Barbarian, Archer, and Assassin. Make weapons for each spec."
All need level 12. Damage is at item level 1, like every item; the tier 1 steel weapon is in brackets. Picture: `docs/weapons/tier2_weapons.png`.

| Path | Weapon | Damage | What it is good at |
|---|---|---|---|
| **Knight** | Unsworn Longsword | 37 (33) | Steadier guard than other swords (stops 70%), heavier on balance |
| | Unsworn Shield | - | Blocking costs 0.37 stamina a point (steel 0.42) |
| | Unsworn Greatsword | 40 (35) | Heavy on balance, guards well |
| **Warrior** (Barbarian) | Reaver's Greataxe | 43 | Makes them bleed; both hands always on the haft |
| | Reaver's Axe | 32 | One-handed, bleeds |
| | Reaver's Maul | 41 | Ignores 35% of armor, the hardest on balance, slow |
| **Ranger** (Archer) | Hartshorn Longbow | 23 (19) | Hard, slower shots |
| | Hartshorn Shortbow | 18 (19) | Shoots about a fifth faster, 10% critical |
| | Hartshorn Spear | 29 | Long thrusts, for when they get close |
| **Assassin** | Sootsteel Dagger | 20 (17) | 15% critical, sneak attack x3 |
| | Sootsteel Hooked Knife | 17 (17) | Poisons |
| | Sootsteel Shortsword | 31 (33) | Quick, 10% critical, sneak attack x2.5 |

- No path is locked to its weapons: the item card only says "Made for the ..." (`ItemData.made_for`).
- **The look (owner, 2026-12-28):** "make the weapons more 12th century medieval. we doing low fantasy", then "you can make them more cool. i was just saying needs to be 12th century", then, about the first set: "i like these more. just make them more 12th century and also make them higher detail". So: the first set's shapes, built the way that century built them, with fine detail. Wheel pommels, swept crosses, letters inlaid in the fuller and a torn red banner; a blue shield with the arms cut away and mended with iron straps; dark axes with silver plaits, ground edges and shaggy hide; a mason's block in a riveted harness; yew, sinew and stag's horn on the bows and spear; ring pommels, claw guards, black cord and a stained groove on the dagger and knife. The inlaid marks spell nothing. New weapons for other paths follow the same rule.
- **Where players get them (owner, 2026-12-28):** "they drop from enemies, theres gonna be tier two enemies w these weapons". An enemy drops one only if it carries it (`LOOT_PLAN.md`). Those enemies aren't built yet, so nothing drops them today; they stay out of random loot and merchants' stock.
- Names and item texts are **proposed**. Tier 2 armor for each path: not started.

- **Not done:** trees for Guardian and Cleric; a real bow-drawing animation (the special arrows use the bow's present one); a starting bow or dagger for a new Ranger or Assassin (they need to find or buy one); balance by playing.

---

*Planning notes only. Nothing in this file is built yet. Written 2026-11-21 from your class/subclass/faction brief and a read of the current code.*

> **Update (2026-11-21, later): Priorities 1, 3 and 4 are mostly built** (data types, saves and sync, the level 10 choice screen, faction and subclass lore data, and abilities for Warrior, Guardian and Cleric); the rest is paused by you. **Earlier update: Priority 2 is done in a new form.** The three primary classes (Martial / Vanguard / Mystic, with abilities at levels 2, 4, 6) are built; see DESIGN.md section 6. Subclasses, factions and the level 10 choice are still future work. Decisions so far: the subclass choice can be re-picked in future; the three names are provisional. Talents were rewritten for the new abilities (they stay per class for now).
>
> **Original status (2026-11-21): planned only, nothing built.** Next step is Priority 1 (section 3). The five questions in section 4 are still open, and none of them block Priority 1. The live classes are still Bulwark, Lamplighter and Headsman (DESIGN.md section 6).

## 1. What you asked for (kept so nothing is lost)

### Primary classes (chosen at level 1, creator)
| Primary | Role | Subclasses (unlock at level 10) |
|---|---|---|
| **Martial** | Physical DPS | Knight, Warrior (Berserker), Ranger/Marksman, Assassin *(owner, 2026-12-27; was Warrior, Rogue, Ranger)* |
| **Vanguard** | Tank / defense | Guardian/Shieldbearer, Paladin, Warden/Spiritbinder |
| **Mystic** | Magic / healing / support | Cleric/Healer, Mage/Arcanist, Warlock/Occultist |

Subclass identities:
- **Warrior / Weaponmaster:** greatswords, axes, longswords, dual weapons. Heavy physical damage, weapon combos, parries, counters.
- **Rogue / Assassin:** daggers, short swords, throwing knives. Crits, stealth, backstabs, poison, bleed, mobility.
- **Ranger / Marksman:** longbows, shortbows, crossbows, spears. Ranged damage, precision, traps, tracking, weak points.
- **Guardian / Shieldbearer:** sword and shield, tower shields, maces. Blocking, taunting, counters, high defense, ally protection.
- **Paladin:** swords, shields, maces, warhammers. Defensive auras, protective abilities, sacred attacks, group support.
- **Warden / Spiritbinder:** staves, axes, spears, ritual charms. Summoned companions, spirit guardians, protective rituals, battlefield control.
- **Cleric / Healer:** healing, cleansing, blessings, recovery. Early healing is herbs, bandages and remedies; powerful magical healing comes later.
- **Mage / Arcanist:** fire, ice, lightning, arcane. Projectiles, area attacks, crowd control. Grows more powerful as the story progresses.
- **Warlock / Occultist:** curses, life drain, damage over time, dark rituals, debuffs. Later blood magic, soul manipulation, demonic summons, forbidden entities.

### Progression rules
- **Levels 1-9:** develop the primary class (basic weapons, techniques, class abilities). **No subclass-exclusive abilities.**
- **Level 10:** choose ONE subclass. It should feel meaningful and permanent. Players can preview each subclass (identity, weapon specialties, progression direction) before choosing.
- **Level 10+:** subclass-specific abilities, passives, weapon specialties and advanced skills. Structure it so more can be added later.
- Martial and Vanguard must stay viable physical fighters all game; not every class becomes magical. Magic starts rare and frightening and grows more accessible.

### Subclass choice as a world event (lore now, quests later)
| Subclass | Initiation |
|---|---|
| Warrior | A trial of arms, or defeat a formidable opponent |
| Rogue | An infiltration or an assassination |
| Ranger | Hunt a dangerous creature |
| Guardian | Defend a settlement or survive an overwhelming assault |
| Paladin | Take an oath and prove your commitment to it |
| Warden | Bond with an ancient spirit or guardian |
| Cleric | A healing or spiritual rite |
| Mage | Find an ancient magical artifact or forgotten knowledge |
| Warlock | Make contact with something forbidden and survive it |

### Factions (lore only, never a class restriction)
- **The White Knights:** claim to preserve order and peace; really want control and their own authority. Publicly condemn forbidden magic while secretly using it. Noble, disciplined, traditionally medieval look. Associated: Guardians, Paladins, Clerics.
- **The Dark Ages:** embrace forbidden magic as "the next evolution"; rituals, blood magic, sacrifice. Oppose the White Knights but are just as corrupt. Darker, unsettling, still medieval. Associated: Warlocks, Corrupted Mages, Spiritbinders.
- **The Outcasts:** mercenaries, wanderers, survivors, exiles, independents. Neither good nor evil; they refuse both powers. **The natural starting point for player characters.** Associated: Warriors, Rogues, Rangers, and independent practitioners of anything.
- **Rule:** any player may pick any class and subclass whatever their faction ties. A Paladin needn't join the White Knights; a Mage needn't join the Dark Ages. Class = how you fight; faction = your political and cultural ties.

## 2. How this fits the game today (what I found)

The current three classes already match the three primaries closely, so this is a **reshape, not a rewrite**:

| Today | Becomes | Notes |
|---|---|---|
| Headsman (melee DPS, Tally, greatsword) | **Martial** | Tally notches fit crits/combos; keep resource |
| Bulwark (tank, Resolve, sword and shield) | **Vanguard** | Taunt/threat/Resolve already built |
| Lamplighter (healer, Oil, lantern-staff) | **Mystic** | Heals and statuses already built; early flavor needs to become herbs and remedies |

Useful facts about the code:
- A class is one data file (`data/classes/*.tres`) holding 6 abilities (levels 1/3/6/10/15/20), 12 talents, a passive, a resource and starting gear. All stat, passive and talent numbers are read through `CharacterStats`, so a **subclass can be a second data file that layers on top** (extra abilities, passive mods, weapon scaling) without changing combat code.
- The existing level 10/15/20 abilities (Rallying Bellow, Hold the Line, Unbroken; Flare, Beacon, Pyre; Cleave, Feint, Red Mist) can become the **first subclass abilities** (Guardian, Cleric, Warrior) so nothing already built is thrown away.
- Characters are saved by class ID. Old saves (`class_bulwark`, `class_lamplighter`, `class_headsman`) need an alias to the new IDs, and the save needs one new field (`subclass`).
- The hotbar is a fixed 6 slots read straight from the class. Slots 4-6 can show "Lv 10: choose a path" until a subclass is picked.
- **Ability "kinds" are code.** Each ability's behaviour lives in `ability_caster.gd`, so new unique mechanics (stealth, traps, companions, curses, auras, new spells) each need real code. That is where most of the effort is, not the data files.
- **Risks to handle:** (1) the 12 talents per class include ones that modify level 10+ abilities, which would show for players who never get those abilities; (2) `class_check` tests every ability of every class by name and level and will need rewriting; (3) other players see your class over the network, so the sync needs the new IDs.

## 3. Priorities (what to build, in order)

### Priority 1: Foundations (small, safe, do first)
- `SubclassData` and `FactionData` resource types, so lore and subclass content are **data files, not code**. Fields: ID, name, primary class, tagline, identity text, weapon specialties, progression direction, abilities (levels 10/15/20), passive and its mods, faction association, initiation title and story, "planned abilities" notes.
- `CharacterStats` gets an optional subclass: layers its abilities and passive on the class; `can_choose_subclass()` is true at level 10 with none chosen.
- Save and load the subclass. Alias the old class IDs. Sync the subclass over the network the same way class is synced.

### Priority 2: Level 1 primary classes (your item 3)
- Rename the three classes to Martial / Vanguard / Mystic with new descriptions, keeping their gear and resources (so the feel you just approved doesn't change).
- Trim each to the three level 1-9 abilities (levels 1/3/6); rewrite their texts. Mystic's early abilities get herb/poultice/bandage flavor (same mechanics, new names).
- Update the character creator text (role, story, all characters begin as Outcasts).
- Rewrite `class_check` for the new structure.

### Priority 3: Level 10 subclass choice (your item 4)
- "Choose your path" at any shrine once you reach level 10, plus a banner at level 10.
- A preview screen showing all three subclasses of your class: identity, weapon specialties, progression direction, abilities (built and planned), the initiation lore, and the faction association. A confirmation that says the choice is permanent.
- Hotbar slots 4-6 unlock with the subclass. First abilities for each subclass reuse existing mechanics where they fit (Guardian, Cleric, Warrior first); the rest are marked "planned".

### Priority 4: Lore and faction framework (your items 5 and 6)
- Faction data files (White Knights, Dark Ages, Outcasts) and each subclass's initiation story written into its data, shown in the preview.
- Update DESIGN.md sections 2 and 6 to match this plan.
- Faction association is **display only**: no gating anywhere.

### Priority 5: Unique subclass abilities (largest; one subclass at a time)
Roughly easiest to hardest, by how much new code each needs:
1. **Guardian, Warrior, Cleric:** mostly reuse existing mechanics.
2. **Paladin:** needs persistent party auras (new "aura" effect).
3. **Mage:** needs damage spells (fire/ice/lightning projectiles and areas) and crowd control.
4. **Rogue:** needs stealth/detection, backstab, throwing knives, a poison buff.
5. **Ranger:** needs ability-driven ranged shots, traps, tracking, weak-point hits.
6. **Warlock:** needs damage over time, life drain, curses (debuffs); later blood magic, soul and summon systems.
7. **Warden:** needs summoned companions and AI allies (the biggest single system).

### Priority 6: Initiation events (needs the quest system, which is on the "Later" list)
- Until quests exist, the shrine choice stands in for every initiation. The data keeps a hook so each subclass can later require its trial.
- Order that suits what already exists: Warrior (defeat a named elite, like Hobb), Ranger (hunt a rare), Guardian (defend a spot, using the spawn director), then the more story-heavy ones (Paladin oath, Warden spirit bond, Cleric rite, Mage artifact, Warlock forbidden contact, Rogue infiltration).

### Priority 7: Rebalancing and polish
- Per-subclass talent trees, weapon proficiencies, subclass visuals, magic growing with the story, tuning for 3 players.

## 4. Decisions I'll need from you (none block Priority 1)
1. **Re-pick later?** The brief says the choice should feel permanent. Should there be any way to change it (a rare item, a New Game+), or never?
2. **Interim gate:** until the quests exist, is "choose at any shrine at level 10" fine, or should it wait for a placeholder trial (such as defeating a named elite) from the start?
3. **Starting weapons:** keep today's (greatsword, sword and shield, lantern-staff) for the three primaries, or give each something more generic?
4. **Talents:** keep the current 12 per class for now (some will point at abilities not yet unlocked), or move talents under the subclasses?
5. **Names:** keep "Martial / Vanguard / Mystic" and the slash names ("Warrior / Weaponmaster") as final, or shorten the display names?
