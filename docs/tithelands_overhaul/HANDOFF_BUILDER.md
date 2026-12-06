### H-TL3: Tithelands overhaul, 3D ruts, new shrine, Stage 3/4 dressing (2026-12-01)
- **From:** kingdom-world-level (environment-builder)  **To:** orchestrator, QA, lighting
- **Work completed:** real 3D road mesh (`levels/tithelands/overhaul/ground_ribbons.gd`): raised crown and muddy shoulders, two wheel grooves 8-14 cm deep that wander, fade and deepen at the crossroads, wet ditch strip on the Tithe Road; visual only (no collision); shader reads global `wetness` (0: damp mud and small puddles; 1: grooves, puddles and ditch full of rippled water, glossy dark mud). New wayside shrine (`tools/build_shrine.gd` -> `game/world/shrine_wayside.res`, `game/world/shrine.tscn`; node paths, area, footprint kept). Stage 3 village dressing and Stage 4 camp dressing in `dressing_village.gd` / `dressing_camp.gd`; red-cross crates removed from the alehouse side (they implied a faction mark).
- **Camp lantern:** `CP17_iron_lantern` hung on the lean-to at (46.0, 125.4), lift 1.35 (lit scene with its own light).
- **Files:** overhaul/ground_ribbons.gd, dressing_village.gd, dressing_camp.gd, tools/build_shrine.gd, shrine_wayside.res, shrine.tscn, plant_kit.gd, tests/tithe_overhaul_check.gd, tests/visual_tithe_overhaul.gd, docs/tithelands_overhaul/shots/ruts_*. Nothing committed.
- **Remaining:** see report; lighting should check the CP17 light and the wet-road look at night.

- **Round 2 (QA fixes):** red-cross props, ENV23 stones and the lit campfire removed; ruts reworked (low crown, uneven pools, muted road colour); grass green rebalanced; debris batched.
