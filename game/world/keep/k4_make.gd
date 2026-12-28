extends RefCounted
## Shapes for the Throne Hall: mouldings swept along a line, turned pieces, painted webs. All in one mesh with one material
## (assets/castle/keep/k4/k4_stone.gdshader): `paint` and `mode` say what the next faces are.

const RED := Color(0.56, 0.15, 0.14, 0.5)
const IVORY := Color(0.86, 0.82, 0.70, 0.5)
const OCHRE := Color(0.72, 0.53, 0.26, 0.5)
const BLUE := Color(0.22, 0.33, 0.55, 0.5)
const INK := Color(0.15, 0.13, 0.13, 0.5)
const GOLD := Color(0.93, 0.70, 0.36, 1.0)
const BARE := Color(1, 1, 1, 0)

var v := PackedVector3Array()
var nn := PackedVector3Array()
var co := PackedColorArray()
var uv := PackedVector2Array()
var u2 := PackedVector2Array()
var ix := PackedInt32Array()
var at := Transform3D.IDENTITY
var paint := BARE
var mode := 0.0


## An outline: x across, y out of the wall, drawn so that the stone lies on its right hand.
class Line2:
	var p := PackedVector2Array()
	var c: Array[Color] = []

	func _init(x: float, y: float) -> void:
		p.append(Vector2(x, y))

	func to(x: float, y: float, col := BARE) -> Line2:
		p.append(Vector2(x, y))
		c.append(col)
		return self

	## A roll moulding: round (x, y) from angle a0 to a1 (degrees).
	func roll(x: float, y: float, r: float, a0: float, a1: float, n: int, col := BARE) -> Line2:
		for k in n + 1:
			var a := deg_to_rad(lerpf(a0, a1, float(k) / n))
			to(x + cos(a) * r, y + sin(a) * r, col)
		return self


func _add(pt: Vector3, n: Vector3, t: Vector2, clean: float) -> int:
	v.append(at * pt)
	nn.append((at.basis * n).normalized())
	uv.append(t)
	u2.append(Vector2(clean, mode))
	co.append(paint)
	return v.size() - 1


func tri(a: int, b: int, c: int) -> void:
	var g := (v[a] - v[c]).cross(v[a] - v[b])
	if g.dot(nn[a] + nn[b] + nn[c]) < 0.0:
		ix.append_array(PackedInt32Array([a, c, b]))
	else:
		ix.append_array(PackedInt32Array([a, b, c]))


func quad(a: int, b: int, c: int, d: int) -> void:
	tri(a, b, c)
	tri(a, c, d)


## A flat face looking toward n; its pattern runs along `t` and `b` in metres.
func face(n: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3, clean := 1.0, t := Vector3.ZERO, o := Vector3.ZERO) -> void:
	if t == Vector3.ZERO:
		t = Vector3(n.z, 0, -n.x)
		t = t.normalized() if t.length() > 0.01 else Vector3.RIGHT
	var up := n.cross(t).normalized()
	var k: Array[int] = []
	for q: Vector3 in [a, b, c, d]:
		k.append(_add(q, n, Vector2((q - o).dot(t), (q - o).dot(up)), clean))
	quad(k[0], k[1], k[2], k[3])


## The outline carried along `pts`: its x goes along sx, its y along sy at every point. `out` -1: the stone lies on the left hand.
func sweep(l: Line2, pts: Array, sx: Array, sy: Array, out := 1.0, swap := false, dirt := 0.55) -> void:
	var m := l.p.size()
	var sn := PackedVector2Array()
	for j in m - 1:
		var d := l.p[j + 1] - l.p[j]
		sn.append(Vector2(-d.y, d.x).normalized() * out)
	var mid := l.p[m / 2]
	var run := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1] + sx[i - 1] * mid.x + sy[i - 1] * mid.y
		var b: Vector3 = pts[i] + sx[i] * mid.x + sy[i] * mid.y
		run.append(run[i - 1] + a.distance_to(b))
	var clean := PackedFloat32Array()
	for j in m:
		var s := 1.0
		if j > 0 and j < m - 1:
			var tn := sn[j - 1].cross(sn[j]) * out   # turning in: a hollow
			s = 1.0 - dirt * clampf(tn * 1.1, 0.0, 1.0)
		clean.append(s)
	var keep := paint
	var u := 0.0
	for j in m - 1:
		var step := l.p[j].distance_to(l.p[j + 1])
		if step < 0.0002:
			continue
		if j < l.c.size() and l.c[j].a > 0.0:
			paint = l.c[j]
		var n0 := sn[j]
		var n1 := sn[j]
		if j > 0 and sn[j - 1].dot(sn[j]) > 0.70:
			n0 = (sn[j - 1] + sn[j]).normalized()
		if j < m - 2 and sn[j + 1].dot(sn[j]) > 0.70:
			n1 = (sn[j + 1] + sn[j]).normalized()
		var base := v.size()
		for i in pts.size():
			var a: Vector3 = pts[i] + sx[i] * l.p[j].x + sy[i] * l.p[j].y
			var b: Vector3 = pts[i] + sx[i] * l.p[j + 1].x + sy[i] * l.p[j + 1].y
			_add(a, sx[i] * n0.x + sy[i] * n0.y, Vector2(run[i], u) if swap else Vector2(u, run[i]), clean[j])
			_add(b, sx[i] * n1.x + sy[i] * n1.y, Vector2(run[i], u + step) if swap else Vector2(u + step, run[i]), clean[j + 1])
		for i in pts.size() - 1:
			var k := base + i * 2
			quad(k, k + 1, k + 3, k + 2)
		paint = keep
		u += step


