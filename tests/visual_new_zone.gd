extends Node
## Pictures of the new zone maps (CASTLE_SWAMP_PLAN.md): views from the ground and from the
## air. Not a pass/fail check. Windowed. Saves user://shots/<zone>_*.png and prints FPS.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_new_zone highcrown
## Extra views after the zone: name,x,z,yaw,pitch,height  (height above the ground; > 6 = a free camera)
## "only" after the zone skips the built-in views.

const VIEWS := {
	"highcrown": [
		# Layout v3 (10% smaller than v2).
		["air_south", 0.0, 270.0, 0.0, -24.0, 110.0],
		["air_east", 243.0, 18.0, 90.0, -24.0, 100.0],
		["air_northwest", -189.0, -180.0, 225.0, -22.0, 100.0],
		["siege_lines", 54.0, 180.0, -20.0, 10.0, 1.6],
		["gate_approach", 0.0, 115.0, 0.0, 14.0, 1.6],
		["gate_yard", 7.0, 77.0, 0.0, 10.0, 1.6],
		["cliff_path", 145.0, 95.0, 0.0, 4.0, 1.6],
		["drill_court", 27.0, 45.0, -30.0, 10.0, 1.6],
		["wall_walk", -135.0, 45.0, 0.0, 4.0, 1.6, 35.6],
		["rule_walk", -90.0, -5.4, -90.0, 4.0, 1.6, 45.6],
		["inner_castle", 18.0, -12.6, 20.0, 14.0, 1.6],
		["great_hall", 0.0, -30.6, 0.0, 4.0, 1.6, 25.8],
		["chapel_stair", -59.4, -41.4, 0.0, -20.0, 1.6, 25.8],
		["crypt", -68.4, -18.0, 0.0, 0.0, 1.6, -4.2],
		["reliquary", 0.0, -61.0, 0.0, 4.0, 1.6, -4.2],
		["culverts", 146.0, 46.8, 90.0, 0.0, 1.6, 2.2],
		["rooftops", -110.0, 52.0, 120.0, -18.0, 1.6, 27.0],
		["barracks_stair", -112.0, 24.0, 20.0, -6.0, 1.6, 16.0],
	],
	"sallow_mire": [
		["air_south", 0.0, 260.0, 0.0, -28.0, 110.0],
		["air_west", -240.0, 0.0, 90.0, -26.0, 100.0],
	],
}

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args()
	var zone := String(args[1]) if args.size() > 1 else "highcrown"
	Net.world_scene = Net.ZONES[zone]
	var scene: Node = load(Net.ZONES[zone]).instantiate()
	# No enemies (they would fight the camera's player); "enemies" keeps them.
	if not "enemies" in args:
		scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	await _frames(90)
	var hud := scene.get_node_or_null(^"Hud")
	if hud:
		for c in hud.get_children():
			if c is CanvasItem:
				c.visible = false
		if hud is CanvasLayer:
			hud.visible = false
	# "nofog": clear air and daylight, to see the layout.
	if "nofog" in args:
		var dn := scene.get_node(^"DayNight")
		dn.set_process(false)
		var env: Environment = (scene.get_node(^"WorldEnvironment") as WorldEnvironment).environment
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
		var sun := scene.get_node(^"Sun") as DirectionalLight3D
		sun.light_energy = 1.4
		sun.rotation_degrees = Vector3(-50, 30, 0)
		scene.get_node(^"Mist").visible = false
	player = get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var views: Array = [] if "only" in args else (VIEWS.get(zone, []) as Array).duplicate()
	for a in args.slice(2):
		var b := String(a).split(",")
		if b.size() == 7:
			views.append([b[0], float(b[1]), float(b[2]), float(b[3]), float(b[4]), float(b[5]), float(b[6])])
		elif b.size() == 6:
			views.append([b[0], float(b[1]), float(b[2]), float(b[3]), float(b[4]), float(b[5])])
	var cam := Camera3D.new()
	cam.far = 1500.0
	scene.add_child(cam)
	for v: Array in views:
		var x: float = v[1]
		var z: float = v[2]
		var up: float = v[5]
		player.global_position = Vector3(x, terrain.height_at(x, z) + 0.2, z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		if v.size() > 6:
			# A fixed height (wall walks, interiors, underground): a free camera there.
			cam.global_position = Vector3(x, float(v[6]), z)
			cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(v[3]), 0)
			cam.make_current()
			player.global_position = Vector3(x, terrain.height_at(x, z) + 0.2, z)
		elif up > 6.0:
			cam.global_position = Vector3(x, terrain.height_at(x, z) + up, z)
			cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(v[3]), 0)
			cam.make_current()
		else:
			player.camera_rig.camera.make_current()
			player.camera_rig.yaw = deg_to_rad(v[3])
			player.camera_rig.pitch = deg_to_rad(v[4])
			player.camera_rig.global_position = player.global_position + Vector3.UP * up
		await _frames(45)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/%s_%s.png" % [zone, v[0]])
		print("FPS %s: %d (%d draw calls, %dk primitives)" % [v[0], Performance.get_monitor(Performance.TIME_FPS),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
