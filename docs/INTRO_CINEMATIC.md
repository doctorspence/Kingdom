# The opening cinematic

*Built 2026-12-01 from the owner's brief in chat (pasted below in short). Plays once per character, in the real, live world: no recorded video, no separate scene. Not playtested by hand.*

## What the owner asked for
A game-start cinematic, 50-60 seconds, with a short voice-over to come later. The camera starts in the crypts and moves **backwards** through the sewers, keep, siege grounds and outpost, showing enemies at idle, until it settles over the shoulder of the main character in the starting area, exactly at the gameplay camera. Slow, smooth tracking, wide lens, subtle height changes; enemies breathe, look around, shift weight, tend fires (never attack or fight); wind in banners, foliage, smoke; light going from green underground glow to torchlight to cold daylight; scene changes hidden in dark tunnels and doorways; PS2-era fantasy look, remastered, dark and bleak.

## How it works
- `game/cinematic/intro_cinematic.gd` runs it; `game/cinematic/intro_route.gd` holds **every number you may want to change** (key positions, timings, time of day, fog, bars, subtitles, voice-over files).
- The camera is a second `Camera3D` flying through the live open world (`levels/realm`): the Tithelands and Highcrown loaded together. Everything it shows is the real thing: the real enemies at their real posts, doing their normal idle life (`ENEMY_LIFE_PLAN.md`), the real banners, fires and fog. Nothing is faked or recorded.
- Enemies far from every player are put to sleep to save time (`EnemySleep`). The cinematic keeps the ones near the camera (and 3 s ahead of it) awake through `EnemySleep.wake_points`, so they move.
- The camera always looks back along the path it has just travelled (that is what makes it a backward track); `look` keys point it at a boss or a fire for a moment.
- The last key is the player's own camera (`cam: true`): the path ends exactly on it, the sway fades out, and the game's camera takes over with no jump. The letterbox bars close at the same time. The HUD is hidden and input is held until then.
- While it plays: time of day is set (`LOOK_TIME`), rain off, boss fog gates and shortcut gates hidden, and outdoors the fog is thinned and the exposure raised a little (`FOG_MULT`, `EXPOSURE_MULT`; set just before each frame is drawn, so the game's own look is untouched). All of it is put back afterwards.

## The route (reshoot of 2026-12-10, 49.4 s; four shots, joined by dips to black in dark places)
Planned by the world-designer agent (`docs/cinematic/RESHOOT_PLAN.md`: every key, why, and the pictures it was checked with), graded per shot by the lighting artist (`game/cinematic/intro_look.gd`). Speeds: 8 m/s indoors after a very slow start on the Templar, 22 m/s outdoors, slowing only over the last 85 m onto the player. Outdoors the camera's look is fixed (the way the player faces), so it never swings or tilts.
1. **Crypt (0-7.4 s):** 3.5 m in front of the Hollow Templar, crawling back up the Crypt Hall's centre line with him always centred; it rises over the Cleanser and between the two Drowned and dips to black in the dark Crypt Stair.
2. **Sewers (7.4-11.4 s):** one straight flooded drain from the Culvert Chamber (two Drowned), passing just over two Bleachers standing in the water; dips before the gorge daylight.
3. **Great Hall (11.4-17.2 s):** straight down the centre aisle from Aldous at the throne, out of the south door, past the Inner Gate guards with a brazier either side; dips in the Rule Gate's passage.
4. **Road (17.2-49.4 s), one unbroken shot:** the Outer Bailey (Rule Gate guards, bell-ringer, drill squads, ramp checkpoint), the Gate Yard past Odo Vane, under the Great Gate (archers above), the drawbridge, the barbican's bridgehead, the siege lines, the White Knights' outpost gate and village, the Knight's Gap, down off the plateau into the river valley (held high so the plateau's edge stays under the eye line, drifting east of a roadside tree), over the Knights' road patrol on the broken bridge, past the dead trees, cottages and great oak, onto the player's shoulder: the framed first view.

The zones the route flies through are pinned loaded for the whole cinematic (`ZONES`; the open world otherwise loads Highcrown only near a player). Rain throughout, and it keeps raining at game start.