## Turned round an upright line at c: the outline is (radius, height) from the foot up.
func turn(l: Line2, c: Vector3, segs := 20, a0 := 0.0, a1 := TAU) -> void:
	var pts := []
	var sx := []
	var sy := []
	for k in segs + 1:
		var a := lerpf(a0, a1, float(k) / segs)
		pts.append(c)
		sx.append(Vector3(sin(a), 0, cos(a)))
		sy.append(Vector3.UP)
	sweep(l, pts, sx, sy, -1.0, true)


## A moulding along a straight wall from x0 to x1 (outline: height, depth).
func string(l: Line2, x0: float, x1: float) -> void:
	sweep(l, [Vector3(x0, 0, 0), Vector3(x1, 0, 0)], [Vector3.UP, Vector3.UP], [Vector3.BACK, Vector3.BACK])


## The outline (distance from the middle line, depth) up a jamb from y0, round an arch about (x, spring) and down again.
func opening(l: Line2, x: float, y0: float, spring: float, segs := 16, a0 := PI, a1 := 0.0) -> void:
	var pts := []
	var sx := []
	var sy := []
	if a0 == PI and y0 < spring:
		pts.append(Vector3(x, y0, 0))
		sx.append(Vector3.LEFT)
	for k in segs + 1:
		var a := lerpf(a0, a1, float(k) / segs)
		pts.append(Vector3(x, spring, 0))
		sx.append(Vector3(cos(a), sin(a), 0))
	if a1 == 0.0 and y0 < spring:
		pts.append(Vector3(x, y0, 0))
		sx.append(Vector3.RIGHT)
	for k in pts.size():
		sy.append(Vector3.BACK)
	sweep(l, pts, sx, sy)


## A round moulding lying on a surface whose outward side is `up`, along a line that may turn sharply (zigzags, vines).
func cord(pts: Array, ups: Array, r: float, segs := 6, whole := false) -> void:
	var l := Line2.new(-r, 0.0) if not whole else Line2.new(r * 0.01, -r)
	if whole:
		for k in range(1, segs * 2 + 1):
			var a := -PI * 0.5 - TAU * k / (segs * 2.0)
			l.to(cos(a) * r, sin(a) * r)
	else:
		for k in range(1, segs + 1):
			var a := PI - PI * k / segs
			l.to(cos(a) * r, sin(a) * r)
	var sx := []
	for i in pts.size():
		var d0: Vector3 = (pts[i] - pts[maxi(i - 1, 0)]).normalized()
		var d1: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[i]).normalized()
		var d := (d0 + d1).normalized() if i > 0 and i < pts.size() - 1 else (d0 + d1)
		var s := (ups[i] as Vector3).cross(d).normalized()
		var h := d.dot(d1 if i < pts.size() - 1 else d0)
		sx.append(s / maxf(h, 0.45))
	sweep(l, pts, sx, ups)


## A block with its edges rubbed off.
func block(c: Vector3, size: Vector3, bev := 0.015, rot := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var e := minf(bev, minf(h.x, minf(h.y, h.z)) * 0.6)
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3]
		var w: Vector3 = ax[(i + 2) % 3]
		var n: Vector3 = ax[i]
		var hu := h[(i + 1) % 3]
		var hw := h[(i + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var f := n * s * h[i]
			face(rot * n * s, c + rot * (f + u * (hu - e) + w * (hw - e)), c + rot * (f - u * (hu - e) + w * (hw - e)),
					c + rot * (f - u * (hu - e) - w * (hw - e)), c + rot * (f + u * (hu - e) - w * (hw - e)))
			for s2: float in [-1.0, 1.0]:
				var f1 := f + u * s2 * (hu - e)
				var f2 := n * s * (h[i] - e) + u * s2 * hu
				face(rot * (n * s + u * s2).normalized(), c + rot * (f1 + w * (hw - e)), c + rot * (f1 - w * (hw - e)), c + rot * (f2 - w * (hw - e)), c + rot * (f2 + w * (hw - e)))


## A sheet through rows of points, seen from the side `toward` lies on. tex and tex2: the same rows of UV and UV2.
func sheet(rows: Array, tex: Array, tex2: Array, toward: Vector3) -> void:
	var nu: int = (rows[0] as Array).size()
	var nv := rows.size()
	var base := v.size()
	for j in nv:
		for i in nu:
			var a: Vector3 = rows[j][mini(i + 1, nu - 1)] - rows[j][maxi(i - 1, 0)]
			var b: Vector3 = rows[mini(j + 1, nv - 1)][i] - rows[maxi(j - 1, 0)][i]
			if a.length_squared() < 1e-9:
				var jj := j - 1 if j > nv / 2 else j + 1
				a = rows[jj][mini(i + 1, nu - 1)] - rows[jj][maxi(i - 1, 0)]
			if b.length_squared() < 1e-9:
				var ii := i - 1 if i > nu / 2 else i + 1
				b = rows[mini(j + 1, nv - 1)][ii] - rows[maxi(j - 1, 0)][ii]
			var n := a.cross(b).normalized()
			if n.dot(toward - rows[j][i]) < 0.0:
				n = -n
			_add(rows[j][i], n, tex[j][i], 1.0)
			u2[u2.size() - 1] = tex2[j][i]
	for j in nv - 1:
		for i in nu - 1:
			var k := base + j * nu + i
			quad(k, k + 1, k + nu + 1, k + nu)


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_COLOR] = co
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
