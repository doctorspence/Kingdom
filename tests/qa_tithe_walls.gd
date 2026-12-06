extends Node
## QA (round 2 of the Tithelands overhaul): the StoneWalls SLUMPS refactor.
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_walls [raid]
## 1. Old (HEAD 4c2eb50) wall runs vs new runs, per line: every metre of wall that changed height or vanished
##    OUTSIDE a SLUMPS circle is listed (a stub < 2 m dropped next to a slump opens the wall further than planned).
## 2. Each slump: what the new runs give there (open / lowered height) and the collider top there.
## 3. Visible stone vs colliders (built walls): stone above knee height with no collider ("walk-through"),
##    and collider tops far above or below the stones ("invisible wall").
## 4. "raid": the four tithe_overhaul_check raids with the new colliders, then with the HEAD colliders swapped in.

var zone: Node3D
var terrain: SculptedTerrain
var walls: Node3D
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	zone = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(zone)
	await _frames(40)
	terrain = zone.get_node("Terrain")
	walls = zone.get_node("StoneWalls")
	_compare_runs()
	_slumps()
	_stone_vs_colliders()
	if "raid" in OS.get_cmdline_user_args():
		await _raids()
	print("%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## HEAD's runs_of (before the refactor): no slumps.
func _old_runs(w: Dictionary) -> Array:
	var pts: PackedVector2Array = w.points
	var height := float(w.get("height", 1.1))
	var gate := int(w.get("gate", -1))
	var ruin := float(w.get("ruin", 0.0))
	var rrng := RandomNumberGenerator.new()
	rrng.seed = hash(pts)
	var walked := 0.0
	var bucket := -1
	var fallen := false
	var runs: Array = []
	var run := PackedVector2Array()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 0.25))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var gap := i == gate and k > n / 2 - 7 and k < n / 2 + 7
			walked += 0.25
			if ruin > 0.0 and int(walked / 2.5) != bucket:
				bucket = int(walked / 2.5)
				fallen = rrng.randf() < ruin
			gap = gap or fallen
			if StoneWalls._free(terrain, p) and not gap:
				run.append(p)
			elif run.size() > 0:
				runs.append(run)
				run = PackedVector2Array()
	if run.size() > 0:
		runs.append(run)
	var out: Array = []
	for r in runs:
		if r.size() < 8:
			continue
		out.append([r, height * (rrng.randf_range(0.35, 1.0) if ruin > 0.0 else 1.0)])
	return out


## Height of the wall at each 0.25 m sample point (key = rounded point), 0 where there is none.
func _height_map(runs: Array) -> Dictionary:
	var m := {}
	for r in runs:
		for p: Vector2 in r[0]:
			m[Vector2i(roundi(p.x * 8.0), roundi(p.y * 8.0))] = float(r[1])
	return m


func _in_slump(p: Vector2, margin: float) -> bool:
	for s in StoneWalls.SLUMPS:
		if p.distance_to(Vector2(s[0], s[1])) < float(s[2]) + margin:
			return true
	return false


func _compare_runs() -> void:
	var lines := StoneWalls.lines_of(terrain.land)
	var outside := 0
	var inside_changed := 0
	for li in lines.size():
		var w: Dictionary = lines[li]
		var old := _height_map(_old_runs(w))
		var new := _height_map(StoneWalls.runs_of(terrain, w))
		var keys := old.keys()
		for k in new.keys():
			if not old.has(k):
				keys.append(k)
		var changed_out := 0
		var opened_out := 0
		var raised := 0
		var spots: Array = []
		for k: Vector2i in keys:
			var ho: float = old.get(k, 0.0)
			var hn: float = new.get(k, 0.0)
			if is_equal_approx(ho, hn):
				continue
			var p := Vector2(k.x / 8.0, k.y / 8.0)
			if hn > ho + 0.001:
				raised += 1
			if _in_slump(p, 0.0):
				inside_changed += 1
				continue
			changed_out += 1
			if hn == 0.0:
				opened_out += 1
			if spots.size() < 4:
				spots.append("(%.1f,%.1f) %.2f->%.2f" % [p.x, p.y, ho, hn])
		if changed_out > 0 or raised > 0:
			print("  WALLDIFF line %d: %.2f m changed outside the slump circles (%.2f m of it opened), %d samples RAISED; e.g. %s" % [li, changed_out * 0.25, opened_out * 0.25, raised, ", ".join(spots)])
		outside += changed_out
		if raised > 0:
			failures += 1
	print("WALLS samples changed inside slump circles: %d (%.1f m); outside: %d (%.2f m)" % [inside_changed, inside_changed * 0.25, outside, outside * 0.25])


