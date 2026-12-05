extends Node
## Gullet overhaul area 0 guardrail check (qa-engineer). Loads the Tithelands, waits until
## ForestFelling and LoggingCamp have finished building, then:
##  1. prints what they built and how long it took;
##  2. measures every collision shape and every drawn piece (MultiMesh instance / mesh AABB)
##     of the two nodes against Mill Lane's real (smoothed) centreline: road half-width 2 m +
##     3 m shoulder = 5 m. Anything nearer is a FAIL;
##  3. sweeps a person capsule across the lane and its shoulders (-5..+5 m) from z -14 to -100
##     and over the spawn circles QuarryRoad / QuarryRim and the Quarry Shrine circle, listing
##     every blocker (any owner) and failing on ForestFelling / LoggingCamp blockers.
##   Godot_console.exe --path . --resolution 640x360 --script res://tests/run.gd -- area0_lane_check
## Run WINDOWED: headless MultiMesh instance data is empty, so the ForestFelling footprint and
## float numbers are meaningless headless. Also checks floating/buried stumps and ForestFelling
## pieces inside LoggingCamp's collision boxes. "break" moves a LoggingCamp body onto the lane.

const CLEAR := 5.0
var lane: PackedVector2Array
var terrain: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node3D = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	terrain = scene.get_node("Terrain")
	var ff: Node3D = scene.get_node("ForestFelling")
	var lc: Node3D = scene.get_node("LoggingCamp")
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while frames < 3000 and (float(ff.get("build_ms")) <= 0.0 or lc.get_child_count() == 0):
		await get_tree().process_frame
		frames += 1
	for i in 10:
		await get_tree().physics_frame
	print("AREA0 build: ForestFelling build_ms=%.1f stumps=%d trunks=%d children=%d; LoggingCamp children=%d; waited %d frames (%d ms)" % [
		float(ff.get("build_ms")), int(ff.get("stump_count")), int(ff.get("trunk_count")), ff.get_child_count(), lc.get_child_count(), frames, Time.get_ticks_msec() - t0])
	var fails := 0
	if float(ff.get("build_ms")) <= 0.0 or lc.get_child_count() == 0:
		print("AREA0 FAIL: a node did not finish building")
		fails += 1
	var land: Object = terrain.get("land")
	lane = terrain._densify(land.roads[1].points, 0.5)
	if OS.get_cmdline_user_args().has("break"):
		for b in _all(lc):
			if b is StaticBody3D:
				(b as StaticBody3D).global_position += Vector3(-110.0, 0, -52.0) - (b as StaticBody3D).global_position + Vector3(0, terrain.height_at(-110, -52), 0) - (b.get_child(0) as Node3D).position
				print("AREA0 break: moved %s onto the lane" % b.name)
				break
		for i in 4:
			await get_tree().physics_frame
	# --- 2. footprints
	for root: Node3D in [ff, lc]:
		var worst := INF
		var worst_at := ""
		var n_items := 0
		var near := 0
		var seen := {}
		for n in _all(root):
			if n is MultiMeshInstance3D:
				var mm := (n as MultiMeshInstance3D).multimesh
				var ab := mm.mesh.get_aabb()
				print("AREA0 multimesh %s: %d instances, mesh %s, vis_end %.0f, shadows %d" % [n.name, mm.instance_count, ab.size, (n as GeometryInstance3D).visibility_range_end, (n as GeometryInstance3D).cast_shadow])
				for i in mm.instance_count:
					n_items += 1
					var t := (n as Node3D).global_transform * mm.get_instance_transform(i)
					var d := _obb_dist(t, ab)
					if d < CLEAR:
						near += 1
						if near <= 12:
							print("AREA0 NEAR %s #%d at (%.1f, %.1f) %.2f m from lane centre" % [n.name, i, t.origin.x, t.origin.z, d])
					if d < worst:
						worst = d
						worst_at = "%s #%d (%.1f, %.1f)" % [n.name, i, t.origin.x, t.origin.z]
			elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				# One merged mesh per site: measure each vertex (cheap enough, small meshes).
				var mi := n as MeshInstance3D
				var gt := mi.global_transform
				for s in mi.mesh.get_surface_count():
					var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
					for v in verts:
						var w := gt * v
						var d := _lane_dist(Vector2(w.x, w.z))
						if d < CLEAR:
							near += 1
							var key3 := "%s (%.0f, %.0f)" % [mi.name, w.x, w.z]
							if not seen.has(key3):
								seen[key3] = true
								print("AREA0 NEAR %s vertex %.2f m from lane centre, y %.2f" % [key3, d, w.y])
						n_items += 1
						if d < worst:
							worst = d
							worst_at = "%s vertex (%.1f, %.1f)" % [mi.get_path(), w.x, w.z]
			elif n is CollisionShape3D:
				var cs := n as CollisionShape3D
				var ab2 := _shape_aabb(cs.shape)
				var d2 := _obb_dist(cs.global_transform, ab2)
				var tag := "%s at (%.1f, %.1f)" % [cs.get_parent().name, cs.global_position.x, cs.global_position.z]
				if d2 < CLEAR:
					print("AREA0 FAIL collision %s only %.2f m from the lane centre" % [tag, d2])
					fails += 1
		print("AREA0 footprint %s: %d pieces, nearest %.2f m (%s), %d inside %.1f m" % [root.name, n_items, worst, worst_at, near, CLEAR])
		if worst < CLEAR:
			fails += 1
	# collision nearest
	for root: Node3D in [ff, lc]:
		var worst := INF
		var cnt := 0
		for n in _all(root):
			if n is CollisionShape3D:
				cnt += 1
				worst = minf(worst, _obb_dist((n as CollisionShape3D).global_transform, _shape_aabb((n as CollisionShape3D).shape)))
		print("AREA0 collision %s: %d shapes, nearest %.2f m from lane centre" % [root.name, cnt, worst])
	# --- 2b. floating / buried ForestFelling pieces (needs a window: headless MultiMesh data is empty)
	var floats := 0
	for n in _all(ff):
		if not n is MultiMeshInstance3D:
			continue
		var mm2 := (n as MultiMeshInstance3D).multimesh
		var ab3 := mm2.mesh.get_aabb()
		for i in mm2.instance_count:
			var t2 := (n as Node3D).global_transform * mm2.get_instance_transform(i)
			var worst_gap := -INF
			var worst_bury := -INF
			# sample the underside along the piece's local x (trunks lie along x) and across z
			for fx in [0.1, 0.3, 0.5, 0.7, 0.9]:
				for fz in [0.3, 0.5, 0.7]:
					var lp := ab3.position + ab3.size * Vector3(fx, 0.0, fz)
					var top := ab3.position + ab3.size * Vector3(fx, 1.0, fz)
					var w2 := t2 * lp
					var wt := t2 * top
					var g2: float = terrain.height_at(w2.x, w2.z)
					worst_gap = maxf(worst_gap, minf(w2.y, wt.y) - g2)
					worst_bury = maxf(worst_bury, g2 - maxf(w2.y, wt.y))
			if worst_gap > 0.35 and not n.name.begins_with("Chips"):
				floats += 1
				if floats <= 15:
					print("AREA0 FLOAT %s #%d at (%.1f, %.1f, %.1f) underside %.2f m above ground" % [n.name, i, t2.origin.x, t2.origin.y, t2.origin.z, worst_gap])
			if worst_bury > 0.05:
				floats += 1
				if floats <= 15:
					print("AREA0 BURIED %s #%d at (%.1f, %.1f, %.1f) top %.2f m under ground" % [n.name, i, t2.origin.x, t2.origin.y, t2.origin.z, worst_bury])
	print("AREA0 float/buried ForestFelling: %d" % floats)
	# --- 2c. ForestFelling pieces poking into LoggingCamp's big pieces (its collision boxes)
	var clash := 0
	var lc_boxes: Array = []
	for c in lc.find_children("*", "CollisionShape3D", true, false):
		lc_boxes.append([(c as Node3D).global_transform, _shape_aabb((c as CollisionShape3D).shape), c.get_parent().name])
	for n in _all(ff):
		if not n is MultiMeshInstance3D or n.name.begins_with("Chips"):
			continue
		var mm3 := (n as MultiMeshInstance3D).multimesh
		var ab4 := mm3.mesh.get_aabb()
		for i in mm3.instance_count:
			var t3 := (n as Node3D).global_transform * mm3.get_instance_transform(i)
			for b: Array in lc_boxes:
				var inv: Transform3D = (b[0] as Transform3D).affine_inverse()
				var hit := false
				for fx in [0.25, 0.5, 0.75]:
					for fz in [0.25, 0.5, 0.75]:
						var wp := t3 * (ab4.position + ab4.size * Vector3(fx, 0.5, fz))
						var lp2: Vector3 = inv * wp
						var bb: AABB = b[1]
						if bb.grow(0.05).has_point(Vector3(lp2.x, bb.get_center().y, lp2.z)):
							hit = true
				if hit:
					clash += 1
					print("AREA0 CLASH %s #%d at (%.1f, %.1f) inside LoggingCamp %s box at (%.1f, %.1f)" % [n.name, i, t3.origin.x, t3.origin.z, b[2], (b[0] as Transform3D).origin.x, (b[0] as Transform3D).origin.z])
	print("AREA0 ForestFelling pieces inside LoggingCamp boxes: %d" % clash)
	# --- 3. capsule sweep
	var space := scene.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var hits := {}
	var probes := 0
	for i in lane.size():
		var p := lane[i]
		if p.y > -14.0 or p.y < -100.0:
			continue
		var tg := (lane[mini(i + 1, lane.size() - 1)] - lane[maxi(i - 1, 0)]).normalized()
		var nrm := Vector2(-tg.y, tg.x)
		for k in range(-5, 6):
			var o := p + nrm * float(k) * 0.95  # keep the 0.3 m capsule inside 5 m
			probes += 1
			_probe(space, q, o, hits, "lane")
	for c: Array in [["QuarryRoad", Vector2(-116, -62), 5.0], ["QuarryRim", Vector2(-152, -72), 5.0], ["QuarryShrine", Vector2(-118, -92), 3.0]]:
		var cc: Vector2 = c[1]
		var r: float = c[2]
		for gx in range(-int(r), int(r) + 1):
			for gz in range(-int(r), int(r) + 1):
				var o := cc + Vector2(gx, gz)
				if o.distance_to(cc) <= r:
					probes += 1
					_probe(space, q, o, hits, c[0])
	print("AREA0 sweep: %d capsule probes" % probes)
	for k: String in hits:
		var h: Array = hits[k]
		var ours: bool = k.contains("ForestFelling") or k.contains("LoggingCamp")
		print("AREA0 %s blocker %s x%d first at %s" % ["FAIL" if ours else "info", k, h[0], h[1]])
		if ours:
			fails += 1
	print("AREA0 RESULT: %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	get_tree().quit(0 if fails == 0 else 1)


func _probe(space: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, o: Vector2, hits: Dictionary, where: String) -> void:
	var g: float = terrain.height_at(o.x, o.y)
	q.transform = Transform3D(Basis(), Vector3(o.x, g + 1.2, o.y))
	for hit in space.intersect_shape(q, 8):
		var c: Object = hit.collider
		if c is Node and (c as Node).name == "Terrain" or (c is Node and String((c as Node).get_path()).ends_with("Terrain/Built")):
			pass
		var key := "%s [%s]" % [String((c as Node).get_path()).replace("/root/", ""), where] if c is Node else "?"
		if key.contains("Terrain"):
			continue
		if not hits.has(key):
			hits[key] = [0, "(%.1f, %.1f)" % [o.x, o.y]]
		hits[key][0] += 1


func _lane_dist(p: Vector2) -> float:
	var best := INF
	for i in lane.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, lane[i], lane[i + 1])
		best = minf(best, c.distance_to(p))
	return best


## Nearest distance (xz) from the lane to an oriented box (transform * aabb): sample the box's
## footprint edges and centre.
func _obb_dist(t: Transform3D, ab: AABB) -> float:
	var best := INF
	for ix in 5:
		for iz in 5:
			for iy in 2:
				var lp := ab.position + ab.size * Vector3(ix / 4.0, iy, iz / 4.0)
				var w := t * lp
				best = minf(best, _lane_dist(Vector2(w.x, w.z)))
	return best


func _shape_aabb(s: Shape3D) -> AABB:
	if s is BoxShape3D:
		var sz := (s as BoxShape3D).size
		return AABB(-sz * 0.5, sz)
	if s is CylinderShape3D:
		var r := (s as CylinderShape3D).radius
		var h := (s as CylinderShape3D).height
		return AABB(Vector3(-r, -h * 0.5, -r), Vector3(2 * r, h, 2 * r))
	if s is CapsuleShape3D:
		var r2 := (s as CapsuleShape3D).radius
		var h2 := (s as CapsuleShape3D).height
		return AABB(Vector3(-r2, -h2 * 0.5, -r2), Vector3(2 * r2, h2, 2 * r2))
	return s.get_debug_mesh().get_aabb()


func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
