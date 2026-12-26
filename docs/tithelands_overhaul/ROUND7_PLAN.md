# Tithelands overhaul, round 7: the opening view

*2026-12-25. Owner in chat: "scan the starting zone and look for opportunity to visually improve and make more real. I need to wow and capture attention of player in first zone" and "want to be able to see the castle in background better from starting area so that it can guide direction". Then, to "What should I build first?" with castle, air and shrine recommended: "U can keep working" and "Yes".*

**Built 2026-12-25:** section 1 (the castle), finds 1 to 4 in section 2, and the silver leaves of find 6 (cause: the low sun's shine on the flat leaf cards). What was built, and where it differs from this plan, is in `STATUS.md` "Round 7". Find 5 (the ground up close) followed the same day: `STATUS.md` "Round 7b". Still open: the near-black character at dusk (find 6).

Pictures: `shots/round7_castle_before_after.jpg` (now, and a preview made in memory only), `shots/round7_shrine_now.jpg`.

## 1. The castle on the skyline (asked for)
Tested from the start point `(-2.8, 120.4)`, one cause at a time. Four things hide it:

| Cause | What was found | Fix |
|---|---|---|
| Fog | The walls fade into the fog, but the windows and beacons ignore it (`highcrown_art.gd`), so they float in the sky as loose dots | Give the walls a misty silhouette material: dark at the top, fading into haze at the foot |
| Draw distance | The camera stops at 600 m (`player.tscn`, `far`); the spire is about 611 m from the opening camera, so it is cut off | Raise `far`, and check the star dome (radius 480) and shadows still look right |
| Size | Only a small part shows, in the notch of Knight's Gap | Show the distant stand-in at about 1.6x, only while it is far away |
| Framing | It stands exactly behind the character's head | Turn the opening view about 9 degrees left; the cinematic ends on the player's camera, so check its last shot |

Also needed:
- **Keep it up on the way north.** `realm.gd` hides the stand-in once Highcrown loads (within 160 m of its edge, about z -22, just past the broken bridge). The real castle is then fogged too, so the skyline would vanish. Hold the silhouette until Knight's Gap and fade it there.
- **A pale break in the cloud** behind the keep, so the shape reads.
- **Night and rain need their own tuning.** In the preview the castle came out too pale at night and too black in rain.

## 2. The other finds, best value first
1. **Clearer air near the player, mist far off.** By day the village is one flat grey-green. The cinematic already thins the fog to 30% and raises exposure 1.35x, then the game returns to full fog at the moment play starts. The preview uses about 60% of the day fog. Colours stay dark.
2. **The shrine.** Its flame is a plain 8-sided ball (`shrine.tscn`, `Mesh_flame`), its stone looks like timber, and its moss is flat slabs. Use a living flame like `crypt_flame.gd` in amber, a proper stone texture, and softer moss. Swapping in the cobble texture alone did not fix the stone. All shrines share this model.
3. **Dark smudges in the sky.** These are the distant smoke columns; hiding them removed the smudges. Remake them as thin pale threads, or remove them.
4. **Boots sink into the road.** On the slope north of the village the road surface is drawn above the ground the player walks on (`ground_ribbons.gd`), and the feet disappear.
5. **The ground up close (built, `STATUS.md` "Round 7b").** The road is an even pinkish grain, and grass stands in separate tufts on a blurry green. Add stones, wetter ruts, leaf litter and short filler grass.
6. **Dusk.** Some leaves turn silver, and the character goes almost black. Cause of the silver leaves not found yet: turning off the leaves' see-through light changed nothing.

## 3. Checks when built
`tithe_overhaul_check`, `zone_check`, `realm_check`, the 3-player net check, and `perf_zone` before and after on a quiet PC. No frame rate is claimed here: two other copies of Godot were running during this scan.
