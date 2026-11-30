extends Node
## Highcrown spawn probe (MASTER_PLAN section 10, stage 9). Every spawn point (and the group's spread: the ring or line
## its members stand on), chest and shrine in highcrown.tscn must have solid floor within 0.5 m below it, 2 m of headroom
## above that floor, and nothing solid inside a player-sized capsule standing there (chests: inside their own box).
## Spawns that snap to the terrain are probed where the director puts them (terrain height + 0.05).
##   Godot_console --headless --path . --script res://tests/run.gd -- highcrown_spawn_probe

const SCENE := "res://levels/highcrown/highcrown.tscn"
const MASK := 5

var space: PhysicsDirectSpaceState3D
var terrain: Node
var bad := 0
var checked := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("highcrown_spawn_probe")
	Net.world_scene = SCENE
	var scene: Node = load(SCENE).instantiate()
	scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	for i in 10:
		await get_tree().physics_frame
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position = Vector3(0, 400, 0)
	for i in 5:
		await get_tree().physics_frame
	terrain = scene.get_node(^"Terrain")
	space = (scene.get_node(^"Castle") as Node3D).get_world_3d().direct_space_state
	for sp in scene.find_children("*", "SpawnPoint", true, false):
		var s := sp as SpawnPoint
		var count := 1
		for c in s.table.counts:
			count = maxi(count, int(c.y))
		var pts: Array[Vector3] = [s.global_position]
		if not s.patrol.is_empty():
			# A patrol walks abreast (0.7 m either side of the route), starting side by side at its first point.
			var route: Array[Vector3] = []
			for q in s.patrol:
				route.append(s.global_transform * q)
			var dir := route[1] - route[0]
			dir.y = 0.0
			var side := dir.normalized().cross(Vector3.UP) * 0.7
			pts.clear()
			for rp in route:
				pts.append(rp)
				if count > 1:
					pts.append(rp + side)
					pts.append(rp - side)
		elif count > 1 and not s.perch:
			if s.post == "watch":
				var across := (-s.global_basis.z).cross(Vector3.UP)
				across.y = 0.0
				for k in count:
					pts.append(s.global_position + across.normalized() * (k - (count - 1) * 0.5) * 1.6)
			else:
				var r := minf(s.radius, 0.75 + 0.3 * count) * 1.15
				for k in 8:
					pts.append(s.global_position + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * r)
		for q in s.patrol:
			pts.append(s.global_transform * q)
		for p in pts:
			if s.snap_to_terrain:
				p.y = terrain.height_at(p.x, p.z) + 0.05
			_check("%s at (%.1f, %.1f, %.1f)" % [s.name, p.x, p.y, p.z], p, true)
	for ch in scene.find_children("*", "LootChest", true, false):
		_check_chest(ch as Node3D)
	for sh in scene.find_children("*", "Shrine", true, false):
		var n := sh as Node3D
		var p := n.global_position
		_check("shrine %s" % n.name, p, false)
	print("  %d points checked, %d problems" % [checked, bad])
	print("PASS" if bad == 0 else "FAIL")
	get_tree().quit(0 if bad == 0 else 1)


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, MASK))


func _fail(what: String, why: String) -> void:
	bad += 1
	print("  PROBLEM: %s: %s" % [what, why])


func _check(what: String, p: Vector3, body_test: bool) -> void:
	checked += 1
	var hit := _ray(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.6, 0))
	if hit.is_empty():
		_fail(what, "no floor within 0.5 m below")
		return
	var fy: float = hit.position.y
	var up := _ray(Vector3(p.x, fy + 0.05, p.z), Vector3(p.x, fy + 2.0, p.z))
	if not up.is_empty():
		_fail(what, "headroom only %.2f m (something at y %.2f)" % [up.position.y - fy, up.position.y])
		return
	if body_test:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.8
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = MASK
		q.transform = Transform3D(Basis(), Vector3(p.x, fy + 0.95, p.z))
		for h in space.intersect_shape(q, 6):
			var c := h.collider as Node
			if str(c.get_path()).contains("/Terrain"):
				continue  # a slope under the capsule: the floor ray already vouched for the ground
			_fail(what, "inside geometry (%s)" % _describe(h))
			break


func _check_chest(ch: Node3D) -> void:
	var what := "chest %s" % ch.name
	checked += 1
	var p := ch.global_position
	var hit := _ray(p + Vector3(0, 0.5, 0), p - Vector3(0, 0.5, 0))
	if hit.is_empty():
		_fail(what, "no floor within 0.5 m below (at %s)" % str(p))
		return
	var fy: float = hit.position.y
	if absf(p.y - fy) > 0.3:
		_fail(what, "floor %.2f vs chest %.2f" % [fy, p.y])
	var up := _ray(Vector3(p.x, fy + 0.9, p.z), Vector3(p.x, fy + 2.6, p.z))
	if not up.is_empty():
		_fail(what, "headroom only %.2f m" % (up.position.y - fy))
	var own: Array[RID] = []
	for c in ch.find_children("*", "StaticBody3D", true, false):
		own.append((c as StaticBody3D).get_rid())
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.7, 0.6)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = MASK
	q.exclude = own
	q.transform = Transform3D(ch.global_basis, Vector3(p.x, fy + 0.45, p.z))
	var r := space.intersect_shape(q, 4)
	if not r.is_empty():
		_fail(what, "overlaps %s" % _describe(r[0]))


## Which shape of a merged collision body was hit: its node, centre and size.
func _describe(h: Dictionary) -> String:
	var c := h.collider as CollisionObject3D
	var owner_id := c.shape_find_owner(int(h.shape))
	var n := c.shape_owner_get_owner(owner_id) as Node3D
	var s := c.shape_owner_get_shape(owner_id, 0)
	var size := ""
	if s is BoxShape3D:
		size = "box %s" % str((s as BoxShape3D).size)
	elif s is ConvexPolygonShape3D:
		size = "convex"
	elif s is ConcavePolygonShape3D:
		size = "trimesh"
	return "%s %s at %s" % [c.get_path(), size, str(n.global_position) if n else "?"]
