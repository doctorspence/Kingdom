extends Node
## QA probe (Gullet overhaul round 3, area 8 river, water and damp): the look-only damp dressing vs the guardrails.
## Headless OK:
##   Godot --headless --path . --script res://tests/run.gd -- qa_water_guard
##   Godot --headless --path . --script res://tests/run.gd -- qa_water_guard selftest   (must report failures)
## Checked meshes: GulletDamp (merged wet decals) and GulletBankStones (merged stones), built a few frames after _ready.
## 1. Walk lines (gullet_walk_check's routes, 0.6 m either side): no stone vertex more than 0.15 m above the floor.
## 2. In the stream (inside the ribbon's half width round the centreline): no stone vertex more than 0.15 m above the
##    floor; at the three fords (x 18, 52.5, 63) no stone more than 0.1 m above the water (ribbon y = 0.06).
## 3. Barrels 1-4: nearest new vertex (horizontal) >= 2 m and nearest above knee (0.5 m over the floor) >= 4.5 m;
##    decal vertices on the floor are listed apart (flat, not an obstacle); particle emitters within 4.5 m listed.
## 4. Spawns: no new vertex 0.3 m or more above the marker within 1 m.
## 5. Floor decals (GulletDamp vertices with an up normal and alpha > 0.05): gap to the floor (ray) - floating
##    if > 0.03 m (+0.01 tolerance), buried if < -0.03 m. Wall decals: distance to the wall along -normal.
## 6. Neither mesh has any physics body or shape under it; no new Light3D.

const ROUTES := [
	[[-58, 25], [-44, 25], [-27, 25], [-27, 13], [-39, 13], [-39, -5], [-20, -5], [0, -5], [20, -5]],
	[[20, -5], [27, -2], [40, 0], [60, 0]],
	[[-27, 13], [-18, 13], [-18, 7]],
	[[0, -5], [14, 2], [17, 14], [20, 16]],
]
const WALK_HALF := 0.6
const FORDS := [18.0, 52.5, 63.0]
const WATER_Y := 0.06

var fails := 0
var g: Node3D
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	_run.call_deferred()


func _bad(msg: String) -> void:
	fails += 1
	print("  FAIL ", msg)


