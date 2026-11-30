# DESIGN INBOX: ChatGPT → Claude Code

Design and art-direction decisions made in ChatGPT land here. Claude Code reads this file at the start of every session.

## How ChatGPT (or the owner) adds an entry
Add it at the top of **Waiting**, using this format:

```
### YYYY-MM-DD: short title
- **Area:** art direction / zone 1 / zone 2 / zone 3 / Gullet / classes / factions / UI / combat / loot / other
- **Decision:** what was decided, in plain words
- **Details:** colors (hex), materials, shapes, references, numbers
- **Status:** decided / idea, not decided yet
- **Replaces:** the older decision or doc section this overrides, if any
```

Keep each entry short and concrete. "Idea" entries are for planning only: Claude Code must not build them.

## How Claude Code handles the inbox
1. Read everything under **Waiting**, and tell the owner what's new.
2. For each **decided** entry: write it into the right doc (art direction and palette: `DESIGN.md` 12.1; zones: `ZONES_DESIGN.md`; Zone 1 look: `GREENWOOD_OVERHAUL.md`; the Gullet: `GULLET_DESIGN.md`; classes and factions: `CLASS_PLAN.md`; art needs: `ART_NEEDS.md`). Add any new work to `PRIORITIES.md` or `TODO.md`.
3. If an entry clashes with `SPEC.md`, an existing doc or what's built, ask the owner before filing it.
4. Move the entry to **Filed**, saying where it went. Commit and push.

---

## Waiting

### 2026-11-30: World Bible foundation and Highcrown crypt lore boundaries
- **Area:** world lore / Highcrown / factions / other
- **Decision:** Create and use `WORLD_BIBLE.md` as the dedicated source of truth for world history, factions, mythology, regions and narrative mysteries. Keep `DESIGN.md` focused on game design and implementation-facing decisions. Claude must read the World Bible before authoring story-critical content and preserve the distinction between established facts, proposals and open questions.
- **Details:** The foundation document has been created on GitHub. It records existing supported lore and clearly labels unapproved ideas. The Highcrown crypt is discussed as a possible burial place for White Knights and/or important figures, with possible reliquaries, concealed rooms and a forbidden experiment area. The green glow/corruption, the crypt's history, the identity of those buried, any experiments and the relationship to blackstone or forbidden magic are **idea, not decided yet**. The bailey culverts connecting physically into the crypt and from there to keep spaces are a proposed level-design direction; exact entrances, exits and route topology are not approved. Do not invent canon or build narrative content from these proposals. The owner must approve specific lore before it is treated as established.
- **Status:** World Bible foundation created; crypt-specific story and route details are **idea, not decided yet**.
- **Replaces:** Nothing. Adds a dedicated lore reference without overriding SPEC.md or existing zone documents.
- **Claude follow-up:** Read `WORLD_BIBLE.md`; check `CLAUDE.md` now points to it; identify any existing Highcrown/crypt/culvert lore in `CASTLE_SWAMP_PLAN.md`, `ZONES_DESIGN.md` and related docs. Report conflicts or missing links to the owner. Do not silently rewrite established documents or implement the proposed crypt lore/routes.

