extends RefCounted
## Lays a fence along a polyline of corners (docs/tithelands_overhaul/ROUND2_PLAN.md, "Shared interface").
## The format is documented in overhaul_dressing.gd. What this file does:
##  - Sections are laid end to end along each segment. A section mesh has a post at BOTH ends (post centres are
##    HINTS.pitch apart), so every section but the last of a segment is built from a copy of the mesh with the end post
##    cut away; the next section's start post stands in its place. The result is ONE post per joint and per corner.
##  - Every section of a segment is stretched a little along its length (never more than ~20 percent) so the segment
##    holds a whole number of sections, instead of a stubby last one.
##  - A corner post belongs to the segment that STARTS there; the segment before it ends its rails at that post and
##    drops its own end post (unless the next segment is open, fallen, or the run ends there: then it keeps it).
##  - Sections follow the ground slope (pitch along the segment); fallen/leaning sections are rolled about their length
##    and rested on the ground.
##  - All sections of a run are merged into one mesh (one draw call per material), unless the run is solid:
##    then each section also gets a box collider.
## No randomness: the same corners always give the same fence.

## Measured from the section meshes (vertex dump): pitch = distance between the end post centres, cull = a triangle
## whose smallest x is at or beyond this belongs to the end post, surfs = the surfaces that hold posts.
const HINTS := {
	"CO07_garden_fence": {"pitch": 2.4, "cull": 1.10, "surfs": [0]},
	"ST13_horse_fence_section": {"pitch": 3.0, "cull": 1.40, "surfs": [0]},
}
const FALL_DEG := 80.0
const SINK := 0.03
## Sections tilt this fraction of the ground slope (half: the posts stay plumb enough and nothing grows taller than the keep-out limit).
const SLOPE_FOLLOW := 0.5


