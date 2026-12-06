extends Node
## QA probe (Gullet overhaul round 3, area 6 Excavation): look-only dressing vs the area 6 guardrails (AUDIT s.2/s.4).
## Headless OK:
##   Godot --headless --path . --script res://tests/run.gd -- qa_dig_guard
##   Godot --headless --path . --script res://tests/run.gd -- qa_dig_guard selftest   (must report failures)
## Groups checked: DigWorkWest, DigWorkEast, DigStreamBanks, BridgeDress, every "Dig_*" QuarryKit piece, and the
## ropes/arms/boxes of the 5 round-3 hung lanterns (found by position).
## 1. Archer lines: B18/B19 eye (marker + 1.5 m) to a 1 m chest-high (1.1 m) grid on the dig floor; only lines that
##    the real collision leaves clear are counted; each group is cast as a temporary trimesh (layer 20).
## 2. Barrel3/Barrel4: nearest new vertex (horizontal), nearest above knee (0.5 m) - must be >= 2 m / >= 4.5 m;
##    every Light3D in the Gullet within 4.5 m of a barrel.
## 3. Spawns B14..B19y: new vertices 0.3..2.5 m above the marker within 1 m. Captain B17: within 5 m.
## 4. Bridge deck x 25.4..32.6, z -16.6..-15.2: new vertices above deck top + 0.1 m (rail bands z within 0.1 m of
##    -16.65 / -15.15 reported separately).
## 5. Black stone: collision cylinders (pos, r, h) and the stone meshes' AABB round each one.

const LAYER := 1 << 19
const NEW_LAMPS := [[1130, 463, 3.0], [1230, 463, 3.0], [1120, 166, 5.0], [1235, 166, 5.0], [1345, 285, 3.2]]
const DIG_SPAWNS := ["B14_Dig_A", "B15_Dig_B", "B16_Dig_C", "B17_Captain", "B18_Gallery_Archer_A",
		"B19_Gallery_Archer_B", "B19x_Dig_Extra", "B19y_Dig_Maybe"]
const STONES := [[1090, 380, 0.8], [1340, 420, 0.7], [1000, 820, 1.6]]

var fails := 0


func _ready() -> void:
	_run.call_deferred()


func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).visible:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)


func _bad(msg: String) -> void:
	fails += 1
	print("  FAIL ", msg)


