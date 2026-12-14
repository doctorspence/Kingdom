extends Node
## Automated check of the weather (DayNight): the five states, the one-step changes,
## the time shares, easing, the dry overcast look, no rain underground, save and load.
##   ... --headless --script res://tests/run.gd -- weather_check

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _step(dn: DayNight, seconds: float) -> void:
	# Drive the weather by hand (no waiting): 0.5 s steps.
	var n := int(seconds / 0.5)
	var t0 := dn.time
	for i in n:
		dn.time = t0  # hold the clock still, so only the weather changes
		dn.set("_weather_timer", 1.0e9)  # the host's own timer must not change the state mid-test
		dn._process(0.5)


func _run() -> void:
	# --- The chain of states (pure numbers, no scene) ----------------------------------
	var rng := RandomNumberGenerator.new()
	rng.seed = 1213
	var state := DayNight.WEATHER_OVERCAST
	var seen := {}
	var time_in := [0.0, 0.0, 0.0, 0.0, 0.0]
	var only_neighbours := true
	var holds_ok := true
	var break_longest := 0.0
	var wm := Vector2(4.0, 9.0)
	for i in 200000:
		var hold := DayNight.hold_seconds(state, rng.randf(), wm)
		time_in[state] += hold
		seen[state] = true
		if state == DayNight.WEATHER_BREAK:
			break_longest = maxf(break_longest, hold)
			holds_ok = holds_ok and hold >= 89.9 and hold <= 180.1
		else:
			holds_ok = holds_ok and hold >= 239.9 and hold <= 540.1
		var nxt := DayNight.next_state(state, rng.randf())
		only_neighbours = only_neighbours and absi(nxt - state) == 1
		state = nxt
	var total := 0.0
	for t: float in time_in:
		total += t
	var share: Array[float] = []
	for t: float in time_in:
		share.append(t / total * 100.0)
	print("shares (break, overcast, drizzle, rain, storm): %.1f %.1f %.1f %.1f %.1f %%" % [share[0], share[1], share[2], share[3], share[4]])
	_check("every state is reached (%d of 5)" % seen.size(), seen.size() == 5)
	_check("the weather only steps to a neighbouring state", only_neighbours)
	_check("holds: 4-9 minutes, the break 1.5-3", holds_ok)
	_check("time shares near the targets (8 / 30 / 25 / 25 / 12 %)",
			absf(share[0] - 8.0) < 3.0 and absf(share[1] - 30.0) < 4.0 and absf(share[2] - 25.0) < 4.0 and absf(share[3] - 25.0) < 4.0 and absf(share[4] - 12.0) < 3.0)
	_check("mostly dark and wet: drizzle, rain and storm are over half the time", share[2] + share[3] + share[4] > 55.0)
	_check("break is rare and brief (under 10 %%, never over 3 minutes)", share[0] < 10.0 and break_longest <= 180.1)
	_check("never straight from the break to the storm", DayNight.next_state(DayNight.WEATHER_BREAK, 0.0) == DayNight.WEATHER_OVERCAST and DayNight.next_state(DayNight.WEATHER_STORM, 0.0) == DayNight.WEATHER_RAIN)
	_check("rain_chance 0 keeps it dry", DayNight.next_state(DayNight.WEATHER_OVERCAST, 0.0, false) == DayNight.WEATHER_OVERCAST)

	# --- In the Tithelands ---------------------------------------------------------------
	var zone: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(zone)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dn := zone.get_node("DayNight") as DayNight
	var sun := zone.get_node("Sun") as DirectionalLight3D
	var env: Environment = (zone.get_node("WorldEnvironment") as WorldEnvironment).environment
	var rain := dn.get_node("Rain") as GPUParticles3D
	dn.set_process(false)  # driven by hand below
	_check("a new world starts overcast and dry", dn.weather == DayNight.WEATHER_OVERCAST and not DayNight.raining and dn.rain_amount == 0.0)
	dn.set_time(0.3)
	_step(dn, 4.0)
	var day: Dictionary = dn.get("_day")
	_check("settled overcast is the old dry look: sun, fog, sky",
			is_equal_approx(sun.light_energy, float(day.sun_energy)) and is_equal_approx(env.fog_density, float(day.fog_density))
			and (dn.get("_sky").sky_top_color as Color).is_equal_approx(day.sky_top) and not rain.emitting)
	var dry := {"sun": sun.light_energy, "ambient": env.ambient_light_energy, "fog": env.fog_density, "vol": env.volumetric_fog_density,
			"exposure": env.tonemap_exposure, "sky": (dn.get("_sky").sky_horizon_color as Color)}

	# Each state settles to its look; wet ones darker, the storm darkest, the break a modest step lighter.
	var looks := {}
	for s in 5:
		dn.set_weather(s)
		_step(dn, 120.0)
		looks[s] = {"sun": sun.light_energy, "fog": env.fog_density, "rain": dn.rain_amount, "storm": dn.storm, "ratio": rain.amount_ratio,
				"emitting": rain.emitting, "sky": (dn.get("_sky").sky_horizon_color as Color).get_luminance(), "vol": env.volumetric_fog_density}
		print("%s: sun %.3f fog %.4f vol %.4f rain %.2f storm %.2f streaks %.2f sky %.3f" % [dn.weather_name(), looks[s].sun, looks[s].fog, looks[s].vol, looks[s].rain, looks[s].storm, looks[s].ratio, looks[s].sky])
	_check("rain amount per state: 0, 0, drizzle half, rain full, storm full", looks[0].rain == 0.0 and looks[1].rain == 0.0 and is_equal_approx(looks[2].rain, 0.5) and looks[3].rain == 1.0 and looks[4].rain == 1.0)
	_check("drizzle uses fewer streaks than rain; no streaks when dry", looks[2].ratio < looks[3].ratio and not looks[1].emitting and looks[3].emitting)
	_check("darker and thicker as it gets wetter: overcast > drizzle > rain > storm (sun)", looks[1].sun > looks[2].sun and looks[2].sun > looks[3].sun and looks[3].sun > looks[4].sun)
	_check("fog thickens: overcast < drizzle < rain < storm", looks[1].fog < looks[2].fog and looks[2].fog < looks[3].fog and looks[3].fog < looks[4].fog)
	_check("the sky is darkest in the storm", looks[4].sky < looks[3].sky and looks[3].sky < looks[1].sky)
	_check("the break is lighter than overcast, but a modest step (sun under +30 %%, fog down)", looks[0].sun > looks[1].sun and looks[0].sun < looks[1].sun * 1.3 and looks[0].fog < looks[1].fog)
	dn.set_weather(DayNight.WEATHER_OVERCAST)
	_step(dn, 120.0)
	_check("back to overcast: exactly the old dry look again", is_equal_approx(sun.light_energy, dry.sun) and is_equal_approx(env.fog_density, dry.fog)
			and is_equal_approx(env.volumetric_fog_density, dry.vol) and is_equal_approx(env.ambient_light_energy, dry.ambient) and is_equal_approx(env.tonemap_exposure, dry.exposure)
			and (dn.get("_sky").sky_horizon_color as Color).is_equal_approx(dry.sky))

	# --- Gradual: no jumps ------------------------------------------------------------------
	dn.set_weather(DayNight.WEATHER_STORM)
	var worst_sun := 0.0
	var worst_fog := 0.0
	var worst_rain := 0.0
	var prev_sun := sun.light_energy
	var prev_fog := env.fog_density
	var prev_rain := dn.rain_amount
	var first_step_rain := -1.0
	for i in 240:  # two minutes in 0.5 s steps
		dn.set("_weather_timer", 1.0e9)
		dn.time = 0.3
		dn._process(0.5)
		if first_step_rain < 0.0:
			first_step_rain = dn.rain_amount
		worst_sun = maxf(worst_sun, absf(sun.light_energy - prev_sun))
		worst_fog = maxf(worst_fog, absf(env.fog_density - prev_fog))
		worst_rain = maxf(worst_rain, absf(dn.rain_amount - prev_rain))
		prev_sun = sun.light_energy
		prev_fog = env.fog_density
		prev_rain = dn.rain_amount
	print("largest step in half a second: sun %.4f fog %.5f rain %.3f" % [worst_sun, worst_fog, worst_rain])
	_check("values ease: no jumps (rain under 0.03 per half second, i.e. 20 s or slower)", worst_rain < 0.03 and worst_sun < 0.02 and worst_fog < 0.001)

	# --- No rain underground or indoors ------------------------------------------------------
	dn.set_weather(DayNight.WEATHER_STORM)
	_step(dn, 60.0)
	_check("storm on the surface: rain falls", rain.emitting and rain.amount_ratio > 0.9)
	var cam := get_viewport().get_camera_3d()
	DayNight.indoor_boxes.append([AABB(cam.global_position - Vector3.ONE * 6.0, Vector3.ONE * 12.0), 1.0])
	_step(dn, 4.0)
	_check("in a cave: no rain, no storm fog (cave %.2f)" % DayNight.cave, DayNight.cave > 0.99 and not rain.emitting and rain.amount_ratio < 0.01)
	var cave_fog := env.fog_density
	dn.set_weather(DayNight.WEATHER_OVERCAST)
	_step(dn, 120.0)
	_check("a cave looks the same in a storm and when dry", is_equal_approx(cave_fog, env.fog_density))
	DayNight.indoor_boxes.clear()
	_step(dn, 4.0)

	# --- Scripts that set the old variables --------------------------------------------------
	dn.set_rain(true)
	_check("set_rain(true) is rain", dn.weather == DayNight.WEATHER_RAIN and DayNight.raining)
	_step(dn, 30.0)
	_check("rain falls after set_rain(true)", dn.rain_amount > 0.99 and rain.emitting)
	DayNight.raining = false
	dn.rain_amount = 0.0
	dn.set("wet_ground", 0.0)
	_step(dn, 6.0)
	_check("raining = false, rain_amount = 0 stays a dry overcast picture", dn.weather == DayNight.WEATHER_OVERCAST and dn.rain_amount == 0.0 and not rain.emitting)
	DayNight.raining = true
	_step(dn, 1.0)
	_check("raining = true makes it rain", dn.weather == DayNight.WEATHER_RAIN)
	dn.set_rain(false)
	_check("set_rain(false) is overcast", dn.weather == DayNight.WEATHER_OVERCAST and not DayNight.raining)

	# --- Network sync and saves --------------------------------------------------------------
	dn._net_sync(0.4, DayNight.WEATHER_STORM)
	_check("a client following the host gets the state", dn.weather == DayNight.WEATHER_STORM and DayNight.raining and is_equal_approx(dn.time, 0.4))
	dn._net_sync(0.4, DayNight.WEATHER_BREAK)
	_check("...and the break (dry)", dn.weather == DayNight.WEATHER_BREAK and not DayNight.raining)
	dn.set_weather(DayNight.WEATHER_DRIZZLE)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(dn.to_dict()))
	dn.set_weather(DayNight.WEATHER_OVERCAST)
	dn.load_dict(saved)
	_check("save and load keeps the weather", dn.weather == DayNight.WEATHER_DRIZZLE and DayNight.raining and is_equal_approx(dn.rain_amount, 0.5))
	dn.load_dict({"time": 0.2, "raining": true})
	_check("an old save with only raining: true is rain", dn.weather == DayNight.WEATHER_RAIN and DayNight.raining and dn.rain_amount == 1.0)
	dn.load_dict({"time": 0.2, "raining": false})
	_check("an old save with raining: false is overcast", dn.weather == DayNight.WEATHER_OVERCAST and not DayNight.raining and dn.rain_amount == 0.0)
	dn.load_dict({"time": 0.2})
	_check("a save with nothing is overcast", dn.weather == DayNight.WEATHER_OVERCAST)

	print("WEATHER_CHECK %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
