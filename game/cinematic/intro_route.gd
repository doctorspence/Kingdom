extends RefCounted
## The camera route and timing of the opening cinematic (docs/INTRO_CINEMATIC.md).
##
## The camera starts in Highcrown's crypt, in front of the Lord Censor, then travels BACKWARDS (it
## looks back at where it has been while it retreats): out through the Processional, across the
## Forbidden Depths' Experiment Hall, and (after a dip to black in the dark) down the flooded
## sewer; then (another dip) from the keep's guardroom through the Great Hall and out of the
## Rule Gate, and (a third dip, inside the gate's passage) from the Gate Yard out under the Great
## Gate, over the drawbridge, through the barbican, down the road through the siege camp, through
## the White Knights' village, across the Tithelands, and past the player's shoulder, where it
## lands exactly on the game's own camera. Every enemy it passes is the real one at its post.
##
## Everything you may want to change is here: the key positions, how long each leg takes, the
## time of day, the voice-over and its subtitles. Positions are in the zone's own metres (x east,
## z south, north is -z), like levels/highcrown/highcrown_layout.gd; the runner adds the zone's
## place in the open world.

## Time of day while it plays (DayNight.time, 0 = dawn .. 0.667 = dusk). The world's own clock is
## put back afterwards. Cold, flat morning light.
## The zones the route flies through: they are loaded (and kept) for the whole cinematic.
const ZONES := ["tithelands", "highcrown"]
const LOOK_TIME := 0.27
## Rain during the cinematic, and (RAIN_STAYS) it carries on raining as the game begins.
const RAIN := true
const RAIN_STAYS := true
## Outdoors the fog is this share of the game's own (1 = unchanged) and the exposure this much brighter.
const FOG_MULT := 0.3
const EXPOSURE_MULT := 1.35
## The drifting mist banks over the open country, as a share of the game's own.
const MIST_MULT := 0.3
## Letterbox bars: each bar's height as a share of the screen's height.
const BARS := 0.11
## Voice-over and music: put the files here and they play by themselves (any of .ogg .wav .mp3).
## If the voice is longer than the route, the whole route is slowed down to fit it.
const VOICE_FILES := ["intro_voiceover.ogg", "intro_voiceover.wav", "intro_voiceover.mp3"]
const MUSIC_FILES := ["intro_music.ogg", "intro_music.wav", "intro_music.mp3"]
const AUDIO_DIR := "res://assets/audio/cinematic/"
const MUSIC_DB := -6.0
const VOICE_DB := 0.0
## Optional title, shown over the last shot. Empty = none.
const TITLE := ""
## Subtitles: [from second, to second, text], seconds counted from the start of the cinematic.
## Empty until the voice-over is written.
const SUBTITLES := [
	[1.3, 5.3, "Beneath Highcrown, something is kept."],
	[7.9, 11.6, "Not all that lies below is dead."],
	[12.0, 16.7, "Above, the White Knights keep their vows in clean ivory."],
	[18.2, 20.2, "They call it order."],
	[23.2, 27.6, "Order has walls. Order has crossbows."],
	[38.7, 43.0, "You never knelt. No banner claims you."],
	[45.1, 48.6, "The road north is waiting."],
]

