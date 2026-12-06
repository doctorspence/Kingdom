# Tithelands starting area: environmental overhaul (owner's brief, 2026-12-01)

*Pasted into Claude Code chat by the owner on 2026-12-01. Condensed only where it repeated itself; every requirement and restriction is kept.*

## The problems the owner sees
1. The landscape feels too uniform: repetitive grass, ground fairly flat, not enough natural transitions between road, field and vegetation.
2. The village needs character: houses have a good medieval base but need woodpiles, fences, stacked firewood, barrels, carts, tools, animal pens, hanging cloth, signs of everyday life.
3. The road needs history: muddy wheel ruts, stones, drainage ditches, puddles, broken fence sections, worn footpaths between buildings.
4. Lighting needs focal points: warm windows, lanterns, cooking fires, distant lights guiding the player through the darkness.

## Visual direction
A believable, lived-in but increasingly abandoned and dangerous medieval English countryside settlement (12th-13th century). PS2-era fantasy RPG with a modern remaster presentation: chunky readable geometry, hand-painted-looking textures, muted earthy palette, atmospheric fog and strong environmental lighting, detailed but not photoreal, dark and melancholic. Not a generic high-fantasy village, not a bright theme park, not photoreal AAA.

## Wanted
- **Terrain/ground:** varied grass height, density, colour; clusters of weeds, brambles, ferns, thistles, wildflowers; small rocks, exposed roots, fallen branches, leaf litter; mud patches and worn footpaths; uneven transitions between road, field and buildings; variation along walls and fences; puddles and damp ground; moss around stone; cultivated-to-overgrown transitions. Natural clusters and empty spaces, never even or obviously procedural.
- **Roads:** wheel ruts, compacted earth, stones and gravel, puddles, damp sections, debris, worn footpaths linking houses, weeds encroaching on edges, drainage ditches, wagon tracks. **Keep the road layout and navigation.**
- **Village/buildings (same placement and purpose):** timber framing, weathered wood, uneven stone foundations, chimneys and smoke, weathered roofs, moss at foundations, shutters/doors/hinges/supports, small awnings, hanging cloth, stacked firewood, barrels/crates/sacks/baskets, benches/tables/stools, tools and farm gear, buckets and troughs, vegetable patches, animal pens and fencing, hanging lanterns, warm windows, signs. Buildings must differ from one another. Nothing modern or from other cultures.
- **Walls/fences:** irregular stones, size and colour variation, damaged and partly collapsed sections, moss/ivy/weeds, dirt at the base, wooden repairs, natural transitions to terrain. Fences, gates, field boundaries where believable, never blocking movement or routes.
- **Environmental storytelling:** people lived and worked here; the region is now threatened. Abandoned carts, broken tools, scattered supplies, damaged fences, burned-out campfires, abandoned cooking areas, old barrels and crates, empty pens, broken wheels, discarded shields/weapons where fitting, small signs of past conflict, weathered graves or memorials only where established lore supports it. Every cluster has a believable reason. **No new lore, factions, characters or events as canon.**
- **Roadside / fields / walls / buildings / atmosphere / world activity:** stronger foreground, middle ground and background so the fog creates depth instead of hiding an empty landscape; subtle life: crows, distant NPCs, smoke, lanterns, abandoned carts, enemy patrols.
- **Camp raid encounter:** look like a real occupied or recently attacked camp: tents and shelters, cooking fires, bedrolls, weapon racks, stolen supplies, crates/barrels, wood piles, hanging gear, improvised barricades, damaged fences, scattered food, burned areas, signs of recent fighting. **Keep enemy spawns, triggers, behaviour, objectives, raid progression, difficulty and combat unchanged.**
- **Vegetation:** oak and other native trees, bushes and hedgerows, ferns and bracken, brambles and ivy, wildflowers, moss, tall grass, leaves, dead branches, roots. Densities: open grassland, overgrown field edges, dense hedgerows, roadside growth, small tree clusters, heavily overgrown abandoned spots. Nothing that blocks visibility, navigation, combat or landmarks.
- **Lighting/atmosphere:** keep the dark foggy identity; improve composition and readability. Warm window spill, lanterns on important paths, campfire light, shrine light, ambient light, contact shadows, fog depth and distance transitions, foreground/background separation, night visibility. Warm against cold. **Do not just raise global brightness**: make intentional focal points.
- **Spawn and shrine:** the player's first view should be memorable: strong composition, foreground and background interest, a clear view of the path forward, landmarks, vegetation framing the view, depth, a sense of place. The shrine should feel important. **Do not change shrine function, respawn or interaction.**

## Technical requirements
Godot 4.7.2; keep multiplayer, spawn points, collision, navigation, enemy spawns and triggers, interactive objects, routes, shrine function, existing environment scripts unless a change is needed. Avoid expensive runtime spawning; use instancing, reusable scenes, shared materials and atlases; watch draw calls. Don't replace working systems to get a visual change. No crafting stations, blacksmiths, professions or other new systems.

## Stages
1. Audit (what exists, what's incomplete, what to improve, which files).
2. Spawn-area visual blockout.
3. Road and village detail.
4. Camp raid environment.
5. Atmosphere and optimisation.
6. Testing: spawning, movement and collision, navigation, enemy encounters, raid progression, shrine, multiplayer, performance, visual consistency.

## Restrictions
Don't edit `SPEC.md`. Don't redesign the Tithelands map or move roads, buildings, dungeons, gameplay areas or spawn points. Don't change combat or quest mechanics. No new canon. Don't delete assets without verifying they're unused. No broad unrelated changes. Don't commit unfinished work. Don't trade readability for decoration. **If a change needs the playable layout changed, stop and report first.**

## Final report wanted
Summary of changes; modified files; screenshots; tests and results; remaining issues; next steps. Claim nothing that wasn't implemented and verified in Godot.

## Agents (owner's requirement)
kingdom-architect (Opus): audit, plan, file ownership, integration. environment-builder (Sonnet): terrain, vegetation, roads, buildings, fences, props, reusable scenes. lighting-specialist (Sonnet): fog, light, shadows, atmosphere, materials. qa-reviewer (Opus): independent review of references, collision, navigation, multiplayer, performance. No two agents edit the same file at once. Mapped in this session to the project's agents `kingdom-technical-architect`, `kingdom-world-level`, `kingdom-technical-artist`, `kingdom-qa-playtest`, each with its model set explicitly.
