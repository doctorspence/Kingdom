# The Gullet's entrance: what was made (2026-12-29, branch `claude/gullet-mouth`)

## Asset inventory (`assets/quarry_mouth/`, 97 MB)
Free Poly Haven scans (CC0, credited in `assets/CREDITS.md`), 56 MB:
| Used for | Scans |
|---|---|
| Cliff, ledges, quarry walls | namaqualand_cliff_02, mountainside, rock_face_03, rock_08 |
| Loose boulders | boulder_01, namaqualand_boulder_02, _03, _05 |
| Ground | rocks_ground_02, rock_ground_02, rocky_trail, brown_mud_03 |
| Timber, roots | rough_wood, pine_roots |

Made for this place, by scripts in `tools/gullet_mouth/`:
| Folder | What |
|---|---|
| rock (19 MB) | the carved crag, the ledge over the door, the rock round the opening |
| walls (4 MB) | the quarry walls' pieces, and `quarry_col.obj`, the one solid surface you walk against |
| timber, `portal.gd` | the doorway, props, lintels, the boarded upper opening |
| yard (11 MB), `yard.gd` | broken cart, sharpened stakes, logs, sacks, crates, barrel, tools |
| works (8 MB), `works.gd` | cut stone stacks, crane, tent, camp, ladder, barriers |
| ground, `ground.gd` | track, stones, grass, weeds, roots, litter |
| `air.gd` | low sun from the upper left, dust in the beam, lantern, fire basket |

## Speed (GTX 1080 Ti, 1600x900, graphics time per frame)
| View | Before | Now | Draws now | Triangles now |
|---|---|---|---|---|
| The reference picture | 6.4 ms | 9.9 ms | 672 | 4.2 M |
| South (ladder wall) | 7.2 ms | 9.4 ms | 2,629 | 7.7 M |
| East (out to the lane) | 7.1 ms | 9.6 ms | 2,511 | 6.7 M |
| All ten views | | 8.7 to 9.9 ms | | |

Under the 11 ms limit everywhere. Over the brief's own limits: draws south, east and out (2,300; the old quarry was over already), triangles south,
east and out (6.5 M). The Tithelands take 2 to 3 s longer to load (`zone_check`: 12.4 s against 9.5 s side by side), about 2 s of it building
the entrance, one part a frame (longest stop 0.3 s). Saving the built parts in the bake cache would win most of it back. Video memory about 290 MB more.

## Solid shapes
The drawn rock is hundreds of open scans; as collision they left slots a jumping player fell into for good (6 of 300 random tries). Cliff and walls now share one
closed surface. **After moving any solid rock, timber or stores, rebuild it:** run `bake_quarry_col rawcol`, then `tools/gullet_mouth/quarry_col.py <folder>`.
`gullet_mouth_check` (walks, pits, enemies) guards it: 650 random tries and a map of 12,514 places, none without a way out.

## Still different from the picture
- The green patch at the right is smaller and the hanging roots thinner.
- The rock left of the door is less flat-topped.
- No strip of blue sky at the right: the quarry wall wraps round there, and the zone's sky is overcast.
- The game's fog softens the farthest rock.
## Small known faults
- From inside the doorway looking out, bright flecks on the dark rock at the far right. Not one light's doing (each was switched off in turn).
- By the tilted cart and at two spots under the ladder wall you stop up to 0.7 m before what you see; on a far upper ledge about 1.1 m.
- Not tested: co-op play in the quarry itself. Not playtested by hand.