## Playing it, skipping it, testing it
- It plays by itself when a character starts at the open world's start (the Tithelands, near z 120) and has not seen it: **once per character** (names stored in `settings.cfg`, section `[intro]`).
- **Space, Esc, Enter or a gamepad Start / A** skips it (a quick fade, then the game).
- Command line: `-- --intro` plays it whenever (from anywhere); `-- --nointro` never. A friend joining a game does not see it. The checks (headless) never play it.
- Pictures: `tests/visual_intro.gd` (windowed; run from the project folder):
  - `Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_intro sheets 0 80 2` : contact sheets of the whole thing, a frame every 2 s, in `%APPDATA%\Godot\app_userdata\Kingdom\shots\`
  - `... -- visual_intro frames 30 40 0.5` : full-size single frames
  - `... -- visual_intro speeds` : camera speed per second, to find a leg that is too fast
  - `... -- visual_intro walls` : where the camera passes through or too near a wall
  - `... -- visual_intro spots highcrown x,y,z,yaw,pitch,name ...` : free-camera pictures at hand-picked spots

## Voice-over, subtitles and the videos
- **Narration:** `assets/audio/cinematic/intro_voiceover.ogg`, the local Kokoro-82M voice model (Apache-2.0), take B "deep gravel", 7 short lines (world-designer, canon-checked against `WORLD_BIBLE.md`: nothing about what the crypt is for or what the green glow is). Script, timing and voice settings: `tools/narrate_intro.py`. Re-record after changing the route: get the shot windows from `visual_intro speeds` (last line, `windows: crypt=...`), then `F:\ai\kokoro\venv\Scripts\python.exe -I tools/narrate_intro.py F:\ai\kokoro\models "<windows>" <out folder>` and copy the `.ogg` here. The file must end before the picture (else the picture slows down to wait for it).
- **Subtitles:** `SUBTITLES` in `intro_route.gd`, timed to the recorded lines; they show only when the narrator plays.
- **No narrator:** `-- --novoice` (the picture and the game's own sound only, no subtitles).
- **Music:** none yet; an `intro_music.ogg` in `assets/audio/cinematic/` would play by itself.
- **Videos:** `exports/KINGDOM_intro_reshoot_voiceover.mp4` and `exports/KINGDOM_intro_reshoot_no_voiceover.mp4` (1080p, 30 fps, AAC sound, about 51 s, starting on the Templar, ending 2 s into play). Made with Godot's movie writer (`--write-movie x.avi --fixed-fps 30`, `visual_intro real --intro [--novoice]`) and an `override.cfg` in the project folder for the recording only (window override 1920x1080, borderless; without it the project's 1280x720 window wins), then cut with ffmpeg from the Templar's first full frame.

## Known limits
- The siege camp's fires and tents stand 36-90 m off the road and are lost in the rain fog; the pass shows the lines, braziers and the road's guards, not soldiers round a fire. Open question for the owner: add a small soldiers' fire beside the road (about Highcrown x ±12, z 180-190), or let the camera detour (which breaks the straight-line rule).
- Found while planning, not fixed (world bugs, not cinematic ones): the two outpost gate-tower crossbowmen (`GateTowerBowW/E`) stand about 7 m under the ground since the relief pass, so the "archers on walls" beat at the village gate rests on the gate's zealots and crossbowmen; a `bandit_sword` sits about 40 m under the Knight's Gap west hill (Tithelands -67.5, -12, -109.5).
- The Great Hall shot fades in on a lit room (every other dip is in the dark).
- The last 13 m tilt down 7 degrees, from the road's fixed look to the player camera's.
- The enemies idle with the game's own idle life. They do not react to the camera.
- A skipped or finished cinematic is remembered even if the game is closed during it.

## Update 2026-12-07 (owner: B voice, rain, wait for the Hollow Templar)
- **The camera waits for the Hollow Templar.** The screen stays black with the camera parked on its first frame until he is spawned, awake, drawn and in clear view (no wall between) for 1.2 s in a row; the voice-over starts with the movement, not before. After 25 s it goes ahead without him (`HOLD_*` in `intro_cinematic.gd`). No frame may advance the clock by more than 0.05 s (`MAX_STEP`), so a hitch while the world builds cannot swallow the start. The route is built only after the player and their camera have stood still for 0.5 s (`_wait_player_settled`): built early, the last leg came out 9 s too long.
- **Rain** from the first frame with the ground already soaked (`wet_ground`), held against the random weather. Rain cannot fall underground (DayNight), so it shows from the Gate Yard on.
- **Voice-over: take B ("deep gravel")**, retimed to the 48 s route (`tools/narrate_intro.py`, 7 lines). Other takes are in `F:\ai\kokoro\`.
- Test: `... -- visual_intro hold --intro` (the camera waits, the Templar is in view, rain, voice, route length).
- Not merged with `claude/intro-loads-zones` (pins the zones it flies through, for the streaming open world); that branch's `_begin` will need to wait for the zones before the hold.
