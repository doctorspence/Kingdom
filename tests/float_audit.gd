extends Node
## Finds scattered pieces (rocks, slabs, plants, props) that hang in the air: loads a zone,
## then for every MultiMesh instance and every scattered scene compares the bottom of its
## box with the real ground under it (physics ray, ignoring the scatter's own colliders).
## Run windowed (scatters skip building in headless):
##   Godot_console.exe --path . --resolution 640x360 --script res://tests/run.gd -- float_audit [scene]
## Prints FLOAT lines: node, position, gap in meters.

const GAP := 0.6


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[1] if args.size() > 1 else "res://levels/tithelands/tithelands.tscn"
	var scene: Node = load(path).instantiate()
	get_tree().root.add_child(scene)
	for i in 240:
		await get_tree().physics_frame
	var space := (scene as Node3D).get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for b in _all(scene):
		if b is StaticBody3D and b.name == "Colliders":
			skip.append((b as StaticBody3D).get_rid())
	var total := 0
	var bad := {}
	for n in _all(scene):
		if n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			var mm := mmi.multimesh
			if mm == null or mm.mesh == null:
				continue
			var ab := mm.mesh.get_aabb()
			for i in mm.instance_count:
				total += 1
				var t := mmi.global_transform * mm.get_instance_transform(i)
				_test(space, skip, t * ab, _owner_name(mmi), bad)
		elif n is MeshInstance3D and n.get_parent() != null and (_scatter_parent(n) != "" or n.get_parent() is Boulder):
			total += 1
			var mi := n as MeshInstance3D
			_test(space, skip, mi.global_transform * mi.get_aabb(), _owner_name(mi), bad)
	print("AUDIT pieces checked: ", total)
	for k in bad:
		print("AUDIT %-24s floating: %d" % [k, bad[k].size()])
		for e in (bad[k] as Array).slice(0, 40):
			print("BAD %s at (%.1f, %.1f, %.1f) size %.1f gap %.2f" % [k, e[0].x, e[0].y, e[0].z, e[1], e[2]])
	get_tree().quit()


func _test(space: PhysicsDirectSpaceState3D, skip: Array[RID], box: AABB, who: String, bad: Dictionary) -> void:
	if box.size.length() < 0.8 or who.contains("Woods") or who.contains("Oaks"):
		return  # small stuff: not worth a ray; trees are many parts (crowns are meant to be up)
	var c := box.get_center()
	# The land's own height (ZoneTerrain), so a rock's own collider never counts as ground.
	var t := ZoneTerrain.at(get_tree(), c)
	if t == null:
		return
	var hi := -INF
	var lo := INF
	for o: Vector2 in [Vector2.ZERO, Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4),
			Vector2(0.0, -0.45), Vector2(0.0, 0.45), Vector2(-0.45, 0.0), Vector2(0.45, 0.0)]:
		var g := t.ground_y(Vector3(c.x + o.x * box.size.x, 0, c.z + o.y * box.size.z))
		hi = maxf(hi, g)
		lo = minf(lo, g)
	var gap := box.position.y - hi
	if gap > GAP:
		_flag(bad, who + " FLOAT", c, box, gap)
	elif box.position.y - lo > 1.2 and box.size.y > 0.6:
		_flag(bad, who + " OVERHANG", c, box, box.position.y - lo)


func _flag(bad: Dictionary, k: String, c: Vector3, box: AABB, gap: float) -> void:
	if not bad.has(k):
		bad[k] = []
	bad[k].append([c, box.size.length(), gap])


func _owner_name(n: Node) -> String:
	if n.get_parent() is Boulder:
		return "Boulder:" + String(n.get_parent().get_parent().name)
	var s := _scatter_parent(n)
	return s if s != "" else String(n.get_parent().name)


func _scatter_parent(n: Node) -> String:
	var p := n.get_parent()
	while p != null:
		if p.get_script() != null and (p is PlantScatter or String(p.get_script().resource_path).ends_with("scatter.gd")):
			return String(p.name)
		p = p.get_parent()
	return ""


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
