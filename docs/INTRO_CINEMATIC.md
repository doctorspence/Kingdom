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

## The route (about 65 seconds; each shot is joined to the next by a dip to black)
1. **Crypt (0-11 s):** the Reliquary in Highcrown's Forbidden Depths: the Lord Censor Aubrecht standing at his altar in green light; the camera backs out of the door and along the Processional, past two Knights on guard.
2. **Sewers (11-20 s):** the flooded Cistern (the drowned stand in it), the culverts, the long drain toward the gorge.
3. **Great Hall (20-27 s):** from the hall's north door with the boss at its middle, backing down the east aisle past the pillars, banners and long tables, and out of the south door toward the Rule Gate.
4. **Approach (27-57 s), one unbroken shot:** the Gate Yard, under the Great Gate (archers on the walls), over the drawbridge, through the barbican (Knights at the bridgehead), a steady rise over the siege lines (palisades, trench works, hedgehogs, tents, engines, the castle wall behind), down the road and through the White Knights' village (its north gate with the crossbowmen's towers, market, inn, forge, patrol).
5. **Tithelands (57-70 s):** over the open country past the barn and the road patrol, with the trees, pond and fog, then straight down the player's own line and onto the game's own camera (it faces the same way as the player, so it never turns). The 150 m of empty road between the village and here is cut (a dip to black), so the camera does not have to race.

The brief's order was crypt, sewers, keep, siege, outpost. On the map the Great Gate and drawbridge come *before* the siege camp when you travel south, and the village outpost after it, so the shots follow the map: no jumps. Every beat of the brief is in, except the skeletal Templar boss (see "Known limits"). The camera moves at 5-13 m/s: slow in the crypt and the hall, faster on the long straights (`tests/visual_intro.gd speeds` shows it per second).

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

## Voice-over and music (not made yet)
Put `intro_voiceover.ogg` (or .wav / .mp3) and `intro_music.ogg` in `assets/audio/cinematic/`: they play by themselves. If the voice-over is longer than the picture, the **whole route is slowed down to fit it**, so write the voice-over first and the timing follows. Subtitles: fill `SUBTITLES` in `intro_route.gd` as `[from s, to s, "text"]`. An optional title card: `TITLE`.

## Known limits
- The crypt's boss is the Lord Censor Aubrecht (Highcrown's real crypt boss). If a skeletal Templar boss is added to the crypt later, point the first key's `look` at it and move the first keys near it.
- The siege camp's fires and tents are mostly off to the sides of the road and thin in the fog; the pass shows the lines, not a crowd round a fire. A camera pass closer to a camp fire would help once the camp is dressed more.
- The brief asked for about 50-60 s; this is about 70 s. It is the length of the real route at a calm speed. To shorten it, cut keys (fewer, or shorter `seconds`) in `intro_route.gd`; the voice-over, when it exists, sets the length anyway.
- The enemies idle with the game's own idle life. They do not react to the camera.
- A skipped or finished cinematic is remembered even if the game is closed during it.

## Update 2026-12-07 (owner: B voice, rain, wait for the Hollow Templar)
- **The camera waits for the Hollow Templar.** The screen stays black with the camera parked on its first frame until he is spawned, awake, drawn and in clear view (no wall between) for 1.2 s in a row; the voice-over starts with the movement, not before. After 25 s it goes ahead without him (`HOLD_*` in `intro_cinematic.gd`). No frame may advance the clock by more than 0.05 s (`MAX_STEP`), so a hitch while the world builds cannot swallow the start. The route is built only after the player and their camera have stood still for 0.5 s (`_wait_player_settled`): built early, the last leg came out 9 s too long.
- **Rain** from the first frame with the ground already soaked (`wet_ground`), held against the random weather. Rain cannot fall underground (DayNight), so it shows from the Gate Yard on.
- **Voice-over: take B ("deep gravel")**, retimed to the 48 s route (`tools/narrate_intro.py`, 7 lines). Other takes are in `F:\ai\kokoro\`.
- Test: `... -- visual_intro hold --intro` (the camera waits, the Templar is in view, rain, voice, route length).
- Not merged with `claude/intro-loads-zones` (pins the zones it flies through, for the streaming open world); that branch's `_begin` will need to wait for the zones before the hold.
