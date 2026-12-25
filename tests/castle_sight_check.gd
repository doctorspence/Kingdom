extends "res://tests/fortress_walk_check.gd"
## Highcrown sight check: what you bump into must be what you see. Loads the fortress as the
## walk check does, floods every place a body can stand, and at each one compares the solid
## world (collision) with the drawn world (the front faces of every mesh):
##  - "unseen floor": solid ground underfoot with no drawn surface there;
##  - "unseen wall": something solid within 2.5 m with no drawn face where you touch it;
##  - "ghost": a drawn face within 2.5 m, at body height, that you can walk through.
## Problems close together are counted once. Prints PASS or FAIL (floors and walls only;
## ghosts are listed, since small dressing is often not solid on purpose).
##   Godot_console --headless --path . --script res://tests/run.gd -- castle_sight_check [part=1/3]
## part=1/3 looks from every third place; parts 1/3, 2/3 and 3/3 run side by side cover exactly the same places as a whole run.

const SOLID := 5                 # the layers the player collides with
const DRAWN := 1 << 19           # a layer of our own for the drawn faces
const REACH := 2.5
const HEIGHTS := [0.47, 1.03, 1.57]   # sample heights, off the 0.5 / 1.0 / 1.6 m of authored box tops
const MID := 1.03                # the middle height (the ghost look)
var _rng := RandomNumberGenerator.new()   # a small repeatable jitter on every ray origin
var controls_ok := true
const NEAR := 0.5               # how far apart "seen" and "solid" may be, along the surface normal

var found := {}                  # kind -> [{at, count, what}]
var _names := {}                 # drawn body -> mesh node path


func _run() -> void:
	print("castle_sight_check")
	Net.world_scene = "res://levels/highcrown/highcrown.tscn"
	scene = load("res://levels/highcrown/highcrown.tscn").instantiate()
	scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	for i in 30:
		await get_tree().physics_frame
	terrain = scene.get_node(^"Terrain")
	castle = scene.get_node(^"Castle")
	for n in scene.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.get_file() in ["fog_gate.gd", "shortcut_gate.gd", "secret_wall.gd"]:
			n.queue_free()
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position = Vector3(0, 400, 0)
	for i in 5:
		await get_tree().physics_frame
	space = castle.get_world_3d().direct_space_state
	_make_body()
	print("  drawn meshes: ", _build_drawn())
	for i in 5:
		await get_tree().physics_frame
	await _control()
	var spots := _stand_spots()
	print("  places stood on: ", spots.size())
	var rays := 0
	var part := 0
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=").get_slice("/", 0).to_int() - 1
			parts = a.get_slice("/", 1).to_int()
	for k in range(part, spots.size(), parts):
		_look(spots[k])
		rays += 1
	print("  places looked from: ", rays)
	_print_found()
	var bad: int = (found.get("unseen floor", []) as Array).size() + (found.get("unseen wall", []) as Array).size()
	if not controls_ok:
		bad += 1
	print("%s: %d unseen floor or wall area(s)" % ["PASS" if bad == 0 else "FAIL", bad])
	get_tree().quit(0 if bad == 0 else 1)


