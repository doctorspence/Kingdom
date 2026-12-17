# P5 experiments audit — Witch-Hunter, Hunter Atlas, FPS re-measure, fur look

*2026-12-16 (Kilo session). Recommendation for the owner; nothing merged, killed or
re-wired by this audit. P5 is the last item in `PRIORITIES.md` ("Wow factor").*

## FPS re-measure (standard spots)

`visual_env` at 1280x720 on the owner's PC (GTX 1080 Ti), same spots as the
2026-12-13 game report:

| Spot | 13 Dec | 16 Dec | Draw calls | Primitives |
|---|---|---|---|---|
| camp_hearth | 37 | **80** | 1,352 | 3,419k |
| bandit_camp | 37 | **49** | 1,987 | 2,408k |
| bandit_camp_in | — | 49 | 1,366 | 2,008k |
| ford_camp | — | 57 | 1,541 | 1,907k |
| raider_camp | — | 46 | 1,373 | 3,632k |
| road_crossroads | 58 | **80** | 759 | 1,505k |
| river_bank | — | 56 | 1,770 | 1,645k |

Large improvement since the overhaul rounds (camps 37 → 46–80). The remaining cost
is draw calls (759–1,987 per spot), not frame time on this GPU. If a weaker PC
struggles, cut draw calls (batched dressing), not resolution.

## Character pipeline proof: the fur look

**Correction (2026-12-16, same day):** the P5 pipeline test asked for was a *bandit*, not a
White Knight. The fur look below is real work (an open sheet item) but it was the wrong
character for that test — the bandit half is redone in the next section, and the White Knight
pipeline was in any case already proven by the eight looks. Both are kept; neither is
presented as the other.

The production pipeline (owner sheet → code-built skinned outfit on the shared
UAL1 skeleton → EnemyLook data → drops) was already proven by the eight looks
landed 2026-12-15 (`wk_looks.gd`, `tools/build_wk_looks.gd`,
`tools/make_wk_look_data.gd`). What the Nov sheet still listed as open — the
fur-cloak variant and a sword in a scabbard — is now built the same way:

- `wkv_fur` tile (dark roots, grey-brown tips) from `tools/wk_look_textures.gd`.
- Look `"fur"` in `wk_looks.gd`: the White Knight's own parts (tabard without
  hood — `WK.tabard(m, false)`), a long fur cloak (short at the front so the
  cross shows, ragged hem to below the knees at the back, thick neck roll),
  great helm, and a sheathed sword at the left hip (hide sheath, steel hilt).
- `WK_fur.scn` built: 14,476 triangles (other looks: ~13–17k).
- Worn by: zealots (iron/steel mace + heater shields) and cleansers (iron mace);
  matching drops via `WEARS["fur"]` in `tools/make_wk_look_data.gd`.
- Proof pictures: `tests/visual_wk_fur.gd` → `user://shots/wkfur_*.png`
  (front/back/sides/walk/attack/guard). `enemy_check` and `zone_check` pass.

**Owner call needed:** does the fur cloak read right, and should other looks get
scabbards too (the `_scabbard()` helper is reusable)? I could not view the sheet
or the screenshots from this session (no image input) — the build is verified by
triangle counts, draw calls and checks, but the look itself awaits your eyes.

## The bandit pipeline test, done on a bandit: the Poacher

Bandits are code-built on the shared UAL1 skeleton (`tools/build_bandit.gd` from
`bandit_body/clothes/armor/hair/paint.gd`, outfits in `bandit_outfits.gd`) — the
downloaded `Bandit_Sword.glb` is the old source all outfits were first matched to.
The pipeline proof is one *new* bandit taken end to end, not a re-skin:

- **Concept:** the Poacher, a Gullet gate watcher — hood up and masked, torn cloak
  over a grey fur mantle, quiver on his back, bound forearms; cold slate/green
  against the marauders' rust red. No existing outfit combines hood + mask +
  cloak + fur.
- **Built:** outfit `"poacher"` in `bandit_outfits.gd`; `BD_poacher.scn` =
  4,389 triangles (Body 704, Head 336, Clothing 2,481, Armor 868), own painted
  texture + material.
- **Rigged:** all four meshes' skin binds match the shared skeleton exactly
  (65/65 bind names, printed by `tests/visual_poacher.gd`), and Idle / Walk /
  Jog_Fwd / Hit_Chest / Death01 all play on it (`user://shots/poacher_*.png`,
  copies in `reports/`).
- **In the game:** third marauder look (`game/enemies/marauder.tscn`
  `other_outfits`, picked by name hash like the other two). `bandit_check`
  updated to expect three looks and passes; `enemy_check` passes.

**Owner call needed:** same as the fur look — this session cannot view the
screenshots, so the Poacher's read is yours to judge.

## Witch-Hunter (`levels/witch_hunter/`, branch `codex/witch-relief`)

- What it is: Terrain3D landscape + dressed walk-through scenes, abbey/frontier/
  gothic/settlement building builders, art-direction docs. 70 files, ~3.9 MB.
- How it's reached: two debug-only buttons on the main menu ("Test: Bare
  Landscape", dressed walk) via `TEST_MAP`/`DRESSED_MAP` in
  `game/ui/main_menu.gd`; saving is off inside. Also `Play-WitchHunter.cmd`.
- Branch state: `codex/witch-relief` is 14 commits past local `main` — mostly
  syncing `main` in, a heightfield/cloud shaping pass, then its revert.
- Risk (already in HANDOFF 2026-12-14): the **Terrain3D plugin**
  (`addons/terrain_3d/`) exists for this level. Deleting the addon while
  `witch_hunter/` exists risks startup errors; the zone overhaul deliberately
  never touches it.

**Recommendation: KEEP, parked behind the debug buttons.** It is the only
Terrain3D experiment and its building builders/docs are reusable art direction.
Do not merge into the realm. Kill it (addon + folder + menu buttons + cmd, one
commit) only when you decide Terrain3D-style heightfields are abandoned for good.

## Hunter Atlas (`levels/hunter_atlas/`)

- What it is: a standalone procedural valley (`world.tscn` + `world.gd`): its
  own survey heightfield (505²), custom ground/sky/water shaders, 12 named
  sites with fast-travel views, rain. No plugin dependency. 13 files, ~4.0 MB
  (mostly `survey.f32`).
- How it's reached: `Play-Hunter-Atlas.cmd` only — no menu button.
- Branch state: lives on the current branch (`codex/witch-atlas`, 13 commits
  ahead of `origin/main`, 0 behind); nothing separate to merge.

**Recommendation: KEEP as rendering R&D, decide its door.** It costs nothing in
the shipped game (never loaded by the menu) and the custom-shader look is the
kind of thing the realm's sky/water passes may want. Either give it a debug menu
button next to the Witch-Hunter tests, or formally park it here. Landing it in
the realm as gameplay terrain is a bigger decision (its own heightfield scale
and sites) — not recommended on spec.

## Branch hygiene (observed, not acted on)

30+ local branches and many linked worktrees exist; several worktree branches
are 100+ commits behind `origin/main` and some HEADs have moved this week from
parallel sessions. Nothing was deleted or merged by this audit. Suggested when
no session is using them: prune merged/stale worktree branches, and land
`codex/witch-atlas` (13 ahead of `origin/main`) deliberately — it carries the
Vanguard knight, the eight looks and this fur look.
