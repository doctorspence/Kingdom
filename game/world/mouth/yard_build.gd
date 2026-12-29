extends RefCounted
## Builds the wood and iron of the cart and stores (yard.gd) into one mesh per material: boards with bevels, bends and split ends,
## hewn logs and stakes, wheels, hoops. Colours carried per corner give each piece its own tone and pale rubbed edges. UVs in
## metres: u across, v along the grain.

var _s := {}   # material name -> [verts, normals, tangents, uvs, colours, indices]
var rng := RandomNumberGenerator.new()


func _surf(m: StringName) -> Array:
	if not _s.has(m):
		_s[m] = [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	return _s[m]


func _v(s: Array, p: Vector3, n: Vector3, t: Vector3, dv: Vector3, uv: Vector2, c: Color) -> int:
	s[0].append(p)
	s[1].append(n)
	t = (t - n * n.dot(t)).normalized()
	var w := -1.0 if n.cross(t).dot(dv) > 0.0 else 1.0
	s[2].append_array([t.x, t.y, t.z, w])
	s[3].append(uv)
	s[4].append(c)
	return s[0].size() - 1


func _tri(s: Array, a: int, b: int, c: int) -> void:
	var p: PackedVector3Array = s[0]
	var face := (p[b] - p[a]).cross(p[c] - p[a])
	if face.dot(s[1][a] + s[1][b] + s[1][c]) > 0.0:
		s[5].append_array([a, c, b])
	else:
		s[5].append_array([a, b, c])


## The timber artist's oak reads vertex colour as: r how light, 1-g wet, 1-b rubbed pale.
func for_oak() -> void:
	if not _s.has(&"wood"):
		return
	var cols: PackedColorArray = _s[&"wood"][4]
	for i in cols.size():
		var c := cols[i]
		cols[i] = Color(clampf(c.r * 1.22, 0.0, 1.0), 0.97, 0.55 if c.a < 0.9 else 1.0)
	_s[&"wood"][4] = cols


func meshes() -> Dictionary:
	var out := {}
	for m: StringName in _s:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _s[m][0]
		a[Mesh.ARRAY_NORMAL] = _s[m][1]
		a[Mesh.ARRAY_TANGENT] = _s[m][2]
		a[Mesh.ARRAY_TEX_UV] = _s[m][3]
		a[Mesh.ARRAY_COLOR] = _s[m][4]
		a[Mesh.ARRAY_INDEX] = _s[m][5]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out[m] = mesh
	return out


## Skin over a run of rings (each the same number of points, going round). `round`: smooth round the ring, else each side flat.
## `cols`: a colour per side.
func skin(m: StringName, rings: Array, cols: Array, round_ := false, uv0 := Vector2.ZERO) -> void:
	var s := _surf(m)
	var k: int = rings[0].size()
	var mids: Array[Vector3] = []
	for r: PackedVector3Array in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p
		mids.append(c / k)
	var v := 0.0
	var vs := PackedFloat32Array()
	for j in rings.size():
		if j > 0:
			v += mids[j].distance_to(mids[j - 1])
		vs.append(v)
	var u := 0.0
	for i in k:
		var i2 := (i + 1) % k
		var wide: float = rings[0][i].distance_to(rings[0][i2])
		var prev := -1
		for j in rings.size():
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][i2]
			var j0 := maxi(j - 1, 0)
			var j1 := mini(j + 1, rings.size() - 1)
			var along: Vector3 = (rings[j1][i] + rings[j1][i2]) - (rings[j0][i] + rings[j0][i2])
			var across := b - a
			if across.length_squared() < 1e-8:
				across = rings[j0][i2] - rings[j0][i]
			var n := across.cross(along).normalized()
			if n.dot((a + b) * 0.5 - mids[j]) < 0.0:
				n = -n
			var na := n
			var nb := n
			if round_:
				na = (a - mids[j]).normalized().lerp(n, 0.35).normalized()
				nb = (b - mids[j]).normalized().lerp(n, 0.35).normalized()
			var ia := _v(s, a, na, across, along, uv0 + Vector2(u, vs[j]), cols[i % cols.size()])
			_v(s, b, nb, across, along, uv0 + Vector2(u + wide, vs[j]), cols[i % cols.size()])
			if prev >= 0:
				_tri(s, prev, prev + 1, ia + 1)
				_tri(s, prev, ia + 1, ia)
			prev = ia
		u += wide