func _boxes() -> Array:
	var out: Array = []  # [CollisionShape3D, top y, center xz, half len]
	var body := walls.get_node_or_null("WallColliders")
	if body == null:
		return out
	for c in body.get_children():
		var cs := c as CollisionShape3D
		var b := cs.shape as BoxShape3D
		out.append([cs, cs.global_position.y + b.size.y * 0.5, Vector2(cs.global_position.x, cs.global_position.z), b.size.z * 0.5, b.size.y])
	return out


func _slumps() -> void:
	var boxes := _boxes()
	var lines := StoneWalls.lines_of(terrain.land)
	for si in StoneWalls.SLUMPS.size():
		var s: Array = StoneWalls.SLUMPS[si]
		var c := Vector2(s[0], s[1])
		var g := terrain.height_at(c.x, c.y)
		# nearest new-run sample and its height
		var best_h := -1.0
		var best_d := INF
		var orig_h := 0.0
		for w in lines:
			for r in StoneWalls.runs_of(terrain, w):
				for p: Vector2 in r[0]:
					var d := p.distance_to(c)
					if d < best_d:
						best_d = d
						best_h = r[1]
			for r in _old_runs(w):
				for p: Vector2 in r[0]:
					if p.distance_to(c) < 0.3:
						orig_h = r[1]
		var col_top := -1.0
		for bx in boxes:
			if (bx[2] as Vector2).distance_to(c) < 0.6:
				col_top = float(bx[1]) - g
		var open_len := 0.0
		print("SLUMP %d (%.1f,%.1f) r %.1f share %.2f: wall there before %.2f m; nearest new wall sample %.2f m away, height %.2f; collider top above ground at centre %s" % [si, c.x, c.y, s[2], s[3], orig_h, best_d, best_h, "none (open)" if col_top < 0.0 else "%.2f m" % col_top])


## Bins every StoneWalls stone vertex into 0.5 m cells; compares with the colliders.
func _stone_vs_colliders() -> void:
	var cells := {}  # Vector2i -> max y
	for mi in walls.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var xf := (mi as MeshInstance3D).global_transform
		for si in m.get_surface_count():
			var verts: PackedVector3Array = m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in verts:
				var wv := xf * v
				var k := Vector2i(floori(wv.x * 2.0), floori(wv.z * 2.0))
				cells[k] = maxf(cells.get(k, -1e9), wv.y)
	var space := zone.get_world_3d().direct_space_state
	var sph := SphereShape3D.new()
	sph.radius = 0.12
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sph
	q.collide_with_areas = false
	var body := walls.get_node("WallColliders") as CollisionObject3D
	var walk_through := 0
	var wt_near_slump := 0
	var examples: Array = []
	for k: Vector2i in cells:
		var cx := (k.x + 0.5) / 2.0
		var cz := (k.y + 0.5) / 2.0
		var g := terrain.height_at(cx, cz)
		var top: float = cells[k] - g
		if top < 0.45:
			continue  # low stones, rubble: walking over them is fine
		# test at knee height, at the cell centre
		q.transform = Transform3D(Basis(), Vector3(cx, g + 0.35, cz))
		var hit := false
		for r in space.intersect_shape(q, 8):
			if r.collider == body:
				hit = true
				break
		if not hit:
			walk_through += 1
			if _in_slump(Vector2(cx, cz), 1.5):
				wt_near_slump += 1
				if examples.size() < 6:
					examples.append("(%.2f,%.2f) stone top %.2f" % [cx, cz, top])
	print("WALLS stone cells above 0.45 m with no collider at knee height (cell centre, r 0.12): %d in all, %d within 1.5 m of a slump %s" % [walk_through, wt_near_slump, str(examples)])
	# Collider tops vs stone tops, at every box centre (+-0.5 m).
	var too_high := 0
	var too_low := 0
	var ex2: Array = []
	for bx in _boxes():
		var c: Vector2 = bx[2]
		var g := terrain.height_at(c.x, c.y)
		var vis := -1e9
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var k := Vector2i(floori(c.x * 2.0) + dx, floori(c.y * 2.0) + dz)
				if cells.has(k):
					vis = maxf(vis, cells[k])
		if vis < -1e8:
			too_high += 1
			ex2.append("box at (%.1f,%.1f) has no stone" % [c.x, c.y])
			continue
		var d: float = float(bx[1]) - vis
		if d > 0.4:
			too_high += 1
			if ex2.size() < 6:
				ex2.append("(%.1f,%.1f) collider %.2f above stones" % [c.x, c.y, d])
		elif d < -0.45:
			too_low += 1
	print("WALLS %d boxes: %d collider tops > 0.4 m above the stones (invisible wall), %d > 0.45 m below them %s" % [_boxes().size(), too_high, too_low, str(ex2)])
	if too_high > 0:
		failures += 1