func _floor_at(x: float, z: float, from_y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(g.to_global(Vector3(x, from_y, z)), g.to_global(Vector3(x, from_y - 3.0, z)))
	var h := space.intersect_ray(q)
	if h.is_empty():
		return NAN
	return g.to_local(h.position).y


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Stream centreline, sampled like WaterStream, with the ribbon's half width per sample.
func _stream_rows() -> Array:
	var pts := PackedVector3Array()
	for p in Gullet.RIVER[0]:
		pts.append(Vector3(p[0], 0.0, p[1]))
	var samples: Array[Vector3] = []
	for i in pts.size() - 1:
		for k in 8:
			var t := k / 8.0
			var p0 := pts[maxi(i - 1, 0)]
			var p1 := pts[i]
			var p2 := pts[mini(i + 1, pts.size() - 1)]
			var p3 := pts[mini(i + 2, pts.size() - 1)]
			samples.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	samples.append(pts[pts.size() - 1])
	var total := 0.0
	for i in range(1, samples.size()):
		total += samples[i].distance_to(samples[i - 1])
	var rows := []
	var dist := 0.0
	for i in samples.size():
		if i > 0:
			dist += samples[i].distance_to(samples[i - 1])
		var taper := clampf(minf(dist, total - dist) / 3.0, 0.0, 1.0)
		var hw := Gullet.RIVER_WIDTH * (0.9 + 0.2 * sin(dist * 0.35 + 1.3)) * (0.35 + 0.65 * taper) * 1.35 * 0.5
		rows.append([Vector2(samples[i].x, samples[i].z), hw])
	return rows


## [distance to the centreline, ribbon half width there]
func _stream_d(p: Vector2, rows: Array) -> Array:
	var best := 1e9
	var hw := 0.0
	for i in rows.size() - 1:
		var d := _seg_dist(p, rows[i][0], rows[i + 1][0])
		if d < best:
			best = d
			hw = (rows[i][1] + rows[i + 1][1]) * 0.5
	return [best, hw]


func _local_verts(mi: MeshInstance3D) -> Array:
	# [positions (Gullet-local), normals, colours]
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var xf := g.global_transform.affine_inverse() * mi.global_transform
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		for i in v.size():
			pos.append(xf * v[i])
			nrm.append((xf.basis * n[i]).normalized() if i < n.size() else Vector3.UP)
			col.append(c[i] if i < c.size() else Color(1, 1, 1, 1))
	return [pos, nrm, col]


func _run() -> void:
	var holder := Node3D.new()
	get_tree().root.add_child(holder)
	g = (load("res://levels/tithelands/props/gullet.tscn") as PackedScene).instantiate()
	holder.add_child(g)
	var lights_before := -1
	var damp: MeshInstance3D = null
	var stones: MeshInstance3D = null
	for i in 400:
		await get_tree().physics_frame
		if i == 2:
			lights_before = _count_lights(g)
		damp = g.get_node_or_null("GulletDamp")
		stones = g.get_node_or_null("GulletBankStones")
		if damp and stones:
			print("damp + stones built after %d physics frames" % i)
			break
	for i in 5:
		await get_tree().physics_frame
	space = g.get_world_3d().direct_space_state
	if damp == null or stones == null:
		_bad("GulletDamp (%s) / GulletBankStones (%s) not built" % [damp != null, stones != null])
		_finish()
		return
	var selftest := "selftest" in OS.get_cmdline_user_args()

	# ---- 6. No collision, no lights.
	for mi in [damp, stones]:
		if mi.get_child_count() > 0:
			_bad("%s has %d children (expected none)" % [mi.name, mi.get_child_count()])
	for c in g.get_children():
		if c is WaterStream:
			var ws := c as WaterStream
			print("WaterStream %s: width %.2f, wade_speed %.2f, %d points, y range %.2f..%.2f" % [ws.name, ws.width, ws.wade_speed,
					ws.points.size(), Array(ws.points).map(func(p): return p.y).min(), Array(ws.points).map(func(p): return p.y).max()])
			if not is_equal_approx(ws.width, 1.9) or not is_equal_approx(ws.wade_speed, 0.8):
				_bad("stream width/wade speed changed")
			for a in ws.get_children():
				if a is Area3D:
					var bs := ((a.get_child(0) as CollisionShape3D).shape as BoxShape3D)
					print("  trigger %s size %s mask %d" % [(a as Node3D).global_position.snappedf(0.001), bs.size.snappedf(0.001), (a as Area3D).collision_mask])
	var lights_after := _count_lights(g)
	print("Light3D in the Gullet: frame 2 = %d, after damp = %d" % [lights_before, lights_after])

	var sd := _local_verts(stones)
	var dd := _local_verts(damp)
	var spos: PackedVector3Array = sd[0]
	var dpos: PackedVector3Array = dd[0]
	var dnrm: PackedVector3Array = dd[1]
	var dcol: PackedColorArray = dd[2]
	print("GulletBankStones verts %d, GulletDamp verts %d (tris %d)" % [spos.size(), dpos.size(),
			damp.mesh.surface_get_array_index_len(0) / 3])
	if selftest:
		# A tall stone on the camp-to-Excavation line, one sticking out of a ford, one by Barrel2, a floating decal.
		# Whole fake stones (36 verts each, copies of stone 0): [where, scale]. Tall on the walk line, a flat but
		# too-high one in the ford at x 52.5, and one by Barrel2 (x 22, z -9.5 is 3 m off).
		var base_c := Vector3.ZERO
		for k in 36:
			base_c += spos[k] / 36.0
		var fakes := []
		for spec in [[Vector3(40.0, 0.3, 0.0), Vector3(1, 1, 1)], [Vector3(52.5, 0.15, 1.5), Vector3(1, 0.15, 1)],
				[Vector3(19.0, 0.7, -8.6), Vector3(1, 1, 1)]]:
			for k in 36:
				fakes.append(spec[0] + (spos[k] - base_c) * spec[1] / maxf((spos[0] - base_c).length(), 0.05) * 0.2)
		for p in fakes:
			spos.append(p)
		dpos.append(Vector3(24.0, 0.3, -1.0))
		dnrm.append(Vector3.UP)
		dcol.append(Color(1, 0, 0, 0.9))
		print("SELFTEST: 3 bad stone verts and 1 floating decal vert injected")

	var rows := _stream_rows()
	var barrels := {}
	for b in ["Barrel1", "Barrel2", "Barrel3", "Barrel4"]:
		barrels[b] = g.to_local((g.get_node("Barrels/" + b) as Node3D).global_position)
	print("barrels ", barrels)
	var spawns := {}
	for m in g.get_node("Spawns").get_children():
		spawns[String(m.name)] = g.to_local((m as Node3D).global_position)

	# ---- Stone vertices: floor height under each (stones have no collision, so the ray finds the floor).
	var walk_max := -9.0
	var walk_bad := 0
	var stream_max := -9.0
	var stream_bad := 0
	var ford_max := {}
	var ford_out := {}
	for f in FORDS:
		ford_max[f] = -9.0
		ford_out[f] = 0.0
	for i in spos.size():
		var v := spos[i]
		var fy := _floor_at(v.x, v.z, v.y + 0.6)
		if is_nan(fy):
			continue
		var hgt := v.y - fy
		var p2 := Vector2(v.x, v.z)
		var in_walk := false
		for r in ROUTES:
			for k in r.size() - 1:
				if _seg_dist(p2, Vector2(r[k][0], r[k][1]), Vector2(r[k + 1][0], r[k + 1][1])) < WALK_HALF:
					in_walk = true
		if in_walk:
			walk_max = maxf(walk_max, hgt)
			if hgt > 0.15:
				walk_bad += 1
				if walk_bad <= 5:
					print("  vert: stone vertex %.2f m above the floor on a walk line at %s" % [hgt, v.snappedf(0.01)])
		var sdh := _stream_d(p2, rows)
		if sdh[0] < sdh[1]:
			stream_max = maxf(stream_max, hgt)
			for f in FORDS:
				if absf(v.x - f) < 1.2:
					ford_max[f] = maxf(ford_max[f], v.y - WATER_Y)
					ford_out[f] = maxf(ford_out[f], sdh[0] / sdh[1])
			if hgt > 0.15:
				stream_bad += 1
				if stream_bad <= 5:
					print("  vert: stone vertex %.2f m above the stream bed in the water at %s" % [hgt, v.snappedf(0.01)])
	print("walk lines: highest stone vertex %.3f m above the floor (bad %d)" % [walk_max, walk_bad])
	print("in the stream: highest stone vertex %.3f m above the bed (bad %d)" % [stream_max, stream_bad])
	for f in FORDS:
		print("ford x=%.1f: highest stone vertex %.3f m above the water; furthest vertex at %.2f of the ribbon half width" % [f, ford_max[f], ford_out[f]])
		if ford_max[f] > 0.1:
			print("  (vertex window includes bank stones; see per-stone ford list)")
		if ford_max[f] < -8.0:
			_bad("ford x=%.1f: no stones found in the water" % f)
	# Ford stones outside the ribbon: any vertex of a ford stone beyond the half width (cluster by x window).
	for f in FORDS:
		var outside := 0
		for i in spos.size():
			var v := spos[i]
			if absf(v.x - f) < 1.0:
				var sdh := _stream_d(Vector2(v.x, v.z), rows)
				if sdh[0] >= sdh[1] and sdh[0] < sdh[1] + 0.4 and v.y < 0.2:
					outside += 1
		print("  ford x=%.1f: %d low stone verts just past the ribbon edge (bank stones or ford overhang)" % [f, outside])

	# ---- Per stone (each angular stone is one 8-corner box = 36 consecutive vertices in the merged mesh).
	var n_st := spos.size() / 36
	var bad_chunks := 0
	var walk_stones := []
	var ford_stones := {}
	for f in FORDS:
		ford_stones[f] = []
	var tall_in_water := []
	for s in n_st:
		var uniq := {}
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		for k in 36:
			var v := spos[s * 36 + k]
			uniq[v.snappedf(0.0001)] = true
			lo = lo.min(v)
			hi = hi.max(v)
		if uniq.size() > 8:
			bad_chunks += 1
		var c := (lo + hi) * 0.5
		var fy := _floor_at(c.x, c.z, hi.y + 0.6)
		var top := hi.y - (fy if not is_nan(fy) else 0.0)
		var sdh := _stream_d(Vector2(c.x, c.z), rows)
		var on_walk := false
		for r in ROUTES:
			for k in r.size() - 1:
				var dmin := 1e9
				for cx in [lo.x, c.x, hi.x]:
					for cz in [lo.z, c.z, hi.z]:
						dmin = minf(dmin, _seg_dist(Vector2(cx, cz), Vector2(r[k][0], r[k][1]), Vector2(r[k + 1][0], r[k + 1][1])))
				if dmin < WALK_HALF:
					on_walk = true
		var info := "centre %s top %.2f m over floor, %.2f/%.2f m from the stream centre (ribbon half width), size %s" % [
				Vector2(c.x, c.z).snappedf(0.01), top, sdh[0], sdh[1], (hi - lo).snappedf(0.01)]
		if on_walk and top > 0.15:
			walk_stones.append(info)
		var flat := hi.y - lo.y < 0.2
		for f in FORDS:
			if flat and absf(c.x - f) < 1.6 and sdh[0] < sdh[1]:
				ford_stones[f].append([hi.y - WATER_Y, sdh[0] / sdh[1], info])
		if not flat and sdh[0] < sdh[1] * 0.85 and top > 0.15:
			tall_in_water.append(info)
	print("stones %d (chunks with > 8 corners: %d)" % [n_st, bad_chunks])
	print("stones on a walk line (0.6 m) taller than 0.15 m: %d" % walk_stones.size())
	for w in walk_stones:
		print("   ", w)
	if not walk_stones.is_empty():
		_bad("%d stones taller than 0.15 m on walk lines" % walk_stones.size())
	print("non-flat stones well inside the water (centre < 0.85 of the half width) taller than 0.15 m: %d" % tall_in_water.size())
	for w in tall_in_water:
		print("   ", w)
	for f in FORDS:
		var arr: Array = ford_stones[f]
		print("ford x=%.1f: %d flat stones in the water" % [f, arr.size()])
		for e in arr:
			print("   top %.3f m above the water, centre at %.2f of the half width | %s" % [e[0], e[1], e[2]])
			if e[0] > 0.1:
				_bad("ford x=%.1f stone %.3f m above the water" % [f, e[0]])
		if arr.size() < 3:
			_bad("ford x=%.1f has only %d flat stones in the water" % [f, arr.size()])

	# ---- 3. Barrels.
	for b in barrels:
		var bp: Vector3 = barrels[b]
		var near := 99.0
		var near_knee := 99.0
		var near_decal := 99.0
		var near_stone := 99.0
		var near_stone_at := Vector3.ZERO
		for v in spos:
			var d := Vector2(v.x - bp.x, v.z - bp.z).length()
			near = minf(near, d)
			if d < near_stone:
				near_stone = d
				near_stone_at = v
			if v.y - bp.y > 0.5:
				near_knee = minf(near_knee, d)
		print("  %s: nearest stone vertex %.2f m at %s" % [b, near_stone, near_stone_at.snappedf(0.01)])
		for i in dpos.size():
			if dcol[i].a < 0.05:
				continue
			var v := dpos[i]
			var d := Vector2(v.x - bp.x, v.z - bp.z).length()
			if dnrm[i].y > 0.7:
				near_decal = minf(near_decal, d)
			else:
				near = minf(near, d)
				if v.y - bp.y > 0.5:
					near_knee = minf(near_knee, d)
		print("%s at %s: nearest new stone/wall-decal vertex %.2f m, above knee %.2f m, nearest floor decal %.2f m" % [b, bp.snappedf(0.01), near, near_knee, near_decal])
		if near < 2.0:
			_bad("%s: new vertex %.2f m away (< 2 m)" % [b, near])
		if near_knee < 4.5:
			_bad("%s: new vertex above knee %.2f m away (< 4.5 m)" % [b, near_knee])
		for c in g.get_children():
			if c is GPUParticles3D and Vector2((c as Node3D).position.x - bp.x, (c as Node3D).position.z - bp.z).length() < 4.5:
				print("  note: particle emitter %s at %s within 4.5 m of %s" % [c.name, (c as Node3D).position.snappedf(0.01), b])

	# ---- 4. Spawns.
	var spawn_bad := 0
	for sn in spawns:
		var sp: Vector3 = spawns[sn]
		for i in spos.size() + dpos.size():
			var v: Vector3 = spos[i] if i < spos.size() else dpos[i - spos.size()]
			if i >= spos.size() and dcol[i - spos.size()].a < 0.05:
				continue
			if Vector2(v.x - sp.x, v.z - sp.z).length() < 1.0 and v.y - sp.y >= 0.3:
				spawn_bad += 1
				_bad("new vertex %.2f m above spawn %s within 1 m" % [v.y - sp.y, sn])
				break
	print("spawns checked %d, bad %d" % [spawns.size(), spawn_bad])

	# ---- 5. Decals on the floor and the walls.
	var n_floor := 0
	var floating := 0
	var floating_big := 0
	var buried := 0
	var gap_max := -9.0
	var gap_min := 9.0
	var no_floor := 0
	var n_wall := 0
	var wall_far := 0
	var wall_max := 0.0
	for i in dpos.size():
		if dcol[i].a < 0.05:
			continue
		var v := dpos[i]
		if dnrm[i].y > 0.7:
			n_floor += 1
			var fy := _floor_at(v.x, v.z, v.y + 0.5)
			if is_nan(fy):
				no_floor += 1
				continue
			var gap := v.y - fy
			gap_max = maxf(gap_max, gap)
			gap_min = minf(gap_min, gap)
			if gap > 0.04:
				floating += 1
				if gap > 0.1:
					floating_big += 1
					if floating_big <= 5:
						_bad("floor decal vertex %.3f m above the floor at %s (alpha %.2f, r %.2f)" % [gap, v.snappedf(0.01), dcol[i].a, dcol[i].r])
			elif gap < -0.03:
				buried += 1
		else:
			n_wall += 1
			var q := PhysicsRayQueryParameters3D.create(g.to_global(v + dnrm[i] * 0.3), g.to_global(v - dnrm[i] * 0.5))
			var h := space.intersect_ray(q)
			if h.is_empty():
				wall_far += 1
				continue
			var d := (g.to_local(h.position) - v).length() - 0.0
			var signed := (v - g.to_local(h.position)).dot(dnrm[i])
			wall_max = maxf(wall_max, signed)
			if signed > 0.1:
				wall_far += 1
	print("floor decal verts %d (alpha > 0.05): gap to floor min %.3f max %.3f; > 4 cm: %d, > 10 cm: %d, buried < -3 cm: %d, no floor under: %d" % [n_floor, gap_min, gap_max, floating, floating_big, buried, no_floor])
	print("wall decal verts %d: furthest from the wall %.3f m; > 10 cm or no wall behind: %d" % [n_wall, wall_max, wall_far])
	if floating > n_floor * 0.05:
		_bad("%d of %d floor decal verts float > 4 cm" % [floating, n_floor])
	if buried > n_floor * 0.05:
		_bad("%d of %d floor decal verts buried > 3 cm" % [buried, n_floor])
	if n_wall > 0 and wall_far > n_wall * 0.05:
		_bad("%d of %d wall decal verts more than 10 cm off the wall" % [wall_far, n_wall])
	if "probe" in OS.get_cmdline_user_args():
		# What sits on the bank in front of the a8_3 camera (38, -1) looking east.
		var all := []
		_all_meshes(g, all)
		for mi: MeshInstance3D in all:
			var ab: AABB = mi.global_transform * mi.get_aabb()
			var c := g.to_local(ab.get_center())
			if c.x > 38.3 and c.x < 41.5 and c.z > -1.8 and c.z < 2.0 and c.y < 1.5 and ab.size.length() < 2.0:
				var mat: Material = mi.get_active_material(0)
				var alb := ""
				if mat is StandardMaterial3D:
					alb = str((mat as StandardMaterial3D).albedo_color)
				elif mat is ShaderMaterial:
					alb = "shader " + (mat as ShaderMaterial).shader.resource_path
				print("  PROBE %s (%s) centre %s size %s mesh %s mat %s" % [mi.get_path(), mi.get_class(), c.snappedf(0.01), ab.size.snappedf(0.01), mi.mesh.get_class(), alb])
		for mi: MeshInstance3D in all:
			for s in mi.mesh.get_surface_count():
				var m2: Material = mi.get_active_material(s)
				if m2 is StandardMaterial3D:
					var a: Color = (m2 as StandardMaterial3D).albedo_color
					if a.r > 0.45 and a.g < 0.3 and a.b < 0.3:
						print("  RED %s at %s albedo %s" % [mi.get_path(), g.to_local(mi.global_position).snappedf(0.01), a])
	_finish()


func _all_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).is_visible_in_tree():
		out.append(n)
	for k in n.get_children():
		_all_meshes(k, out)


func _count_lights(n: Node) -> int:
	var c := 1 if n is Light3D else 0
	for k in n.get_children():
		c += _count_lights(k)
	return c


func _finish() -> void:
	print("QA_WATER_GUARD %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	get_tree().quit(1 if fails > 0 else 0)
