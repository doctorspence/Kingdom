# Witch-Hunter Zone: enemies, where they stand, and the lore

*Claude Code, 2026-12-17. Owner asked: "we need to start working on enemies and their location and the lore, think this through".*
*Status: the owner answered the six decisions on 2026-12-20 (section 8). Those answers are **decided**; the rest of the
plan (enemy list, placements, lore pieces, loot) is the agreed starting point, tuned in playtests. What stays OPEN is
marked OPEN. Names marked (placeholder) are working names the owner accepted for now.*

Map coordinates are the zone's map metres (x east, y north, 0-360), the same in `levels/witch_hunter` and Codex's
`levels/hunter_atlas`, so this plan works for either map.

---

## 1. Where we start from

- The zone has ten dressed areas and 46 buildings, each with a one-line "story idea" in `BUILDINGS_PLAN.md`, but
  **no enemies, no shrines, no way in from the real game** (only the debug menu button and `Play-WitchHunter.cmd`),
  and **no lore in `WORLD_BIBLE.md`**.
- The world so far runs Tithelands (zone 1, start) → Highcrown (zone 2, castle, levels 7-12) → Sallow Mire
  (zone 3, swamp, levels 12-15). Zone 4 is still empty (the Barrow Fells were pushed to "4 or later").
- Established lore that fits this zone almost too well: **the White Knights publicly condemn forbidden magic but
  secretly use it** (`WORLD_BIBLE.md` 2 and 6). A valley ruled by witch hunters is that idea made into a place.
- The game already has about 40 enemy types. Most of what this zone needs can **reuse existing fighters with new
  data, levels and looks**, which is quick. Brand-new creatures (new models and animations) are slow; I keep those to
  a minimum and list them separately.
- The owner's goal (17 Dec): dark, deadly, old-school; any enemy can kill you; rare loot worth chasing on every enemy.

## 2. The lore in one page (frame decided 20 Dec; details PROPOSED)

**The valley (placeholder: Blackthorn Vale).** A farming valley that grew round a great abbey, Blackthorn Abbey.

**What happened.** The monks kept something under the Abbey. *What* it is stays **OPEN** on purpose. One generation
ago it was disturbed. The daughter house (the Forgotten Monastery) emptied first, then the Abbey itself. Sickness,
bad harvests and strange deaths followed in the villages, and people began to say "witchcraft".

**Who came.** The White Knights sent a hard-line chapter of witch hunters (placeholder: **the Ashen Chapter**). They
sealed the Abbey gate, built the watchtower on the ridge, took the south gate's tolls, and turned the village into
their town: a pyre in the square, a notice board of accusations, cages by the hall. They rule by fear and call it
protection.

**What the player can find out, piece by piece (environmental, no cutscenes):**
1. **Most of the burned were not witches.** The notice board's accusations are petty (a quarrel over a field, a
   widow who lived alone); the cages hold ordinary people; the cemetery has a corner of unmarked graves.
2. **But real witches exist.** An old coven lives out in the Drowned Mire and the Blackwood. They are hostile and
   dangerous, and they want the hunters gone, but they are not innocent either.
3. **The hunters use what they seize.** The hunters' path ends at the Old Keep Ruins "as if they come to look at
   something". It is where they keep and study the relics and books they take from the accused. This is the
   White Knights' established hypocrisy, shown, not told.
4. **The Abbey's undercroft is still sealed.** The hunters guard its gate from both sides. The way down becomes a
   later dungeon. What is down there stays **OPEN**.

**Stays OPEN (not decided, not hinted as fact):** what lies under the Abbey; whether it is blackstone or tied to the
green crypt glow; whether the Hollow's hermit is a witch; who first accused whom.

**Why this works for the game:** the player (an Outcast, a third party) is hunted by the hunters as a likely witch
and attacked by the coven as a hunter's dog. Both sides are hostile, which matches the brief's "players caught
between two factions", and the truth sits in the places, not in dialogue.

## 3. The enemies (agreed starting point)

Zone level **15-20** (after the Sallow Mire). Every type below gets its own data file at zone level; "reuses" means
it borrows an existing fighter's moves and model, with a new look where noted.

