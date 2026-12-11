extends Node
## QA probe (Gullet overhaul round 3, area 4 Bandit Camp): look-only dressing vs the camp guardrails.
## Headless OK:
##   Godot --headless --path . --script res://tests/run.gd -- qa_camp_guard
## 1. Archer firing lines: from each deck archer's eye (marker + 1.5 m) to a 1 m grid of chest-high points
##    on the camp floor. For each dressing group a temporary trimesh body (layer 20) is added and every line
##    is cast against it; lines already blocked by the real collision are not counted.
## 2. Powder barrels: nearest dressing vertex (horizontal) to each barrel; nearest above knee (0.5 m).
## 3. Spawns: dressing vertices higher than 0.3 m within 1 m of a floor spawn marker.
## 4. The caller's (B08) sight line to the fire.
## Arg "selftest" adds a 2x2 m sheet right between B12 and the floor (must report blocked lines).

const GROUPS := ["CampCanvas", "Scaffold0", "Scaffold1", "Scaffold2", "StairDressing", "WornLadder", "CampDressing"]
const LAYER := 1 << 19


func _ready() -> void:
	_run.call_deferred()


func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).visible:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)


func _find(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var r := _find(c, nm)
		if r:
			return r
	return null


func _run() -> void:
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 90:
		await get_tree().process_frame
	var gul := scene.get_node("Gullet") as Node3D
	var gt := gul.global_transform
	var spawns := {}
	for m in gul.get_node("Spawns").get_children():
		spawns[String(m.name)] = (m as Node3D).global_position
	var archers := []
	for k in spawns:
		if k.begins_with("B12_") or k.begins_with("B13_"):
			archers.append([k, spawns[k] + Vector3(0, 1.5, 0)])
	var barrels := []
	for b in gul.get_node("Barrels").get_children():
		if String(b.name) in ["Barrel1", "Barrel2"]:
			barrels.append([b.name, (b as Node3D).global_position])
	print("archers ", archers)
	print("barrels ", barrels)
	var space := gul.get_world_3d().direct_space_state
	var targets: Array[Vector3] = []
	for x in range(-12, 27):
		for z in range(-12, 9):
			targets.append(gt * Vector3(x, 1.1, z))
	# Lines already blocked by real collision (walking collision, deck, rails).
	var free_lines := []
	for a in archers:
		for t in targets:
			var q := PhysicsRayQueryParameters3D.create(a[1], t, 0xFFFFFFFF & ~LAYER)
			q.collide_with_areas = false
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit.collider is CharacterBody3D):
				free_lines.append([a[0], a[1], t])
	print("lines total ", archers.size() * targets.size(), "  clear of real collision ", free_lines.size())
	# 5. Hung lanterns in the camp: gap from the top of the rope (lantern + 1.4 m) to whatever is above.
	for l in Gullet.LIGHTS:
		var v: Vector3 = Gullet.px(l[0], l[1])
		if v.x < -15.0 or v.x > 28.0 or v.z < -19.0 or v.z > 9.0:
			continue
		var top := gt * Vector3(v.x, l[3] + 1.4, v.z)
		var q := PhysicsRayQueryParameters3D.create(top, top + Vector3(0, 30, 0), 0xFFFFFFFF & ~LAYER)
		var hit := space.intersect_ray(q)
		var gap: float = (hit.position.y - top.y) if not hit.is_empty() else -1.0
		print("LANTERN local (%.1f, %.1f, %.1f) rope top %.1f -> gap to anything above %.2f m" % [v.x, l[3], v.z, l[3] + 1.4, gap])
	var groups := GROUPS.duplicate()
	if "selftest" in OS.get_cmdline_user_args():
		var sheet := MeshInstance3D.new()
		sheet.name = "SelfTestSheet"
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		sheet.mesh = pm
		gul.add_child(sheet)
		sheet.position = Vector3(-4.0, 3.2, -12.5)
		groups.append("SelfTestSheet")
	for gname in groups:
		var node := _find(gul, gname)
		if node == null:
			print("GROUP %s: NOT FOUND" % gname)
			continue
		var mis := []
		_meshes(node, mis)
		var bodies := []
		var near_b := {}
		var near_knee := {}
		var spawn_hits := []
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
				var loc: Vector3 = gt.affine_inverse() * w
				for b in barrels:
					var bl: Vector3 = gt.affine_inverse() * b[1]
					var d := Vector2(loc.x - bl.x, loc.z - bl.z).length()
					near_b[b[0]] = minf(near_b.get(b[0], 999.0), d)
					if loc.y > 0.5:
						near_knee[b[0]] = minf(near_knee.get(b[0], 999.0), d)
				if loc.y > 0.3:
					for k in spawns:
						if k.begins_with("B12_") or k.begins_with("B13_"):
							continue
						var sl: Vector3 = gt.affine_inverse() * spawns[k]
						if sl.y < 1.0 and Vector2(loc.x - sl.x, loc.z - sl.z).length() < 1.0:
							if not (k in spawn_hits):
								spawn_hits.append(k)
		for i in 3:
			await get_tree().physics_frame
		var blocked := {}
		var samples := {}
		for l in free_lines:
			var q := PhysicsRayQueryParameters3D.create(l[1], l[2], LAYER)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				blocked[l[0]] = blocked.get(l[0], 0) + 1
				if samples.get(l[0], []).size() < (40 if gname == "CampCanvas" else 4):
					var arr: Array = samples.get(l[0], [])
					arr.append("floor %s hit %s" % [_r(gt.affine_inverse() * l[2]), _r(gt.affine_inverse() * hit.position)])
					samples[l[0]] = arr
		# Caller's sight to the fire.
		var caller := ""
		for k in spawns:
			if k.begins_with("B08"):
				var q := PhysicsRayQueryParameters3D.create(spawns[k] + Vector3(0, 1.6, 0), gt * Vector3(6.5, 0.8, -3.0), LAYER)
				caller = "blocked" if not space.intersect_ray(q).is_empty() else "clear"
		print("GROUP %s: meshes %d verts %d | archer lines blocked %s | barrel min dist %s | above knee %s | spawns touched %s | caller->fire %s" % [
				gname, mis.size(), vcount, blocked, _fmt(near_b), _fmt(near_knee), spawn_hits, caller])
		for k in samples:
			for s in samples[k]:
				print("    ", k, " ", s)
		for b in bodies:
			b.queue_free()
		for i in 2:
			await get_tree().physics_frame
	print("QA_CAMP_GUARD DONE")
	get_tree().quit(0)


func _r(v: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]


func _fmt(d: Dictionary) -> String:
	var s := ""
	for k in d:
		s += "%s=%.2f " % [k, d[k]]
	return s
