extends Node
## Pictures of the Watcher in the starting zone: far off on a hill, and near. Not a pass/fail check.
## Run windowed: Godot_console.exe --path . --resolution 1600x900 --script res://tests/run.gd -- visual_watcher_ridge <time 0..1> [x,z of the watching camera ...]
## Pictures: user://shots/ridge_<time>_<n>_<far|glass|near|face>.png

var terrain: ZoneTerrain
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args().slice(1)
	var tod := float(args[0]) if args.size() > 0 else 0.4
	var from: Array[Vector2] = []
	for a in args.slice(1):
		var p := String(a).split(",")
		from.append(Vector2(float(p[0]), float(p[1])))
	var zone: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	var dn := zone.get_node_or_null("DayNight")
	if dn:
		dn.set("rain_chance", 0.0)
	get_tree().root.add_child(zone)
	await _frames(60)
	terrain = zone.get_node("Terrain")
	var hud := zone.get_node_or_null("Hud")
	if hud:
		hud.set("visible", false)
	if dn:
		dn.call("set_time", tod)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	player.set_physics_process(false)
	for m in player.find_children("*", "VisualInstance3D", true, false):
		(m as VisualInstance3D).visible = false
	var him: WatcherModel = WatcherModel.new()
	him.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	zone.add_child(him)
	him.play(&"Idle", 0.0)
	cam = Camera3D.new()
	cam.far = 600.0
	zone.add_child(cam)
	cam.make_current()
	for n in from.size():
		var eye := Vector3(from[n].x, terrain.height_at(from[n].x, from[n].y) + 1.7, from[n].y)
		# the open skyline: the place 32-44 m off (as watcher.gd) that stands highest in view, with nothing in the way
		var best := -9.0
		var spot := Vector3.ZERO
		for a in 120:
			for d in [32.0, 36.0, 40.0, 44.0]:
				var x: float = eye.x + sin(a * TAU / 120.0) * d
				var z: float = eye.z + cos(a * TAU / 120.0) * d
				if absf(x) > 170.0 or absf(z) > 170.0:
					continue
				var p := Vector3(x, terrain.height_at(x, z), z)
				var up: float = (p.y - eye.y) / d
				if up > best:
					var ray := PhysicsRayQueryParameters3D.create(eye, p + Vector3.UP * 1.2)
					ray.exclude = [player.get_rid()]
					if get_viewport().world_3d.direct_space_state.intersect_ray(ray).is_empty():
						best = up
						spot = p
		if best < -8.0:
			print("no open skyline from ", from[n])
			continue
		player.global_position = eye + Vector3(0, -1.6, 0)
		him.global_position = spot
		var to_eye := eye - spot
		him.rotation.y = atan2(to_eye.x, to_eye.z)
		var tag := "%s_%d" % [str(tod).replace(".", ""), n]
		print("%s stands at %s, %.0f m away" % [tag, spot, to_eye.length()])
		var side := Vector3(to_eye.z, 0, -to_eye.x).normalized()
		await _shot(eye, spot + Vector3.UP * 0.5 + side * 4.0, 45.0, "ridge_%s_far" % tag, 70)
		await _shot(eye, spot + Vector3.UP * 1.1, 6.0, "ridge_%s_glass" % tag, 10)
		var f := him.global_basis.z
		var r := him.global_basis.x
		var near := spot + f * 3.3 + r * 1.3
		near.y = maxf(terrain.height_at(near.x, near.z) + 0.5, spot.y + 1.0)
		await _shot(near, spot + Vector3.UP * 1.02, 42.0, "ridge_%s_near" % tag, 50)
		var face := spot + f * 1.25 + r * 0.45 + Vector3.UP * 1.52
		await _shot(face, spot + f * 0.1 + Vector3.UP * 1.60, 34.0, "ridge_%s_face" % tag, 20)
	get_tree().quit()


func _shot(eye: Vector3, at: Vector3, fov: float, called: String, wait: int) -> void:
	cam.fov = fov
	cam.look_at_from_position(eye, at)
	await _frames(wait)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % called)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