## Closes a ring with a fan; the middle pushed out by `bulge` along `out`.
func cap(m: StringName, ring: PackedVector3Array, out: Vector3, col: Color, bulge := 0.0, centred := true) -> void:
	var s := _surf(m)
	var c := Vector3.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	out = out.normalized()
	var x := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := out.cross(x)
	var off := Vector2(0.3, 0.3) if centred else Vector2(rng.randf(), rng.randf())
	var mid := c + out * bulge
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var n := (a - mid).cross(b - mid).normalized()
		if n.dot(out) < 0.0:
			n = -n
		var ids := []
		for p: Vector3 in [mid, a, b]:
			ids.append(_v(s, p, n, x, y, off + Vector2((p - c).dot(x), (p - c).dot(y)), col))
		_tri(s, ids[0], ids[1], ids[2])


func tone(lo := 0.62, hi := 0.92) -> Color:
	var t := rng.randf_range(lo, hi)
	var warm := rng.randf_range(-0.035, 0.05)
	return Color(t + warm, t, t - warm * 1.2)


## A board from a to b, `w` wide and `t` thick, its broad face toward `up`. bend: sag of its middle along `up`; jag: split ends.
func board(a: Vector3, b: Vector3, w: float, t: float, up: Vector3, bend := 0.012, jag := 0.035, m := &"wood", col := Color(0, 0, 0)) -> void:
	var z := (b - a).normalized()
	var len := a.distance_to(b)
	var y := (up - z * z.dot(up)).normalized()
	var x := y.cross(z)
	if col.r == 0.0:
		col = tone()
	var edge := col.lightened(0.34)
	edge.a = 0.5   # marks a rubbed edge for the oak shader
	var dark := col.darkened(0.12)
	var cols := [col, edge, dark, edge, col, edge, dark, edge]
	var c := minf(0.013, minf(t, w) * 0.28)
	var hw := w * 0.5
	var ht := t * 0.5
	var prof := [Vector2(-hw + c, ht), Vector2(hw - c, ht), Vector2(hw, ht - c), Vector2(hw, -ht + c), Vector2(hw - c, -ht), Vector2(-hw + c, -ht), Vector2(-hw, -ht + c), Vector2(-hw, ht - c)]
	var n := clampi(int(len / 0.45) + 1, 1, 5)
	var bow := rng.randf_range(-bend, bend)
	var side := rng.randf_range(-bend, bend) * 0.6
	var tw := rng.randf_range(-0.05, 0.05)
	var rings := []
	for j in n + 1:
		var f := float(j) / n
		var mid := a.lerp(b, f) + y * bow * sin(f * PI) + x * side * sin(f * PI)
		var ang := tw * (f - 0.5)
		var xx := x * cos(ang) + y * sin(ang)
		var yy := y * cos(ang) - x * sin(ang)
		var sw := rng.randf_range(0.92, 1.05)
		var r := PackedVector3Array()
		for k in 8:
			var p: Vector2 = prof[k]
			var q := mid + xx * p.x * sw + yy * p.y
			if j == 0:
				q += z * rng.randf_range(0.0, jag)
			elif j == n:
				q -= z * rng.randf_range(0.0, jag)
			r.append(q)
		rings.append(r)
	var uv0 := Vector2(rng.randf() * 3.0, rng.randf() * 3.0)
	skin(m, rings, cols, false, uv0)
	cap(&"endgrain", rings[0], -z, col.darkened(0.05), rng.randf_range(-0.008, 0.014), false)
	cap(&"endgrain", rings[n], z, col.darkened(0.05), rng.randf_range(-0.008, 0.014), false)