## One entry per shot. Between shots the picture dips to black.
##   zone      "highcrown", "tithelands" or "player" (keys are then metres from the player:
##             x to the right, y above the ground, z BEHIND the player's back)
##   pre       seconds of black at the start (the world is waking up behind it)
##   fade_in / fade_out   seconds
##   speed     metres per second, constant for the whole shot (the key times are worked out from the
##             distances, so the camera never slows down or speeds up between keys)
##   ease_end  metres before the end of the shot over which it slows down gradually, ease_to  the speed at the very end
##   ease_start  metres at the start over which it builds up from ease_from m/s to full speed
##   grade     the look (intro_look.gd) from this key on, when it is not the shot name
##   look_player  true: the camera looks the way the player faces (a little down) and never turns or tilts
##             (look_down: how far down, metres at 30 m; default 2)
##   keys      [x, y, z, (ignored when `speed` is set), options]
##             y is the FLOOR height (the camera is then `h` above it, default 1.7); NAN = the
##             ground under the camera at that spot, with `h` above it.
##   options   h: camera height above the floor, look: Vector3 aim point in the same zone,
##             lag: how many metres behind itself the camera looks (default 12) when there is no
##             look, fov: field of view in degrees, zone: another zone from this key on (the
##             keys' x, y, z are then in that zone's metres), cam: the player's own game
##             camera (the last key of the last shot: the cinematic ends exactly on it).
static func shots() -> Array:
	# The reshoot of 2026-12-10: the plan, its reasons and the pictures it was checked with are in
	# docs/cinematic/RESHOOT_PLAN.md (world-designer). Every key aims or moves on a straight line.
	var d := -6.0   # the Forbidden Depths' floor
	var s := -1.0   # the sewer's floor
	var k := 24.0   # the inner castle's floor
	var nan := NAN
	return [
		{
			"name": "crypt", "zone": "highcrown", "speed": 8.0, "ease_start": 16.0, "ease_from": 0.6, "pre": 0.4, "fade_in": 0.5, "fade_out": 0.6,
			"keys": [
				[-68.4, d, -19.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 1.7, "fov": 58.0}],
				[-68.4, d, -22.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 2.2}],
				[-68.4, d, -25.5, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 3.3}],   # over the Cleanser (-68.4, -26)
				[-68.4, d, -31.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 3.3}],   # between/over the two Drowned (z -30.2)
				[-68.4, d, -36.5, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 3.1}],
				[-68.4, d, -40.6, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 2.8}],   # the north door (3.2 wide)
				[-68.4, d, -46.0, 0.0, {"look": Vector3(-68.4, -4.1, -15.5), "h": 2.5}],   # in the dark Crypt Stair: fade out
			],
		},
		{
			"name": "sewers", "zone": "highcrown", "speed": 8.0, "pre": 0.2, "fade_in": 0.6, "fade_out": 0.6,
			"keys": [
				[114.0, s, 46.8, 0.0, {"look": Vector3(104.0, 0.4, 46.8), "h": 1.8, "fov": 66.0, "lag": 14.0}],
				[120.0, s, 46.8, 0.0, {"h": 2.3, "lag": 14.0}],
				[126.0, s, 46.8, 0.0, {"h": 2.5, "lag": 14.0}],    # over the two Bleachers (x 125.0 / 126.8)
				[131.0, s, 46.8, 0.0, {"h": 2.4, "lag": 14.0}],
				[138.0, s, 46.8, 0.0, {"h": 2.1, "lag": 14.0}],
				[144.5, -0.25, 46.8, 0.0, {"h": 1.9, "lag": 14.0}],  # the floor ramps up toward the mouth here: explicit floor, NOT nan (nan = the ground ABOVE the tunnel)
			],
		},
		{
			"name": "keep", "zone": "highcrown", "speed": 8.0, "pre": 0.2, "fade_in": 0.7, "fade_out": 0.6,
			"keys": [
				[0.0, k, -48.0, 0.0, {"look": Vector3(0.0, 25.8, -54.0), "h": 1.9, "fov": 64.0, "lag": 16.0}],   # Aldous at (0, -54)
				[0.0, k, -40.0, 0.0, {"h": 2.0, "lag": 16.0}],
				[0.0, k, -32.0, 0.0, {"h": 2.1, "lag": 16.0}],
				[0.0, k, -26.0, 0.0, {"h": 2.2, "lag": 16.0}],   # the south door (6 wide)
				[1.6, nan, -21.0, 0.0, {"h": 2.4, "look": Vector3(0.0, 25.8, -40.0)}],
				[2.4, nan, -15.0, 0.0, {"h": 2.5, "look": Vector3(0.5, 24.8, -34.0)}],   # 1.6 m beside the Inner Gate zealots (x ±0.8)
				[1.6, nan, -9.5, 0.0, {"h": 2.5, "look": Vector3(0.3, 23.0, -28.0)}],
				[0.8, nan, -5.0, 0.0, {"h": 2.4, "look": Vector3(0.2, 21.6, -24.0)}],    # inside the Rule Gate passage (x -3..3): fade out
			],
		},
		{
			"name": "road", "zone": "highcrown", "grade": "approach", "speed": 22.0, "ease_start": 24.0, "ease_from": 8.0,
			"ease_end": 85.0, "ease_to": 2.0, "look_player": true, "look_down": 4.0,
			"pre": 0.2, "fade_in": 0.6, "fade_out": 0.0,
			"keys": [
				# The Rule Gate passage (dark) and the Outer Bailey.
				[0.0, nan, -3.5, 0.0, {"h": 3.0, "fov": 68.0}],
				[0.0, nan, 1.0, 0.0, {"h": 4.0}],     # over the Rule Gate guards (zealots ±0.8, heads y 16.8; camera y 19.0)
				[0.0, nan, 6.0, 0.0, {"h": 4.2}],     # over the Bell-ringer (0, 6)
				[0.0, nan, 16.0, 0.0, {"h": 4.0}],    # between the two drill squads (W at x -14, E at x +15)
				[0.0, nan, 26.0, 0.0, {"h": 4.0}],
				[0.0, nan, 36.0, 0.0, {"h": 4.0}],    # over the ramp checkpoint (zealots ±0.8, crossbowman at z 30)
				[-0.3, nan, 44.0, 0.0, {"h": 3.8}],
				[-0.6, nan, 52.0, 0.0, {"h": 3.4}],   # (centred: 1 m off the jamb at x -2) down the yard ramp, through the Yard Gate (x -3..3; the opening's top is about y 12, camera y 10.4)
				# The Gate Yard: over and beside Odo Vane (0, 65), who idles and wanders a little.
				[-2.0, nan, 60.0, 0.0, {"h": 4.4}],
				[-2.0, nan, 68.0, 0.0, {"h": 4.6}],   # camera y 10.6, his head about 9
				[-1.4, nan, 76.0, 0.0, {"h": 3.2}],
				# Under the Great Gate (dark passage), over the drawbridge, through the barbican.
				[0.0, nan, 84.0, 0.0, {"h": 2.6}],
				[0.0, nan, 92.0, 0.0, {"h": 2.6}],
				[0.0, nan, 99.0, 0.0, {"h": 2.8}],
				[0.0, nan, 104.0, 0.0, {"h": 3.4}],   # over the Bridgehead's three zealots (heads y 7.8, camera y 9.4)
				[0.0, nan, 112.0, 0.0, {"h": 3.2}],   # the barbican gate: its opening is only about 4.4 m high
				# The siege lines.
				[0.0, nan, 124.0, 0.0, {"h": 3.4}],
				[0.0, nan, 135.0, 0.0, {"h": 3.6}],   # the palisade gap (x ±12.6, barricades at ±7.2); the trench patrol's crossbowman crosses here
				[0.0, nan, 145.0, 0.0, {"h": 3.8}],
				[0.0, nan, 154.0, 0.0, {"h": 4.0}],   # over the Checkpoint sergeant (0, 153); its crossbowman at (4, 160)
				[0.0, nan, 166.0, 0.0, {"h": 4.2}],
				[0.0, nan, 180.0, 0.0, {"h": 4.4}],
				[0.0, nan, 194.0, 0.0, {"h": 4.4}],
				[0.0, nan, 206.0, 0.0, {"h": 4.2}],   # from here the ground climbs 13 m to the zone edge: the camp drops away below
				[0.0, nan, 214.0, 0.0, {"h": 4.0}],
				[0.0, nan, 222.0, 0.0, {"h": 4.0}],
				# The Tithelands (world metres): the outpost's north gate (Highcrown z 229 = Tithelands z -183).
				[0.0, nan, -183.0, 0.0, {"zone": "tithelands", "h": 3.4, "grade": "country"}],
				[0.0, nan, -174.0, 0.0, {"h": 3.4}],  # under the gate's beam, over the gate zealots (heads y 27.2, camera y 28.8)
				[0.0, nan, -164.0, 0.0, {"h": 4.0}],
				[0.0, nan, -150.0, 0.0, {"h": 4.0}],  # market (W) and inn (E), a Knight pair at each
				[0.0, nan, -136.0, 0.0, {"h": 4.0}],
				[0.0, nan, -124.0, 0.0, {"h": 4.0}],  # Knight's Gap: the defile between the two hills
				[0.0, nan, -112.0, 0.0, {"h": 4.0}],  # over the outpost patrol (three zealots, z -116)
				[0.0, nan, -100.0, 0.0, {"h": 4.0}],
				[1.5, nan, -86.0, 0.0, {"h": 4.5}],
				[4.5, nan, -72.0, 0.0, {"h": 8.0}],   # held high off the plateau edge (ground drops 5.5 m at z -86): the edge stays below the eye line
				[5.5, nan, -58.0, 0.0, {"h": 5.0}],   # the tithe barn on the right; craning down into the valley (drifting 5 m east of the roadside tree whose canopy spans the road at z -60; the look stays fixed, so no swing)
				[4.5, nan, -44.0, 0.0, {"h": 4.2}],
				[2.0, nan, -30.0, 0.0, {"h": 4.0}],
				[0.0, nan, -18.0, 0.0, {"h": 3.8}],
				[0.0, nan, -9.0, 0.0, {"h": 3.6}],
				[0.0, nan, -4.0, 0.0, {"h": 4.5}],    # over the Knights' road patrol on the broken bridge (heads y 7.9, camera y 10.2)
				[0.0, nan, 2.0, 0.0, {"h": 5.4}],     # over the river (ground 4.45): camera y 9.85
				[0.0, nan, 8.0, 0.0, {"h": 4.0}],
				[0.0, nan, 15.0, 0.0, {"h": 3.8}],
				[0.0, nan, 24.0, 0.0, {"h": 4.0}],
				[0.0, nan, 34.0, 0.0, {"h": 4.4}],
				[0.0, nan, 44.0, 0.0, {"h": 4.8}],
				[0.0, nan, 56.0, 0.0, {"h": 5.0}],
				[0.0, nan, 66.0, 0.0, {"h": 5.0}],    # over the bush at x 0..3, z 62-70 (the 42 s problem)
				[0.0, nan, 76.0, 0.0, {"h": 4.8}],
				# The last stretch, relative to the player (x to the right, y over the ground, z behind the back).
				# The player stands at about world (-2.8, 120.4), so x 2.8 here is world x 0.
				[2.8, 4.0, -34.0, 0.0, {"zone": "player"}],   # world (0, 86.4): 7 m clear of the west framing dead tree (-7, 86)
				[1.4, 3.4, -22.0, 0.0],                        # world (-1.4, 98.4): between the dead trees, under the great oak's edge
				[0.0, 3.2, -10.0, 0.0],                        # passes about 1 m over the player's head
				[0.0, 0.0, 0.0, 0.0, {"cam": true}],
			],
		},
	]
