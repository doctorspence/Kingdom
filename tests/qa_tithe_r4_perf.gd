extends Node
## QA (round 4), windowed perf probe, not pass/fail:
##   Godot --path . --resolution 1920x1080 --script res://tests/run.gd -- qa_tithe_r4_perf [spot] [time:0.30]
## Stands at a perf_zone spot (spawn_north default, or camp_hearth) by day, lets the zone settle 10 s, then measures
## (best of three 30-frame windows, each step measured on / off / on):
##   daylamps  the round-4 day window glow (the WindowLights lamps OverhaulLights lights by day; not under any overhaul
##             node, so a hide: list does not remove them)
##   fill      the round-4 day fill omni
##   r4nodes   OverhaulPerchCrows + OverhaulLife hidden
##   whole     every overhaul node hidden AND the day lamps off (the true no-overhaul view)

const OVERHAUL := ["OverhaulDressing", "OverhaulLights", "OverhaulFields", "OverhaulWalls", "OverhaulCottages", "OverhaulCrows", "OverhaulBushes", "OverhaulVerges", "OverhaulPerchCrows", "OverhaulLife", "OverhaulSounds"]
const SPOTS := {"spawn_north": [2.0, 128.0, 0.0], "camp_hearth": [24.0, 124.0, -90.0]}

var scene: Node3D
var lights: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var spot := "spawn_north"
	var tod := 0.30
	for a in OS.get_cmdline_user_args().slice(1):
		if SPOTS.has(String(a)):
			spot = String(a)
		elif String(a).begins_with("time:"):
			tod = float(String(a).substr(5))
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var dn := scene.get_node("DayNight")
	for i in 120:
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var s: Array = SPOTS[spot]
	player.global_position = Vector3(s[0], terrain.height_at(s[0], s[1]) + 0.2, s[1])
	player.velocity = Vector3.ZERO
	player.camera_rig.yaw = deg_to_rad(s[2])
	player.camera_rig.pitch = deg_to_rad(8.0)
	dn.call("set_time", tod)
	dn.set("rain_chance", 0.0)
	await get_tree().create_timer(10.0).timeout
	lights = scene.get_node("OverhaulLights")
	var day_lamps: Array = lights.get("_day_lamps")
	var lit := 0
	for l in day_lamps:
		if (l as Light3D).visible and (l as Light3D).light_energy > 0.01:
			lit += 1
	var all_wl := scene.get_node("DayNight/WindowLights").get_children().size()
	print("PROBE %s time %.2f: %d of %d WindowLights lamps lit by day (energy %.2f, volumetric fog energy %.2f, range %.1f)" % [spot, tod, lit, all_wl,
		(day_lamps[0] as Light3D).light_energy if day_lamps.size() > 0 else 0.0, (day_lamps[0] as Light3D).light_volumetric_fog_energy if day_lamps.size() > 0 else 0.0, (day_lamps[0] as OmniLight3D).omni_range if day_lamps.size() > 0 else 0.0])
	print("PROBE start: %.2f ms, %d draw calls" % [await _best_ms(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for rep in 2:
		await _step("daylamps", func(on: bool) -> void: _day_lamps(on))
		await _step("lampfog", func(on: bool) -> void:
			for l in lights.get("_day_lamps"):
				(l as Light3D).light_volumetric_fog_energy = 0.4 if on else 0.0)
		await _step("fill", func(on: bool) -> void: _fill(on))
		await _step("r4nodes", func(on: bool) -> void:
			for n in ["OverhaulPerchCrows", "OverhaulLife"]:
				(scene.get_node(n) as Node3D).visible = on)
		await _step("whole", func(on: bool) -> void:
			_day_lamps(on)
			for n in OVERHAUL:
				(scene.get_node(n) as Node3D).visible = on)
	get_tree().quit()


var _saved_lamps: Array = []
var _saved_fill: OmniLight3D


func _fill(on: bool) -> void:
	if not on:
		_saved_fill = lights.get("_fill")
		lights.set("_fill", null)
		_saved_fill.visible = false
	else:
		lights.set("_fill", _saved_fill)


func _day_lamps(on: bool) -> void:
	if not on:
		_saved_lamps = lights.get("_day_lamps").duplicate()
		lights.set("_day_lamps", [] as Array[OmniLight3D])
		for l in _saved_lamps:
			(l as Light3D).visible = false
			(l as Light3D).light_energy = 0.0
	else:
		var typed: Array[OmniLight3D] = []
		for l in _saved_lamps:
			typed.append(l)
		lights.set("_day_lamps", typed)


func _step(tag: String, toggle: Callable) -> void:
	var on1 := await _best_ms()
	var dc_on := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	toggle.call(false)
	for i in 10:
		await get_tree().process_frame
	var off := await _best_ms()
	var dc_off := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	toggle.call(true)
	for i in 10:
		await get_tree().process_frame
	var on2 := await _best_ms()
	var on := (on1 + on2) * 0.5
	print("PROBE %-9s with %5.2f ms, without %5.2f ms: costs %5.2f ms (%.1f%% FPS kept), draw calls %d vs %d" % [tag, on, off, on - off, 100.0 * off / on, dc_on, dc_off])


func _best_ms() -> float:
	var best := 1e9
	for w in 3:
		var t := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
		best = minf(best, (Time.get_ticks_usec() - t) / 30000.0)
	return best