# ---- raid A/B: new colliders vs HEAD colliders ---------------------------------------------

func _old_colliders() -> void:
	var body := walls.get_node("WallColliders")
	for c in body.get_children():
		body.remove_child(c)
		c.free()
	for w in StoneWalls.lines_of(terrain.land):
		for rr in _old_runs(w):
			var r: PackedVector2Array = rr[0]
			var height: float = rr[1]
			var s := PackedFloat32Array([0.0])
			for i in range(1, r.size()):
				s.append(s[i - 1] + r[i].distance_to(r[i - 1]))
			var total := s[s.size() - 1]
			var start := 0.0
			while start < total - 0.01:
				var end := minf(start + 24.0, total)
				var c := start
				while c < end - 0.2:
					var c1 := minf(c + 3.0, end)
					var a: Vector2 = walls._at(r, s, c)
					var b: Vector2 = walls._at(r, s, c1)
					var m: Vector2 = (a + b) * 0.5
					var shape := BoxShape3D.new()
					shape.size = Vector3(0.6, height + 0.3, maxf(a.distance_to(b), 0.3))
					var cs := CollisionShape3D.new()
					cs.shape = shape
					cs.position = Vector3(m.x, terrain.height_at(m.x, m.y) + (height + 0.3) * 0.5 - 0.1, m.y)
					cs.rotation.y = atan2(b.x - a.x, b.y - a.y)
					body.add_child(cs)
					c = c1
				start = end


func _raid(seed_value: int) -> Array:
	var camp := zone.get_node("Places/Camp") as Camp
	var raids := camp.raids
	raids._rng.seed = seed_value
	raids.start_raid(4)
	var bearing: float = raids.bearing
	var list: Array = raids.raiders.duplicate()
	var times: Array = []
	times.resize(list.size())
	times.fill(-1.0)
	var frames := 0
	var left := list.size()
	while frames < 90 * 60 and left > 0:
		await get_tree().physics_frame
		frames += 1
		raids.strength = 100.0
		for i in list.size():
			var e = list[i]
			if times[i] < 0.0 and is_instance_valid(e):
				var d: Vector3 = e.global_position - camp.global_position
				d.y = 0.0
				if d.length() <= CampRaids.DRAIN_RADIUS:
					times[i] = frames / 60.0
					left -= 1
	raids.end_raid(&"fled")
	await _frames(3)
	return [bearing, times]


func _raids() -> void:
	var camp := zone.get_node("Places/Camp") as Camp
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	WorldState.set_flag(Camp.FLAG_CLAIMED, true)
	WorldState.set_flag(Camp.FLAG_COLD, false)
	if player:
		player.global_position = Vector3(-120, terrain.height_at(-120, -60) + 0.2, -60)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if (e as Node3D).global_position.distance_to(camp.global_position) < 60.0:
			e.queue_free()
	await _frames(3)
	var seeds := {}
	for s in range(1, 200):
		var r := RandomNumberGenerator.new()
		r.seed = s
		var qd := int(r.randf() * 360.0 / 90.0)
		if not seeds.has(qd):
			seeds[qd] = s
		if seeds.size() == 4:
			break
	var new_runs: Array = []
	for qd in seeds:
		new_runs.append(await _raid(seeds[qd]))
	_old_colliders()
	await _frames(5)
	var diff := 0
	var i := 0
	for qd in seeds:
		var old: Array = await _raid(seeds[qd])
		var mine: Array = new_runs[i]
		i += 1
		print("RAID bearing=%.0f new walls %s | HEAD walls %s" % [old[0], str(mine[1]), str(old[1])])
		for k in (old[1] as Array).size():
			var to: float = old[1][k]
			var tn: float = mine[1][k]
			if (to >= 0.0) != (tn >= 0.0) or absf(to - tn) > 0.5:
				diff += 1
	print("%s  raid march with the new walls equals HEAD walls (%d raiders differ)" % ["ok  " if diff == 0 else "FAIL", diff])
	if diff > 0:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
