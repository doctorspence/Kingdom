# The Great Keep, second build: the brief

*2026-12-28. The owner: "completely swarm it with your highest level new agents ... completely wow me ... no holds barred ... pretend you are high level video game artist and planner"; "impress yourself too, keep going until you completely wow yourself".*
*So: this is the showpiece of the game. "Better than before" is not the bar. The bar is a room you would stop playing to look at, that a stranger would not believe was made in code.*

## 1. What we are making

The White Knights' great tower: a 12th-century English great tower built by the best craftsmen of its day, for an Order that is rich, severe and frightening. Dark, heavy, old, used every day. Four floors that rise from **brute strength** (K1) through **living men** (K2) and **power and planning** (K3) to **awe** (K4). Each floor has ONE thing you remember it by, and you see it within two seconds of walking in.

Before: `F:/kingdom_keep_shots/before.png`. What was wrong: empty boxes. Bare walls and flat ceilings, small furniture lost along the edges, nothing in the upper two thirds of the room, no structure holding anything up, polygon flames, everything one brown.

**The reference is real 12th-century work** (Hedingham, Rochester, Dover, Durham, Cefalù, Monreale, Westminster's Cosmati floor, the Hildesheim and Aachen wheel lights, Limoges enamel, the Gloucester candlestick, Dover's painted keep rooms, English wall paintings at Kempley and Copford). Nothing from any other game. Everything original.

