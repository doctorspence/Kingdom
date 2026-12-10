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

const Route := preload("res://game/cinematic/intro_route.gd")


static func tune(cin: Node, dn: DayNight, env: Environment, shot: String, out: float, mists: Array[FogMaterial]) -> void:
	var fog := lerpf(1.0, Route.FOG_MULT, out)
	env.fog_density *= fog
	env.volumetric_fog_density *= fog
	env.tonemap_exposure *= lerpf(1.0, Route.EXPOSURE_MULT, out)
	var mist := lerpf(1.0, Route.MIST_MULT, out)
	for m in mists:
		m.density *= mist
