extends Node
## QA audit for the Tithelands overhaul (qa-reviewer, 2026-12-01). Not pass/fail by itself: prints facts.
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_audit [zone_path]
## 1. Every Shrine in the zone: SpawnPoint transform, collision shape, what the new (r 0.8) and the old
##    (r 0.4) cylinder overlap besides the ground, and whether a player capsule fits at the SpawnPoint.
## 2. Every Light3D under OverhaulDressing / OverhaulLights: shadow flag, energy, range, position.
## 3. Every solid dressing body: its position and footprint, and the distance to the intro's final keys.

var zone: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "res://levels/tithelands/tithelands.tscn"
	for a in args.slice(1):
		if String(a).begins_with("res://"):
			path = a
	zone = load(path).instantiate()
	get_tree().root.add_child(zone)
	await _frames(40)
	print("QA zone ", path)
	_shrines()
	_lights()
	_solids()
	print("QA done")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _is_ground(n: Node) -> bool:
	var cur := n
	while cur != null and cur != zone:
		var nm := String(cur.name)
		if nm == "Terrain" or nm.contains("Terrain") or nm.contains("Ground") or nm.contains("Floor"):
			return true
		cur = cur.get_parent()
	return false


func _overlaps(xf: Transform3D, shape: Shape3D, exclude: Array[RID]) -> PackedStringArray:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = xf
	q.exclude = exclude
	q.collide_with_areas = false
	var out := PackedStringArray()
	for r in zone.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var c := r.collider as Node
		if c == null or _is_ground(c):
			continue
		out.append(String(zone.get_path_to(c)))
	return out


func _shrines() -> void:
	for n in zone.find_children("*", "Node3D", true, false):
		if not (n is Shrine):
			continue
		var s := n as Node3D
		var sp := s.get_node_or_null("SpawnPoint") as Node3D
		var body := s.get_node_or_null("Body") as StaticBody3D
		var cs := s.get_node_or_null("Body/CollisionShape3D") as CollisionShape3D
		var shape := cs.shape as CylinderShape3D if cs else null
		print("SHRINE %s at (%.1f, %.1f, %.1f) spawn_local=%s spawn_rot=%s shape r=%.2f h=%.2f y=%.2f model=%s" % [
			zone.get_path_to(s), s.global_position.x, s.global_position.y, s.global_position.z,
			str(sp.position) if sp else "none", str(sp.rotation_degrees) if sp else "-",
			shape.radius if shape else -1.0, shape.height if shape else -1.0, cs.position.y if cs else -1.0,
			str(s.get_node_or_null("Model") != null)])
		var ex: Array[RID] = []
		if body:
			ex.append(body.get_rid())
		if shape:
			var lift := Vector3(0, 0.1, 0)  # just off the ground so a flat floor doesn't count
			var big := CylinderShape3D.new()
			big.radius = shape.radius
			big.height = shape.height - 0.2
			var small := CylinderShape3D.new()
			small.radius = 0.4
			small.height = 1.7
			var o_new := _overlaps(Transform3D(s.global_basis, s.global_position + Vector3(0, big.height * 0.5, 0) + lift), big, ex)
			var o_old := _overlaps(Transform3D(s.global_basis, s.global_position + Vector3(0, small.height * 0.5, 0) + lift), small, ex)
			print("  new cylinder overlaps: %s" % str(o_new))
			print("  old cylinder overlaps: %s" % str(o_old))
			# A ring of player capsules round the shrine at 1.2 m: can you walk right round it?
			var cap := CapsuleShape3D.new()
			cap.radius = 0.35
			cap.height = 1.8
			var blocked := 0
			for i in 12:
				var a := TAU * i / 12.0
				var p := s.global_position + Vector3(cos(a), 0, sin(a)) * 1.25 + Vector3(0, 1.05, 0)
				if not _overlaps(Transform3D(Basis.IDENTITY, p), cap, []).is_empty():
					blocked += 1
			print("  player ring r 1.25: %d/12 spots blocked (by anything but the ground)" % blocked)
		if sp:
			var cap := CapsuleShape3D.new()
			cap.radius = 0.35
			cap.height = 1.8
			var hit := _overlaps(Transform3D(Basis.IDENTITY, sp.global_position + Vector3(0, 1.0, 0)), cap, [])
			print("  player capsule at SpawnPoint: %s" % ("clear" if hit.is_empty() else str(hit)))


func _lights() -> void:
	var total := 0
	var shadowed := 0
	for root_name in ["OverhaulDressing", "OverhaulLights"]:
		var root := zone.get_node_or_null(root_name)
		if root == null:
			continue
		for l in root.find_children("*", "Light3D", true, false):
			var lt := l as Light3D
			total += 1
			if lt.shadow_enabled:
				shadowed += 1
			var rng := (lt as OmniLight3D).omni_range if lt is OmniLight3D else ((lt as SpotLight3D).spot_range if lt is SpotLight3D else 0.0)
			print("LIGHT %s/%s shadow=%s energy=%.2f range=%.1f at (%.1f, %.1f, %.1f) visible=%s" % [root_name, root.get_path_to(lt), str(lt.shadow_enabled), lt.light_energy, rng, lt.global_position.x, lt.global_position.y, lt.global_position.z, str(lt.visible)])
	var zone_shadow := 0
	for l in zone.find_children("*", "Light3D", true, false):
		if (l as Light3D).shadow_enabled and not (l is DirectionalLight3D):
			zone_shadow += 1
	print("LIGHTS overhaul total=%d shadowed=%d | zone-wide non-directional shadowed=%d" % [total, shadowed, zone_shadow])


func _solids() -> void:
	var dress := zone.get_node_or_null("OverhaulDressing")
	var lights := zone.get_node_or_null("OverhaulLights")
	for root in [dress, lights]:
		if root == null:
			continue
		for b in (root as Node).find_children("*", "CollisionObject3D", true, false):
			var cb := b as CollisionObject3D
			var top := cb as Node
			while top.get_parent() != root:
				top = top.get_parent()
			var shapes := ""
			for c in cb.find_children("*", "CollisionShape3D", true, false):
				var cs := c as CollisionShape3D
				if cs.shape:
					var aabb := cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
					shapes += " [%.1f..%.1f, %.1f..%.1f, y %.1f..%.1f]" % [aabb.position.x, aabb.end.x, aabb.position.z, aabb.end.z, aabb.position.y, aabb.end.y]
			print("SOLID %s %s%s" % [root.name, top.name, shapes])