## Returns {} if the entry cannot be built, else {node, sections, boxes: [AABB world, ...], solid}.
static func build(entry: Array, ps: PackedScene, file: String, terrain: ZoneTerrain, cache: Dictionary) -> Dictionary:
	var corners: Array = entry[1]
	var opts: Dictionary = entry[2] if entry.size() > 2 else {}
	var closed: bool = opts.get("closed", false)
	var solid: bool = opts.get("solid", false)
	var gaps: Array = opts.get("gaps", [])
	var fallen: Array = opts.get("fallen", [])
	var lean: Dictionary = opts.get("lean", {})
	var fall_sign: float = float(opts.get("fall_sign", 1.0))
	if corners.size() < 2:
		return {}
	var base := file.get_file().get_basename()
	var info := _source(ps, base, cache)
	if info.is_empty():
		return {}
	var pitch: float = info.pitch
	var nseg := corners.size() if closed else corners.size() - 1
	var secs: Array = []  # [cut(bool), Transform3D (world)]
	var boxes: Array = []
	for i in nseg:
		if i in gaps:
			continue
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % corners.size()]
		var seg_len := a.distance_to(b)
		if seg_len < 0.2:
			continue
		var dir := (b - a) / seg_len
		var yaw := atan2(-dir.y, dir.x)
		var n := maxi(1, roundi(seg_len / pitch))
		var q := seg_len / float(n)
		var s := q / pitch
		var has_next := closed or i + 1 < nseg
		var next_i := (i + 1) % nseg
		# The segment keeps its end post when nothing after it will stand a start post there.
		var keep_end := (not has_next) or (next_i in gaps) or (next_i in fallen)
		var roll := 0.0
		if i in fallen:
			roll = FALL_DEG * fall_sign
		elif lean.has(i):
			roll = float(lean[i])
		for k in n:
			var p0 := a + dir * (q * k)
			var p1 := a + dir * (q * (k + 1))
			var pm := (p0 + p1) * 0.5
			var h0 := terrain.height_at(p0.x, p0.y)
			var h1 := terrain.height_at(p1.x, p1.y)
			var hm := terrain.height_at(pm.x, pm.y)
			var cut := not (k == n - 1 and keep_end) and roll == 0.0
			if roll != 0.0:
				cut = false  # a laid-down piece keeps both posts
			var slope := atan2(h1 - h0, q) * SLOPE_FOLLOW
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), slope) * Basis(Vector3.RIGHT, deg_to_rad(roll)) * Basis.from_scale(Vector3(s, 1.0, 1.0))
			var y := (h0 + h1) * 0.5 - SINK
			if roll != 0.0:
				# Rest the lowest corner of the tipped section on the lowest ground under it.
				var low := INF
				var ab: AABB = info.aabb
				for cx in 2:
					for cy in 2:
						for cz in 2:
							var corner := ab.position + Vector3(ab.size.x * cx, ab.size.y * cy, ab.size.z * cz)
							low = minf(low, (basis * corner).y)
				y = minf(minf(h0, h1), hm) - low - SINK * 0.5
			var xf := Transform3D(basis, Vector3(pm.x, y, pm.y))
			secs.append([cut, xf, roll != 0.0])
			var wb: AABB = xf * (info.aabb as AABB)
			boxes.append(wb)
	if secs.is_empty():
		return {}
	# Merge: one surface per source surface, vertices in the run node's local space (node at the first corner).
	var origin := Vector3((corners[0] as Vector2).x, 0.0, (corners[0] as Vector2).y)
	var acc: Array = []
	for si in info.surf_count:
		acc.append({"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "tan": PackedFloat32Array(), "col": PackedColorArray(), "idx": PackedInt32Array()})
	for sec in secs:
		var xf: Transform3D = sec[1]
		xf.origin -= origin
		var variant: Array = info.cut if sec[0] else info.full
		for si in info.surf_count:
			_append(acc[si], variant[si], xf)
	var mesh := ArrayMesh.new()
	for si in info.surf_count:
		var d: Dictionary = acc[si]
		if (d.v as PackedVector3Array).is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = d.v
		if not (d.n as PackedVector3Array).is_empty():
			arrays[Mesh.ARRAY_NORMAL] = d.n
		if not (d.tan as PackedFloat32Array).is_empty():
			arrays[Mesh.ARRAY_TANGENT] = d.tan
		if not (d.col as PackedColorArray).is_empty():
			arrays[Mesh.ARRAY_COLOR] = d.col
		if not (d.uv as PackedVector2Array).is_empty():
			arrays[Mesh.ARRAY_TEX_UV] = d.uv
		arrays[Mesh.ARRAY_INDEX] = d.idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, info.mats[si])
	var node := Node3D.new()
	node.position = origin
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 100.0
	node.add_child(mi)
	if solid and info.has("box"):
		var body := StaticBody3D.new()
		body.name = "Body"
		for sec in secs:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = info.box_size
			cs.shape = bx
			var xf2: Transform3D = sec[1]
			xf2.origin -= origin
			cs.transform = xf2 * Transform3D(Basis.IDENTITY, info.box_pos)
			body.add_child(cs)
		node.add_child(body)
	return {"node": node, "sections": secs.size(), "boxes": boxes, "solid": solid}


## Everything measured once per section scene: full and end-post-cut arrays per surface, materials, bounds, collider.
static func _source(ps: PackedScene, base: String, cache: Dictionary) -> Dictionary:
	var key := "fence_src:" + base
	if cache.has(key):
		return cache[key]
	var out := {}
	var inst := ps.instantiate()
	var mis := inst.find_children("*", "MeshInstance3D", true, false)
	if not mis.is_empty():
		var mi := mis[0] as MeshInstance3D
		var m := mi.mesh
		var hint: Dictionary = HINTS.get(base, {})
		var ab := m.get_aabb()
		out["aabb"] = ab
		out["pitch"] = float(hint.get("pitch", ab.size.x))
		out["surf_count"] = m.get_surface_count()
		var full: Array = []
		var cut: Array = []
		var mats: Array = []
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			if arr[Mesh.ARRAY_INDEX] == null or (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				var seq := PackedInt32Array()
				for vi in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
					seq.append(vi)
				arr[Mesh.ARRAY_INDEX] = seq
			full.append(arr)
			var c := arr.duplicate()
			if si in (hint.get("surfs", []) as Array):
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var keep := PackedInt32Array()
				var lim := float(hint.get("cull", 1e9))
				for t in range(0, idx.size(), 3):
					var mn := minf(v[idx[t]].x, minf(v[idx[t + 1]].x, v[idx[t + 2]].x))
					if mn < lim:
						keep.append(idx[t])
						keep.append(idx[t + 1])
						keep.append(idx[t + 2])
				c[Mesh.ARRAY_INDEX] = keep
			cut.append(c)
			mats.append(mi.get_active_material(si))
		out["full"] = full
		out["cut"] = cut
		out["mats"] = mats
		var cols := inst.find_children("*", "CollisionShape3D", true, false)
		if not cols.is_empty() and (cols[0] as CollisionShape3D).shape is BoxShape3D:
			out["box"] = true
			out["box_size"] = ((cols[0] as CollisionShape3D).shape as BoxShape3D).size
			out["box_pos"] = (cols[0] as CollisionShape3D).position
	inst.free()
	cache[key] = out
	return out


static func _append(d: Dictionary, arr: Array, xf: Transform3D) -> void:
	# Packed arrays are values in a Dictionary: take them out, grow them, put them back.
	var dv: PackedVector3Array = d.v
	var dn: PackedVector3Array = d.n
	var dt: PackedFloat32Array = d.tan
	var dc: PackedColorArray = d.col
	var du: PackedVector2Array = d.uv
	var di: PackedInt32Array = d.idx
	var base := dv.size()
	var nb := xf.basis.inverse().transposed()
	for p in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		dv.append(xf * p)
	if arr[Mesh.ARRAY_NORMAL] != null:
		for nrm in (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array):
			dn.append((nb * nrm).normalized())
	if arr[Mesh.ARRAY_TANGENT] != null:
		var t: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
		for i in range(0, t.size(), 4):
			var tv := (xf.basis * Vector3(t[i], t[i + 1], t[i + 2])).normalized()
			dt.append_array(PackedFloat32Array([tv.x, tv.y, tv.z, t[i + 3]]))
	if arr[Mesh.ARRAY_COLOR] != null:
		dc.append_array(arr[Mesh.ARRAY_COLOR])
	if arr[Mesh.ARRAY_TEX_UV] != null:
		du.append_array(arr[Mesh.ARRAY_TEX_UV])
	for i in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		di.append(i + base)
	d.v = dv
	d.n = dn
	d.tan = dt
	d.col = dc
	d.uv = du
	d.idx = di
