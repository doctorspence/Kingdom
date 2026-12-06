extends Node
## Gullet overhaul area 0 (qa-engineer): do ForestFelling and LoggingCamp build in the right place
## when the Tithelands sits at an offset, and how much do they cost per frame while building?
##  1. Loads tithelands.tscn at an offset (OFFSET) and checks every collision shape of the two
##     nodes sits on the zone's ground near the felled clearing (in zone metres).
##  2. Logs the slowest frames while the zone builds, and times LoggingCamp's one-frame build.
##   Godot_console --headless --path . --script res://tests/run.gd -- area0_stream_check

const OFFSET := Vector3(300, 5, -412)
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("area0_stream_check")
	var scene: Node3D = load("res://levels/tithelands/tithelands.tscn").instantiate()
	scene.position = OFFSET
	var frames: Array[float] = []
	var last := Time.get_ticks_usec()
	get_tree().root.add_child(scene)
	var terrain = scene.get_node("Terrain")
	var ff: Node3D = scene.get_node("ForestFelling")
	var lc: Node3D = scene.get_node("LoggingCamp")
	var n := 0
	while n < 3000 and (float(ff.get("build_ms")) <= 0.0 or lc.get_child_count() == 0):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		n += 1
	for i in 6:
		await get_tree().physics_frame
	_ok(float(ff.get("build_ms")) > 0.0, "ForestFelling finished at an offset (%.0f ms over %d frames, %d stumps, %d trunks)" % [float(ff.get("build_ms")), n, int(ff.get("stump_count")), int(ff.get("trunk_count"))])
	_ok(lc.get_child_count() > 0, "LoggingCamp built at an offset (%d children)" % lc.get_child_count())
	for root: Node3D in [ff, lc]:
		var shapes := 0
		var bad := 0
		for c in root.find_children("*", "CollisionShape3D", true, false):
			shapes += 1
			var g: Vector3 = (c as Node3D).global_position - OFFSET
			var h: float = terrain.height_at(g.x, g.z)
			var off_ground := absf(g.y - h)
			var from_clear := Vector2(g.x, g.z).distance_to(Vector2(-124, -78))
			if off_ground > 3.5 or from_clear > 60.0:
				bad += 1
				if bad <= 5:
					print("    %s at zone (%.1f, %.1f, %.1f): ground %.1f, %.1f m from the clearing" % [c.get_parent().name, g.x, g.y, g.z, h, from_clear])
		_ok(shapes > 0 and bad == 0, "%s: %d collision shapes, all on the zone's ground near the clearing (%d off)" % [root.name, shapes, bad])
		# the drawn meshes go with them (LoggingCamp's merged mesh AABB, in zone metres)
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null and mi.get_parent() == root:
				var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
				var cz := ab.get_center() - OFFSET
				_ok(Vector2(cz.x, cz.z).distance_to(Vector2(-124, -78)) < 40.0, "%s mesh centre at zone (%.1f, %.1f, %.1f)" % [mi.name, cz.x, cz.y, cz.z])
	frames.sort()
	frames.reverse()
	print("  info  slowest frames while the zone built (ms, headless, whole zone): %s" % [frames.slice(0, 8)])
	# ForestFelling alone, from scratch (mesh library cleared): its own per-frame cost.
	ForestFelling._meshes = {}
	ForestFelling._mats = {}
	var f2: Node3D = (load("res://game/world/forest_felling.gd") as GDScript).new()
	f2.set("terrain", terrain)
	var ft: Array[float] = []
	var idle: Array[float] = []
	for k in 20:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		idle.append((Time.get_ticks_usec() - a) / 1000.0)
	idle.sort()
	scene.add_child(f2)
	var fl := Time.get_ticks_usec()
	var fn := 0
	while fn < 3000 and float(f2.get("build_ms")) <= 0.0:
		await get_tree().process_frame
		var nw := Time.get_ticks_usec()
		ft.append((nw - fl) / 1000.0)
		fl = nw
		fn += 1
	var fs := ft.duplicate()
	fs.sort()
	fs.reverse()
	print("  info  idle frame median %.1f ms; ForestFelling alone: %d frames, build_ms %.0f, slowest frames %s" % [idle[10], fn, float(f2.get("build_ms")), [fs.slice(0, 8)]])
	_ok(fs[0] - idle[10] < 16.0, "ForestFelling adds under 16 ms to any frame while building (worst %.1f ms over idle)" % (fs[0] - idle[10]))
	f2.free()
	# LoggingCamp builds in one go: time it alone.
	var script: GDScript = load("res://game/world/logging_camp.gd")
	var times: Array[float] = []
	for k in 3:
		var l2: Node3D = script.new()
		l2.set("terrain", terrain)
		scene.add_child(l2)
		var t0 := Time.get_ticks_usec()
		l2.call("_build")
		times.append((Time.get_ticks_usec() - t0) / 1000.0)
		l2.free()
	print("  info  LoggingCamp._build alone, one frame: %s ms" % [times])
	_ok(times.min() < 33.0, "LoggingCamp builds within 33 ms in one frame (best %.1f ms)" % times.min())
	print("PASS: 0 problem(s)" if _fails == 0 else "FAIL: %d problem(s)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
