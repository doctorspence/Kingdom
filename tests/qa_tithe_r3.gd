extends Node
## QA (round 3 of the Tithelands overhaul), windowed (the verges, cottages and bushes skip in headless):
##   Godot --path . --resolution 1920x1080 --script res://tests/run.gd -- qa_tithe_r3 [norelief]
## 1. Load time: zone load + add until every round-2/3 node has built (incl. OverhaulVerges).
## 2. Every overhaul node: geometry, shadow casters, KeepOut violations, solid bodies, lights (shadowed?), particles.
## 3. Terrain relief (T1): the relief alone (dh) is recomputed from the terrain's own baked masks with relief.gd on a
##    zero grid (relief only adds dh, independent of the height under it), so the no-relief ground = ground - dh.
##    Reports max |dh| and slope at the spawn row, the shrine, the Camp Hearth, every enemy spawn marker, every
##    Places child, the intro corridor, the wall lines and the roads; and every dressing item whose footprint sits
##    on uneven relief (could float or bury at one edge).
## `norelief` swaps the land for tests/qa_tithe_norelief_land.gd (the relief off), for A/B.
## Exit code = number of failures (relief inside a protected area, KeepOut violations, load > 20 s).

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const Relief := preload("res://levels/tithelands/overhaul/r3_ground/relief.gd")
const Dressing := preload("res://levels/tithelands/overhaul/overhaul_dressing.gd")
const NODES := ["OverhaulDressing", "OverhaulLights", "OverhaulFields", "OverhaulWalls", "OverhaulCottages", "OverhaulCrows", "OverhaulBushes", "OverhaulVerges"]
const FLAT_TOL := 0.01   # m of relief allowed inside a protected area

