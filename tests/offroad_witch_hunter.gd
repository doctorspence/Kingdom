extends SceneTree
## Walks a player-sized capsule along off-road lines through every area of the witch-hunter
## zone, to catch invisible walls, places you fall through the ground, and banks you cannot
## climb. Also walks onto the Drowned Mire boardwalk from the bank and back.
## Run:  godot --headless --path . -s tests/offroad_witch_hunter.gd   (OFFROAD_ONLY=<prefix> for some lines)
## Each stop prints what blocked the capsule, so a real wall/tree/rock can be told apart
## from an invisible one.

const SPEED := 4.5

# name, map points
const LINES := [
	["south_gate", [[150, 22], [170, 32], [200, 36], [214, 22]]],
	["hollow", [[120, 60], [150, 80], [180, 100], [200, 125], [230, 104]]],
	["hollow_cave2", [[232, 104], [241, 108], [243, 113]]],
	["monastery", [[268, 70], [284, 76], [288, 110], [268, 122]]],
	["settlement", [[80, 140], [84, 170], [76, 202], [100, 214], [140, 210]]],
	["cemetery", [[150, 205], [165, 218], [186, 213], [190, 236]]],
	["abbey", [[196, 240], [240, 244], [250, 270], [242, 300], [200, 306]]],
	["blackwood", [[250, 190], [280, 210], [310, 230], [330, 260], [300, 282]]],
	["blackwood_gaps", [[258, 215], [284, 222], [293, 246], [307, 262]]],
	["keep", [[280, 300], [296, 332], [330, 346], [346, 314]]],
	["ridge", [[60, 300], [92, 312], [110, 340], [70, 352]]],
	["ridge_camp", [[20, 268], [40, 300], [72, 296]]],
	["mire", [[20, 150], [40, 176], [60, 190], [30, 232]]],
	["marshwatch", [[15, 84], [46, 90], [50, 120], [20, 126]]],
	["boardwalk_on", [[70, 196.5], [66.4, 198.2], [54.5, 207.28], [46, 207.5], [36, 207.8]]],
	["boardwalk_off", [[36, 207.8], [46, 207.5], [54.5, 207.28], [66.4, 198.2], [70, 196.5]]],
]

var zone: Node


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 60:
		await physics_frame
	zone = scene.get_node("Zone")
	var player: Node = get_first_node_in_group(&"local_player")
	if player:
		player.queue_free()
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 100
	var body := CharacterBody3D.new()
	body.floor_snap_length = 0.5
	body.floor_max_angle = deg_to_rad(45.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	scene.add_child(body)
	var problems := 0
	# OFFROAD_ONLY=boardwalk walks only the lines whose name starts with that.
	var only := OS.get_environment("OFFROAD_ONLY")
	for line: Array in LINES:
		if only != "" and not String(line[0]).begins_with(only):
			continue
		problems += await _follow(body, line[1], line[0])
	print("offroad check: %d lines, %d stops" % [LINES.size(), problems])
	# Every walk-through doorway the buildings recorded: in through it and back out.
	if only == "" or only == "doors":
		var kit: RefCounted = scene.get_node("WitchHunter/Nature").get("_buildings")
		var doors: Array = kit.get("doorways")
		var door_stops := 0
		for d: Array in doors:
			var c: Vector3 = d[1]
			var n: Vector3 = d[2]
			var a := c + n * 2.5
			var b := c - n * 2.5
			var pa := [a.x + 180.0, 180.0 - a.z]
			var pb := [b.x + 180.0, 180.0 - b.z]
			if OS.get_environment("DOOR_SILLS") != "":
				print("SILL %s (%.1f, %.1f) sill %.2f, ground out %.2f in %.2f" % [d[0], c.x + 180.0, 180.0 - c.z, c.y, _ground(a, c.y + 2.2).y, _ground(b, c.y + 2.2).y])
				continue
			door_stops += await _follow(body, [pa, pb, pa], "door %s (%.1f, %.1f)" % [d[0], c.x + 180.0, 180.0 - c.z], c.y + 2.2)
		print("door check: %d doorways, %d stops" % [doors.size(), door_stops])
	scene.queue_free()
	await process_frame
	quit()


func _ground(p: Vector3, from_y := INF) -> Vector3:
	var space := (zone as Node3D).get_world_3d().direct_space_state
	var top := p + Vector3.UP * 80.0 if from_y == INF else Vector3(p.x, from_y, p.z)
	var query := PhysicsRayQueryParameters3D.create(top, p + Vector3.DOWN * 20.0)
	var hit := space.intersect_ray(query)
	return hit.position if hit else p + Vector3.UP * zone.height_at(p.x, p.z)


func _follow(body: CharacterBody3D, points: Array, label: String, from_y := INF) -> int:
	body.global_position = _ground(_map(points[0]), from_y) + Vector3.UP * 0.1
	body.velocity = Vector3.ZERO
	var stops := 0
	var i := 1
	var best := INF
	var since := 0.0
	var walked := 0.0
	var last := body.global_position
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
		walked += body.global_position.distance_to(last)
		last = body.global_position
		var at := body.global_position
		var terrain := float(zone.height_at(at.x, at.z))
		if at.y < terrain - 1.0:
			print("FALL %s at map (%.1f, %.1f) body %.1f ground %.1f" % [label, at.x + 180.0, 180.0 - at.z, at.y, terrain])
			stops += 1
			body.global_position = _ground(_map(points[i]), from_y) + Vector3.UP * 0.1
			body.velocity = Vector3.ZERO
			i += 1
			best = INF
			since = 0.0
			continue
		if distance < best - 0.05:
			best = distance
			since = 0.0
		else:
			since += delta
		if since > 2.0:
			print("STOP %s at map (%.1f, %.1f) height %.1f ground %.1f by %s" % [label, at.x + 180.0, 180.0 - at.z, at.y, terrain, _blocker(body)])
			stops += 1
			body.global_position = _ground(_map(points[i]), from_y) + Vector3.UP * 0.1
			body.velocity = Vector3.ZERO
			i += 1
			best = INF
			since = 0.0
	if not label.begins_with("door"):
		print("line %s: %.0f m walked" % [label, walked])
	return stops


## What the capsule is pressing against: the collider's path and the hit point.
func _blocker(body: CharacterBody3D) -> String:
	var hits := []
	for k in body.get_slide_collision_count():
		var c := body.get_slide_collision(k)
		var n := c.get_normal()
		if n.y > 0.7:
			continue  # floor
		var obj := c.get_collider() as Node
		var owner_shape := ""
		if obj is CollisionObject3D:
			var sid := (obj as CollisionObject3D).shape_find_owner(c.get_collider_shape_index())
			var sn := (obj as CollisionObject3D).shape_owner_get_owner(sid) as Node3D
			if sn:
				var m := Vector2(sn.global_position.x + 180.0, 180.0 - sn.global_position.z)
				owner_shape = " shape at map (%.1f, %.1f)" % [m.x, m.y]
		hits.append("%s%s slope %.0f deg" % [obj.get_path() if obj else "?", owner_shape, rad_to_deg(acos(clampf(n.y, -1.0, 1.0)))])
	return ", ".join(hits) if hits.size() else "nothing (too steep or no progress)"


func _map(p: Array) -> Vector3:
	return Vector3(p[0] - 180.0, 0.0, 180.0 - p[1])