### 2026-11-23: KINGDOM inventory and character panel UI standard
- **Area:** UI / loot
- **Decision:** Adopt the approved Champions of Norrath-inspired combined character and spatial inventory screen, with Oblivion-inspired top navigation. Owner supplied an actual in-game screenshot on 2026-11-25; it is now the visual reference for the implemented composition and styling, rather than relying only on the earlier concept. The clarified equipment layout is authoritative for the UI: one ring slot, no belt slot, and one Utility slot that also equips the cloak. Keep the existing two weapon sets and their swap behavior; the character panel shows the currently active main-hand and off-hand slots.
- **Details:** Actual in-game screenshot: black top navigation with Character, Inventory, Map, Talents, Quests, System and subtle gold active-tab highlight; ornate aged-gold frames; left spatial inventory grid with category filters, All Items heading, load/resource/coin readouts, rarity borders and multi-cell item footprints; bottom Equip / Compare / Drop / Sort / Mark Junk action strip; central 3D character on a raised circular stone pedestal with equipment slots flanking the character and active weapon highlighted; right stat panel with level/class, XP bar, attributes, combat stats and resource bars. Preserve this overall layout and dark, warm, aged-gold/ivory presentation. Keep the player character visible beside the backpack at all times. Left: spatial backpack grid with real item footprints, stack counts, rarity borders, weight/capacity, sorting, drag-and-drop, and rotation where appropriate. Center: 3D character on a pedestal with equipment slots around the paperdoll. Right: level/XP, attributes, combat stats, health, mana, stamina. Equipment slots: Head, Shoulders (directly beneath Head), Chest, Hands, Legs, Feet, Neck, Ring (exactly one), Utility (cloak uses this slot), active Main Hand, active Off Hand (weapon or shield). There is no Belt slot. Existing two weapon sets remain a gameplay feature; provide a way to inspect/swap the active set without adding four permanent paperdoll slots. Top tabs, in order: Character, Inventory, Map, Talents, Quests, System. Remove Magic and Help. Preserve the dark, ornate, aged-gold medieval fantasy look and controller navigation. Item footprints must be data-driven and prevent overlap/out-of-bounds placement; item selection supports inspect, compare, equip, drop and mark-junk actions.
- **Status:** decided
- **Replaces:** The previous UI mockup slot arrangement (including belt and separate ring/utility assumptions); clarifies DESIGN.md 9.2 for the displayed equipment slots. Does not remove the existing two-weapon-set gameplay system.

## Filed

### 2026-11-29: Enemies drop only what they carry
- **Area:** loot / enemies
- **Decision:** Equipment drops become rarer and tied to the enemy: an enemy can only drop gear it visibly wears or holds; creatures drop only materials from their bodies (pelt, fangs, claws, meat), never gear; bosses and named enemies have their own signature rewards.
- **Details:** Owner's brief pasted in chat ("Enemy-specific loot and equipment drop redesign"). Starting numbers: materials 50-80%, coins 30-60%, consumables 10-20%, ordinary equipment 2-5%, uncommon equipment 0.5-1.5%, rare named gear only from specific enemies, elites and bosses. At most one piece of gear per kill unless configured. Per-enemy, data-driven tables; chances in one central file.
- **Status:** decided (owner, in chat).
- **Replaces:** DESIGN.md 9.1 "Drop rates" (elites always drop something; bosses 2-3 items with a Rare+).
- **Filed (2026-11-29):** built; `LOOT_PLAN.md` (new), DESIGN.md 9.1, HANDOFF.md, TODO.md, CLAUDE.md. Kept the Gullet's own tables (GULLET_DESIGN.md 5) and asked the owner about six open points listed in LOOT_PLAN.md.

