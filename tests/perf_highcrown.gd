extends Node
## Frame rate at 12 fixed Highcrown views, WITH the zone's enemies (they wake as the player arrives), through the
## player's own camera. Not pass/fail. Windowed (needs a GPU), v-sync off:
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- perf_highcrown [only:great_hall] [noenemies]
## Prints best-of-four 30-frame windows, the average, draw calls, primitives, and the enemies within 60 m by state.

const VIEWS := [
	# name, x, y, z, yaw (0 = north, +90 = west), pitch
	["siege_lines", 54.0, 6.0, 180.0, -20.0, 10.0],
	["gate_approach", 0.0, 6.0, 115.0, 0.0, 14.0],
	["gate_yard", 7.0, 6.0, 77.0, 0.0, 10.0],
	["drill_court", 27.0, 12.0, 45.0, -30.0, 10.0],
	["rule_walk", -90.0, 44.0, -5.4, -90.0, 4.0],
	["inner_castle", 18.0, 24.0, -12.6, 20.0, 14.0],
	["scarp_ledges", -108.0, 15.0, -44.0, 0.0, 6.0],
	["cistern", 80.0, -1.0, 27.0, 0.0, 4.0],
	["gaol", 56.0, -6.0, -12.0, 90.0, 4.0],
	["reliquary", 0.0, -6.0, -61.0, 0.0, 4.0],
	["throne_hall", 0.0, 57.0, -78.0, 0.0, 6.0],
	["great_hall", 0.0, 24.0, -30.6, 0.0, 4.0],
]

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Net.world_scene = Net.ZONES["highcrown"]
	var scene: Node = load(Net.ZONES["highcrown"]).instantiate()
	if "noenemies" in args:
		scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for i in 120:
		await get_tree().process_frame
	player = get_tree().get_first_node_in_group(&"player") as Player
	var hud := scene.get_node_or_null(^"Hud")
	if hud is CanvasLayer:
		hud.visible = false
	var only := ""
	for a in args:
		if String(a).begins_with("only:"):
			only = String(a).substr(5)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for v: Array in VIEWS:
		if only != "" and v[0] != only:
			continue
		player.global_position = Vector3(v[1], float(v[2]) + 0.15, v[3])
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(v[4])
		player.camera_rig.pitch = deg_to_rad(v[5])
		player.camera_rig.global_position = player.global_position + Vector3.UP * 1.55
		for i in 150:
			await get_tree().process_frame
		var best := 1e9
		var all := 0.0
		var gpu := 1e9
		for w in 4:
			var t := Time.get_ticks_usec()
			var g := 0.0
			for i in 30:
				await get_tree().process_frame
				g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			var wms := (Time.get_ticks_usec() - t) / 30000.0
			all += wms / 4.0
			best = minf(best, wms)
			gpu = minf(gpu, g / 30.0)
		var states := {}
		var near := 0
		for e in get_tree().get_nodes_in_group(&"enemies"):
			if (e as Node3D).global_position.distance_to(player.global_position) <= 60.0:
				near += 1
				var st := str(e.get("state"))
				states[st] = int(states.get(st, 0)) + 1
		print("PERF %-14s %6.1f FPS best (%5.1f ms, avg %5.1f ms)  gpu %4.1f ms  %4d draws %5dk prims  y=%.1f  enemies<=60m: %d %s" % [
			v[0], 1000.0 / best, best, all, gpu,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000,
			player.global_position.y, near, str(states)])
	get_tree().quit()
