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

### 2026-12-14: Tithelands round 6 questions answered
- **Type:** decision
- **Area:** zone 1
- **Decision:** The owner answered the round-6 questions in chat (2026-12-14), in their words:
  1. "idc dont ask me that rn": who burned the hamlet, who broke the bridge and what Hobb's men are all stay **OPEN**, and are not asked again for now.
  2. Hobb's trophy pole by the lookout: not answered; left as it is.
  3. "do ur recomended" (the mill can't be seen from the bridge): keep the zone fog as it is and open a narrow sightline by removing a few trees at the river bend, no terrain changes unless tiny.
  4. "yes but want it mostly dark and cloudy rainy": build a fuller weather system (overcast, drizzle, rain, storm, only rarely a brief thinner-cloud break), gradual, host decides, no rain in caves, no frame-rate cost.
  5. "yes but test it": the softer belt lantern also dims the cave lantern; accepted if it tests OK.
- **Status:** decided (owner, in chat, 2026-12-14).
- **Replaces:** the round-6 owner questions in `PRIORITIES.md`; "a fuller weather system is `idea, not decided yet`" (`CLAUDE_OUTBOX.md`, 2026-12-13).
- **Filed (2026-12-14):** built and checked in Tithelands round 7 (`docs/tithelands_overhaul/ROUND7_PLAN.md`, `STATUS.md`, `QA_REPORT.md` "Round 7"). Weather recorded in `DESIGN.md` 11.4. Item 3 could not be done as planned: no trees stand on the line; the valley rim hides the mill, so it went back to the owner as a question (`PRIORITIES.md`). Item 5: QA found the cave lantern acceptable but short in unlit rooms, so caves now get a slightly stronger lantern (surface unchanged). `WORLD_BIBLE.md` unchanged (the questions were already OPEN). Answer in `CLAUDE_OUTBOX.md`.

### 2026-12-12: Tithelands round 5 proposals approved
- **Type:** decision
- **Area:** zone 1
- **Decision:** The owner was shown the 12 proposals from the round-5 audit (`docs/tithelands_overhaul/ROUND5_AUDIT.md` P1-P11 plus the belt-lantern question), QA's round-5 issues and the rag question, and answered "yes do all of that, swarm it". Clarification on the season, in the owner's words: "season can be late summer but we want the game to be dark and dangerous like dark souls. can still have changing weather tho".
- **Details:** Approved:
  1. Walkable weir crest: the crest becomes the crossing (P1).
  2. A footbridge over the mill race (P2).
  3. The Tithelands' old buildings at 1.3x, starting with the mill and the tithe barn, then the cottages (burned ones too), chapel and watchtower (P3).
  4. The raiders at the mill get work to do (P4).
  5. The raiders pick through the burned hamlet (P5). No new enemy types or factions.
  6. Hobb's lookout moves to the hollow's rim and gets a real look (P6).
  7. A ramp up into the Knights' yard in Knight's Gap (P7).
  8. A glade and weathered stones at the barrow. Its meaning stays OPEN, and the site stays reserved, "used later" (P8).
  9. Who burned the hamlet and who broke the bridge stay OPEN (P9).
  10. Season: late summer, kept dark (P10). It must not read warm, golden or cheerful. It shows as spoiled or blighted crops, overripe and rotting fruit, dry brown grass under grey skies, a harvest abandoned to raiders. No brighter lighting, saturation or palette for it. Changing weather (rain, overcast, storms) stays allowed.
  11. A thin-fog corridor from the bridge toward the mill wheel and the tithe barn (P11).
  12. A softer belt lantern at night.
  13. QA's round-5 fixes, and the pale rag removed from the weir guide posts.
- **Status:** decided (owner, in chat, 2026-12-12; season clarified 2026-12-12/13).
- **Replaces:** the "visual only, you wade across" weir (`ZONE1_OVERHAUL.md`); the open 1.3x question (`DESIGN.md` 12.1, `OUTPOST_PLAN.md` section 7 question 1); the lookout's place in the mill yard.
- **Filed (2026-12-13):** built in Tithelands round 6 (QA approved with nits, 2026-12-13) (plan: `docs/tithelands_overhaul/ROUND6_PLAN.md`; progress: `docs/tithelands_overhaul/STATUS.md`). Recorded in:
  - `WORLD_BIBLE.md` section 3: the season, and the open questions (hamlet, bridge, Hobb's band, barrow).
  - `ZONE1_OVERHAUL.md`: the weir crossing, footbridge, Mill Shrine position, lookout, barrow status, the season in section 7, and a round-6 note.
  - `ZONES_DESIGN.md` section 3: the season and the open questions.
  - `DESIGN.md`: 11.1 (season, open questions), 8.6 (Hobb's band OPEN), 12.1 (1.3x).
  - `OUTPOST_PLAN.md` section 7, question 1.
  - Answer in `CLAUDE_OUTBOX.md`.

### 2026-12-01: Highcrown Siege Approach defensive encampment environmental overhaul plan
- **Area:** Zone 2 Highcrown / Siege Lines / environment art
- **Decision:** Plan a visual overhaul of the Siege Approach as a large, occupied White Knight defensive siege position outside Highcrown. It must clearly communicate that the Order is defending the fortress against an approaching besieging force. Siege weapons are defensive and face outward toward the open battlefield, away from the castle. This is a planning brief only; do not implement until the owner approves the treatment.
- **Details:** Use the owner's three gameplay screenshots as the current visual baseline: the Highcrown curtain wall dominates the background; a broad open field lies between the player and wall; a defensive trench cuts across the foreground; sharpened timber palisades run along the wall; a tent and a few White Knight recruits are present; many pale rectangular objects read as scattered placeholder stone/prop blocks. The current scene feels too empty, too dark to read, and insufficiently like a functioning military encampment.

  **Core visual identity:** a fortified medieval field camp built to withstand an assault. The White Knights have established layered defensive lines in front of their own walls. It should feel organized, maintained, and militarily practical, but not perfectly clean or parade-ground symmetrical. Use the existing bleak English medieval / PS2-remaster direction: chunky readable silhouettes, hand-painted-looking materials, muted earth, weathered timber, dark iron, ivory cloth and restrained red/gold Order details. Improve lighting and readability so the field, trenches, equipment and camp read clearly at night without losing the dark siege atmosphere.

  **Defensive siege equipment (weapons face outward, away from Highcrown):** substantial ballista emplacements on timber platforms or reinforced earthworks; defensive stone-throwing engines such as mangonels or traction trebuchets where they fit the existing plan; ammunition and stone shot stacks; winches, ropes, braces, loading levers, spare timber, repair tools and crew working areas. Orient every weapon toward the open approach/battlefield, never toward the castle wall. Show practical firing lanes and clear space around each engine. Do not add attacking siege engines aimed at Highcrown or imply that the Order is besieging its own fortress. Keep weapon positions consistent with existing map/layout and do not block the player route or encounter spaces.

  **Military camp:** multiple believable tents and command shelters; command pavilion with map table/standard; smaller soldiers' tents and bedrolls; cookfires, cauldrons, water barrels, supply crates, weapon racks, spare shields, repair benches, covered stores, feed and wagon supplies, stable/horse picket area if supported by existing space, guard posts, sentry lanterns and orderly supply stacks. Use White Knight colors sparingly and consistently (ivory/off-white cloth, dark red crosses, weathered steel, tarnished gold). Add signs of sustained occupation: trampled muddy ground, cart ruts, ash, footprints, worn paths, guy ropes, patched canvas and stacked firewood.

  **Layered defenses:** make the existing trench read as an intentional defensive obstacle with timber revetments where appropriate, firing steps, crossing points and controlled access; reinforce the existing palisade with gates/overlaps, watch platforms and clear sightlines. Add sharpened stakes, earth berms, mantlets or pavises, barricades and protected archer/crossbow positions only where they fit the established layout. Make defensive lines legible as successive layers between the open field and the castle wall. Preserve existing trench route, palisade line, access gaps, road and all combat navigation.

  **Composition and readability:** establish a strong visual hierarchy from the open battlefield toward the fortress: outer observation/weapon positions, trench and palisade defenses, occupied camp and command/supply areas, then the immense Highcrown wall behind them. Avoid scattering identical crates or pale blocks randomly across the field. Every prop cluster should communicate a purpose (ammunition, repair, supply, sleeping, cooking, command, watch or defense). Preserve broad combat lanes and readable enemy silhouettes. Use warm local light from braziers, torches and lanterns against cool night ambience; avoid near-black lighting that hides the scene.

  **Technical guardrails:** this is an environmental art and set-dressing plan, not a gameplay/layout redesign. Preserve the existing Siege Lines footprint (approximately x -153..151, z 97..202 at ground y 6), outer approach/drawbridge, Great Gate, trench and palisade routes, enemy spawn/encounter positions, player navigation, collision, cover gameplay, multiplayer and performance. Do not add new enemy types, siege combat mechanics, destructible fortifications, quest content or lore. Do not change the fortress wall or gate layout. Audit the actual current map, layout scripts, scene, existing screenshots and prop assets before proposing exact placements. Identify which current pale rectangular props are placeholders and replace them with intentional art assets if confirmed. Capture matching gameplay-camera before/after views.
- **Status:** idea, not decided yet — planning brief only. Owner has requested planning and clarified the defensive purpose; await approval before implementation.
- **Replaces:** Nothing. Builds on HIGHCROWN_FORTRESS_PLAN.md, docs/highcrown/MASTER_PLAN.md and docs/highcrown/AS_BUILT.md; does not authorize changes to their layout or encounter design.

### 2026-12-01: Gullet full environmental art overhaul plan
- **Area:** Gullet / environment art / zone 1
- **Decision:** Plan a full entrance-to-boss environmental art overhaul of the Gullet. This is a visual and set-dressing overhaul of the existing dungeon, not a new dungeon layout. Preserve the approved route, encounter positions, vertical routes, shrine, hidden chest, powder-barrel gameplay, river, shortcut and boss progression unless the owner separately approves a gameplay/layout change.
- **Details:** Audit the actual current scene, scripts, imported assets, existing prop scenes, materials, lighting, collision and the visual screenshot set before implementation. The dungeon is currently assembled largely procedurally in `game/world/gullet.gd` with supporting `gullet_props.gd`, `quarry_kit.gd`, `quarry_works.gd`, `quarry_adit.gd`, `quarry_descent.gd`, `water_stream.gd` and `levels/tithelands/props/gullet.tscn`. Existing visual evidence includes `docs/bandit/in_game_gullet.jpg`, `docs/greenwood_after/after_10_quarry_approach.jpg`, `docs/greenwood_after/after_11_quarry_floor.jpg`, `docs/greenwood_progress/stage5_quarry_adit.png`, `stage5_quarry_floor.png`, `stage5_quarry_from_shrine.png`, `stage5_quarry_terraces.png`, `docs/zone1_audit/a10_quarry.png`, and the screenshot outputs from `tests/visual_gullet.gd` / `tests/visual_gullet_props.gd`. Open and inspect these images in the local Godot/project workflow; do not assume filenames prove visual quality.
  
  **Art direction:** grounded, bleak medieval English quarry occupied by desperate outlaws; PS2-remaster presentation (chunky readable geometry, hand-painted/painted-looking materials, restrained texture resolution, modern atmospheric lighting and shadows). No glowing crystal cave, generic fantasy dungeon dressing, clean symmetrical set pieces, or over-decoration. Warm practical light from torches, braziers, campfires and miners' lanterns; deep cool shadows. Preserve the approved accidental-discovery character of the final blackstone chamber and the existing rule that magic remains understated.
  
  **Area-by-area visual brief:**
  0. **Forest road and approach clearing before the Gullet:** Extend the environmental treatment outward beyond the quarry entrance so the approach feels like a journey through the forest into a worked mining site. The forest immediately before the approach should be dense, enclosed woodland, with tall closely spaced trees and undergrowth framing a clearly readable road/path cut through it. The road must remain unmistakable and lead the player toward the Gullet approach entrance; do not let vegetation obscure or confuse the route. As the player follows it, the forest should gradually open into a much wider clearing around the quarry approach. Make the transition visually obvious: tree cover recedes, sightlines widen, and the clearing reveals evidence that nearby woodland has been felled to supply timber for the Gullet mining camp. Place numerous cut stumps along both sides of the road and throughout the clearing, with felled trunks, cut logs, stacked timber and scattered branches where appropriate. The stump density should be especially readable along the road so the player can follow the trail of logging toward the mining site. The environmental storytelling should communicate that the camp has consumed the surrounding forest for construction and mining fuel, not that this is a naturally open meadow. Keep the road/path clear and traversable, with props and logs placed outside its usable width and without blocking combat, camera, navigation or access to the Gullet. Preserve existing zone routes and gameplay boundaries; this is environmental storytelling and set dressing, not a new route or gameplay system.
  1. **Quarry approach and 130 m adit:** make the entrance feel like a real worked quarry entrance. Improve timber-framed mouth, cut limestone faces, spoil heaps, cart/track wear, drainage, tool marks, rope/chain/lantern fixtures and transitions from daylight to cave darkness. Keep the existing adit path and its gradual depth/light transition.
  2. **Entrance Yard:** establish a clear first impression of a quarry worksite taken over by bandits. Upgrade broken barricade, mine carts, crates/barrels, fire baskets, abandoned traveller belongings and remains; add believable quarry work equipment, stacked stone, rope, timber, tool marks, mud/grit and evidence of hurried occupation. Avoid random clutter and preserve the combat space.
  3. **Old Tunnels and side loops:** make the tunnels feel hand-cut and structurally supported, with varied limestone profiles, oak frames, braces, wedges, props, lantern brackets, damp patches, runoff, rubble and readable bends. Give the archer nook and secret-wall/chest branch distinct visual identities and clear player readability. Make the liftable barricade shortcut visually obvious from the correct side without revealing the secret prematurely.
  4. **Bandit Camp (two stories):** turn the graybox camp into a lived-in outlaw hideout. Improve firepit and seating, bedrolls, stolen supplies, crates, barrels, carts, hanging cloth, weapon/tool storage, cooking gear, water containers, crude tables, rope bridge anchoring, stairs/ladder, upper walkway and archer positions. Use asymmetrical, practical construction from scavenged quarry timber. Keep sightlines and combat routes legible; retain powder barrels as readable interactive hazards.
  5. **Halfway Shrine alcove:** create a quiet, protected contrast to the camp without inventing shrine lore. Improve stonework, candle arrangement, floor treatment and framing; restrained warm light, readable interaction point, no new symbols or backstory presented as canon. Preserve its side-alcove position and safe function.
  6. **Excavation (two stories):** communicate active quarry work interrupted by the discovery. Improve exposed cut faces, terraces, scaffolds, galleries, ladders, rope bridge landing, lifting gear, block stacks, crane, carts, tools, spoil piles, supports, work lights and stream banks. Show the bandits' work becoming increasingly disrupted toward the blackstone. Maintain both upper routes and their tactical overlook.
  7. **Deep Chamber and Harl arena:** transition from rough quarry excavation to unnaturally smooth stone around the exposed blackstone, but keep the chamber an accidental discovery, not a constructed boss arena. Improve rock formations, broken tools, abandoned work gear, remains, pillars/rubble cover, approach corridor and fog-gate threshold. Keep the blackstone visually strange but understated; no crystal forest, giant runes or explanatory magic effects. Preserve Harl's arena cover and readable attack space.
  8. **River, water and dampness throughout:** improve banks, shallow crossings, wet rock, sediment, stones, drips, seep points, puddles and waterline transitions. Preserve the current shallow stream route and movement slow effect; no deep-water hazards or new traversal mechanics.
  
  **Existing assets to audit and upgrade rather than blindly replace:** quarry stone kit/materials and terrain cliff textures; oak timber supports, beams, scaffolds, rails and rope bridge; quarry works blocks and shear-legs crane; mine carts, barricade, crates, barrels, bedrolls, packs, water skins, fire baskets, lantern posts, shrine candles, bones/remains; river/water materials and effects; torches, lanterns, braziers, fire and ambient audio. Reuse and improve existing assets where suitable; add modular reusable quarry-specific assets where a clear gap exists. Replace primitive colored boxes or repeated obvious duplicates where they are visibly below the target quality. Do not add decorative props that block movement, enemy navigation, camera or combat.
  
  **Technical and gameplay guardrails:** preserve all room bounds, floors, ceiling clearance, stairs, ladders, rope bridge, gallery connections, river path, shrine access, hidden chest and wall, shortcut, fog gate, spawn points, encounter trigger areas, boss arena, powder barrel behavior, collision, navigation and multiplayer authority. No enemy, loot, boss, combat, progression or quest changes. No new lore canon. Do not modify `SPEC.md`. Keep procedural generation maintainable; split environment responsibilities into focused helper scripts/resources if this materially improves maintainability, but do not perform a broad unrelated refactor.
  
  **Implementation workflow:** first produce a visual audit/contact sheet of all existing viewpoints and an asset inventory; then a proposed per-area treatment and asset reuse/new-asset list; then implement one area at a time from entrance to boss. After each area, capture matching before/after viewpoints and run relevant movement, collision, navigation, spawn, Gullet and multiplayer checks. Finish with a full-route visual pass at gameplay camera height, performance check, and a clean git diff. Report any missing screenshots/assets or design conflicts instead of guessing.
- **Status:** decided — approved by the owner on 2026-12-01. Proceed with the overhaul. The visual audit, contact sheet and asset inventory are the first implementation steps; the per-area treatment is an execution plan, not a second approval gate. Pause only if a genuine conflict with existing approved design/gameplay is found or a change outside this brief becomes necessary.
- **Replaces:** Nothing. Builds on GULLET_DESIGN.md; does not change its approved layout or gameplay.

### 2026-11-30: World Bible foundation and Highcrown crypt lore boundaries
- **Area:** world lore / Highcrown / factions / other
- **Decision:** Create and use `WORLD_BIBLE.md` as the dedicated source of truth for world history, factions, mythology, regions and narrative mysteries. Keep `DESIGN.md` focused on game design and implementation-facing decisions. Claude must read the World Bible before authoring story-critical content and preserve the distinction between established facts, proposals and open questions.
- **Details:** The foundation document has been created on GitHub. It records existing supported lore and clearly labels unapproved ideas. The Highcrown crypt is discussed as a possible burial place for White Knights and/or important figures, with possible reliquaries, concealed rooms and a forbidden experiment area. The green glow/corruption, the crypt's history, the identity of those buried, any experiments and the relationship to blackstone or forbidden magic are **idea, not decided yet**. The bailey culverts connecting physically into the crypt and from there to keep spaces are a proposed level-design direction; exact entrances, exits and route topology are not approved. Do not invent canon or build narrative content from these proposals. The owner must approve specific lore before it is treated as established.
- **Status:** World Bible foundation created; crypt-specific story and route details are **idea, not decided yet**.
- **Replaces:** Nothing. Adds a dedicated lore reference without overriding SPEC.md or existing zone documents.
- **Claude follow-up:** Read `WORLD_BIBLE.md`; check `CLAUDE.md` now points to it; identify any existing Highcrown/crypt/culvert lore in `CASTLE_SWAMP_PLAN.md`, `ZONES_DESIGN.md` and related docs. Report conflicts or missing links to the owner. Do not silently rewrite established documents or implement the proposed crypt lore/routes.

### 2026-11-29: Starting zone props and small details (reference sheet)
- **Area:** art direction / zone 1 / props
- **Decision:** Pasted by the owner from ChatGPT. A darker, grounded reference sheet of 16 prop groups for the starting zone: weathered materials, dirty fabric, rusted iron, worn wood, old religious objects, a bleak medieval mood, still in KINGDOM's hand-painted MMORPG style (not photoreal). ChatGPT's suggested next step: isolated single-prop model references so each prop can be made as a reusable GLB.
- **Details:** Picture: `docs/props/reference_props_sheet.webp`. First four groups (Lighting, Storage, Camp, Bones) audited against existing libraries: `docs/props/AUDIT.md`. The 16 groups: Lighting and fire (iron lanterns, wall torches, candles, braziers, fire baskets); Camp and travel (tent, cooking pot on a tripod, bedrolls, packs, rope); Tableware and daily life (bowls, tankards, pottery, bread, fruit, a table with cloth); Tools and workshop (anvil, hammers, saw, tongs, grindstone, bucket, shovels, rope); Storage and supply (crates, barrels, sacks, chests); Farm and rural (hay cart, hay bales, scythe, pitchfork, wheat sheaf, baskets, water trough); Religious and White Knight (shrine with statue and candles, red-cross banner, wooden cross, lanterns, lectern with book); Execution and punishment (gallows, pillory, stocks, hanging cage, noose); Bones and remains (skeletons, skulls, antlers, a body under cloth); Market and trade (stall with red awning, scales, produce, hanging herbs); Reading and writing (books, open book, scroll, map, quill, candle); Nature details (hollow log, mushroom stump, rocks, dead branches); Signs and wayfinding (tavern and smith signs, signposts, notice board, banners); Cloth and hangings (drying cloth, net, red-cross banner); Misc. world detail (stone well, ruined walls, fountain trough, ivy); Interactables and set dressing (wheelbarrow, opening chest, stool, bench, cage crate, barrel).
- **Status:** decided as the look for zone 1 props; first pass built 2026-11-29 in code (Lighting, Camp, Bones: 20 props, `assets/props/MANIFEST.md`); the other 12 groups are **not started**. Open: which groups first, how many props, and how this overlaps the 228-asset outpost library (`assets/outpost/MANIFEST.md`), `assets/hideout` and the Greenwood plants. The red-cross banner uses the White Knights' emblem, matching the 2026-11-25 outpost decision.
- **Replaces:** nothing.

### 2026-11-29: Armor tier 2 (levels 8-15)
- **Area:** art direction / equipment / loot
- **Decision:** Owner, in chat: "next tier of armor set, make them hand painted like WoW or OSRS and for level 8-15", with a second sheet. A second tier of the same four sets (Leather, Chain, Plate, Wizard), required levels 8-15, hand-painted.
- **Details:** The sheet (pasted into chat, not saved to disk; owner to drop it in `docs/armor_redesign/` as `reference_tier2.webp`) shows: Leather, darker worn leather, hood up, crossed straps, bracers, ragged hem; Chain, a mail hauberk under an ivory tabard with a red emblem and a red cloth at the hips; Plate, full plate under an ivory tabard with the red cross and a red cloth; Wizard, a weathered dark slate-blue robe and cloak with a ragged hem and a tall pointed hat, a belt with a pouch. Built after the base tier (`docs/armor_redesign/AUDIT.md`), on the same pieces.
- **Status:** decided; open: the red cross is the White Knights' emblem (hostile faction), OK on player armor?
- **Replaces:** nothing (new items).

### 2026-11-29: Player armor redesigned to a simple reference sheet
- **Area:** art direction / equipment
- **Decision:** Pasted into chat by the owner. Redesign the four existing armor types (Leather, Chain, Plate, Wizard) to match a new, simpler reference sheet: fewer layers, fewer straps, no decorative gold (none at all on the Wizard), chunky readable classic-MMO shapes, hand-painted. Every piece stays separately equippable. Order: audit, then Leather, Chain, Plate, Wizard, one at a time.
- **Details:** Brief word for word and the picture: `docs/armor_redesign/BRIEF.md`, `reference_armor_collection.webp`. Audit and open questions: `docs/armor_redesign/AUDIT.md`. The sheet shows pieces the game doesn't have yet (helmets, shoulders, chain/plate gloves and boots, two more cloaks) and a hood for the wizard where the brief says a pointed hat: waiting on the owner.
- **Status:** decided (open questions in AUDIT.md)
- **Replaces:** the armor sheet used for the 2026-11-24 refit and the 2026-11-24 "no head armor besides wizard hats" rule, if the owner confirms helmets.

### 2026-11-29: Corruption glows green; a prison in B1
- **Area:** world / art direction / Highcrown
- **Decision:** The black-stone corruption glows toxic green (not violet), as in the crypt reference sheets. Highcrown gets a prison / holding area in B1 (the underground).
- **Details:** Owner, in chat: "make it green, and add a prison in B1". References: `docs/highcrown/reference_crypts_sheet_a.webp`, `_b.webp`. Today the glow is violet in `castle_works.gd` (emission 0.45/0.25/0.9) and on Harl in the Gullet; owner then confirmed: Harl and the Gullet's black stone turn green too ("Yes, all green").
- **Status:** decided (owner, in chat).
- **Replaces:** the violet black-stone glow everywhere (Highcrown, Harl, the Gullet).

### 2026-11-29: Highcrown Keep rebuilt as a legacy dungeon
- **Area:** world / level design (zone 2)
- **Decision:** Pasted into chat by the owner. Turn Highcrown into a large interconnected multi-level fortress dungeon (outer bailey, inner castle, upper keep, spire, underground) with cliff, rooftop, sewer, tower and hidden routes and permanent shortcuts. Opus designs, Sonnet builds and tests.
- **Details:** The brief word for word and both reference pictures are in `docs/highcrown/` (`BRIEF.md`, `reference_legacy_dungeon.webp`, `reference_asset_sheet.webp`). New boss identities and major lore need the owner's approval.
- **Status:** decided
- **Replaces:** Extends `HIGHCROWN_FORTRESS_PLAN.md` (2026-11-28); nothing built yet from this entry.

### 2026-11-23: KINGDOM inventory and character panel UI standard
- **Area:** UI / loot
- **Decision:** Adopt the approved Champions of Norrath-inspired combined character and spatial inventory screen, with Oblivion-inspired top navigation. Owner supplied an actual in-game screenshot on 2026-11-25; it is now the visual reference for the implemented composition and styling, rather than relying only on the earlier concept. The clarified equipment layout is authoritative for the UI: one ring slot, no belt slot, and one Utility slot that also equips the cloak. Keep the existing two weapon sets and their swap behavior; the character panel shows the currently active main-hand and off-hand slots.
- **Details:** Actual in-game screenshot: black top navigation with Character, Inventory, Map, Talents, Quests, System and subtle gold active-tab highlight; ornate aged-gold frames; left spatial inventory grid with category filters, All Items heading, load/resource/coin readouts, rarity borders and multi-cell item footprints; bottom Equip / Compare / Drop / Sort / Mark Junk action strip; central 3D character on a raised circular stone pedestal with equipment slots flanking the character and active weapon highlighted; right stat panel with level/class, XP bar, attributes, combat stats and resource bars. Preserve this overall layout and dark, warm, aged-gold/ivory presentation. Keep the player character visible beside the backpack at all times. Left: spatial backpack grid with real item footprints, stack counts, rarity borders, weight/capacity, sorting, drag-and-drop, and rotation where appropriate. Center: 3D character on a pedestal with equipment slots around the paperdoll. Right: level/XP, attributes, combat stats, health, mana, stamina. Equipment slots: Head, Shoulders (directly beneath Head), Chest, Hands, Legs, Feet, Neck, Ring (exactly one), Utility (cloak uses this slot), active Main Hand, active Off Hand (weapon or shield). There is no Belt slot. Existing two weapon sets remain a gameplay feature; provide a way to inspect/swap the active set without adding four permanent paperdoll slots. Top tabs, in order: Character, Inventory, Map, Talents, Quests, System. Remove Magic and Help. Preserve the dark, ornate, aged-gold medieval fantasy look and controller navigation. Item footprints must be data-driven and prevent overlap/out-of-bounds placement; item selection supports inspect, compare, equip, drop and mark-junk actions.
- **Status:** decided
- **Replaces:** The previous UI mockup slot arrangement (including belt and separate ring/utility assumptions); clarifies DESIGN.md 9.2 for the displayed equipment slots. Does not remove the existing two-weapon-set gameplay system.
- **Filed (2026-12-01, bridge run):** already built; nothing new needed. The menu book in `game/ui/character_screen.gd` has the tabs Character, Inventory, Map, Talents, Quests, System (no Magic or Help); slots Head, Shoulders (under Head), Chest, Hands, Legs, Feet on the left and Neck, one Ring, active Main hand, active Off hand, Utility (cloak) on the right; no belt; the spatial grid with real footprints, stacks, rarity borders, filters, load and coins; the Equip / Compare / Drop / Sort / Mark Junk strip; the player on a pedestal; a Weapon set I / II toggle and the X key swap the active set. Recorded in `DESIGN.md` 9.2 (slots, and the 2026-11-25 screenshot as the visual reference). Not playtested by hand.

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