func _round_ring(c: Vector3, x: Vector3, y: Vector3, r: float, k: int, lumps: PackedFloat32Array, wob := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in k:
		var a := TAU * i / k
		out.append(c + (x * cos(a) + y * sin(a)) * r * lumps[i] * (1.0 + rng.randf_range(-wob, wob)))
	return out


## A pole from a to b (its point), radius r, sharpened over its last `point` metres. Logs keep their bark; stakes are thinner.
func stake(a: Vector3, b: Vector3, r: float, point: float, sides := 7, m := &"bark", col := Color(0, 0, 0)) -> void:
	var z := (b - a).normalized()
	var len := a.distance_to(b)
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	if col.r == 0.0:
		col = tone(0.6, 0.9)
	var pale := tone(0.7, 0.95)
	var lumps := PackedFloat32Array()
	for i in sides:
		lumps.append(rng.randf_range(0.86, 1.13))
	var body := len - point
	var n := clampi(int(body / 0.45) + 1, 1, 6)
	var bow := x * rng.randf_range(-0.03, 0.03) + y * rng.randf_range(-0.03, 0.03)
	var rings := []
	for j in n + 1:
		var f := float(j) / n
		var ring := _round_ring(a + z * body * f + bow * sin(f * PI) * len / 2.5, x, y, r * (1.08 - 0.16 * f), sides, lumps, 0.05)
		if j == n:
			for i in sides:
				ring[i] += z * rng.randf_range(-0.35, 0.35) * point * 0.4   # the bark stops raggedly where the axe began
		rings.append(ring)
	skin(m, rings, [col, col.darkened(0.07)], true, Vector2(rng.randf(), rng.randf()))
	cap(&"endgrain", rings[0], -z, col, 0.008)
	var tip := []
	var last: PackedVector3Array = rings[n]
	var bent := x * rng.randf_range(-0.3, 0.3) * r + y * rng.randf_range(-0.3, 0.3) * r
	var mid := PackedVector3Array()
	var end := PackedVector3Array()
	for i in sides:
		var d := last[i] - (a + z * body)
		mid.append(a + z * (body + point * 0.55) + (d - z * d.dot(z)) * rng.randf_range(0.46, 0.62) + bent * 0.5)
		end.append(b + bent + (d - z * d.dot(z)) * 0.04)
	tip = [last, mid, end]
	skin(&"hewn", tip, [pale, pale.lightened(0.14), pale.darkened(0.1)], false, Vector2(rng.randf(), rng.randf()))


## A flat band bent round a circle (iron tyre, hoop) or, with open angles, a curved timber (felloe).
func band(m: StringName, c: Vector3, axis: Vector3, r_in: float, r_out: float, wide: float, a0 := 0.0, a1 := TAU, segs := 24, col := Color(0.8, 0.8, 0.8), bevel := 0.008) -> void:
	axis = axis.normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	var h := wide * 0.5
	var prof := [Vector2(r_out, -h + bevel), Vector2(r_out, h - bevel), Vector2(r_out - bevel, h), Vector2(r_in + bevel, h), Vector2(r_in, h - bevel), Vector2(r_in, -h + bevel), Vector2(r_in + bevel, -h), Vector2(r_out - bevel, -h)]
	var rings := []
	for j in segs + 1:
		var a := lerpf(a0, a1, float(j) / segs)
		var d := x * cos(a) + y * sin(a)
		var ring := PackedVector3Array()
		for p: Vector2 in prof:
			ring.append(c + d * p.x + axis * p.y)
		rings.append(ring)
	var e := col.lightened(0.3)
	e.a = 0.5
	var cols := [col, e, col.darkened(0.1), e, col, e, col.darkened(0.1), e]
	# the ring's own "across" is its profile, its grain runs round
	skin(m, rings, cols, false, Vector2(rng.randf(), rng.randf()))
	if a1 - a0 < TAU - 0.01:
		var d0 := x * sin(a0) - y * cos(a0)
		var d1 := -x * sin(a1) + y * cos(a1)
		cap(&"endgrain", rings[0], d0, col, 0.0, false)
		cap(&"endgrain", rings[segs], d1, col, 0.0, false)


## A turned solid along `axis` from c: profile of (radius, distance along).
func turned(m: StringName, c: Vector3, axis: Vector3, prof: Array, segs: int, col: Color) -> void:
	axis = axis.normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	var ones := PackedFloat32Array()
	ones.resize(segs)
	ones.fill(1.0)
	var rings := []
	for p: Vector2 in prof:
		rings.append(_round_ring(c + axis * p.y, x, y, p.x, segs, ones))
	skin(m, rings, [col], true, Vector2(rng.randf(), rng.randf()))
	cap(&"endgrain", rings[0], -axis, col)
	cap(&"endgrain", rings[-1], axis, col)
