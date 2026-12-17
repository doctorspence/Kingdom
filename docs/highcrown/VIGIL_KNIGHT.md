# The Hollow Templar (optional boss, the Crypt Hall's south end)

*Built 2026-11-30 on branch `feat/vigil-knight`. Not playtested by hand.*

## Lore: what is said and what is not
Established (WORLD_BIBLE.md): the White Knights are a zealous order; their look is ivory and dark red
cross pattee over weathered steel and mail; they condemn forbidden magic in public. The crypt as a
*burial place for the Order* is a **proposal**, and the cause of the green glow is **open**.

So the boss claims nothing. He is a White Knight's bones in the Order's own kit, standing in the dead
end of a crypt that is already full of hooded knight statues and sarcophagi. No name, no history, no
text anywhere. His name describes what he is (an empty, bone-and-armour Templar), not a story. If the owner
approves crypt lore later, a name and a line of item text can be added then.
- The green glow in his helm's cross slit is the crypt's colour (the "toxic green" look decision),
  used as a visual motif only; it does not say what the glow is.
- His kit is drawn from the owner's White Knight sheet (`docs/white_knight/`): bucket helm with the
  cross slit, steel pauldrons, mail coif, belt, ivory tabard with the red cross. Tarnished.

## The look
`assets/characters/white_knight/wk_skeleton.gd` builds one skinned mesh on the shared UAL1 rig
(every animation works): bare bones (spine, ribs, breastbone, collar bones, shoulder blades, pelvis,
arm and hand bones, thigh/shin/foot bones), the White Knight's own helm, coif, pauldrons, belt and
one vambrace, and the tabard cut away below the chest so the ribs show. Baked into `WK_skeleton.scn`
by `tools/build_wk_skeleton.gd`; worn by `wk_skeleton_model.gd`. Pictures: `tests/visual_skeleton.gd`
(the body) and `tests/visual_vigil_arena.gd` (in the crypt). 14k triangles.

## The fight (numbers in `tools/make_zone_enemies.gd`, `hc_vigil_knight`)
- Moves of the Templar Champion (two-handed steel greatsword, no shield), slower and heavier than
  Aldous: health 2300, damage x1.1 (was 3000 and x1.5; owner: a bit lower health and softer swings, still hard solo), armor 48, poise 340, level 11, scale 1.4, animation speed 0.88, no blocking.
- Boss rules (`_make_boss`): boss bar, fog gate, second phase under half health ("He will not lie
  down!": +20% damage, faster), health x0.8 per extra player. No adds, no black-stone moves.
- Loot: the named-boss table plus `data/loot/enemies/enemy_hc_vigil_knight.tres` (greatsword 50%,
  mail mantle 30%, order seals). Kill flag `hc_vigil_killed` (opens nothing: he is optional).

## Where he stands
The Crypt Hall (B1-16) ran z -40.5 to -13.5. It now runs to z -9.5 (centre z -25, depth 31; the east
and west doors stay at z -27, offset -2). The south wall stops 2.4 m short of the Rule Wall's footing
(z -7.4). There is **no fog gate** (removed 2026-12-04, owner: the area was too small to wall off), so he stands
in the open and fights anyone who comes within his sight; the route through the crypt (stair, east door,
west grate) is never blocked: he is an optional dead end. Arena `CryptArena` (only marks where a death
pile goes): z -23.5 to -9.5, 14.4 wide, 7 high; a death inside leaves the pile at z -26 (north of the arena). Two lights added over the floor so he can
be read. He is the `VigilKnight` pack at (-68.4, -15.5).

## Checks run
`boss_check`, `enemy_check`, `highcrown_locks_check` (27 locks; 26 after the fog gate was removed), `highcrown_spawn_probe` (495
points), `highcrown_map_check`; see HANDOFF for the walking checks. Not run by hand in the game.
