### 2026-12-01: Gullet full environmental art overhaul plan
- **Area:** Gullet / environment art / zone 1
- **Decision:** Plan a full entrance-to-boss environmental art overhaul of the Gullet. This is a visual and set-dressing overhaul of the existing dungeon, not a new dungeon layout. Preserve the approved route, encounter positions, vertical routes, shrine, hidden chest, powder-barrel gameplay, river, shortcut and boss progression unless the owner separately approves a gameplay/layout change.
- **Details:** Audit the actual current scene, scripts, imported assets, existing prop scenes, materials, lighting, collision and the visual screenshot set before implementation. The dungeon is currently assembled largely procedurally in `game/world/gullet.gd` with supporting `gullet_props.gd`, `quarry_kit.gd`, `quarry_works.gd`, `quarry_adit.gd`, `quarry_descent.gd`, `water_stream.gd` and `levels/tithelands/props/gullet.tscn`. Existing visual evidence includes `docs/bandit/in_game_gullet.jpg`, `docs/greenwood_after/after_10_quarry_approach.jpg`, `docs/greenwood_after/after_11_quarry_floor.jpg`, `docs/greenwood_progress/stage5_quarry_adit.png`, `stage5_quarry_floor.png`, `stage5_quarry_from_shrine.png`, `stage5_quarry_terraces.png`, `docs/zone1_audit/a10_quarry.png`, and the screenshot outputs from `tests/visual_gullet.gd` / `tests/visual_gullet_props.gd`. Open and inspect these images in the local Godot/project workflow; do not assume filenames prove visual quality.
  
  **Art direction:** grounded, bleak medieval English quarry occupied by desperate outlaws; PS2-remaster presentation (chunky readable geometry, hand-painted/painted-looking materials, restrained texture resolution, modern atmospheric lighting and shadows). No glowing crystal cave, generic fantasy dungeon dressing, clean symmetrical set pieces, or over-decoration. Warm practical light from torches, braziers, campfires and miners' lanterns; deep cool shadows. Preserve the approved accidental-discovery character of the final blackstone chamber and the existing rule that magic remains understated.
  
  **Area-by-area visual brief:**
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
- **Details:** The foundation document has been created on GitHub. It records existing supported lore and clearly labels unapproved ideas. The Highcrown crypt is discussed as a possible burial place for White Knights and/or important figures, with possible reliquaries, concealed rooms and a forbidden experiment area. The green glow/corruption, the crypt's history, the identity of those buried, any experiments and the relationship to blackstone or forbidden magic are **idea, not decided yet**. The bailey culverts connecting physically into the crypt and from there to keep spaces are a proposed level-design direction; exact entrances, exits and route topology are not approved. Do not invent canon or build narrative content from these proposals.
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
- **Filed (2026-11-29):** built; LOOT_PLAN.md (new), DESIGN.md 9.1, HANDOFF.md, TODO.md, CLAUDE.md. Kept the Gullet's own tables (GULLET_DESIGN.md 5) and asked the owner about six open points listed in LOOT_PLAN.md.
