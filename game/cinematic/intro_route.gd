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
const SUBTITLES := []

## One entry per shot. Between shots the picture dips to black.
##   zone      "highcrown", "tithelands" or "player" (keys are then metres from the player:
##             x to the right, y above the ground, z BEHIND the player's back)
##   pre       seconds of black at the start (the world is waking up behind it)
##   fade_in / fade_out   seconds
##   speed     metres per second, constant for the whole shot (the key times are worked out from the
##             distances, so the camera never slows down or speeds up between keys)
##   ease_end  metres before the end of the shot over which it slows down gradually, ease_to  the speed at the very end
##   ease_start  metres at the start over which it builds up from ease_from m/s to full speed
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
	var d := -6.0   # the Forbidden Depths' floor
	var s := -1.0   # the sewer's floor
	var k := 24.0   # the inner castle's floor
	var nan := NAN
	return [
		# --- 1. The crypt: the Hollow Templar stands motionless at the south end of the Crypt Hall; the camera
		# starts on him and backs away north, out of the hall's east door and along the corridor, green light behind it.
		{
			"name": "crypt", "zone": "highcrown", "speed": 8.0, "ease_start": 14.0, "ease_from": 0.8, "pre": 0.4, "fade_in": 0.5, "fade_out": 0.6,
			"keys": [
				[-68.4, d, -19.2, 0.0, {"look": Vector3(-68.4, -3.4, -15.5), "h": 1.3, "fov": 58.0, "lag": 22.0}],
				[-68.4, d, -23.0, 0.0, {"lag": 22.0}],
				[-67.6, d, -26.0, 0.0, {"lag": 20.0}],
				[-65.0, d, -27.0, 0.0, {"lag": 14.0}],
				[-60.0, d, -27.0, 0.0, {"lag": 10.0}],
				[-52.0, d, -27.0, 0.0],
			],
		},
		# --- 2. The sewers: the flooded Cistern, the culverts, the long drain toward the gorge.
		{
			"name": "sewers", "zone": "highcrown", "speed": 8.0, "pre": 0.2, "fade_in": 0.7, "fade_out": 0.6,
			"keys": [
				[80.3, s, 22.0, 0.0, {"look": Vector3(66.0, 0.2, 22.0), "h": 1.6, "fov": 66.0}],
				[85.0, s, 22.0, 0.0],
				[96.0, s, 22.0, 0.0],
				[104.0, s, 23.5, 0.0],
				[104.0, s, 32.0, 0.0, {"h": 2.1}],
				[104.0, s, 38.5, 0.0],
				[106.5, s, 44.0, 0.0],
				[113.0, s, 46.8, 0.0, {"h": 2.3}],
				[124.0, s, 46.8, 0.0, {"h": 2.4}],
				[136.0, s, 46.8, 0.0],
			],
		},
		# --- 3. The Great Hall: from its north door, down the east aisle (the pillars between the camera and the
		# boss at the middle), out of the south door and down the Rule Gate's ramp.
		{
			"name": "keep", "zone": "highcrown", "speed": 8.0, "pre": 0.2, "fade_in": 0.7, "fade_out": 0.6,
			"keys": [
				[10.0, k, -65.5, 0.0, {"look": Vector3(0.0, 25.7, -54.0), "h": 1.7, "fov": 66.0, "lag": 16.0}],
				[10.2, k, -60.0, 0.0],
				[10.2, k, -48.0, 0.0, {"h": 2.2}],
				[10.0, k, -37.0, 0.0, {"h": 2.2}],
				[4.5, k, -31.0, 0.0, {"h": 2.0}],
				[0.6, k, -26.8, 0.0],
				[0.0, k, -22.0, 0.0],
				[0.0, nan, -15.0, 0.0],
				[0.0, nan, -6.0, 0.0],
			],
		},
		# --- 4. From the Gate Yard to the village at 22 m/s, straight and level: under the Great Gate, over the
		# drawbridge, through the barbican, down the road through the siege camp, through the White Knights'
		# village (the Highcrown zone ends at z 229, the Tithelands begin).
		{
			"name": "approach", "zone": "highcrown", "speed": 22.0, "look_player": true, "look_down": 2.5,
			"pre": 0.2, "fade_in": 0.6, "fade_out": 0.6,
			"keys": [
				[0.0, nan, 58.5, 0.0, {"h": 1.9, "fov": 68.0}],
				[0.0, nan, 85.0, 0.0],
				[0.0, nan, 96.0, 0.0],
				[2.0, nan, 104.0, 0.0, {"h": 2.1}],
				[2.0, nan, 120.0, 0.0, {"h": 2.4}],
				[0.0, nan, 135.0, 0.0, {"h": 3.0}],
				[0.0, nan, 170.0, 0.0, {"h": 3.8}],
				[0.0, nan, 205.0, 0.0, {"h": 4.2}],
				[0.0, nan, 222.0, 0.0, {"h": 4.0}],
				# The village (the Tithelands, world metres).
				[0.0, nan, -180.0, 0.0, {"zone": "tithelands", "h": 3.4}],
				[0.0, nan, -150.0, 0.0, {"h": 3.2}],
				[0.0, nan, -118.0, 0.0, {"h": 3.4}],
				[0.0, nan, -108.0, 0.0, {"h": 3.4}],
			],
		},
		# --- 5. The Tithelands at 22 m/s: out of the fields, over the open country and straight down the player's
		# own line onto the game's camera (it faces the same way as the player, so it never turns).
		{
			"name": "country", "zone": "tithelands", "speed": 22.0, "ease_end": 70.0, "ease_to": 2.0, "look_player": true, "look_down": 2.5,
			"pre": 0.1, "fade_in": 0.6, "fade_out": 0.0,
			"keys": [
				[0.0, nan, -41.0, 0.0, {"h": 3.6, "fov": 68.0}],
				[0.0, nan, 6.0, 0.0, {"h": 3.7}],
				[0.0, nan, 24.0, 0.0, {"h": 3.6}],
				[0.0, 3.4, -96.0, 0.0, {"zone": "player"}],
				[0.0, 2.2, -10.0, 0.0],
				[0.0, 0.0, 0.0, 0.0, {"cam": true}],
			],
		},
	]