## A collision copy of every drawn mesh, one-sided like the picture (two-sided only where
## the material is), on its own layer.
func _build_drawn() -> int:
	var count := 0
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var path := String(scene.get_path_to(mi))
		if path.contains("Water") or path.contains("Mist") or path.contains("Player"):
			continue
		if not mi.is_in_group(CastleWorks.UG_GROUP) and not mi.is_visible_in_tree():
			continue
		for si in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(si)
			var two_sided := mat is BaseMaterial3D and (mat as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader and (mat as ShaderMaterial).shader.code.contains("cull_disabled"):
				two_sided = true
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			var faces := PackedVector3Array()
			if idx != null and (idx as PackedInt32Array).size() > 0:
				for i: int in idx:
					faces.append(mi.global_transform * v[i])
			else:
				for p in v:
					faces.append(mi.global_transform * p)
			if faces.size() < 3:
				continue
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			shape.backface_collision = two_sided
			var body_ := StaticBody3D.new()
			body_.collision_layer = DRAWN
			body_.collision_mask = 0
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body_.add_child(cs)
			get_tree().root.add_child(body_)
			_names[body_] = path
			count += 1
	return count


func _ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	q.hit_back_faces = false
	return space.intersect_ray(q)


## The method itself: a drawn box must be seen from outside and not from inside.
func _control() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(2, 2, 2)
	var shape := box.create_trimesh_shape()
	var b := StaticBody3D.new()
	b.collision_layer = DRAWN
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	b.position = Vector3(0, 600, 0)
	get_tree().root.add_child(b)
	await get_tree().physics_frame
	var outside := not _ray(Vector3(4, 600, 0), Vector3(0, 600, 0), DRAWN).is_empty()
	var inside := not _ray(Vector3(0, 600, 0), Vector3(4, 600, 0), DRAWN).is_empty()
	print("  control: a box is seen from outside %s, from inside %s (want true, false)" % [outside, inside])
	await _negative_controls()


## Things that MUST be reported as unseen walls, far above the map: a solid box flush behind a
## one-sided drawn plane (seen from its back), an invisible post 20 x 20 cm, and an invisible
## box 1 m wide beside a drawn bars cage. Each is looked at with the real _look().
func _negative_controls() -> void:
	var yb := 900.0
	# 1: the plane faces +x; we stand on the -x side, at its back.
	var tri := PackedVector3Array([Vector3(0, yb - 1, -1), Vector3(0, yb + 1, -1), Vector3(0, yb + 1, 1), Vector3(0, yb - 1, -1), Vector3(0, yb + 1, 1), Vector3(0, yb - 1, 1)])
	tri.reverse()
	_control_drawn(tri, Vector3(4, yb, 0), Vector3(-4, yb, 0))
	_control_solid(Vector3(-0.5, yb, 0), Vector3(1.0, 2.0, 2.0))
	# 2: a post.
	_control_solid(Vector3(40, yb, 0), Vector3(0.2, 2.0, 0.2))
	# 3: a bars cage (x 80..81.5) and a solid 1 m wide box beside it (x 82.2..83.2).
	for i in 9:
		var bar := BoxMesh.new()
		bar.size = Vector3(0.04, 2.0, 0.04)
		var body := StaticBody3D.new()
		body.collision_layer = DRAWN
		var cs := CollisionShape3D.new()
		cs.shape = bar.create_trimesh_shape()
		body.add_child(cs)
		get_tree().root.add_child(body)
		body.position = Vector3(80.0 + i * 0.1875, yb, 0)
	_control_solid(Vector3(82.7, yb, 0), Vector3(1.0, 2.0, 1.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var front := not _ray(Vector3(4, yb, 0), Vector3(-0.3, yb, 0), DRAWN).is_empty()
	var back := not _ray(Vector3(-4, yb, 0), Vector3(0.3, yb, 0), DRAWN).is_empty()
	print("  control: the one-sided plane is seen from +x %s, from -x %s (want true, false)" % [front, back])
	if not front or back:
		controls_ok = false
	var saved := found
	var cases := [
		["a box behind a one-sided plane, seen from its back", Vector3(-3.0, yb - 1.0, 0)],
		["an invisible post 20 x 20 cm", Vector3(38.5, yb - 1.0, 0)],
		["an invisible box beside a bars cage", Vector3(82.7, yb - 1.0, -2.2)],
	]
	for c: Array in cases:
		found = {}
		_look(c[1])
		var hit := (found.get("unseen wall", []) as Array).size() > 0
		print("  control: %s -> %s (want reported)" % [c[0], "reported" if hit else "NOT REPORTED"])
		if not hit:
			controls_ok = false
	found = saved


func _control_drawn(faces: PackedVector3Array, _a: Vector3, _b: Vector3) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = DRAWN
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	get_tree().root.add_child(body)


func _control_solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	get_tree().root.add_child(body)
	body.position = at


func _stand_spots() -> Array:
	var seen := {}
	var queue: Array = []
	var out: Array = []
	for s: Vector3 in _seeds():
		var f := _floor_under(s)
		if f.is_empty() or _is_terrain(f[1]):
			continue
		var p := Vector3(snappedf(s.x, CELL), f[0], snappedf(s.z, CELL))
		var f2 := _floor_under(p)
		if f2.is_empty() or _is_terrain(f2[1]):
			continue
		p.y = f2[0]
		if _capsule_blocked(p):
			continue
		var k := _key(p)
		if not seen.has(k):
			seen[k] = true
			queue.append(p)
	var dirs := [Vector3(CELL, 0, 0), Vector3(-CELL, 0, 0), Vector3(0, 0, CELL), Vector3(0, 0, -CELL)]
	while not queue.is_empty() and out.size() < MAX_CELLS:
		var p: Vector3 = queue.pop_back()
		out.append(p)
		for d: Vector3 in dirs:
			var r := _try_step(p, d)
			if r[0] == "ok":
				var k := _key(r[1])
				if not seen.has(k):
					seen[k] = true
					queue.append(r[1])
	return out


func _look(p: Vector3) -> void:
	# Underfoot.
	var f := _ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.6, SOLID)
	if not f.is_empty():
		var h: Vector3 = f.position
		if _ray(h + Vector3.UP * NEAR, h + Vector3.DOWN * NEAR, DRAWN).is_empty():
			_note("unseen floor", h, "")
	# Round about, at knee, chest and head height.
	for k in 8:
		var d := Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0))
		var side := d.cross(Vector3.UP)
		for up: float in HEIGHTS:
			# (Heights and origins are off the 0.5 m grid and the authored box tops, so a ray
			# does not run exactly along a face; the jitter is the same on every run.)
			var from := p + Vector3.UP * (up + _rng.randf_range(-0.02, 0.02)) + side * _rng.randf_range(-0.03, 0.03)
			var s := _ray(from, from + d * REACH, SOLID)
			if not s.is_empty():
				var h: Vector3 = s.position
				var n: Vector3 = s.normal
				# (A face turned our way, at the touch point, from just in front to just behind.)
				if _unseen_at(from, h, n, d) and not _seen_nearby(from, d, s):
					_note("unseen wall", h, _solid_name(s))
			var v := _ray(from, from + d * REACH, DRAWN)
			if not v.is_empty() and up == MID:
				var h: Vector3 = v.position
				var n: Vector3 = v.normal
				if (s.is_empty() or from.distance_to(s.position) > from.distance_to(h) + 0.7) \
						and _ray(h + n * 0.6, h - n * 0.6, SOLID).is_empty():
					_note("ghost", h, String(_names.get(v.collider, "?")))


