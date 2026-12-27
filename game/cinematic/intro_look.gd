extends RefCounted
## The opening cinematic's own look (docs/INTRO_CINEMATIC.md): applied every frame, just before the
## picture is drawn and after DayNight has set the frame's values, so the game's own look is never
## changed. Called by intro_cinematic.gd `_tune_look()`.
##
##   cin    the IntroCinematic node (its camera is cin._cam; cin.time is the cinematic clock)
##   dn     the world's DayNight (dn._env is its Environment, dn.sun its sun, DayNight.cave 0..1)
##   env    the Environment being drawn
##   shot   the name of the shot playing ("crypt", "sewers", "keep", "approach", "country")
##   out    0 underground .. 1 outdoors, already eased out over the last 3 s (back to the game's look)
##   mists  every FogMaterial of the world's mist banks (they reset their density every frame)
##
## Everything changed here is something DayNight rewrites every frame (environment numbers, sun,
## rain particles' amount and material colour), so nothing needs restoring, except the rain's
## distance fade, which is switched off again once `out` has eased back to 0 (the last frames).
## Shots are matched by NAME, never by time or place.

const Route := preload("res://game/cinematic/intro_route.gd")

## Outdoor grade per shot (blended in by `out`; 0 = the game's own look). Keys:
##   exposure   multiplier on tonemap exposure
##   contrast   added to adjustment contrast (the game's is ~1)
##   saturation multiplier on adjustment saturation
##   fog        multiplier on fog density and volumetric fog density
##   mist       multiplier on the mist banks
##   ambient    multiplier on ambient light energy
##   ambient_tint  colour the ambient light leans towards (cool rain daylight) and how far
##   fog_tint   colour the distance fades into (pale silver-blue so far silhouettes read in layers)
##   sun        multiplier on the sun's energy (a low cold light that rakes the walls and ground)
const OUTDOOR := {
	# Gate Yard, gate, drawbridge, barbican, siege camp: torches and braziers stay warm against it.
	"approach": {
		"exposure": 2.0, "contrast": 0.12, "saturation": 1.1, "fog": 0.28, "mist": 0.25,
		"ambient": 1.8, "ambient_tint": Color(0.5, 0.6, 0.76), "ambient_tint_amount": 0.55,
		"fog_tint": Color(0.5, 0.58, 0.68), "fog_tint_amount": 0.55, "sun": 1.5,
	},
	# The village and the Tithelands: wider, so a little more air in the distance, a touch warmer.
	"country": {
		"exposure": 2.1, "contrast": 0.12, "saturation": 1.18, "fog": 0.32, "mist": 0.3,
		"ambient": 1.9, "ambient_tint": Color(0.5, 0.6, 0.72), "ambient_tint_amount": 0.5,
		"fog_tint": Color(0.52, 0.6, 0.68), "fog_tint_amount": 0.5, "sun": 1.5,
	},
	# The Great Hall's open front is the first daylight: only a gentle version.
	"keep": {
		"exposure": 1.35, "contrast": 0.05, "saturation": 1.0, "fog": 0.6, "mist": 0.6,
		"ambient": 1.1, "ambient_tint": Color(0.5, 0.6, 0.76), "ambient_tint_amount": 0.2,
		"fog_tint": Color(0.5, 0.58, 0.68), "fog_tint_amount": 0.2, "sun": 1.2,
	},
}

## Underground grade per shot (blended in by 1 - out, fading away with the last 3 s): depth from
## the contrast of warm torches against green glow.
const UNDERGROUND := {
	"crypt": {"contrast": 0.1, "saturation": 1.12},
	"sewers": {"contrast": 0.1, "saturation": 1.1},
	"keep": {"contrast": 0.06, "saturation": 1.05},
}

## Rain: nothing may be nearer the lens than RAIN_NEAR (the long bright streaks), full strength
## by RAIN_FAR; and the streaks are thinner in the picture (alpha) than the game's own.
const RAIN_NEAR := 3.5
const RAIN_FAR := 9.0
const RAIN_ALPHA := 0.6


## The far-off castle bows out this many metres earlier: the thin fog shows the real one from further away.
const Skyline := preload("res://game/world/castle_skyline.gd")
const SKYLINE_BACK := 140.0


static func tune(cin: Node, dn: DayNight, env: Environment, shot: String, out: float, mists: Array[FogMaterial]) -> void:
	var look: float = cin.get(&"_look_blend") if cin.get(&"_look_blend") != null else 1.0
	Skyline.stand_back = SKYLINE_BACK * look
	dn.day_shade = 1.0 - look  # the grades below were made for the light before the shade was brightened
	var g: Dictionary = OUTDOOR.get(shot, {})
	if g.is_empty():
		# Unknown shot name: the plain thinner-fog, brighter look.
		g = {"exposure": Route.EXPOSURE_MULT, "fog": Route.FOG_MULT, "mist": Route.MIST_MULT}
	var o := clampf(out, 0.0, 1.0)

	# (The shares are of the full fog, so the zone's own clearer air is taken out again: see DayNight.air_fog.)
	env.fog_density *= lerpf(1.0, float(g.get("fog", 1.0)) / dn.air_fog, o)
	env.volumetric_fog_density *= lerpf(1.0, float(g.get("fog", 1.0)) / dn.air_haze, o)
	env.tonemap_exposure *= lerpf(1.0, g.get("exposure", 1.0), o)
	env.adjustment_contrast += g.get("contrast", 0.0) * o
	env.adjustment_saturation *= lerpf(1.0, g.get("saturation", 1.0), o)
	env.ambient_light_energy *= lerpf(1.0, g.get("ambient", 1.0), o)
	if g.has("ambient_tint"):
		env.ambient_light_color = env.ambient_light_color.lerp(g["ambient_tint"], g["ambient_tint_amount"] * o)
	if g.has("fog_tint"):
		env.fog_light_color = env.fog_light_color.lerp(g["fog_tint"], g["fog_tint_amount"] * o)
		env.volumetric_fog_albedo = env.volumetric_fog_albedo.lerp(g["fog_tint"], g["fog_tint_amount"] * 0.6 * o)
	if dn.sun and g.has("sun"):
		dn.sun.light_energy *= lerpf(1.0, g["sun"], o)

	# Underground: a little more contrast and colour so torch warmth and green glow separate.
	var u: Dictionary = UNDERGROUND.get(shot, {})
	var uw := (1.0 - o) * look
	env.adjustment_contrast += u.get("contrast", 0.0) * uw
	env.adjustment_saturation *= lerpf(1.0, u.get("saturation", 1.0), uw)

	var mist := lerpf(1.0, g.get("mist", Route.MIST_MULT), o)
	for m in mists:
		m.density *= mist
	GroundFog.share = mist

	_tune_rain(dn, o)


## Rain that reads as rain: fade the streaks out close to the lens and thin them overall.
static func _tune_rain(dn: DayNight, o: float) -> void:
	var mat := dn.get(&"_rain_mat") as StandardMaterial3D
	if mat == null:
		return
	if o < 0.01:
		# Game look: the game's own rain, as it was.
		if mat.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
		return
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	# Godot's reversed form (max < min): invisible up to `max`, fully opaque from `min`.
	mat.distance_fade_min_distance = lerpf(1.0, RAIN_FAR, o)
	mat.distance_fade_max_distance = lerpf(0.5, RAIN_NEAR, o)
	var c := mat.albedo_color
	c.a *= lerpf(1.0, RAIN_ALPHA, o)
	mat.albedo_color = c