### The Ashen Chapter (witch hunters, a White Knights chapter)
| Enemy | Tier | Reuses | What it does | New look needed |
|---|---|---|---|---|
| Witch-Hunter | 1 | Zealot (sword and shield) | the backbone: patrols, gate guards, searches houses | done 2026-12-25: own leather coat, capelet, tall hat and scarf |
| Hunter Crossbowman | 1 | WK Crossbowman | walls, towers, the ridge | done 2026-12-25: bucket helm, waxed mantle and cloak |
| Pyre-keeper | 1 | Cleanser (torch, burning ground) | tends the pyre and the braziers, sets the ground alight | soot-black apron, hood |
| Chapter Hound + Handler | 1 | War Dog + Recruit | tracking packs at Marshwatch and the Blackwood edge | dog: none; handler: cloak |
| Chapter Acolyte | 1 | WK Acolyte (caster) | the Old Keep's secret "scholars" | grey robes, no insignia (they hide what they are) |
| Bell-ringer | 1 | Bell-ringer | rings the Hunters' Hall bell and calls every hunter near | none |
| The Inquisitor | 2 (rare) | WK Inquisitor | rules the Hunters' Hall | none |
| Templar Champion / The Executioner | 2 (rare) | as is | hold the Abbey gate and the Old Keep | none |
| **Witchfinder (placeholder name)** | **zone boss** | Executioner or Templar moveset, new attacks | the chapter's master, at the Abbey gate | **yes: unique model** |

### The coven and the woken things
| Enemy | Tier | Reuses | What it does | New look needed |
|---|---|---|---|---|
| Mire Witch | 1 | Mire Witch (poison caster) | in the Drowned Mire and the Blackwood clearings, often in twos and threes | no |
| Drowned | 1 | Drowned (hidden until 7 m) | under the Drowned Mire's pools | no |
| Mire Hound | 1 | Mire Hound | the coven's beasts, packs in the Blackwood | no |
| Bog Brute | 2 (rare) | Bog Brute | the Drowned Mire's deep end | no |
| **Coven Mother (placeholder)** | **named** | Mire Witch moves, stronger, summons hounds | the Blackwood's deepest clearing | yes: bigger witch look |
| **The Last Brother (placeholder)** | **named, night only** | Bell-ringer moves, slower, heavier | the Forgotten Monastery bell tower: "some say the bell still rings". At night it does | yes: monk's robe (the Mystic robe is the quality bar) |

### Only if wanted later (new models, slow)
Grave-risen dead for the Cemetery at night; a wolf or a great elk for the Blackwood. I would not start with these.

## 4. Where they stand, area by area (agreed starting point)

Group sizes are starting values for playtests. "Post" means what they are doing before they see you
(`ENEMY_LIFE_PLAN.md`: posts, idle tasks, alert ladder).

| # | Area (map x, y) | Who | Post, what they are doing | Shrine |
|---|---|---|---|---|
| 0 | **West Track** (8, 128): the way in until 2026-12-28, now a quiet end of the valley | nobody at the arrival; Marshwatch's crossbowmen can see the track | the first view: the outpost south, the mire north | **yes**: the arrival point |
| 1 | **South gate** (180, 12): **the way in from the Sallow Mire since 2026-12-28** | 2 Witch-Hunters at the gate, 1 Crossbowman on the wall | watching the road up from the swamp | no |
| 2 | **The Hollow** (200, 105): optional, waterfall and lake | 3 Mire Hounds by the water; the hermit's hut (see 5.4) | hounds drinking at the pool | no |
| 3 | **Marshwatch Outpost** (35, 100) | 3 Witch-Hunters, 2 Crossbowmen on the platform, 1 Handler + 2 Hounds | poling out after quarry; the horn on the gallery is an alarm that wakes the Drowned Mire's edge | no |
| 4 | **Drowned Mire** (25, 190) | 4-6 Drowned in the pools, 2-3 Mire Witches, rare Bog Brute (12%) | witches at a fire on the far bank; Drowned hidden | no |
| 5 | **Witch-Hunter Settlement** (105, 175): the hunters' town | 6-8 Witch-Hunters, 2 Pyre-keepers at the pyre, 2 Crossbowmen, 1 Bell-ringer, the Inquisitor (rare, 12%) in the Hall | searching houses, guarding cages, feeding the pyre. The bell calls the whole town: you sneak or you run | **yes**, at the edge (an old wayside shrine the hunters ignore) |
| 6 | **Cemetery Hill** (170, 220) | 2 Witch-Hunters digging, 1 Pyre-keeper | burying the burned in the unmarked corner | no |
| 7 | **Ridge Camp + Hunter's Ridge** (55, 280 / 85, 325) | 4 Witch-Hunters at the camp, 2 Crossbowmen on the tower, 1 Handler + 2 Hounds | the camp sleeps and eats; the tower watches the valley. Its signal brazier is lore for now, not a mechanic | no |
| 8 | **Blackwood** (305, 225) | Mire Hound packs (2-3), Mire Witches at the moonlit clearings, the **Coven Mother** at the deepest one | witches standing in the moon shafts | **yes**, at the wood's edge on the path |
| 9 | **Forgotten Monastery** (295, 95) | 2-3 Dark Ages Raiders looting (they came for what the monks left); **The Last Brother** in the tower at night | raiders prising up floor slabs | no |
| 10 | **Old Keep Ruins** (310, 320): the secret | 3 Chapter Acolytes, 2 Witch-Hunters, Templar Champion (rare, 12%) | acolytes reading at lecterns among seized relics; one lit candle circle | no |
| 11 | **Blackthorn Abbey** (215, 270): the end of the zone | 4 Witch-Hunters on the walls, the Executioner (rare) in the forecourt, the **Witchfinder** at the sealed undercroft gate | the boss stands over the sealed door; beating him opens the way down (the later dungeon) | **yes**, before the boss (built: Abbey Road Shrine at the foot of the Abbey hill, 204, 223) |