### Hard rules
- **No new story.** No names, no readable text, no saints or gods, no hint who sits on the throne or why anything happened. Pictures may show: the Order's red cross pattee, armoured riders without names, beasts, hunting, ploughing and harvest, foliage, geometry, stars.
- **Colours for cloth and paint:** ivory #E5E0CE, dark red #A52F35, tarnished gold #C3A45B, charcoal iron #292B30. In K4's glass and enamels also deep blue. **No green light, no green glow, no black stone.** Paint is old: worn, flaking, sooty.
- No women's, men's or saints' portraits: carved heads are grotesques, beasts, or helmed knights.
- Everything that stands on the floor is a real obstacle and keeps the walk lines free: ask `ok(centre, half_size)` first, then add `solid(...)`, true to size. Players and enemies fight here. Nothing below 2.6 m may stick out over a walk line; nothing invisible to bump into, nothing you can walk through that looks solid.
- Never move: rooms, doors, stairs, packs, shrine, chest, the turret.
- "coins", never "gold", in any text.
- Do not touch files you do not own (section 5). Never commit, push, switch branches, or run git commands that change anything: the lead does that. Never work in `C:/Users/reals/Documents/Kingdom` (other people's work): only in `F:/Kingdom-Keep`.

## 2. The building (metres; north is -z)

Room inside on every floor: x -11.2 .. 11.2, z -95.7 (north wall) .. -73.3 (south wall): 22.4 m square. `inner` is that rectangle.

| | floor `fy` | ceiling `ceil_y` | doors (3 m wide, 4.2 m high) | stair foot / head | holes in the floor |
|---|---|---|---|---|---|
| K1 Guardroom | 24 | 34 | south x 0 (the gate), east z -84.5 (postern) | up: foot (-8.6, -77), rises north | |
| K2 Knights' Quarters | 35 | 45 | south x 0 (from the bridge) | arrive (-8.6, -92.5); up: foot (8.6, -92.5), rises south | x -9.8..-7.4, z -92.5..-87.7 |
| K3 Command Chambers | 46 | 56 | north x 0 (to a bridge) | arrive (8.6, -77); up: foot (-8.6, -77), rises north | x 7.4..9.8, z -81.8..-77 |
| K4 Throne Hall | 57 | 75 (18 m high) | none; the turret door near (-9.4, -75.2) | arrive (-8.6, -92.5) | x -9.8..-7.4, z -92.5..-87.7 |

- The flights are 2.4 m wide, open underneath, and take the whole height of the room along their wall: x -9.8..-7.4 (K1 and K3) and x 7.4..9.8 (K2), z -77..-92.5. Behind them is 1.4 m to the wall.
- A round stair turret bites the south-west corner on K4 (centre (-12.6, -71.9), radius about 4 with its wall).
- Walk lines per floor: `levels/highcrown/highcrown_dressing.gd` `KEEP_LANES`; things keep 1.4 m from them. Also keep free: 3 m round (0, -84) on K1 and K2, round (0, -86) on K4; 2 m round the Keep Shrine (3, 46, -86) on K3; 2 m in front of doors.
- **K4: no blockers on the open floor.** New things stand only within 1.2 m of the walls or on the dais (north end, 2 m deep). Attached wall shafts may use that 1.2 m band.
- Windows you may place panes and frames at (they line up with the outside): K1 slits north x -8, 5.5, 9.3 and west z -79, -91 (0.1 x 1.5, middle at fy + 3.3). K2 round-headed 0.5 x 1.4, middle fy + 3.7: east z -92, -77; west z -92, -84.5; north x -7.5, 7.5. K3 two-light 1.4 x 2.2, middle fy + 4.1: west z -91.1; north x -9.6, 6.6. K4 1.8 x 7.4, middle fy + 10: east and west z -90.5, -86.5, -82.5, -78.5. They are panes laid on the wall, not holes: fake the depth with a deep splayed embrasure that stands forward, or a dark reveal.
- The camera behind the player: about 3.4 m back and 2.1 m up, field of view 70, and it can look anywhere. Eye height fy + 1.75. A player is 1.8 m tall. Things 8 m up are seen from below at a distance: make them big and bold, not finicky.

## 3. Your tools (all in `F:/Kingdom-Keep`; use Bash; one PC is shared by seven artists, so always go through `keep.py`, which queues)

`python tools/keep/keep.py` alone prints the list.
- **shoot**: `... keep.py shoot docs/highcrown/great_keep/shots.json F:/kingdom_keep_shots/<you>/<round> floor=1 only=k1_gate,k1_up stats` : real pictures in the game's own light, about 20 s. Use `floor=N` always. Write your own extra shots in your own json (`docs/highcrown/great_keep/shots_<you>.json`); format in `tests/keep_studio.gd`. Look at every picture with the Read tool at full size. `sheet` puts a folder on one picture.
- **py** + `tools/keep/sculpt.py`: **the sculptor.** Describe a solid as a formula; the graphics card carves it at a million triangles and bakes it into a light game mesh with normals, ambient occlusion, edge wear and masks for paint and gilding. 10 to 40 s a piece. Example: `tools/keep/pieces/test_capital.py`. Look at a piece with `keep.py piece <out.jpg> res://...obj paint_a=#7A2226`. Then `carved(...)` / `carved_many(...)` in your room.
- **py** + `tools/keep/surface.py`: **seamless surfaces** in numpy (height first, then colour), and pictures drawn with PIL (wall paintings, tiles, maps, cloth). Saves colour, normals, roughness and a ready `.tres`.
- **import** after making new files, before shooting. **check** a script before shooting: a room that does not parse is left out of everyone's pictures.
- In the room script (`extends keep_room.gd`): `put`, `many`, `carved`, `carved_many`, `facing`, `ok`, `solid`; `MASON` (stone_craft.gd: arcades, columns, capitals, wells, fireplaces, carved bands), `OAK` (oak_craft.gd, chest_models.gd: tables, benches, beds, chests, doors, iron straps in the house style; the owner approved this craftsmanship: oak with subtle dark grain, dirtied, wrought iron straps); and everything in `d` (castle_dressing.gd): `d._box`, `d._cylinder`, `d._lathe`, `d._k_lamp`, `d._k_torch`, `d._k_brazier`, `d._k_flame`, `d._chest`, `d._barrel` and so on. Stone: `res://assets/castle/stone/*.tres` (laid by world position, no UVs needed). The old room functions (`_keep_guardroom`, `_keep_quarters`, `_keep_command`, `_keep_throne_hall`, `_k_furnish_k1..3`) are still in castle_dressing.gd to copy from; nothing calls them.
- For big architecture (vaults, ribs, shafts, wheels) build meshes in code: smooth normals, real mouldings (never a plain box edge at eye level: bevel it), 24+ sides on anything round and near. Repeat with `many`.
- Python at the prompt has no numpy; only `keep.py py` does.

### Limits
- Per view, from `stats`: at most **9 ms GPU**, 350 draw calls, 900,000 triangles (an empty floor is 3.2 ms, 45,000). Use `many` for repeats, `reach` on small things.
- Lights per floor: at most 16 flickering lamps and 2 that cast shadows. A few strong pools beat many weak ones. Give the big shape a light of its own: a ceiling nobody can see is work wasted.
- New files per floor: at most 30 MB. Textures 1024 (2048 only for the one masterpiece). Room built in at most 4 s.
- The disk C: is nearly full: write only to F:.
- Memory is scarce. Never start Godot, python with numpy, or anything heavy except through `keep.py`. If it says "waiting", let it wait. Give Bash calls a timeout of 600000.

## 4. The floors

Structure first (what holds the room up), then the one great thing, then light, then furniture, then the small signs of life. Fill the height. Leave the middle open: people fight there.

**K1, the Guardroom: "the weight of the tower".** You walk into the foundations of power. Squat round piers, 1.6 m thick or more, carry a low heavy **groin or rib vault** of rough stone over the whole room (springing about fy + 3.6, crowns under ceil_y; open it where the stair climbs through). Each pier different: deep-cut chevrons, spirals, lozenges, as at Durham; big scalloped or beast capitals. The memory: **the gate engine**, a man-high oak and iron winch and treadwheel by the south door with its great chains going up through the vault. Also: the well, the watch's fire (a big hooded hearth or fire basket) with stools and a dice game, the weapon wall (spears, bills, shields in dozens), stores stacked properly, straw, sleeping men's cloaks. Black soot on the vault over the fires. Coldest and darkest floor: firelight low, blue slits.

**K2, the Knights' Quarters: "the ship of oak".** Warm. An aisled timber hall inside the stone: two rows of great carved **oak posts** with braces, arcade plates and tie beams, a **hammered, carved roof frame** you want to look up at, painted boards between the beams. The memory: **the great hearth** on the north side, wide enough to stand in, with a carved stone hood, a log fire that lights the whole hall, a boar or stag spit, pots, a chimney breast painted with riders. Box beds with carved boards, curtains and furs in bays along the walls, each knight's bay a little different (shield, helm, cloak, chest); a long table with a meal left on it; armour on stands; washing, boots, candles.

**K3, the Command Chambers: "the mind of the Order".** Rich and quiet. The memory: **the painted ceiling**: a deep coffered or barrel-vaulted timber ceiling painted like the 12th century's best (Peterborough's lozenges, stars, beasts, the cross), lit so you see it. Under it: wall paintings or hangings on every wall (a painted country with hills, rivers, castles and riders, one long picture round the room), a glazed tile floor with a real pattern and wear, a huge **war table** with a carved relief map of hills and rivers (no labels, no real places named), tokens, a great armillary-like wheel light, book presses, chart chests, a strong-room grille. The shrine's corner stays calm: a stone apse or canopy for it, candles.