func _run() -> void:
	var holder := Node3D.new()
	get_tree().root.add_child(holder)
	var g: Node3D = (load("res://levels/tithelands/props/gullet.tscn") as PackedScene).instantiate()
	holder.add_child(g)
	for i in 150:
		await get_tree().physics_frame
	var selftest := "selftest" in OS.get_cmdline_user_args()
	var spawns := {}
	for m in g.get_node("Spawns").get_children():
		spawns[String(m.name)] = (m as Node3D).global_position
	var barrels := {}
	for b in ["Barrel3", "Barrel4"]:
		barrels[b] = (g.get_node("Barrels/" + b) as Node3D).global_position
	print("barrels ", barrels)

	# ---- Groups of new dressing.
	var groups := {}
	for nm in ["DigWorkWest", "DigWorkEast", "DigStreamBanks", "BridgeDress"]:
		var n := g.get_node_or_null(nm)
		if n == null:
			_bad("group %s not found" % nm)
			continue
		var arr := []
		_meshes(n, arr)
		groups[nm] = arr
	var kit := []
	var lamps := []
	var lamp_pts := []
	for l in NEW_LAMPS:
		var v: Vector3 = Gullet.px(l[0], l[1])
		lamp_pts.append(Vector3(v.x, l[2], v.z))
	for c in g.get_children():
		if not (c is MeshInstance3D):
			continue
		if String(c.name).begins_with("Dig_"):
			kit.append(c)
			continue
		if String(c.name).begins_with("@"):
			var ab: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			for p in lamp_pts:
				var gab := ab.grow(0.2)
				if p.x >= gab.position.x and p.x <= gab.end.x and p.z >= gab.position.z and p.z <= gab.end.z \
						and ab.position.y >= p.y - 0.5 and ab.size.x < 3.3 and ab.size.z < 3.3:
					lamps.append(c)
					break
	groups["QuarryKit Dig_*"] = kit
	groups["NewLanternRigs"] = lamps
	print("QuarryKit pieces %d, new-lantern rig meshes %d" % [kit.size(), lamps.size()])
	if selftest:
		var st := []
		for spec in [[Vector3(52.0, 3.0, -19.0), Vector3(3, 2, 0.1)], [Vector3(41.0, 0.8, -11.6), Vector3(0.4, 0.4, 0.4)],
				[Vector3(29.0, 4.4, -15.9), Vector3(0.3, 0.3, 0.3)], [Vector3(49.5, 0.6, -10.2), Vector3(0.3, 0.6, 0.3)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = spec[1]
			mi.mesh = bm
			mi.position = spec[0]
			g.add_child(mi)
			st.append(mi)
		var lt := OmniLight3D.new()
		lt.position = Vector3(58.0, 1.0, 1.0)
		g.add_child(lt)
		groups["SELFTEST"] = st

	# ---- Archer lines clear of the real collision.
	var space := g.get_world_3d().direct_space_state
	var archers := []
	for k in ["B18_Gallery_Archer_A", "B19_Gallery_Archer_B"]:
		archers.append([k, spawns[k] + Vector3(0, 1.5, 0)])
	var targets: Array[Vector3] = []
	for x in range(31, 68):
		for z in range(-20, 5):
			targets.append(Vector3(x, 1.1, z))
	var free_lines := []
	for a in archers:
		for t in targets:
			var q := PhysicsRayQueryParameters3D.create(a[1], t, 0xFFFFFFFF & ~LAYER)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit.collider is CharacterBody3D:
				free_lines.append([a[0], a[1], t])
	print("archer lines total %d, clear of real collision %d" % [archers.size() * targets.size(), free_lines.size()])

	# ---- Deck top.
	var dq := PhysicsRayQueryParameters3D.create(Vector3(29.0, 8.0, -15.9), Vector3(29.0, 0.0, -15.9))
	var dh := space.intersect_ray(dq)
	var deck_top: float = dh.position.y if not dh.is_empty() else 4.0
	print("deck top (collision) y = %.3f" % deck_top)

	for gname in groups:
		var mis: Array = groups[gname]
		var bodies := []
		var near_b := {}
		var knee_b := {}
		var spawn_hits := {}
		var cap_hits := 0
		var cap_min := 99.0
		var deck_hits := 0
		var deck_rail_band := 0
		var deck_max := -99.0
		var vcount := 0
		for mi in mis:
			var xf: Transform3D = mi.global_transform
			var faces: PackedVector3Array = mi.mesh.get_faces()
			if faces.is_empty():
				continue
			var body := StaticBody3D.new()
			body.collision_layer = LAYER
			body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.backface_collision = true
			sh.set_faces(faces)
			cs.shape = sh
			body.add_child(cs)
			get_tree().root.add_child(body)
			body.global_transform = xf
			bodies.append(body)
			for v in faces:
				var w: Vector3 = xf * v
				vcount += 1
				for b in barrels:
					var bl: Vector3 = barrels[b]
					var d := Vector2(w.x - bl.x, w.z - bl.z).length()
					near_b[b] = minf(near_b.get(b, 999.0), d)
					if w.y > 0.5:
						knee_b[b] = minf(knee_b.get(b, 999.0), d)
						if d < 4.6 and not mi.has_meta(&"qa_told"):
							mi.set_meta(&"qa_told", true)
							print("    above-knee vertex %.2f m from %s: mesh %s at %s, vertex %s" % [d, b, mi.name, _r(mi.global_position), _r(w)])
				for k in DIG_SPAWNS:
					var sp: Vector3 = spawns[k]
					var dy := w.y - sp.y
					if dy > 0.3 and dy < 2.5:
						var d := Vector2(w.x - sp.x, w.z - sp.z).length()
						if d < 1.0:
							spawn_hits[k] = spawn_hits.get(k, 0) + 1
						if k == "B17_Captain" and d < 5.0:
							cap_hits += 1
							cap_min = minf(cap_min, d)
				if w.x > 25.4 and w.x < 32.6 and w.z > -16.6 and w.z < -15.2 and w.y > deck_top + 0.1 and w.y < deck_top + 2.2:
					if w.z < -16.55 or w.z > -15.25:
						deck_rail_band += 1
					else:
						deck_hits += 1
						deck_max = maxf(deck_max, w.y)
		for i in 3:
			await get_tree().physics_frame
		var blocked := {}
		var samples := []
		for l in free_lines:
			var q := PhysicsRayQueryParameters3D.create(l[1], l[2], LAYER)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				blocked[l[0]] = blocked.get(l[0], 0) + 1
				if samples.size() < 6:
					samples.append("%s floor %s hit %s" % [l[0], _r(l[2]), _r(hit.position)])
		print("GROUP %s: meshes %d verts %d | archer lines blocked %s | barrel min %s | above knee %s | spawns<1m %s | captain 5m: %d verts (nearest %.2f) | deck: %d inside (max y %.2f), %d in rail bands" % [
				gname, mis.size(), vcount, blocked, _fmt(near_b), _fmt(knee_b), spawn_hits, cap_hits, cap_min, deck_hits, deck_max, deck_rail_band])
		for s in samples:
			print("    ", s)
		if not blocked.is_empty():
			_bad("%s blocks archer lines %s" % [gname, blocked])
		for b in near_b:
			if near_b[b] < 2.0:
				_bad("%s within 2 m of %s (%.2f)" % [gname, b, near_b[b]])
		for b in knee_b:
			if knee_b[b] < 4.5:
				_bad("%s above knee within 4.5 m of %s (%.2f)" % [gname, b, knee_b[b]])
		if not spawn_hits.is_empty():
			_bad("%s within 1 m of spawns %s" % [gname, spawn_hits])
		if cap_hits > 0:
			_bad("%s inside the Captain's 5 m ring (%d verts, nearest %.2f m)" % [gname, cap_hits, cap_min])
		if deck_hits > 0:
			_bad("%s on the bridge deck (%d verts up to y %.2f)" % [gname, deck_hits, deck_max])
		for b in bodies:
			b.queue_free()
		for i in 2:
			await get_tree().physics_frame

	# ---- Lights near the barrels.
	var lights := []
	_lights(g, lights)
	for b in barrels:
		for lt in lights:
			if String(lt.get_parent().name).begins_with("Barrel"):
				continue
			var d := Vector2(lt.global_position.x - barrels[b].x, lt.global_position.z - barrels[b].z).length()
			if d < 6.0:
				print("  light %s %s at %s range %.1f energy %.2f, %.2f m from %s" % [lt.get_class(), lt.name, _r(lt.global_position), (lt as OmniLight3D).omni_range if lt is OmniLight3D else 0.0, lt.light_energy, d, b])
			if d < 4.5:
				_bad("light %s within 4.5 m of %s (%.2f)" % [lt.get_path(), b, d])
	var near_l := {}
	for b in barrels:
		var best := 99.0
		for lt in lights:
			if String(lt.get_parent().name).begins_with("Barrel"):
				continue
			best = minf(best, Vector2(lt.global_position.x - barrels[b].x, lt.global_position.z - barrels[b].z).length())
		near_l[b] = best
	print("nearest light to barrels ", _fmt(near_l))

	# ---- QuarryKit pieces resting on something: ray down from the box centre, gap from the box bottom to the hit.
	for mi in kit:
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var c := ab.get_center()
		var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, ab.end.y + 0.05, c.z), Vector3(c.x, ab.position.y - 3.0, c.z), 0xFFFFFFFF & ~LAYER)
		var h := space.intersect_ray(q)
		var gap: float = (ab.position.y - h.position.y) if not h.is_empty() else 99.0
		print("  REST %s at %s size %s: bottom-to-floor gap %.2f" % [mi.name, _r(ab.get_center()), _r(ab.size), gap])
		if gap > 0.15:
			_bad("%s floats %.2f m" % [mi.name, gap])

	# ---- Black stone.
	for s in STONES:
		var p: Vector3 = Gullet.px(s[0], s[1])
		var sc: float = s[2]
		var found := false
		for c in g.get_children():
			if c is StaticBody3D and c.get_child_count() == 1 and c.get_child(0) is CollisionShape3D \
					and (c.get_child(0) as CollisionShape3D).shape is CylinderShape3D \
					and Vector2(c.position.x - p.x, c.position.z - p.z).length() < 0.05:
				var cy := (c.get_child(0) as CollisionShape3D).shape as CylinderShape3D
				print("STONE (%.1f, %.1f) cylinder at %s r %.3f h %.3f" % [p.x, p.z, _r(c.position), cy.radius, cy.height])
				found = true
				# main mass = stone-shader mesh with the largest AABB whose centre is within r of the axis
				var best: MeshInstance3D = null
				var best_v := 0.0
				var union := AABB()
				var first := true
				var glow := false
				for m in g.get_children():
					if m is MeshInstance3D and (m as MeshInstance3D).material_override is ShaderMaterial \
							and String(((m as MeshInstance3D).material_override as ShaderMaterial).shader.code).contains("black stone"):
						var ab: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
						var cc := ab.get_center()
						if Vector2(cc.x - p.x, cc.z - p.z).length() < cy.radius * 2.6:
							union = ab if first else union.merge(ab)
							first = false
							if Vector2(cc.x - p.x, cc.z - p.z).length() < cy.radius and ab.get_volume() > best_v:
								best_v = ab.get_volume()
								best = m
				var cyl := AABB(Vector3(p.x - cy.radius, c.position.y - cy.height * 0.5, p.z - cy.radius), Vector3(cy.radius * 2, cy.height, cy.radius * 2))
				if best:
					var ab: AABB = best.global_transform * best.get_aabb()
					var dx0 := cyl.position.x - ab.position.x
					var dx1 := ab.end.x - cyl.end.x
					var dz0 := cyl.position.z - ab.position.z
					var dz1 := ab.end.z - cyl.end.z
					var dtop := ab.end.y - cyl.end.y
					print("   main mass AABB %s..%s ; overhang vs cylinder -x %.2f +x %.2f -z %.2f +z %.2f top %.2f (negative = cylinder pokes out)" % [
							_r(ab.position), _r(ab.end), dx0, dx1, dz0, dz1, dtop])
					for d in [dx0, dx1, dz0, dz1, dtop]:
						if d < -0.3:
							_bad("stone (%.1f, %.1f): collision pokes out of the main mass by %.2f m" % [p.x, p.z, -d])
					# Radial sampling of the real mesh: ray in from outside at 8 directions x 3 heights onto the mass.
					var tmp := StaticBody3D.new()
					tmp.collision_layer = LAYER
					var tcs := CollisionShape3D.new()
					var tsh := ConcavePolygonShape3D.new()
					tsh.backface_collision = true
					tsh.set_faces(best.mesh.get_faces())
					tcs.shape = tsh
					tmp.add_child(tcs)
					get_tree().root.add_child(tmp)
					tmp.global_transform = best.global_transform
					for i in 3:
						await get_tree().physics_frame
					var worst := 99.0
					var misses := 0
					for hy in [0.25, 0.5, 0.8]:
						for k in 8:
							var a := k * TAU / 8.0
							var dir := Vector3(cos(a), 0, sin(a))
							var y: float = c.position.y - cy.height * 0.5 + cy.height * hy
							var from := Vector3(p.x, y, p.z) + dir * 3.0
							var q := PhysicsRayQueryParameters3D.create(from, Vector3(p.x, y, p.z), LAYER)
							q.hit_from_inside = false
							var h := space.intersect_ray(q)
							if h.is_empty():
								misses += 1
								continue
							var rr := Vector2(h.position.x - p.x, h.position.z - p.z).length()
							worst = minf(worst, rr - cy.radius)
					print("   radial: smallest (mesh surface - cylinder radius) %.2f m over 24 rays, %d rays missed the mass" % [worst, misses])
					if worst < -0.3:
						_bad("stone (%.1f, %.1f): cylinder wider than the visible mass by %.2f m" % [p.x, p.z, -worst])
					tmp.queue_free()
				else:
					_bad("stone (%.1f, %.1f): no main mass found" % [p.x, p.z])
				print("   all stone meshes AABB %s..%s" % [_r(union.position), _r(union.end)])
				for lt in lights:
					if lt.global_position.distance_to(p) < 3.0:
						print("   light within 3 m: %s" % lt.get_path())
						glow = true
				if glow:
					_bad("stone (%.1f, %.1f) has a light within 3 m" % [p.x, p.z])
		if not found:
			_bad("no collision cylinder at (%.1f, %.1f)" % [p.x, p.z])
	print("QA_DIG_GUARD RESULT: %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	get_tree().quit(0 if fails == 0 else 1)


func _lights(n: Node, out: Array) -> void:
	if n is Light3D:
		out.append(n)
	for c in n.get_children():
		_lights(c, out)


func _r(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]


func _fmt(d: Dictionary) -> String:
	var s := ""
	for k in d:
		s += "%s=%.2f " % [k, d[k]]
	return s
