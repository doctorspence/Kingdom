extends RefCounted
## Hewn timber for the Gullet's mouth: beams with bevelled, uneven edges and a little bend, their cut, broken or
## sharpened ends, and twisted rope. UVs in metres, v along the grain (assets/quarry_mouth/timber/oak.tres, endgrain.tres).
## Vertex colour: r tone, 1-g wet, 1-b worn pale (timber.gdshader). One kit collects many pieces into two meshes.

var rng := RandomNumberGenerator.new()
var oak := SurfaceTool.new()
var end := SurfaceTool.new()
var _ends := 0   # corners put into `end` (a kit of stakes may have none)


func _init(seed_: int) -> void:
	rng.seed = seed_
	for st: SurfaceTool in [oak, end]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0xFFFFFFFF)


func mesh(st: SurfaceTool) -> ArrayMesh:
	if st == end and _ends == 0:
		return ArrayMesh.new()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## The frame of a piece from a to b: basis columns are its width, its height and its length.
static func frame_of(a: Vector3, b: Vector3, roll := 0.0) -> Transform3D:
	var d := (b - a).normalized()
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.BACK
	var x := up.cross(d).normalized()
	var basis := Basis(x, d.cross(x), d).rotated(d, roll)
	return Transform3D(basis, (a + b) * 0.5)


## A piece of timber from a to b, w wide and h high. round_n > 0 makes a peeled log of that many sides.
## o: bend Vector2 (metres in the middle), taper (scale at b), roll, tone, foot (ground height: wet below),
## a / b: "cut" (default), "broken", "point", "none"; fresh (0..1 how pale the whole piece is), jitter, bevel.
func beam(a: Vector3, b: Vector3, w: float, h: float, o := {}, round_n := 0) -> void:
	var f := frame_of(a, b, o.get("roll", 0.0))
	var x := f.basis.x
	var y := f.basis.y
	var d := f.basis.z
	var length := a.distance_to(b)
	var bend: Vector2 = o.get("bend", Vector2(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.025, 0.015)) * minf(length / 2.5, 1.0))
	var taper: float = o.get("taper", rng.randf_range(0.93, 1.0))
	var tone: float = o.get("tone", rng.randf_range(0.74, 1.0))
	var foot: float = o.get("foot", -1000.0)
	var fresh: float = o.get("fresh", 0.0)
	var jit: float = o.get("jitter", minf(w, h) * 0.05)

	var prof: Array[Vector2] = []
	var worn: Array[float] = []   # per edge k -> k+1
	if round_n > 0:
		for k in round_n:
			var t := TAU * k / round_n
			prof.append(Vector2(cos(t) * w, sin(t) * h) * 0.5 * rng.randf_range(0.92, 1.06))
			worn.append(0.0)
	else:
		var c: float = minf(w, h) * o.get("bevel", 0.13)
		var hw := w * 0.5
		var hh := h * 0.5
		prof = [Vector2(-hw + c, -hh), Vector2(0, -hh), Vector2(hw - c, -hh), Vector2(hw, -hh + c), Vector2(hw, 0), Vector2(hw, hh - c),
				Vector2(hw - c, hh), Vector2(0, hh), Vector2(-hw + c, hh), Vector2(-hw, hh - c), Vector2(-hw, 0), Vector2(-hw, -hh + c)]
		for k in 12:
			worn.append(1.0 if k % 3 == 2 else 0.0)
	var n := prof.size()
	var rings := maxi(3, ceili(length / 0.34) + 1)
	var pts: Array = []
	for i in rings:
		var t := float(i) / (rings - 1)
		if i > 0 and i < rings - 1:
			t += rng.randf_range(-0.25, 0.25) / (rings - 1)
		var centre := a.lerp(b, t) + (x * bend.x + y * bend.y) * sin(PI * t)
		var s := lerpf(1.0, taper, t)
		var ring: Array[Vector3] = []
		for k in n:
			var q := prof[k] * s + Vector2(rng.randf_range(-jit, jit), rng.randf_range(-jit, jit))
			if rng.randf() < 0.07:
				q *= rng.randf_range(0.82, 0.92)   # a knock out of the edge
			var along := rng.randf_range(-0.012, 0.012) if i == 0 or i == rings - 1 else 0.0
			ring.append(centre + x * q.x + y * q.y + d * along)
		pts.append(ring)

	var u0 := rng.randf() * 3.0
	var v0 := rng.randf() * 3.0
	var u := u0
	for k in n:
		var k1 := (k + 1) % n
		var du := prof[k].distance_to(prof[k1])
		var wear := maxf(worn[k] * rng.randf_range(0.55, 1.0), fresh)
		# each hewn face is smooth in itself, with a crease at its bevels; a peeled log is smooth all round
		oak.set_smooth_group(1 if round_n > 0 else 1 + (k / 3) * 2 + int(k % 3 == 2))
		for i in rings - 1:
			var va := v0 + a.distance_to((pts[i][k] as Vector3))
			var vd := v0 + a.distance_to((pts[i + 1][k] as Vector3))
			var A := [pts[i][k], Vector2(u, va), wear]
			var B := [pts[i][k1], Vector2(u + du, va), wear]
			var C := [pts[i + 1][k1], Vector2(u + du, vd), wear]
			var D := [pts[i + 1][k], Vector2(u, vd), wear]
			_tri(oak, A, D, B, tone, foot)
			_tri(oak, B, D, C, tone, foot)
		u += du

	oak.set_smooth_group(0xFFFFFFFF)
	_end(pts[0], a, -d, x, y, o.get("a", "cut"), maxf(w, h), tone, foot, true)
	_end(pts[rings - 1], b, d, x, y, o.get("b", "cut"), maxf(w, h), tone, foot, false)


