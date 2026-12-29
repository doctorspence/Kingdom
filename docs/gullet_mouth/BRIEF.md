# The Gullet's mouth: art pass brief (2026-12-29)

The owner: "need to do art pass on gullet dungeon entrance and make it look like this. use appropriate new agents for each part."
**Reference 1 (the target): `F:/Kingdom-GulletMouth-user/ref1.jpg`. Reference 2 (close-up detail only; the owner likes the first more): `ref2.jpg`.** Look at both first (Read tool), and at `shots/gm_empty_ref.png` (the bare start).
Match reference 1's composition, density, material richness and light. Build everything ourselves: it is a picture of another game, so no copied logos, names or files (and no banners, skeleton or ore from picture 2).
Style: gritty, weathered, believable materials with chunky readable shapes (`DESIGN.md` 12.1). Medieval, 12th century: no rails, no powder, no modern tools. "Coins", never "gold".

## What picture 1 shows
A tall dark crag, lit by hard sun raking in from the upper left. A lower shelf of rock, about 6 m high with broken, sunlit block edges on top, juts from it; in the middle is a small, heavy timber mine mouth: square posts, doubled lintels, short knee braces, log ends poking out, black inside. Higher up to the right, half lost in shade, is a second, boarded-up opening on a ledge. Two long dark timbers lean on the rock left of the door. Bottom left, big and near: a broken cart (slatted sides, spoked wheel, tail-board down) loaded with sharpened stakes, three thick sharpened logs sliding off it, and grain sacks; behind it a tilted, broken crate, a small crate with a tied sack on it, a barrel lying in the shade. By the door, a low broken timber frame. Sharpened stakes stand on the right. The ground is stony earth: hundreds of stones from pebble to head size, splinters and straw, twisted roots, dry brown grass clumps, low green plants; a paler worn track leads to the door and away to the right. Dust hangs in the sunbeam. Colours: brown-grey rock with ochre and dark stains, silver-brown dry wood, little green, deep warm shadows.

## Place and measures (the mouth's own metres)
+z out of the cliff, +x right as you walk up, y 0 the floor at the door. World = (-169 + z, 12 + y, -98 - x). Viewer of the main picture ("ref"): local (-2, 16), 2 m up, looking at the door.
- The opening is 3.3 m wide, 3.6 m high and must stay clear: nothing solid or drawn inside x +-1.65, y 0..3.5 for z -9..+3. The tunnel behind (z < -0.6) stays as it is.
- The terrain cliff stands at about z -0.1..-0.6 and is about 14 m high. It has a **gap** at x -2.4..2.4, z -3.7..-0.9, all the way up: the rock must fill it (from in front and from above, no sky or light showing through).
- Terrain steps on both sides: right x 9..19, z -2..3, 4 m high; left x -13.7..-7.3, z -1.3..4.3, 2.5 m high. Use or cover them.
- Existing collision (keep): boxes left and right of the door, x 1.65..7.65, z -3.2..-0.6, 8 m high; over the door; tunnel walls.
- Keep free of solid things: the way in (|x| < 2.6), and circles round (8, 6) r 2.6, (0, 21) r 5, (-12.5, 19) r 2.5. `free_of_ways(x, z, r)` tells you. Anything you can bump into needs collision true to what is drawn; anything that looks solid above knee height must be solid.

## Who owns what (edit ONLY your own files)
| Part | Script | Other files | Role file to read |
|---|---|---|---|
| Rock | `game/world/mouth/cliff.gd` | `mouth/rock*.gdshader`, `assets/quarry_mouth/rock/`, `tools/gullet_mouth/rock*.py` | environment-artist |
| Timber mouth | `game/world/mouth/portal.gd` | `mouth/timber*.gd(shader)`, `assets/quarry_mouth/timber/`, `tools/gullet_mouth/timber*.py` | architecture-artist |
| Cart and stores | `game/world/mouth/yard.gd` | `mouth/yard_*.gd`, `assets/quarry_mouth/yard/`, `tools/gullet_mouth/yard*.py` | environment-artist (props) |
| Ground and plants | `game/world/mouth/ground.gd` | `mouth/ground*.gdshader`, `assets/quarry_mouth/ground/`, `tools/gullet_mouth/ground*.py` | environment-artist |
| Light and air | `game/world/mouth/air.gd` | `mouth/air*.gd(shader)`, `assets/quarry_mouth/air/` | lighting-atmosphere-artist |