## Is the touch seen from a nearby ray? Rays shifted 5 and 10 cm sideways and up and down count
## only if they hit the SAME collider and shape within 15 cm (along the ray) of the original
## touch, and a front-facing drawn face is there. A shifted ray that misses or hits something
## else proves nothing.
func _seen_nearby(from: Vector3, d: Vector3, s: Dictionary) -> bool:
	var side := d.cross(Vector3.UP)
	var h0: Vector3 = s.position
	for amount: float in [0.05, 0.1]:
		for dir: Vector3 in [side, -side, Vector3.UP, Vector3.DOWN]:
			var f2: Vector3 = from + dir * amount
			var s2 := _ray(f2, f2 + d * REACH, SOLID)
			if s2.is_empty() or s2.collider != s.collider or s2.shape != s.shape:
				continue
			if absf((s2.position - h0).dot(d)) > 0.15:
				continue
			if not _unseen_at(f2, s2.position, s2.normal, d):
				return true
	return false


## True if no drawn face is at the touch point (or between us and just behind it).
func _unseen_at(from: Vector3, h: Vector3, n: Vector3, d: Vector3) -> bool:
	return _ray(h + n * NEAR, h - n * NEAR, DRAWN).is_empty() and _ray(from, h + d * NEAR, DRAWN).is_empty()


## What was hit: the body, the shape and its size.
func _solid_name(r: Dictionary) -> String:
	var co := r.collider as CollisionObject3D
	if co == null:
		return str(r.collider)
	var cs := co.shape_owner_get_owner(co.shape_find_owner(r.shape)) as CollisionShape3D
	var path := String(scene.get_path_to(co))
	if cs == null:
		return path
	if cs.shape is BoxShape3D:
		return "%s box %s" % [path, (cs.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.1)]
	return "%s %s" % [path, cs.shape.get_class()]


func _note(kind: String, at: Vector3, what: String) -> void:
	if not found.has(kind):
		found[kind] = []
	for c: Dictionary in found[kind]:
		if (c.at as Vector3).distance_to(at) < 5.0 and String(c.what).get_slice(" box", 0) == what.get_slice(" box", 0):
			c.count += 1
			return
	found[kind].append({"at": at, "count": 1, "what": what})


func _place_name(p: Vector3) -> String:
	for r: Array in L.ROOMS:
		if absf(p.x - r[1]) < r[4] * 0.5 + 2.0 and absf(p.z - r[2]) < r[5] * 0.5 + 2.0 and p.y > r[3] - 2.0 and p.y < r[3] + r[6] + 1.0:
			return r[0]
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		for i in pts.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			if q.distance_to(p) < 4.0:
				return t[0]
	if absf(p.x) < 18.0 and absf(p.z + 84.5) < 18.0:
		return "Keep"
	for i in L.TOWERS.size():
		if Vector2(p.x - L.TOWERS[i][0], p.z - L.TOWERS[i][1]).length() < float(L.TOWERS[i][2]) + 2.0:
			return "tower %d" % i
	for h: Array in L.HALLS:
		if absf(p.x - h[1]) < h[4] * 0.5 + 1.5 and absf(p.z - h[2]) < h[5] * 0.5 + 1.5:
			return h[0]
	return "open ground / walls"


func _print_found() -> void:
	for kind: String in ["unseen floor", "unseen wall", "ghost"]:
		var list: Array = found.get(kind, [])
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.count > b.count)
		var total := 0
		var by_place := {}
		for c: Dictionary in list:
			total += c.count
			var pn := _place_name(c.at)
			by_place[pn] = int(by_place.get(pn, 0)) + int(c.count)
		print("== %s: %d area(s), %d touches" % [kind, list.size(), total])
		print("   by place: ", by_place)
		for c: Dictionary in list.slice(0, 45):
			print("   %5d  (%.1f, %.1f, %.1f)  %s  %s" % [c.count, c.at.x, c.at.y, c.at.z, _place_name(c.at), c.what])