func _end(ring: Array[Vector3], c: Vector3, out: Vector3, x: Vector3, y: Vector3, kind: String, size: float, tone: float, foot: float, first: bool) -> void:
	if kind == "none":
		return
	var n := ring.size()
	var mid := Vector3.ZERO
	for p in ring:
		mid += p
	mid /= n
	var put_tri := func(st: SurfaceTool, p: Array, q: Array, r: Array, t: float) -> void:
		if first:
			_tri(st, p, r, q, t, foot)
		else:
			_tri(st, p, q, r, t, foot)
	if kind == "cut":
		# a small chamfer, then the sawn face with its rings
		var face: Array[Vector3] = []
		for p in ring:
			face.append(mid + (p - mid) * 0.9 + out * minf(size * 0.06, 0.02))
		var sc := 0.23 / (size * 0.5)
		var turn := rng.randf() * TAU
		for k in n:
			var k1 := (k + 1) % n
			# ring runs counter-clockwise seen from b
			var u := float(k) / n * size * 3.0
			var e0 := [ring[k], Vector2(u, 0.0), 0.75]
			var e1 := [ring[k1], Vector2(u + size * 3.0 / n, 0.0), 0.75]
			var f0 := [face[k], Vector2(u, 0.06), 0.9]
			var f1 := [face[k1], Vector2(u + size * 3.0 / n, 0.06), 0.9]
			put_tri.call(oak, e0, f0, e1, tone)
			put_tri.call(oak, e1, f0, f1, tone)
			var uv := func(p: Vector3) -> Vector2:
				return Vector2((p - mid).dot(x), (p - mid).dot(y)).rotated(turn) * sc
			put_tri.call(end, [mid + out * minf(size * 0.06, 0.02), Vector2.ZERO, 0.1], [face[k1], uv.call(face[k1]), 0.2], [face[k], uv.call(face[k]), 0.2], minf(tone * 1.12, 1.0))
	elif kind == "broken":
		# torn fibres: long pale splinters at some corners, short at others
		var tips: Array[Vector3] = []
		for k in n:
			var l := rng.randf_range(0.02, 0.12) * size * 3.0
			if rng.randf() < 0.28:
				l = rng.randf_range(0.7, 1.5) * size
			tips.append(mid + (ring[k] - mid) * rng.randf_range(0.6, 0.95) + out * l)
		var heart := mid + out * size * 0.12
		for k in n:
			var k1 := (k + 1) % n
			var u := float(k) * 0.11
			var half := (ring[k] + ring[k1]) * 0.5 * 0.6 + mid * 0.4 + out * rng.randf_range(0.0, size * 0.35)
			var e0 := [ring[k], Vector2(u, 0.0), 0.25]
			var e1 := [ring[k1], Vector2(u + 0.11, 0.0), 0.25]
			var t0 := [tips[k], Vector2(u, (tips[k] - ring[k]).length()), 0.85]
			var t1 := [tips[k1], Vector2(u + 0.11, (tips[k1] - ring[k1]).length()), 0.85]
			var hf := [half, Vector2(u + 0.05, 0.1), 0.8]
			put_tri.call(oak, e0, t0, hf, tone)
			put_tri.call(oak, e0, hf, e1, tone)
			put_tri.call(oak, e1, hf, t1, tone)
			put_tri.call(oak, t0, [heart, Vector2(u, 0.3), 1.0], hf, tone)
			put_tri.call(oak, hf, [heart, Vector2(u, 0.3), 1.0], t1, tone)
	elif kind == "point":
		# four or five axe cuts to a point, off centre
		var tip := mid + out * size * rng.randf_range(2.3, 3.0) + x * rng.randf_range(-0.15, 0.15) * size + y * rng.randf_range(-0.15, 0.15) * size
		var waist: Array[Vector3] = []
		for k in n:
			waist.append(mid.lerp(tip, 0.45) + (ring[k] - mid) * rng.randf_range(0.48, 0.66))
		for k in n:
			var k1 := (k + 1) % n
			var u := float(k) * 0.09
			var pale := 0.75 + 0.25 * float(k % 2)
			var e0 := [ring[k], Vector2(u, 0.0), 0.35]
			var e1 := [ring[k1], Vector2(u + 0.09, 0.0), 0.35]
			var w0 := [waist[k], Vector2(u, size * 1.2), pale]
			var w1 := [waist[k1], Vector2(u + 0.09, size * 1.2), pale]
			var tp := [tip, Vector2(u + 0.04, size * 2.6), 0.3]
			put_tri.call(oak, e0, w0, e1, tone)
			put_tri.call(oak, e1, w0, w1, tone)
			put_tri.call(oak, w0, tp, w1, tone)