**K4, the Throne Hall: "judgement".** 18 m high: the greatest room in the kingdom. Two artists.
- *The hall* (k4_hall.gd): clustered wall shafts rising 10 m to a **stone rib vault** with painted cells (deep blue faded to grey with worn gilt stars, or ivory and red masonry lines) and huge carved bosses; two storeys on the walls: a blind arcade below with painted niches, a gallery of small arches above, and the eight tall windows between the shafts in carved, stepped frames; an **inlaid floor** (roundels and interlace of dark red, ivory, slate and tarnished gold, worn by feet, polished enough to catch the windows' light); overhead the memory: **the crown of lights**, a gilt wheel chandelier 7 m across like Hildesheim's, a city wall in gilt openwork with towers and real candles, on long chains.
- *The throne end* (k4_throne_end.gd): the north wall from floor to vault is one composition: dais steps of inlaid stone, a stone and gilt **throne** with beasts under the arms, a carved canopy, behind it a colossal gilt cross pattee set with enamel and garnets in a painted arch with ranks of helmed knights carved in relief on either side; great candlesticks; and at the south end the monumental hearth that faces it. The throne is empty. It must look like it is waiting.

**The ways** (ways.gd): stairs, their parapets, the walls round the wells, the doorways, the spiral. Now plain slabs. Make them the tower's bones: carved open balustrades or solid parapets with moulded caps and roll-mouldings, newels with beasts, worn treads, a vaulted or arched support under each flight so it does not hang in the air, deep Romanesque doorways with nook shafts and iron-bound doors standing open, lamps in niches. The spiral with a carved newel and a rope of stone for a handrail.

**Light, glass and air** (all floors): daylight that comes in as *light* (real beams in the haze, coloured by the glass, moving over the day), dust in it, embers over the fires, smoke under the vaults; flames that look like fire; eight stained-glass windows worth a cathedral; reflections in the polished floor; the mood of each floor (K1 cold and low, K2 amber, K3 candle-gold, K4 blue day against gold fire). Dark is good; black is not: in every hero view you must be able to read the ceiling, the far wall and a man standing in the middle.

## 5. Who owns what

| Artist | Files (only these) |
|---|---|
| K1 | `game/world/keep/k1_guardroom.gd`, `assets/castle/keep/k1/`, `tools/keep/pieces/k1_*.py` |
| K2 | `k2_quarters.gd`, `assets/castle/keep/k2/`, `pieces/k2_*.py` |
| K3 | `k3_command.gd`, `assets/castle/keep/k3/`, `pieces/k3_*.py` |
| K4 hall | `k4_hall.gd`, `assets/castle/keep/k4/`, `pieces/k4_*.py` |
| K4 throne end | `k4_throne_end.gd`, `assets/castle/keep/k4t/`, `pieces/k4t_*.py` |
| Ways | `ways.gd`, `assets/castle/keep/ways/`, `pieces/ways_*.py`; in `castle_works.gd` only the parts that draw the keep's inner stairs, the walls round the wells and the spiral stair |
| Light | `game/world/castle_dressing.gd` (only from "Keep look overhaul (2026-12): light" to the end of `_k_outside_lights`, plus `_k_torch`, `_k_brazier`, `_k_candelabra` and the old fireplace fire), `keep_flicker.gd`, `keep_daylight.gd`, new `game/world/keep/air*.gd`, `keep/*.gdshader` except carved, `assets/castle/keep/light/`, `pieces/light_*.py` |

Shared (`keep_room.gd`, `carved.*`, `sculpt.py`, `surface.py`, `keep.py`, the studio): the lead's. Need a change? Message the lead (`main`). Need something from a neighbour? Message them (SendMessage by name: `k1`, `k2`, `k3`, `k4-hall`, `k4-throne`, `ways`, `light`). The window's stone is the floor artist's, the glass and the beam are Light's; wall torches, lamps and braziers are placed by the floor artist with the shared helpers, and what a flame looks like is Light's.

## 6. How to work

1. Read `LESSONS.md` (it grows) and look at the "before" pictures of your floor. Decide the one memory and the big shapes. Think like the 12th-century master mason and like an art director.
2. **Block-in first**: big structure, light on it, shoot. If the block-in does not already impress, change the design, not the details.
3. Then carve, paint, furnish. Shoot after every real step. Look at the pictures as a stranger: what is the first thing you see? What looks fake, floating, flat, repeated, plastic, empty, black, too clean? Write down the three worst things, fix those, shoot again.
4. **At least four full rounds.** After each, append one or two lines to `docs/highcrown/great_keep/LESSONS.md` with `>>` (never rewrite it): what worked, what fell flat, so the others gain from it.
5. Score each hero picture honestly, 1 to 10, against the best interior you know in any big-studio game. Go on until every hero view is at least 8 and one is a 9 you are proud of. Do not stop at "good".
6. When done, answer with: your scores and why, `stats` for your views, anything that could trouble play (new solid things, with sizes and places), what you would do with another day, and the paths of your three best pictures. Keep it under 300 words.

## As built (2026-12-28)

- **Done:** the Throne Hall (K4) with its light, glass and fires; the low walls round all the stair wells; new flames on every floor.
- **Still the old rooms:** `k1_guardroom.gd`, `k2_quarters.gd`, `k3_command.gd` call the old builders in `castle_dressing.gd`. The stairs, the doorways and the dark south-west corner by the
  Spire Stair are plain too.
- **Speed** (GTX 1080 Ti, 1920 x 1080, the real castle with its enemies, `perf_highcrown only:throne_hall`): before 69 frames a second at best, 64 on average, 6.4 ms on the graphics
  card; now 67 at best, 64 on average, 11.6 ms. Alone in the studio 8.6 to 11.3 ms, over the 9 ms aim in the widest views. The lamps cost most (about a third).
- **Files:** `assets/castle/keep` is 78 MB, over the 30 MB aim. The next floors should reuse the hall's capitals, stone and floor pictures.
- **Checked:** walking routes, 26 locks, the sight check, guard chases, the open world (`realm_check`). Not checked: a fight in the hall by hand, co-op.
- **Brightness (owner, 2026-12-28: "Keep it bright"):** the Throne Hall stays as bright as it was built. This is about the hall only; the other floors keep the moods planned above.