var failures := 0
var scene: Node3D
var terrain: SculptedTerrain
var dh := PackedFloat32Array()
var n := 0
var half := 0.0
var cell := 1.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var norelief := "norelief" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	if norelief:
		(scene.get_node("Terrain") as SculptedTerrain).land_script = load("res://tests/qa_tithe_norelief_land.gd")
	var t_load := Time.get_ticks_msec() - t0
	get_tree().root.add_child(scene)
	var t_add := Time.get_ticks_msec() - t0
	var built_at := -1
	var worst := 0
	var last := Time.get_ticks_msec()
	for f in 1200:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		worst = maxi(worst, now - last)
		last = now
		var b := scene.get_node_or_null("OverhaulBushes")
		var v := scene.get_node_or_null("OverhaulVerges")
		var cot := scene.get_node_or_null("OverhaulCottages")
		var wal := scene.get_node_or_null("OverhaulWalls")
		if (b == null or int(b.get("patch_count")) > 0) and (v == null or int(v.get("patch_count")) > 0) \
				and (cot == null or cot.get_child_count() > 0) and (wal == null or wal.get_child_count() > 0):
			built_at = now - t0
			break
	print("LOADTIME load %d ms, add_child %d ms, every overhaul node built %d ms after the start; longest single frame %d ms" % [t_load, t_add, built_at, worst])
	if built_at < 0 or built_at > 20000:
		failures += 1
		print("FAIL load: not built within 20 s")
	for i in 90:
		await get_tree().process_frame
	terrain = scene.get_node("Terrain")
	_nodes()
	if norelief:
		print("norelief run: relief checks skipped")
	else:
		_relief()
	print("QA_R3 %s: %d failure(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)


func _nodes() -> void:
	for nm in NODES:
		var node := scene.get_node_or_null(nm)
		if node == null:
			print("NODE %s missing" % nm)
			failures += 1
			continue
		var vv: Variant = node.get("violations")
		var v: PackedStringArray = vv if vv != null else PackedStringArray()
		var geo := node.find_children("*", "GeometryInstance3D", true, false)
		var shadow := 0
		for g in geo:
			if (g as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and (g as GeometryInstance3D).visible:
				shadow += 1
		var parts := node.find_children("*", "GPUParticles3D", true, false).size() + node.find_children("*", "CPUParticles3D", true, false).size()
		var lights := node.find_children("*", "Light3D", true, false)
		var shl := 0
		for l in lights:
			if (l as Light3D).shadow_enabled:
				shl += 1
		print("NODE %-17s geometry %4d (shadow-casting %d), particles %d, lights %d (shadowed %d), violations %d %s" % [nm, geo.size(), shadow, parts, lights.size(), shl, v.size(), "" if v.is_empty() else str(v.slice(0, 6))])
		if not v.is_empty():
			failures += 1
		for body in node.find_children("*", "CollisionObject3D", true, false):
			for cs in (body as Node).find_children("*", "CollisionShape3D", true, false):
				var gp := (cs as Node3D).global_position
				print("  SOLID %s/%s at (%.1f, %.1f, %.1f)" % [nm, body.name, gp.x, gp.y, gp.z])
	# The old Shrubs scatter: OverhaulBushes thins only its DIRECT MultiMesh children; when plant_scatter loads its
	# build from the BakeScene cache they sit one level down, inside the "holder".
	var sh := scene.get_node_or_null("Shrubs")
	if sh:
		var direct := 0
		var inst := 0
		var in_area := 0
		for c in sh.get_children():
			if c is MultiMeshInstance3D:
				direct += 1
		for m in sh.find_children("*", "MultiMeshInstance3D", true, false):
			var mm := (m as MultiMeshInstance3D).multimesh
			if mm:
				inst += mm.instance_count
				for i in mm.instance_count:
					var o := (m as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i).origin
					if Rect2(-120.0, 20.0, 215.0, 160.0).has_point(Vector2(o.x, o.z)):
						in_area += 1
		print("SHRUBS direct MultiMesh children %d, children %s, MultiMesh instances (recursive) %d, near the overhaul area %d" % [direct, str(sh.get_children().map(func(c): return c.name)), inst, in_area])
	var ver := scene.get_node_or_null("OverhaulVerges")
	if ver:
		print("VERGES plants %d roots %d litter %d patches %d tris %d" % [ver.plant_count, ver.root_count, ver.litter_count, ver.patch_count, ver.triangles])


# ---- relief --------------------------------------------------------------------------------

func _relief() -> void:
	n = terrain.get("_n")
	half = terrain.get("_half")
	cell = terrain.cell
	var zero := PackedFloat32Array()
	zero.resize(n * n)
	var places: Array = []
	var pr := terrain.get_node(terrain.pad_root)
	for c in pr.get_children():
		if c is Node3D:
			places.append(Vector2((c as Node3D).position.x, (c as Node3D).position.z))
	dh = Relief.apply(terrain.land, zero, terrain.get("_rd"), terrain.get("_rw"), terrain.get("_td"), terrain.get("_pm"), terrain.get("_fp"), n, half, cell, places)
	var mx := 0.0
	var cnt := 0
	var vals: Array = []
	for i in dh.size():
		if dh[i] != 0.0:
			cnt += 1
			vals.append(absf(dh[i]))
			mx = maxf(mx, absf(dh[i]))
	vals.sort()
	var p50: float = vals[vals.size() / 2] if vals.size() > 0 else 0.0
	var p99: float = vals[int(vals.size() * 0.99)] if vals.size() > 0 else 0.0
	print("RELIEF cells changed %d, |dh| median %.3f, p99 %.3f, max %.3f m" % [cnt, p50, p99, mx])
	# sanity: terrain.height_at - dh should equal the no-relief bake; print a sample so the norelief run can compare
	for q in [Vector2(9.0, 110.3), Vector2(0.0, 100.0), Vector2(-30.0, 60.0), Vector2(20.0, 140.0)]:
		print("RELIEF sample (%.1f, %.1f): ground %.3f, dh %.3f, no-relief %.3f" % [q.x, q.y, terrain.height_at(q.x, q.y), _dh(q.x, q.y), terrain.height_at(q.x, q.y) - _dh(q.x, q.y)])
	# protected areas
	_area("spawn row (-2.8..2.8, 120.4) r4", func(p: Vector2) -> bool: return _seg_d(p, Vector2(-2.8, 120.4), Vector2(2.8, 120.4)) <= 4.0, true)
	_area("shrine paving (-9,116) r6", func(p: Vector2) -> bool: return p.distance_to(Vector2(-9, 116)) <= 6.0, true)
	_area("Camp Hearth (40,128) r16", func(p: Vector2) -> bool: return p.distance_to(Vector2(40, 128)) <= 16.0, true)
	for m in scene.get_node("EnemySpawns").get_children():
		if m is Node3D:
			var mp := Vector2((m as Node3D).global_position.x, (m as Node3D).global_position.z)
			if Relief.BOX.grow(10.0).has_point(mp):
				_area("enemy spawn %s (%.0f,%.0f) r5" % [m.name, mp.x, mp.y], func(p: Vector2) -> bool: return p.distance_to(mp) <= 5.0, true)
	for c in pr.get_children():
		if c is Node3D:
			var cp := Vector2((c as Node3D).position.x, (c as Node3D).position.z)
			if Relief.BOX.grow(10.0).has_point(cp):
				var r := 2.5
				if c.has_meta("pad"):
					var pad: Vector2 = c.get_meta("pad")
					r = maxf(pad.x, pad.y) * 0.5
				# by design hollows may reach to 1.5 m of a Places child (relief.gd discs): info only, listed when > 0
				_area("Places/%s (%.0f,%.0f) r%.1f" % [c.name, cp.x, cp.y, r], func(p: Vector2) -> bool: return p.distance_to(cp) <= r, false, false)
	_area("intro corridor x -3..3, z -41..85", func(p: Vector2) -> bool: return p.x >= -3.0 and p.x <= 3.0 and p.y >= -41.0 and p.y <= 85.0, false)
	_area("intro corridor x -3..1, z 103..121", func(p: Vector2) -> bool: return p.x >= -3.0 and p.x <= 1.0 and p.y >= 103.0 and p.y <= 121.0, false)
	var wl: Array = terrain.land.walls
	_area("within 1.0 m of a wall line", func(p: Vector2) -> bool:
		for w: Dictionary in wl:
			var pts: PackedVector2Array = w.points
			for k in pts.size() - 1:
				if _seg_d(p, pts[k], pts[k + 1]) <= 1.0:
					return true
		return false, true)
	var rd: PackedFloat32Array = terrain.get("_rd")
	var rw: PackedFloat32Array = terrain.get("_rw")
	_area("road surface (centre to half width)", func(p: Vector2) -> bool:
		var i := _idx(p.x, p.y)
		return rd[i] <= rw[i], true)
	_area("road shoulder (half width .. +2 m)", func(p: Vector2) -> bool:
		var i := _idx(p.x, p.y)
		return rd[i] > rw[i] and rd[i] <= rw[i] + 2.0, false)
	_slopes()
	_intro()
	_items()


func _idx(x: float, z: float) -> int:
	var ix := clampi(roundi((x + half) / cell), 0, n - 1)
	var iz := clampi(roundi((z + half) / cell), 0, n - 1)
	return iz * n + ix


func _dh(x: float, z: float) -> float:
	var fx := clampf((x + half) / cell, 0.0, n - 1.001)
	var fz := clampf((z + half) / cell, 0.0, n - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var a := lerpf(dh[iz * n + ix], dh[iz * n + ix + 1], tx)
	var b := lerpf(dh[(iz + 1) * n + ix], dh[(iz + 1) * n + ix + 1], tx)
	return lerpf(a, b, tz)


func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Max |dh| over the grid points inside `inside` (only the relief box is scanned). `strict`: fail above FLAT_TOL.
func _area(label: String, inside: Callable, strict: bool, verbose := true) -> void:
	var b := Relief.BOX
	var mx := 0.0
	var at := Vector2.ZERO
	var pts := 0
	var z := b.position.y
	while z <= b.end.y:
		var x := b.position.x
		while x <= b.end.x:
			var p := Vector2(x, z)
			if inside.call(p):
				pts += 1
				var v := absf(dh[_idx(x, z)])
				if v > mx:
					mx = v
					at = p
			x += cell
		z += cell
	var bad := strict and mx > FLAT_TOL
	if bad:
		failures += 1
	if verbose or bad or (mx > FLAT_TOL and not strict):
		print("%s %-48s max |dh| %.3f m%s (%d points)" % ["FAIL" if bad else "ok  ", label, mx, " at (%.0f, %.0f)" % [at.x, at.y] if mx > 0.0 else "", pts])


## Ground slope (final ground) at the spawn row, the shrine and the hearth; the plan asks < 3 deg.
func _slopes() -> void:
	for s in [["spawn row", Vector2(-2.8, 120.4), Vector2(2.8, 120.4), 4.0], ["shrine", Vector2(-9, 116), Vector2(-9, 116), 6.0], ["hearth", Vector2(40, 128), Vector2(40, 128), 6.0]]:
		var worst := 0.0
		var worst0 := 0.0
		var wat := Vector2.ZERO
		var a: Vector2 = s[1]
		var bb: Vector2 = s[2]
		var r: float = s[3]
		var z := minf(a.y, bb.y) - r
		while z <= maxf(a.y, bb.y) + r:
			var x := minf(a.x, bb.x) - r
			while x <= maxf(a.x, bb.x) + r:
				if _seg_d(Vector2(x, z), a, bb) <= r:
					var gx := (terrain.height_at(x + 0.5, z) - terrain.height_at(x - 0.5, z))
					var gz := (terrain.height_at(x, z + 0.5) - terrain.height_at(x, z - 0.5))
					var sl := rad_to_deg(atan(Vector2(gx, gz).length()))
					if sl > worst:
						worst = sl
						wat = Vector2(x, z)
					var gx0 := gx - (_dh(x + 0.5, z) - _dh(x - 0.5, z))
					var gz0 := gz - (_dh(x, z + 0.5) - _dh(x, z - 0.5))
					worst0 = maxf(worst0, rad_to_deg(atan(Vector2(gx0, gz0).length())))
				x += 0.5
			z += 0.5
		# fail only if the relief made it worse than the old ground (a steeper old edge, e.g. the road ditch, is not ours)
		var bad := worst >= 3.0 and worst > worst0 + 0.2
		print("%s slope %-10s max %.2f deg at (%.1f, %.1f); without the relief %.2f deg" % ["FAIL" if bad else "ok  ", s[0], worst, wat.x, wat.y, worst0])
		if bad:
			failures += 1


## Every dressing item: the relief's height range under a 1.5 m footprint (x its scale). > 0.12 m means one edge
## of a prop placed at its centre height may float or sink (look at it in a shot). Info, not a failure.
func _items() -> void:
	var listed := 0
	for data in Dressing.DATA:
		if not data.has_method("groups"):
			continue
		var groups: Array = data.groups()
		for g: Array in groups:
			for it: Array in g[3]:
				var opts: Dictionary = it[5] if it.size() > 5 else {}
				var sc: float = opts.get("scale", 1.0)
				var p := Vector2(float(it[1]), float(it[2])).rotated(-deg_to_rad(float(g[2]))) + Vector2(float(g[0]), float(g[1]))
				var r := 1.5 * sc
				var lo := INF
				var hi := -INF
				for k in 9:
					var a := TAU * k / 8.0
					var rr := 0.0 if k == 8 else r
					var v := _dh(p.x + cos(a) * rr, p.y + sin(a) * rr)
					lo = minf(lo, v)
					hi = maxf(hi, v)
				if hi - lo > 0.12:
					listed += 1
					print("UNEVEN %s at (%.1f, %.1f): relief range %.2f m under r %.1f" % [String(it[0]).get_file(), p.x, p.y, hi - lo, r])
	print("UNEVEN dressing items on relief > 0.12 m: %d" % listed)


## The intro's last flight comes down the player's own line (game/cinematic/intro_route.gd "country", zone "player"):
## keys at 96/70/46/26/10 m ahead of the spawn, floor +3.4/3.1/2.8/2.5/2.2 m over the spawn, camera 1.7 m above that.
## Prints the lowest clearance over the ground along x = -2.8 (spawn_first) and x = 0, with and without the relief.
func _intro() -> void:
	var keys := [[-96.0, 3.4], [-70.0, 3.1], [-46.0, 2.8], [-26.0, 2.5], [-10.0, 2.2], [0.0, 0.0]]
	var sy := terrain.height_at(-2.8, 120.4)
	for px in [-2.8, 0.0]:
		var lo := INF
		var lo0 := INF
		var at := 0.0
		for k in keys.size() - 1:
			var z := float(keys[k][0])
			while z < float(keys[k + 1][0]) - 0.01:
				var t := (z - float(keys[k][0])) / (float(keys[k + 1][0]) - float(keys[k][0]))
				var cam := sy + lerpf(float(keys[k][1]), float(keys[k + 1][1]), t) + 1.7
				var wz := 120.4 + z
				var g := terrain.height_at(px, wz)
				if cam - g < lo:
					lo = cam - g
					at = wz
				lo0 = minf(lo0, cam - (g - _dh(px, wz)))
				z += 0.5
		print("INTRO line x %.1f: lowest camera clearance %.2f m (at z %.0f); without the relief %.2f m" % [px, lo, at, lo0])