About **55-70 enemies** in all, plus rares and named. Idle far-off enemies already sleep (`enemy_sleep.gd`); the
frame rate gets measured in round 2 before adding more.

**The valley is turned (owner, 2026-12-28: "rotate blackthorn vale 90 degrees clockwise so when u enter from the swallow mire, you
enter blackthorn vale from the current south side"; "keep everything but rotate it"):** it stands a quarter turn clockwise in the realm
(`Net.ZONE_YAW`), so its own south gate faces west onto the Mire and is the way in. Nothing inside it moved: this document, `layout.json`
and `vale.gd` keep the valley's own directions (its "south" is west in the world, its "west" is north). The gate's two hunters and
the crossbowman now look out over the swamp road. From the gate the main road runs on to Marshwatch and the town, or right to the
Monastery and the Hollow. The routes below are as they were before the turn.

**Routes before the turn (owner, 20 Dec: the way in is from the west):** out of the Sallow Mire's east side → in on the
valley's **west edge** between Marshwatch and the Drowned Mire (shrine at the arrival) → south past Marshwatch, or
north through the Drowned Mire, or east up the road to the hunters' town → Cemetery → the ridge or the Blackwood →
the Abbey. The south gate is now the far end of the valley (it can lead on to a later zone). The Old Keep and the Hollow are
optional and hold the best secrets and loot. Four shrines (west way-in, town, Blackwood edge, Abbey).

**Day and night (owner, 2026-12-25): "mostly night", the day only a sunrise and a sunset, always dark and cloudy, never really light, no sunlight. Built.** At night the hunters carry torches (easier to see,
harder to sneak past), the Drowned and the witches hit harder, and the Last Brother appears. This would come after
the basic enemies work.

## 5. Lore you find, not read (PROPOSED)

Short notes, item descriptions and set dressing, in the style the bible asks for (`WORLD_BIBLE.md` 7):
1. **The notice board** (settlement junction): five accusations. Four are petty or spiteful; one is true.
2. **The cages** beside the Hunters' Hall hold villagers (set dressing, not enemies).
3. **The unmarked corner** on Cemetery Hill: fresh graves, no names, one small wooden toy.
4. **The Hollow's hermit**: an old woman's hut with herbs and small skulls, nobody home. Her one note could be
   read either way. Stays OPEN.
5. **The Old Keep's ledger**: the hunters' own list of what they seized, and what they "put to use".
6. **The Monastery**: the floor slabs the raiders prised up show steps going down, filled with rubble.
7. **Item descriptions** on each enemy's rare drop carry most of the rest (section 6).

## 6. Loot worth chasing (decided 2026-12-26)

**The owner's decision, 2026-12-26: "No, only what they carry."** So the hat below is built, because he wears it. The Needle, the
Charm and the Brand are off: nobody is seen carrying them. The first proposal, kept for the record:

The rule is "enemies drop only what they carry" (`LOOT_PLAN.md`). The 17 Dec review proposed a small
"pouch" exception for rare finds; that is still the owner's call. With either rule, each enemy type here gets
**one signature rare** at old-school odds (1 in 256 to 1 in 1,000) with its own line of lore, for example:
- Witch-Hunter: **Pricker's Needle**, a long thin dagger. *"Used to find the mark that proves a witch. It always found one."*
- Mire Witch: **Bog-hag's Charm**, a bone and hair amulet.
- The Inquisitor: **Chapter Brand**, a branding iron used as a mace.
- Witchfinder (boss): **Witchfinder's Hat**, wide-brimmed and black; guaranteed the first time, the rest of his
  table rare.

## 7. Build order (after approval; small rounds, each committed)

1. **DONE 2026-12-20 (WORK_LOG.md). Hook the zone into the game:** walk east out of the Sallow Mire into the valley's west edge, the four shrines,
   the zone at the hardest fighting skill (enemy levels come with the enemies in round 2). Keep the debug button.
2. **DONE 2026-12-23 (WORK_LOG.md): both kinds, at the gate, Marshwatch and the town, with the cloak and hat.** Not placed yet, and
   not in any round below: the Pyre-keepers, the Bell-ringer, and the Handlers with their hounds (section 4). **The hunters:** the Witch-Hunter and Crossbowman data and placements for the gate, the settlement and
   Marshwatch, using today's looks. Then the cloak-and-hat look.
3. **DONE 2026-12-25 (WORK_LOG.md), with the Pyre-keepers, Bell-ringer, Handler and hounds.** **The coven:** Mire Witches, Drowned, hounds, the Bog Brute in the Mire and the Blackwood.
4. **DONE 2026-12-25 (WORK_LOG.md), except the rare Executioner at the Abbey and the Old Keep. (The Executioner in the town square is built: last section.)** **Rares and named:** Inquisitor, Templar, Executioner, Coven Mother, the Old Keep.
5. **DONE 2026-12-25 (WORK_LOG.md).** **The Witchfinder** (needs his own model) and the sealed undercroft door.
6. **DONE 2026-12-25 (WORK_LOG.md). The only signature rare is the Witchfinder's Hat (section 6).** **Lore dressing and items** from sections 5 and 6, then night behaviour.

Each round: walk tests, enemy checks, 3-player network check, screenshots.

## 8. The owner's decisions (2026-12-20)

1. **Where the valley sits: zone 4, EAST of the Sallow Mire.** You travel east out of the Mire and come in on the
   valley's west side (owner's words: "in the swamp zone, you would travel east out of that zone to enter west side
   of witch hunter zone"). Not the south gate, as first proposed. **Changed 2026-12-28:** still east of the Mire, but
   the valley is turned a quarter clockwise, so you come in by its south gate (section 4).
2. **The witch hunters are White Knights, "but like hard and evil"**: a hard-line chapter of the order, cruel by
   intent, not misguided.
3. **The witches are real, and the burned were mostly innocent** (both), as recommended.
4. **The hunters' town is hostile**, with shrines outside it, as recommended.
5. **The enemies go on the Terrain3D map (`levels/witch_hunter`) first**, as recommended.
6. **Names:** Blackthorn Vale, Blackthorn Abbey and the Ashen Chapter are kept as working names (placeholders).
   The Witchfinder's name is still to be chosen.

Still OPEN: what lies under the Abbey; whether it is blackstone or tied to the green crypt glow; whether the
Hollow's hermit is a witch; who first accused whom.

## The Executioner, the town's mini boss (built 2026-12-25; files are named "headsman")
Owner's pick: concept A with ripped-off sleeves, a black knee-length cloak, a knotted rope belt and a
long axe with one great crescent blade. By the pyre in the town square (`TownHeadsman` in `vale.gd`). Leans on his
planted axe until disturbed. Level 17, 1900 health (more with friends), boss bar, the castle Executioner's three
moves: pick swing 66 damage, delayed overhead 75, charge 70 (owner, 2026-12-27: the charge was 112.5, "make it 70"; no enemy blow over 75, so the overhead went from 90 to 75). Drops what he wears, rope, rarely (2%) his own axe,
The Executioner's Axe (Legendary, two-handed, bleeds; owner, 2026-12-26). No woodcutter's axe: he doesn't carry one (owner, 2026-12-25). Numbers and his place are first guesses, for the owner to tune.
Check: `tests/run.gd -- headsman_check [picture folder]`.
