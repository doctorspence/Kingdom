extends SceneTree
## Walks the witch-hunter zone to find places you would get stuck.
## 1) A player-sized capsule follows every road, path and trail in both directions.
## 2) With a window: the real player spawns, runs forward and is photographed.
## Run:  godot --headless --path . -s tests/walk_witch_hunter.gd
##       godot --path . -s tests/walk_witch_hunter.gd -- <screenshot folder>

const SPEED := 4.5

var layout: Dictionary


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 60:
		await physics_frame
	if args.is_empty():
		await _walk_roads(scene)
	else:
		await _real_player(args[0])
	scene.queue_free()
	await process_frame
	quit()


func _walk_roads(scene: Node3D) -> void:
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://levels/witch_hunter/source/layout.json"))
	var player: Node = get_first_node_in_group(&"local_player")
	if player:
		player.queue_free()
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 100
	var body := CharacterBody3D.new()
	body.floor_snap_length = 0.5
	body.floor_max_angle = deg_to_rad(46.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	scene.add_child(body)

	var problems := 0
	for n in layout.roads.size():
		for direction in ["out", "back"]:
			var road: Dictionary = layout.roads[n]
			var points: Array = road.points.duplicate()
			if direction == "back":
				points.reverse()
			problems += await _follow(body, points, "road %d %s %s" % [n, road.kind, direction])
	print("walk check: %d roads, %d stuck places" % [layout.roads.size(), problems])


func _follow(body: CharacterBody3D, points: Array, label: String) -> int:
	var space := body.get_world_3d().direct_space_state
	var start := _map(points[0])
	var query := PhysicsRayQueryParameters3D.create(start + Vector3.UP * 80.0, start + Vector3.DOWN * 5.0)
	query.exclude = [body.get_rid()]
	body.global_position = space.intersect_ray(query).position + Vector3.UP * 0.1
	body.velocity = Vector3.ZERO
	var stuck := 0
	var i := 1
	var best := INF
	var since := 0.0
	while i < points.size():
		await physics_frame
		var delta := 1.0 / 60.0
		var to := _map(points[i]) - body.global_position
		to.y = 0.0
		var distance := to.length()
		if distance < 0.8:
			i += 1
			best = INF
			since = 0.0
			continue
		var flat := to.normalized() * SPEED
		body.velocity.x = flat.x
		body.velocity.z = flat.z
		body.velocity.y = 0.0 if body.is_on_floor() else body.velocity.y - 20.0 * delta
		body.move_and_slide()
		if distance < best - 0.05:
			best = distance
			since = 0.0
		else:
			since += delta
		if since > 2.0 or body.global_position.y < -5.0:
			var at := body.global_position
			print("STUCK %s at map (%.0f, %.0f) height %.1f" % [label, at.x + 180.0, 180.0 - at.z, at.y])
			stuck += 1
			var target := _map(points[i])
			query = PhysicsRayQueryParameters3D.create(target + Vector3.UP * 80.0, target + Vector3.DOWN * 5.0)
			query.exclude = [body.get_rid()]
			body.global_position = space.intersect_ray(query).position + Vector3.UP * 0.1
			i += 1
			best = INF
			since = 0.0
	return stuck


func _map(p: Array) -> Vector3:
	return Vector3(p[0] - 180.0, 0.0, 180.0 - p[1])


func _real_player(out: String) -> void:
	var player := get_first_node_in_group(&"local_player") as CharacterBody3D
	if not player:
		print("PLAYER MISSING")
		return
	var from := player.global_position
	print("player spawned at ", from, " on floor: ", player.is_on_floor())
	await _shot(out, "player_at_gate")
	Input.action_press("move_forward")
	for i in 180:
		await physics_frame
	Input.action_release("move_forward")
	print("walked %.1f m, now %s" % [from.distance_to(player.global_position), player.global_position])
	await _shot(out, "player_walked")


func _shot(out: String, name_: String) -> void:
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name_ + ".png"))
