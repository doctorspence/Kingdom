extends Node
## QA probe (Gullet overhaul areas 1-2): what lies under given screen pixels of a "w" viewpoint.
## Headless OK. Args: at=x,z,h,yaw,pitch px=520,260;500,250  (frame 1280x720, fov 70 keep-height)
## Prints the physics hit and every visual instance whose AABB the ray crosses (nearest first).
##   Godot --headless --path . --script res://tests/run.gd -- qa_ray_probe at=-122,-78,2.2,55,-2 px=520,260

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := PackedFloat32Array([-122, -78, 2.2, 55, -2])
	var pxs: Array[Vector2] = [Vector2(520, 260)]
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("at="):
			at = PackedFloat32Array(Array(s.substr(3).split(",")).map(func(v): return float(v)))
		if s.begins_with("px="):
			pxs.clear()
			for p in s.substr(3).split(";"):
				var xy := p.split(",")
				pxs.append(Vector2(float(xy[0]), float(xy[1])))
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 90:
		await get_tree().process_frame
	var w := Vector3(at[0], 0, at[1])
	var terrain := ZoneTerrain.at(get_tree(), w)
	var pos := Vector3(w.x, terrain.ground_y(w) + at[2], w.z)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player:
		player.global_position = pos - Vector3(0, at[2] - 0.3, 0)
	for i in 30:
		await get_tree().physics_frame
	var basis := Basis.from_euler(Vector3(deg_to_rad(at[4]), deg_to_rad(at[3]), 0))
	var t := tan(deg_to_rad(35.0))
	print("camera at ", pos)
	var vis: Array = []
	_collect(get_tree().root, vis)
	for p in pxs:
		var nx := p.x / 1280.0 * 2.0 - 1.0
		var ny := 1.0 - p.y / 720.0 * 2.0
		var dir := (basis * Vector3(nx * t * 1280.0 / 720.0, ny * t, -1.0)).normalized()
		print("--- pixel ", p, " dir ", dir)
		var q := PhysicsRayQueryParameters3D.create(pos, pos + dir * 300.0)
		var ex: Array[RID] = []
		for k in 4:
			q.exclude = ex
			var hit := get_viewport().world_3d.direct_space_state.intersect_ray(q)
			if not hit:
				break
			print("  physics hit ", hit.position, " d=%.1f " % pos.distance_to(hit.position), hit.collider.get_path())
			ex.append(hit.rid)
		var line := "  ray y / ground y:"
		for dd in range(30, 100, 5):
			var pp := pos + dir * float(dd)
			line += " d%d:%.1f/%.1f" % [dd, pp.y, ZoneTerrain.at(get_tree(), pp).ground_y(pp)]
		print(line)
		var found: Array = []
		for v in vis:
			var gi := v as GeometryInstance3D
			if not gi.is_visible_in_tree():
				continue
			var ab: AABB = gi.global_transform * gi.get_aabb()
			var seg = ab.intersects_segment(pos, pos + dir * 300.0)
			if seg != null:
				found.append([pos.distance_to(seg), gi])
		found.sort_custom(func(a, b): return a[0] < b[0])
		for f in found.slice(0, 14):
			var gi: GeometryInstance3D = f[1]
			var info := ""
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
				var m := (gi as MeshInstance3D).mesh
				info = m.resource_path if m.resource_path != "" else m.get_class()
				var mat := (gi as MeshInstance3D).get_active_material(0)
				if mat is StandardMaterial3D:
					info += " albedo=%s" % (mat as StandardMaterial3D).albedo_color
			print("  d=%.1f  %s  %s  aabb=%s" % [f[0], gi.get_path(), info, gi.global_transform * gi.get_aabb()])
	get_tree().quit()


func _collect(n: Node, out: Array) -> void:
	if n is GeometryInstance3D and not (n is Label3D):
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