Layout, so the parts meet:
- **Rock:** shelf x -9..+13, front face between z 0.0 and 2.0 (never in front of z 0.2 within |x| < 2.4), top broken between y 5 and 8, stepping back to the tall crag up to y 14-16. Fill the gap. A ledge at y about 7, x 4..9, for the upper opening (recess x 5..8, y 7..9.6). Big shapes first; vertical fractured limestone, not bricks, not stacked boxes. Fallen boulders at the foot, |x| > 3.2.
- **Timber:** door frame at z 0.2..1.2, outside the clear opening; upper boarded opening at x 5..8, y 7..9.6, z about 0; leaning timbers x -4..-6.5 up to y 6; low broken frame at about (3.6, 3.2); standing stakes about (11, 8) and (12, 9.5).
- **Yard:** cart at about (-7, 8), its tail toward the camera and the door, 3.6 m long; crates and sack at (-4.3, 6.2); barrel (-4.2, 8.6). A lit iron fire basket is Light's.
- **Ground:** x -14..14, z 0.3..14, then thinning out; the track to z 34 (the end of Mill Lane is world (-137, -98.6)). Drawn ground lies on the terrain (`ground(x, z)`), at most 4 cm above it; feet must not sink. No solid stones under 0.4 m.
- **Light:** everything about brightness: sun raking from the upper left on the shelf and yard, deep but readable shadow, dust in the beam, much less ground fog and murk in this quarry by day, plus a fire basket at (4.6, 7.4) and a lantern at the door for night. Only near the mouth; nothing may change elsewhere in the zone or underground. Follows `DayNight` (night, rain).

## Tools (one PC shared by all: always go through `keep.py`, which queues; timeout 600000)
Work only in `F:/Kingdom-GulletMouth`; `cd` there in every Bash call. Never touch `C:/Users/reals/Documents/Kingdom` or other folders. Write nothing to C:.
- `python tools/keep/keep.py mouth fast tag=<you>1 only=ref,close stats` : pictures in the real zone, about 20 s. Views: ref, close, left, right, far, up, out. Free view: `eye=x,z,h look=x,z,h fov=50` (local metres). `time=0.45` is late morning (the default); 0.0 is night. They land in `F:/Kingdom-GulletMouth-user/Godot/app_userdata/Kingdom/shots/gm_<tag>_<view>.png`.
- `python tools/keep/keep.py py tools/gullet_mouth/<x>.py` : `sculpt.py` (carve a solid from a formula on the graphics card into a light mesh plus maps; read its header) and `surface.py` (seamless painted textures: `save_set`). Example: `tools/keep/pieces/test_capital.py`. Show sculpted pieces with `CARVED.look/shape`, or with your own shader reading the same maps.
- `python tools/keep/keep.py import` after new files, `... check res://game/world/mouth/x.gd` before a picture (a broken part is left out of everyone's pictures), `... piece out.jpg res://x.obj` for a turntable.
- Your script extends `mouth_part.gd` (read it): `put`, `many`, `solid`, `solid_mesh`, `ground`, `free_of_ways`. Fill in `build()`. Also `game/world/oak_craft.gd`, `quarry_kit.gd`, and `assets/` for things to reuse.
- Limits: everything together may add 2.5 ms GPU, 120 draw calls and 500,000 triangles to the "ref" view (now 6.4 ms, 637, 3.58 M). Per part: rock 180k triangles, timber 40k, yard 60k, ground 200k; 25 MB of files; `build()` under 0.4 s (make heavy things in the tools, not at load). Light: at most 1 shadowed lamp.

## How to work
1. Read your role file `.claude/agents/<role>.md`, `DESIGN.md` 12.1, this brief; look at both references.
2. Big shapes first, picture, compare side by side with reference 1; then materials; then small detail.
3. After each picture write down the three worst differences from reference 1 and fix them. At least three rounds, five at most. Others work at the same time, so their half-done parts show up in your pictures: judge your own part.
4. Do not start other agents, commit, push, or switch branches. Your running programs end with you; never stop programs you did not start.
5. Report (under 250 words): what you built, honest score 1-10 against the reference, `stats`, solid things with places and sizes, what is still weak, your best picture's path.

## The owner's full brief (added 2026-12-29, later the same night; it wins over anything above that disagrees)
"This is a reference reconstruction assignment, not a creative reinterpretation. The reference image is the visual ground truth." Picture 1 is that reference. "Do not declare success merely because the entrance is functional or because all requested objects exist."
- **Rock ("the most important visual asset"):** no smooth spheres, simple cubes, cones or visibly repeated shapes. Angular fractured surfaces, natural bedding, irregular silhouette, deep crevices, sharp and weathered edges, overlapping formations, overhangs, erosion, varied material. Several *unique* rock meshes at different scales, their joins blended so the cliff is one continuous formation. Scanned rock already in the project may be used (`assets/nature/rock_face_01`, `rock_face_02`, `rock_moss_set_01`, `rock_moss_set_02`; licences in `assets/CREDITS.md`). Blender's Python is allowed (through the queue: `keep.py`'s sculptor, or `tools/martial/pipeline/bl.sh`, one at a time).
- **Ground:** not flat, no repeating dirt picture: gentle rises, embedded stones, worn paths, exposed rock, gravel, blended into the foot of the cliff; convincing from the third-person camera.
- **Mouth:** believable medieval mining work: thick posts, heavy lintels, diagonal braces, irregular beam sizes, visible grain, splinters, worn edges, **wooden pegs**. It must feel dug *into* the rock, not a doorway stood in front of a cliff: recess it, let rock overlap the frame's sides and top.
- **Story:** mining happened here and was abandoned or disrupted. Purposeful clusters, never evenly spaced: the cart with its supplies and stakes, damaged crates, loose sacks, broken planks, **discarded tools**. Believable weight, lean and contact.
- **Light:** muted natural daylight, directional sun, deep contact shadows, a little dust. Inside dark and dangerous, outside readable. No heavy bloom, coloured light, exaggerated fog or strong saturation.
- **Judged on:** cliff silhouette, rock complexity, entrance proportions, prop placement, material quality, ground detail, plant distribution, light and shadow, density, overall realism.
- **Final delivery (lead):** gameplay-camera screenshots, asset inventory, performance numbers, list of remaining differences. Each artist's report therefore also lists: the assets made or reused (with licence if not our own), and the remaining differences from picture 1 in their part.
- New downloads need the owner's yes first: name the exact missing asset in your report, do not download.

