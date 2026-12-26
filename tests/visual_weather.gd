extends Node
## Screenshots of every weather state, by day and by night, at two Tithelands spots, plus
## a storm inside the Gullet (no rain falls underground). Not pass/fail. Windowed:
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- visual_weather [only:break,rain] [spot:bridge]
## Saves docs/tithelands_overhaul/shots/round7_weather_<state>_<day|night>_<spot>.png
## and round7_weather_storm_gullet.png

const OUT := "res://docs/tithelands_overhaul/shots/"
const TIMES := {"day": 0.30, "night": 0.85}
## name, camera x, z, look-at x, z
const SPOTS := [
	["bridge", 8.0, 9.0, -16.0, 3.0],
	["village", -2.8, 120.4, -2.8, 100.0],
]

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var args := OS.get_cmdline_user_args()
	var only_states: Array = []
	var only_spots: Array = []
	var gullet := true
	for a in args.slice(1):
		var s := String(a)
		if s.begins_with("only:"):
			only_states = Array(s.substr(5).split(","))
		elif s.begins_with("spot:"):
			only_spots = Array(s.substr(5).split(","))
		elif s == "nogullet":
			gullet = false
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(60)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var dn := scene.get_node("DayNight") as DayNight
	for n in ["Hud"]:
		var node := scene.get_node_or_null(n)
		if node:
			node.set("visible", false)
	var vig := scene.get_node_or_null("Vignette") as CanvasLayer
	if vig:
		vig.visible = false
	for m in player.find_children("*", "VisualInstance3D", true, false):
		(m as VisualInstance3D).visible = false
	for spot in SPOTS:
		if only_spots.size() > 0 and not (spot[0] in only_spots):
			continue
		var cam := Camera3D.new()
		cam.far = 400.0
		cam.fov = 70.0
		scene.add_child(cam)
		var x: float = spot[1]
		var z: float = spot[2]
		cam.global_position = Vector3(x, terrain.height_at(x, z) + 1.7, z)
		cam.look_at(Vector3(spot[3], terrain.height_at(spot[3], spot[4]) + 1.5, spot[4]))
		cam.make_current()
		player.global_position = Vector3(x + 2.0, terrain.height_at(x, z) + 0.2, z)
		for s in DayNight.WEATHER_NAMES.size():
			var sname: String = DayNight.WEATHER_NAMES[s]
			if only_states.size() > 0 and not (sname in only_states):
				continue
			for tname in TIMES:
				dn.call("set_time", float(TIMES[tname]))
				await _settle(dn, s)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT) + "round7_weather_%s_%s_%s.png" % [sname, tname, spot[0]])
				print("shot %s %s %s: FPS %d" % [sname, tname, spot[0], Performance.get_monitor(Performance.TIME_FPS)])
		cam.queue_free()
	if gullet:
		# A storm above ground, then the player inside the Gullet: nothing falls there.
		var g: Node3D = scene.get_node("Gullet")
		var cam2 := Camera3D.new()
		scene.add_child(cam2)
		cam2.make_current()
		cam2.queue_free()
		for m in player.find_children("*", "VisualInstance3D", true, false):
			(m as VisualInstance3D).visible = true
		dn.call("set_time", float(TIMES.day))
		await _settle(dn, DayNight.WEATHER_STORM)
		player.global_position = g.global_position + Vector3(-10, 0.3, -4)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(-90.0)
		await _frames(150)
		var rain := dn.get_node("Rain") as GPUParticles3D
		print("gullet: cave %.2f, rain emitting %s, streak ratio %.2f, weather %s" % [DayNight.cave, rain.emitting, rain.amount_ratio, dn.weather_name()])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT) + "round7_weather_storm_gullet.png")
	get_tree().quit()


## Put the weather in a state and let it be fully settled (no waiting for the fades).
func _settle(dn: DayNight, state: int) -> void:
	dn.set_weather(state)
	dn.set("_weather_timer", 1.0e9)
	dn.rain_amount = float(DayNight.WEATHER_RAIN_AMOUNT[state])
	dn.storm = 1.0 if state == DayNight.WEATHER_STORM else 0.0
	dn.thin_cloud = 1.0 if state == DayNight.WEATHER_BREAK else 0.0
	dn.set("wet_ground", 1.0 if DayNight.is_wet(state) else 0.0)
	for i in 50:
		dn.set("_weather_timer", 1.0e9)
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
