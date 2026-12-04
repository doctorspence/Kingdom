extends Node
## Screenshots of the Tithelands overhaul spots (not pass/fail). Windowed.
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- visual_tithe_overhaul <label> [time:day,dusk,night] [only:spot,spot] [audit] [set:Node.prop=value]
## Extra spots: at:name,x,z,tx,tz (the player's third-person camera) or cam:name,x,z,tx,tz[,height] (a free camera at
## ground + height, default 1.6 m, looking at the target 0.5 m above ground: close-ups of props from gameplay height).
## Saves user://shots/tto_<label>_<spot>_<time>.png and prints the FPS, draw calls and primitives.
## "audit" also lists every dressing instance that fails the keep-out rules for buildings / ground.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const TIMES := {"day": 0.30, "dusk": 0.64, "night": 0.85}
const SPOTS := [
	["spawn_first", -2.8, 120.4, -2.8, 100.0],
	["spawn_back", 0.0, 108.0, 0.0, 132.0],
	["shrine", -2.0, 121.0, -9.0, 116.0],
	["green_oak", 6.0, 112.0, -12.0, 100.0],
	["alehouse", -12.0, 104.0, -24.0, 96.0],
	["smithy", 6.0, 104.0, 18.0, 98.0],
	["villageS", -8.0, 130.0, -20.0, 124.0],
	["road_north", 6.0, 92.0, 5.0, 50.0],
	["road_mid", 8.0, 58.0, 0.0, 30.0],
	["mill_lane", -20.0, 108.0, -46.0, 96.0],
	["farm_a", -30.0, 94.0, -50.0, 80.0],
	["hamlet", -58.0, 82.0, -72.0, 58.0],
	["camp_approach", 24.0, 120.0, 40.0, 128.0],
	["camp_close", 52.0, 122.0, 40.0, 128.0],
	["camp_raid", 40.0, 146.0, 40.0, 128.0],
	["raider_farm", 106.0, -70.0, 122.0, -84.0],
]

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args()
	# args[0] is the check name (tests/run.gd); the label follows it
	var label := String(args[1]) if args.size() > 1 else "shot"
	var times: Array = ["day"]
	var only: Array = []
	var audit := false
	var extra: Array = []
	var free_cam: Camera3D = null
	var hide_player := false
	var pitch_deg := 6.0
	var rain := false
	for a in args.slice(2):
		var s := String(a)
		if s.begins_with("time:"):
			times = Array(s.substr(5).split(","))
		elif s.begins_with("only:"):
			only = Array(s.substr(5).split(","))
		elif s == "audit":
			audit = true
		elif s.begins_with("pitch:"):
			pitch_deg = float(s.substr(6))
		elif s == "rain":
			rain = true
		elif s == "solo":
			hide_player = true
		elif s.begins_with("at:"):  # at:name,x,z,target_x,target_z
			var b := s.substr(3).split(",")
			if b.size() == 5:
				extra.append([b[0], float(b[1]), float(b[2]), float(b[3]), float(b[4])])
		elif s.begins_with("cam:"):  # cam:name,x,z,target_x,target_z[,height]
			var c := s.substr(4).split(",")
			if c.size() >= 5:
				extra.append([c[0], float(c[1]), float(c[2]), float(c[3]), float(c[4]), true, (float(c[5]) if c.size() > 5 else 1.6)])
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	for a in args:
		var s := String(a)
		if s.begins_with("set:"):
			var kv := s.substr(4).split("=")
			var np := kv[0].rsplit(".", true, 1)
			var target := scene.get_node_or_null(np[0])
			if target:
				target.set(np[1], str_to_var(kv[1]))
		elif s.begins_with("hide:"):
			for n in s.substr(5).split(","):
				var node := scene.get_node_or_null(n)
				if node:
					node.free()
	var dn := scene.get_node_or_null("DayNight")
	if dn:
		dn.set("rain_chance", 0.0)
	var t0 := Time.get_ticks_msec()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	await _frames(60)
	print("LOAD zone ready in %d ms" % (Time.get_ticks_msec() - t0))
	player = get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for n in ["Hud"]:
		var node := scene.get_node_or_null(n)
		if node:
			node.set("visible", false)
	var vig := scene.get_node_or_null("Vignette") as CanvasLayer
	if vig:
		vig.visible = false
	if audit:
		var dress := scene.get_node_or_null("OverhaulDressing")
		if dress:
			for line in KeepOut.audit(scene, terrain, dress):
				print("AUDIT ", line)
	if hide_player:
		for m in player.find_children("*", "VisualInstance3D", true, false):
			(m as VisualInstance3D).visible = false
	if audit:
		for b in KeepOut.context(scene, terrain).buildings:
			print("BUILDING centre (%.1f, %.1f) yaw %.0f half (%.1f, %.1f)" % [b[0].x, b[0].y, rad_to_deg(b[1]), b[2].x, b[2].y])
	var spots: Array = SPOTS.duplicate()
	if extra.size() > 0:
		spots = extra
		only = []
	for spot in spots:
		if only.size() > 0 and not (spot[0] in only):
			continue
		var x: float = spot[1]
		var z: float = spot[2]
		if spot.size() > 5:  # a free camera spot
			if free_cam == null:
				free_cam = Camera3D.new()
				free_cam.far = 400.0
				free_cam.fov = 70.0
				scene.add_child(free_cam)
			free_cam.global_position = Vector3(x, terrain.height_at(x, z) + float(spot[6]), z)
			free_cam.look_at(Vector3(float(spot[3]), terrain.height_at(float(spot[3]), float(spot[4])) + 0.5, float(spot[4])))
			free_cam.make_current()
			player.global_position = Vector3(x + 2.0, terrain.height_at(x, z) + 0.2, z)
			for m in player.find_children("*", "VisualInstance3D", true, false):
				(m as VisualInstance3D).visible = false
			await _frames(45)
			for tname in times:
				if dn:
					dn.call("set_time", float(TIMES.get(tname, 0.3)))
					DayNight.raining = false
					if rain:
						dn.set("wet_ground", 1.0)
						dn.set("rain_amount", 0.0)
				await _frames(45)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://shots/tto_%s_%s_%s.png" % [label, spot[0], tname])
				print("FPS %s %s: %d (%d draw calls, %dk primitives)" % [spot[0], tname, Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			continue
		player.global_position = Vector3(x, terrain.height_at(x, z) + 0.2, z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = atan2(-(float(spot[3]) - x), -(float(spot[4]) - z))
		player.camera_rig.pitch = deg_to_rad(pitch_deg)
		player.camera_rig.global_position = player.global_position + Vector3.UP * 1.55
		for tname in times:
			if dn:
				dn.call("set_time", float(TIMES.get(tname, 0.3)))
				DayNight.raining = false
				if rain:
					dn.set("wet_ground", 1.0)
					dn.set("rain_amount", 0.0)
			await _frames(45)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://shots/tto_%s_%s_%s.png" % [label, spot[0], tname])
			print("FPS %s %s: %d (%d draw calls, %dk primitives)" % [spot[0], tname, Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
