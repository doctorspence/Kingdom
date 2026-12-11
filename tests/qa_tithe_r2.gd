extends Node
## QA (round 2 of the Tithelands overhaul), windowed (the round-2 nodes skip in headless):
##   Godot --path . --resolution 1920x1080 --script res://tests/run.gd -- qa_tithe_r2
## Times the zone load (load + add + until every round-2 node has built), prints each round-2 node's
## build stats and KeepOut violations, every solid body under an overhaul node, and audits the
## OverhaulBushes thinning of the old "Shrubs" scatter: share removed (double thinning would remove ~56%),
## and whether the shrunk shrubs still sit on the ground (no floating, no sinking).

const NODES := ["OverhaulDressing", "OverhaulLights", "OverhaulFields", "OverhaulWalls", "OverhaulCottages", "OverhaulCrows", "OverhaulBushes"]

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var scene: Node3D = load("res://levels/tithelands/tithelands.tscn").instantiate()
	var t_load := Time.get_ticks_msec() - t0
	# "free:A,B" frees those nodes before the zone is added (baseline: e.g. free:OverhaulBushes = unthinned Shrubs).
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("free:"):
			for n in String(a).substr(5).split(","):
				var nd := scene.get_node_or_null(n)
				if nd:
					nd.free()
	get_tree().root.add_child(scene)
	var t_add := Time.get_ticks_msec() - t0
	var worst := 0
	var last := Time.get_ticks_msec()
	var built_at := -1
	for f in 600:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		worst = maxi(worst, now - last)
		last = now
		var b := scene.get_node_or_null("OverhaulBushes")
		var cot := scene.get_node_or_null("OverhaulCottages")
		var wal := scene.get_node_or_null("OverhaulWalls")
		if built_at < 0 and (b == null or int(b.get("patch_count")) > 0) and (cot == null or cot.get_child_count() > 0) and (wal == null or wal.get_child_count() > 0):
			built_at = now - t0
			break
	print("LOADTIME load %d ms, add_child %d ms, every round-2 node built %d ms after the start; longest single frame %d ms" % [t_load, t_add, built_at, worst])
	for i in 120:
		await get_tree().process_frame
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for n in NODES:
		var node := scene.get_node_or_null(n)
		if node == null:
			print("NODE %s missing" % n)
			failures += 1
			continue
		var vv: Variant = node.get("violations")
		var v: PackedStringArray = vv if vv != null else PackedStringArray()
		var nv := v.size()
		var meshes := node.find_children("*", "GeometryInstance3D", true, false).size()
		var shadow := 0
		for g in node.find_children("*", "GeometryInstance3D", true, false):
			if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and (g as GeometryInstance3D).visible:
				shadow += 1
		var tris := 0
		for g in node.find_children("*", "MeshInstance3D", true, false):
			var m := (g as MeshInstance3D).mesh
			if m:
				for s in m.get_surface_count():
					var a := m.surface_get_arrays(s)
					var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
					var vtx: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
					tris += idx.size() / 3 if idx.size() > 0 else vtx.size() / 3
		print("NODE %-17s geometry %4d (shadow-casting %d), %6dk tris (MeshInstance3D only), violations %d %s" % [n, meshes, shadow, tris / 1000, nv, "" if nv == 0 else str(v.slice(0, 4))])
		failures += 1 if nv > 0 else 0
		for body in node.find_children("*", "CollisionObject3D", true, false):
			var co := body as CollisionObject3D
			var shapes := co.find_children("*", "CollisionShape3D", true, false)
			for cs in shapes:
				var gp := (cs as Node3D).global_position
				print("  SOLID %s/%s shape %s at (%.1f, %.1f, %.1f) ground %.2f" % [n, co.name, (cs as CollisionShape3D).shape, gp.x, gp.y, gp.z, terrain.height_at(gp.x, gp.z)])
		for l in node.find_children("*", "Light3D", true, false):
			if (l as Light3D).shadow_enabled:
				print("  SHADOW LIGHT %s" % l.get_path())
	_shrubs(scene, terrain)
	print("%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _shrubs(scene: Node3D, terrain: ZoneTerrain) -> void:
	var node := scene.get_node_or_null("Shrubs")
	if node == null:
		print("SHRUBS none")
		return
	var total := 0
	var zero := 0
	var floating := 0
	var sunk := 0
	var worst_float := 0.0
	var ex: Array = []
	for c in node.find_children("*", "MultiMeshInstance3D", true, false):  # the build may sit under the BakeScene holder
		var mmi := c as MultiMeshInstance3D
		if mmi == null:
			continue
		var mm := mmi.multimesh
		var box := mm.mesh.get_aabb()
		for i in mm.instance_count:
			total += 1
			var t := mmi.global_transform * mm.get_instance_transform(i)
			if t.basis.get_scale().length() < 1e-4:
				zero += 1
				continue
			var lo := INF
			var cx := 0.0
			var cz := 0.0
			for k in 8:
				var wv := t * box.get_endpoint(k)
				lo = minf(lo, wv.y)
				cx += wv.x / 8.0
				cz += wv.z / 8.0
			var g := terrain.height_at(cx, cz)
			var d := lo - g
			if d > 0.1:
				floating += 1
				worst_float = maxf(worst_float, d)
				if ex.size() < 5:
					ex.append("(%.1f,%.1f) %.2f m up" % [cx, cz, d])
			elif d < -0.6:
				sunk += 1
	print("SHRUBS %d instances, %d scaled to zero (%.0f%%; one thinning ~34%%, two ~56%%), %d bottoms > 0.1 m above the ground (worst %.2f) %s, %d sunk > 0.6 m" % [total, zero, 100.0 * zero / maxf(total, 1), floating, worst_float, str(ex), sunk])
	if total > 0 and float(zero) / total > 0.45:
		failures += 1  # thinned twice
	if floating > 0:
		failures += 1  # shrubs left hanging above the ground