## Poly Haven textures (the owner, 2026-12-29: "use polyhaven rock and ground textures")
In `assets/quarry_mouth/polyhaven/<name>/<name>_{diff,nor,arm,disp}.jpg` (CC0, credited; colour is sRGB, `nor` is OpenGL like Godot's, `arm` = R ambient occlusion, G roughness, B metal, `disp` = height for blending layers). Real sizes in metres in brackets.
- **Rock and boulders:** `rock_face_03` (2.7) as the main surface, `rock_08` (1.5) for paler, stained patches. They replace the painted rock set as the base; keep the sculpted normal maps, crevice dirt and stains on top.
- **Ground:** `rocks_ground_02` (2.0) stony earth as the main layer, `rock_ground_02` (3.0) fine gravel, `rocky_trail` (2.0) the worn track and gravel fans, `brown_mud_03` (1.3) the mud patch. They replace the painted layers.
- Both are rather orange or mixed in colour: grade them in the shader to picture 1's brown-grey, so rock, stones and ground belong together. Break up the repeat (two scales, large slow tint noise, turned second sample). Delete your own painted sets that are no longer used.

## The whole quarry (the owner, 2026-12-29: "fix all the wall around and the cliffs and anything u can see from the entrance")
New part **Walls**: `game/world/mouth/walls.gd`, `mouth/walls*.gdshader`, `assets/quarry_mouth/walls/`, `tools/gullet_mouth/walls*.py`, and the terrain's shader (`levels/common/terrain_pbr.gdshader`) plus the place that sets its uniforms in `game/world/sculpted_terrain.gd`, only for a quarry-only layer. Lead keeps `tithelands_land.gd`, `quarry_adit.gd`, `quarry_works.gd`. Rock keeps x -14..+16 of the west wall; Walls has everything else you see standing at the door or before it: south wall (ladder), north wall and its stepped benches (crane), the noses at the east end, the hills beyond, the cliff tops, and the quarry floor outside the ground artist's sheet.
New views: `south`, `north`, `east`, and `out` (from inside the door).

## Whole area at the doorway's standard (the owner, 2026-12-29: "detail whole area like entrance", "whole immediate area around u can see")
Judge every direction from the door and from the middle of the quarry floor (world -150, -97) as strictly as the ref view.
- **Works and camp (yard artist):** everything people made outside the mouth's own yard: `game/world/quarry_works.gd`, new part `game/world/mouth/works.gd`, `assets/quarry_mouth/works/`, and in `levels/tithelands/tithelands_dressing.gd` and `tithelands.tscn` only the quarry's own entries (QuarryTent, QuarryBarricade, QuarryLadder's look, crane, winch, baskets, workers' gear). QuarryShrine, spawns and all gameplay nodes keep their places and behaviour.
- **Ground artist:** the whole quarry floor (world x -168..-128, z -109..-86), not only the mouth's sheet: cheaper with distance from the door.
- **Walls artist:** all rock, benches, noses, tops and hills.
- **Whole-area limits:** no view above 11 ms GPU, 2,300 draws or 6.5M triangles on this PC with nothing else running (zone total). Draw distances, MultiMeshes and light far copies everywhere; nothing here may be drawn from the rest of the zone.