## One triangle, corners [position, uv, wear], given clockwise as seen from outside.
func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, tone: float, foot: float) -> void:
	if st == end:
		_ends += 3
	for v: Array in [a, b, c]:
		var p: Vector3 = v[0]
		var wet := 1.0 - smoothstep(foot + 0.15, foot + 1.25, p.y)
		st.set_color(Color(tone, 1.0 - wet, 1.0 - float(v[2])))
		st.set_uv(v[1])
		st.add_vertex(p)


## A twisted hemp rope through the points (a smooth curve), into its own surface.
static func rope(st: SurfaceTool, pts: Array[Vector3], radius: float) -> void:
	var path: Array[Vector3] = []
	for i in pts.size() - 1:
		for j in 7:
			path.append(pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], j / 7.0))
	path.append(pts[pts.size() - 1])
	var rings: Array = []
	for i in path.size():
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3.BACK).normalized()
		var y := d.cross(x)
		var ring: Array[Vector3] = []
		for k in 6:
			var t := TAU * k / 6.0 + i * 0.7
			ring.append(path[i] + (x * cos(t) + y * sin(t)) * radius * (1.25 if k % 2 == 0 else 0.8))
		rings.append(ring)
	for i in rings.size() - 1:
		for k in 6:
			var k1 := (k + 1) % 6
			for p: Vector3 in [rings[i][k], rings[i][k1], rings[i + 1][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]]:
				st.set_color(Color.WHITE if k % 2 == 0 else Color(0.65, 0.65, 0.65))
				st.add_vertex(p)