### 2026-11-28: Spread the outpost's Knights out
- **Area:** zone 1 / enemies
- **Decision:** The White Knights should be more spread out, so they don't all pull aggro at the same time.
- **Details:** Owner, in chat: "make the white knights more spread out so they dont all pull aggro at same time".
- **Status:** decided (owner, in chat).
- **Replaces:** the tight cluster of posts at the gate (2026-11-26 entry below).
- **Filed (2026-11-28):** posts moved at least 15 m apart (gate, west post, east post, market, inn, forge, stable, Knight's Gap; the road patrol now walks south of the gap); the zealot's horn reaches 14 m instead of 35; crossbowmen no longer blow horns. OUTPOST_PLAN.md section 4, DESIGN.md enemy table, HANDOFF.md; `zone_check` checks the spacing and that walking into the market guards doesn't pull the rest.

### 2026-11-26: The outpost and Highcrown's gate are held hard
- **Area:** zone 1 / enemies / factions
- **Decision:** Many more White Knights defend the outpost, the gate most of all, with White Knight archers in the castle's towers. Passing should be very difficult, like they are defending the front of the castle.
- **Details:** Owner, in chat: "we need way more white knights defending the outpost and the gate especially. add archer white knights in the towers. it should be very difficult to pass just like theyre defending the front of the castle".
- **Status:** decided (owner, in chat).
- **Replaces:** the outpost's light guard of two (plus one with 3+ players) zealots.
- **Filed (2026-11-26):** built: the White Knight Crossbowman (`game/enemies/wk_crossbowman.tscn`), crossbows rather than bows because the game has a two-handed crossbow hold and no bow-drawing animation; 21 more Knights at the outpost; 6 crossbowmen on the gatehouse and wall that never leave their posts (`SpawnPoint.perch`). DESIGN.md enemy table, OUTPOST_PLAN.md section 4, HANDOFF.md, TODO.md.

### 2026-11-25: Drifting mist
- **Area:** art direction / zone 1
- **Decision:** The Tithelands mist moves: banks creep and thicken and thin, so shapes appear and vanish. This was picked over the other eerie ideas offered (sounds, flickering windows, more darkness).
- **Details:** Owner, in chat, asked how to make the zone darker and more eerie, then chose "Mist only".
- **Status:** decided (owner, in Claude Code).
- **Replaces:** nothing.
- **Filed (2026-11-25):** built in `game/world/mist.gd`; DESIGN.md 12.1 and HANDOFF.md.

### 2026-11-25: Shobek and Kimbah recurring story characters
- **Area:** world lore / characters / classes / quests
- **Decision:** Include the owner's friends' gaming personas as major recurring KINGDOM characters. Every player encounters and defeats both as main-story boss encounters, regardless of class. Afterward they become allies and recur throughout the campaign. Class-specialization quests branch from those shared story encounters, so players who are not pursuing Rogue, Druid or Shaman specializations still experience and benefit from both characters' stories.
- **Details:** **Shobek** (spelling confirmed by the owner, 2026-11-25; earlier written "Showback") is a legendary rogue inspired by the friend's WoW Rogue and streamer persona. Signature battle cry: **“BANKAI!”**, shouted immediately before a lethal attack or decisive opening. After defeat, he becomes a recurring ally and leader/center of an underground network of rogues, spies, thieves and informants. Potential later roles include intelligence/infiltration/assassination contracts, Rogue specialization trials, covert operations against traitors or faction forces, and a late-campaign allied appearance. **Kimbah** (K-I-M-B-A-H) is a forest guardian inspired by the friend's Warcraft druid/shaman persona. He protects the forest, its animals and creatures from destructive forces, including armies and those clearing or exploiting woodland. Signature phrase: **“Do it for them”**, referring to the forest animals. His initial boss conflict should arise from his fierce defense of a threatened place or creatures, not simple villainy. After defeat, he becomes a recurring ally and guide; potential later roles include rallying forest creatures, defending/restoring woodland, guiding wilderness missions, Druid/Shaman specialization trials, and joining a late-campaign battle. These later roles are story proposals to develop, not finished quests. Keep the recognizable phrases and broad personas but create original KINGDOM IP. Confirm public use of real names/likenesses/personal details with the friends.
- **Status:** decided that both characters are included and follow the shared boss-first, ally-afterward structure; specific questlines, designs and later appearances are **idea, not decided yet**.
- **Replaces:** nothing.
- **Filed (2026-11-25):** DESIGN.md section 2 ("Player-inspired recurring characters"), name corrected to Shobek everywhere. Questlines, looks and later appearances stay ideas until the quest system exists.

### 2026-11-25: Character style, a cross between OSRS, WoW and WAR
- **Area:** art direction / characters
- **Decision:** Characters should be a cross between Old School RuneScape, World of Warcraft and Warhammer Online, with higher poly counts. The current bandits are liked and stay for now.
- **Details:** Owner, in chat: "I'd like higher poly on the characters but I like this for now. Cross between osrs and wow and WAR" ("WAR" read as Warhammer Online). Reference styles only; designs stay original.
- **Status:** decided (owner, in chat).
- **Replaces:** nothing; adds to DESIGN.md 12.1 and answers the question in the bandit entry below.
- **Filed (2026-11-25):** DESIGN.md 12.1; the bandit detail upgrade is in TODO.md under Later.

### 2026-11-25: Bandits in an Old School RuneScape-inspired style
- **Area:** art direction / characters
- **Decision:** Bandits use chunky low-poly shapes, low-resolution hand-painted textures and strong equipment silhouettes, as an original design. Weapon variants: sword, mace, dagger, crossbow.
- **Details:** Built 2026-11-25 (see HANDOFF.md, "Bandit characters"). Reference sheet: `docs/bandit/reference_bandit_sheet.webp`; the hooded dagger and crossbow sheets were pasted into chat and are not saved as files. Muted earth palette: dirty olive, dark brown, weathered leather, muted grey, dull iron.
- **Status:** decided for the bandits (owner, in chat).
- **Replaces:** nothing.
- **Filed (2026-11-25):** built; HANDOFF.md. The wider style question is answered in the entry above.

### 2026-11-25: Zone 1 and the Gullet go dark and dreary
- **Area:** art direction / zone 1 / Gullet
- **Decision:** Bring back the darkest, dreariest look. Daytime open countryside should match the forest's mood, not bright or green; fog consistent and atmospheric, not a flat brown-grey filter. Nights darker, with only nearby things seen by lantern, but still enough to navigate and fight. Firelight lights nearby objects and characters naturally. The dungeon much darker, lit by lanterns and small holes in the cave ceiling.
- **Details:** The owner's feedback list had an empty point 2.
- **Status:** decided (owner, in chat).
- **Replaces:** the Greenwood stage 8 light values and the Gullet's room fill lights.
- **Filed (2026-11-25):** built; HANDOFF.md, DESIGN.md 11.4 and 12.1, GREENWOOD_OVERHAUL.md, GULLET_DESIGN.md.

### 2026-11-25: White Knight character sheet
- **Area:** art direction / factions
- **Decision:** The White Knight looks like the owner's character sheet: flat-topped great helm with a cross-shaped slit, breaths and brass trim; mail coif, hauberk and chausses; an ivory tabard to mid-shin with the red cross pattee front and back, red under-panels in its splits and a ragged hem; a hood bunched round the neck; steel pauldrons with a red cross, vambraces with elbow cops, plated gauntlets; a wide belt with a square buckle, a slung sword belt and a pouch; brown knee-high boots. Build it from the sheet, not from the existing armour.
- **Details:** `docs/white_knight/white_knight_sheet.webp` and `white_knight_details.png` (pasted by the owner in chat). Palette as in the sheet (ivory, dark red, steel, tarnished brass, brown leather).
- **Status:** decided (owner, in chat).
- **Filed (2026-11-25):** built as `assets/characters/white_knight/` (HANDOFF, ART_NEEDS, PRIORITIES P4). The owner then asked for it on the White Knight Zealot: done, every Zealot wears it.

### 2026-11-25: The outpost's White Knights are hostile, but can be won over
- **Area:** factions / zone 1 / quests
- **Decision:** The White Knights at the outpost start hostile. A quest or storyline can make them friendly and give the player access to the outpost.
- **Details:** Needs a quest system (not built yet) and a saved "truce" flag. Until then the outpost is simply hostile. Open: does the truce belong to one character or to the whole world; what access gives (the inn, smith and market as vendors, resting, passage toward the castle); can it be lost; does it change Knights elsewhere?
- **Status:** decided (the owner, in chat, 2026-11-25).
- **Replaces:** nothing. It refines SPEC.md's "both factions are enemies of the players" for this outpost (SPEC.md itself is not edited).
- **Filed (2026-11-25):** OUTPOST_PLAN.md sections 2 and 7; DESIGN.md section 2; PRIORITIES.md P4 (quest system).

### 2026-11-25: White Knights Outpost (north end of the Tithelands, in front of Highcrown's moat)
- **Area:** zone 1 / art direction / factions
- **Decision:** A small permanent medieval settlement just outside Highcrown's gate (inn, civilian blacksmith, stables and farrier, market, carpenter, cottages, well), with a White Knights checkpoint at the drawbridge. It replaces the Knights' checkpoint (banner poles, tents, stalls) in Knight's Gap. Built as a reusable library of 228 modular assets with a manifest. Hand-painted look; 12th-13th century England. The castle itself is not part of this job.
- **Details:** White Knights palette ivory `#E5E0CE`, dark red `#A52F35`, tarnished gold `#C3A45B`, charcoal iron `#292B30`. Emblem (owner, 2026-11-25): white field with a red Templar cross (cross pattee), the same on everything; the gold lion in the in-game concept picture is not used. Size targets: road and drawbridge 12 m, checkpoint 14 m, market about 28 x 24 m, outpost about 160 x 120 m. Brief: `docs/outpost/OUTPOST_BRIEF.md`.
- **Status:** decided (owner, in chat, 2026-11-25).
- **Replaces:** the gold cross on the White Knight banners; DESIGN.md 12.1's "off-white and tarnished gold" line for the Knights.
- **Filed (2026-11-25):** `OUTPOST_PLAN.md`; `assets/outpost/MANIFEST.md`; DESIGN.md 12.1; ZONES_DESIGN.md section 3; ART_NEEDS.md; PRIORITIES.md P4; TODO.md.
