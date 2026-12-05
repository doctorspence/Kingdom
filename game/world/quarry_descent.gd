class_name QuarryDescent
extends Node3D
## The way down into the Gullet: a hewn incline that starts where the quarry adit ends and
## winds down under the cliff to the Gullet's entrance yard, 24 m lower. You walk it; there
## is no door and no loading. The route is a few straight legs with flat landings at the
## corners. Everything underground is built here (floor ramp with timber cleats, rough walls
## and roof, oak frames, lanterns, collision).
##
## `path_s(pos)` tells the rest of the game how far along the tunnel a position is, so the
## light, sound and level-of-detail can fade in with depth instead of switching on a height.

const HW := 1.7          # half the clear width
const H := 3.7           # clear height above the floor
const PAD := 2.2         # flat floor either side of a corner (m)
const STEP := 1.0        # station spacing along the ramp (m)
const MOUTH_Y := 12.0    # the quarry floor at the adit
const YARD_Y := -12.0    # the Gullet's floor

## Centerline corners (world x, z). The first is the adit's mouth, the second where the adit
## ends and this tunnel begins; the last is inside the Gullet's new west doorway.
const CORNERS := [
	Vector2(-169.0, -98.0), Vector2(-178.0, -98.0), Vector2(-200.0, -98.0), Vector2(-200.0, -112.0),
	Vector2(-194.0, -112.0), Vector2(-194.0, -77.5), Vector2(-189.5, -77.5),
]

static var pts := PackedVector3Array()   # floor-center stations from the mouth to the yard
static var cum := PackedFloat32Array()   # distance along the path at each station
static var corner_idx := PackedInt32Array()
static var slope := 0.0

var _noise := FastNoiseLite.new()
var _tris := PackedVector3Array()        # collision
var _fx: SurfaceTool                     # iron, rope and other small fixtures (vertex-coloured)
static var _tmat: StandardMaterial3D
static var _fmat: StandardMaterial3D
static var _rmat: StandardMaterial3D


# ---- Route (static, so any system can ask about it) -----------------------------------------

static func compute() -> void:
	if pts.size() > 0:
		return
	var legs := CORNERS.size() - 1
	# Descending length: every leg after the first (flat) one, minus the pads at its corners; the last leg is flat.
	var total := 0.0
	for i in range(1, legs - 1):
		var leg_len := (CORNERS[i + 1] as Vector2).distance_to(CORNERS[i])
		total += leg_len - PAD * (1.0 if i == 1 else 2.0)
	slope = (MOUTH_Y - YARD_Y) / total
	var y := MOUTH_Y
	pts.append(Vector3(CORNERS[0].x, y, CORNERS[0].y))
	corner_idx.append(0)
	for i in legs:
		var a: Vector2 = CORNERS[i]
		var b: Vector2 = CORNERS[i + 1]
		var leg_len := a.distance_to(b)
		var dir := (b - a) / leg_len
		var desc_from := 0.0
		var desc_to := 0.0
		if i >= 1 and i < legs - 1:
			desc_from = PAD if i > 1 else 0.0
			desc_to = leg_len - PAD
		var t := 0.0
		var marks: Array[float] = [0.0]
		if desc_to > desc_from:
			marks.append(desc_from)
			var m := desc_from + STEP
			while m < desc_to - 0.01:
				marks.append(m)
				m += STEP
			marks.append(desc_to)
		marks.append(leg_len)
		var y0 := y
		for mk in marks:
			if mk <= 0.0:
				continue
			t = mk
			var yy := y0 - slope * (clampf(t, desc_from, desc_to) - desc_from) if desc_to > desc_from else y0
			var p := a + dir * t
			pts.append(Vector3(p.x, yy, p.y))
			if is_equal_approx(t, leg_len):
				corner_idx.append(pts.size() - 1)
			y = yy
	cum.resize(pts.size())
	cum[0] = 0.0
	for k in range(1, pts.size()):
		cum[k] = cum[k - 1] + pts[k].distance_to(pts[k - 1])


## Distance along the tunnel (m) of a world position inside it, or -1 if it is not in the tunnel.
static func path_s(p: Vector3) -> float:
	compute()
	var best := 2.7
	var s := -1.0
	var mid := Vector3(0, 1.8, 0)
	for k in range(pts.size() - 1):
		var a := pts[k] + mid
		var b := pts[k + 1] + mid
		var ab := b - a
		var l2 := ab.length_squared()
		if l2 < 0.0001:
			continue
		var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			s = cum[k] + t * sqrt(l2)
	return s


## 0 outside, rising to 1 a few strides inside: how deep underground the light and sound are.
static func depth_cave(p: Vector3) -> float:
	var s := path_s(p)
	if s < 0.0:
		return 0.0
	return smoothstep(3.0, 40.0, s)


# ---- Building -------------------------------------------------------------------------------

func _ready() -> void:
	compute()
	_noise.seed = 31
	_noise.frequency = 0.55
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.set_smooth_group(0xFFFFFFFF)  # flat facets: shared corners must not smear the normals (that was the streaked-wall look)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_smooth_group(0xFFFFFFFF)
	_fx = SurfaceTool.new()
	_fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fx.set_smooth_group(0xFFFFFFFF)
	_shell(stone)
	_frames_and_cleats(wood, _fx)
	var sm := rock_mat()
	stone.generate_normals()
	stone.set_material(sm)
	wood.generate_normals()
	wood.set_material(timber_mat())
	_lanterns()
	_fx.generate_normals()
	_fx.set_material(fixture_mat())
	for st: SurfaceTool in [stone, wood, _fx]:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_tris)
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


static func _hdir(a: Vector3, b: Vector3) -> Vector3:
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	return d.normalized() if d.length() > 0.0001 else Vector3.FORWARD


func _tint(p: Vector3) -> Color:
	# Pale quarry limestone at the mouth, sinking to the Gullet's dark stone; bedding bands
	# and damp patches break the colour up so the walls do not read as one repeated skin.
	var t := smoothstep(MOUTH_Y, MOUTH_Y - 20.0, p.y)
	var c := Color(0.9, 0.88, 0.84).lerp(Color(0.5, 0.48, 0.47), t)
	var n := _noise.get_noise_3dv(p * 0.45)
	var band := 0.5 + 0.5 * sin(p.y * 4.2 + n * 4.0)
	var big := _noise.get_noise_3dv(p * 0.18 + Vector3(9, 3, 21))  # large patches break up the texture repeat
	var k := (0.86 + 0.14 * band) * (1.0 + 0.4 * big)
	k *= 1.0 - 0.38 * smoothstep(0.15, 0.6, _noise.get_noise_3dv(p * 0.8 + Vector3(40, 0, 7)))  # damp, darker patches
	# Seams and cracks: dark thin lines where a slowly changing noise crosses zero (two sets, one steeper).
	var seam := absf(_noise.get_noise_3dv(Vector3(p.x * 0.9, p.y * 0.35, p.z * 0.9) + Vector3(5, 17, 2)))
	k *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.06, seam))
	var seam2 := absf(_noise.get_noise_3dv(Vector3(p.x * 0.4, p.y * 1.4, p.z * 0.4) + Vector3(70, 3, 11)))
	k *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.05, seam2))
	# Wet streaks: tall narrow dark runs, strongest low down, where seeps run to the floor.
	var streak := _noise.get_noise_3dv(Vector3(p.x * 2.6, p.y * 0.12, p.z * 2.6) + Vector3(13, 0, 29))
	k *= 1.0 - 0.45 * smoothstep(0.25, 0.55, streak) * (0.5 + 0.5 * smoothstep(MOUTH_Y - 24.0, MOUTH_Y - 10.0, p.y) + 0.0)
	# Pick marks: close-set bands of light and dark every metre or so, strongest beside the frames.
	var pick := 0.5 + 0.5 * sin(p.x * 5.1 + p.z * 4.3 + p.y * 7.0 + 3.0 * _noise.get_noise_3dv(p * 1.7))
	k *= 0.93 + 0.1 * pick
	return Color(c.r * k, c.g * k, c.b * k * (1.0 + 0.05 * (1.0 - k)))


## One triangle, wound so it faces `toward`.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	var pts3 := [a, c, b] if n.dot(toward) > 0.0 else [a, b, c]
	for v: Vector3 in pts3:
		st.set_color(_tint(v))
		st.add_vertex(v)
		_tris.append(v)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	_tri(st, a, b, c, toward)
	_tri(st, a, c, d, toward)


func _shell(st: SurfaceTool) -> void:
	# Start building at index 1: the adit (quarry_adit.gd) is the first 9 m.
	var n := pts.size()
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var outl := PackedVector3Array()
	for k in n:
		var d0 := _hdir(pts[k - 1], pts[k]) if k > 0 else _hdir(pts[k], pts[k + 1])
		var d1 := _hdir(pts[k], pts[k + 1]) if k < n - 1 else d0
		var n0 := Vector3(d0.z, 0, -d0.x)
		var n1 := Vector3(d1.z, 0, -d1.x)
		var m := n0 + n1
		var off := n1 * HW
		if m.length() > 0.001:
			var mu := m.normalized()
			off = mu * (HW / maxf(mu.dot(n1), 0.3))
		left.append(pts[k] + off)
		right.append(pts[k] - off)
		outl.append(off.normalized())
	const R := 4
	const C := 4
	for k in range(1, n - 1):
		var k2 := k + 1
		# Floor.
		_quad(st, left[k], right[k], right[k2], left[k2], Vector3.UP)
		# Walls: rows of vertices pushed outward by noise (never inward, so the width holds).
		for side in 2:
			var edge := left if side == 0 else right
			var sgn := 1.0 if side == 0 else -1.0
			for r in R:
				var p00 := _wall_pt(edge[k], outl[k] * sgn, pts[k].y, r, R)
				var p10 := _wall_pt(edge[k2], outl[k2] * sgn, pts[k2].y, r, R)
				var p11 := _wall_pt(edge[k2], outl[k2] * sgn, pts[k2].y, r + 1, R)
				var p01 := _wall_pt(edge[k], outl[k] * sgn, pts[k].y, r + 1, R)
				_quad(st, p00, p10, p11, p01, -outl[k] * sgn)
		# Roof: a grid across the width, pushed up by noise.
		for c in C:
			var a0 := _roof_pt(left[k], right[k], pts[k].y, c, C)
			var a1 := _roof_pt(left[k], right[k], pts[k].y, c + 1, C)
			var b0 := _roof_pt(left[k2], right[k2], pts[k2].y, c, C)
			var b1 := _roof_pt(left[k2], right[k2], pts[k2].y, c + 1, C)
			_quad(st, a0, a1, b1, b0, Vector3.DOWN)


func _wall_pt(edge: Vector3, out: Vector3, floor_y: float, r: int, rows: int) -> Vector3:
	var p := Vector3(edge.x, floor_y + H * float(r) / float(rows), edge.z)
	if r > 0 and r < rows:
		p += out * ((0.5 + 0.5 * _noise.get_noise_3dv(p)) * 0.3)
	return p


func _roof_pt(l: Vector3, r: Vector3, floor_y: float, c: int, cols: int) -> Vector3:
	var p := l.lerp(r, float(c) / float(cols))
	p.y = floor_y + H
	if c > 0 and c < cols:
		p.y += (0.5 + 0.5 * _noise.get_noise_3dv(p * 1.3)) * 0.35
	return p


# ---- Oak frames, cleats, lanterns -------------------------------------------------------------

## Position and horizontal direction `s` meters along the path.
func _at(s: float) -> Array:
	for k in range(pts.size() - 1):
		if s <= cum[k + 1]:
			var t := (s - cum[k]) / maxf(cum[k + 1] - cum[k], 0.0001)
			return [pts[k].lerp(pts[k + 1], t), _hdir(pts[k], pts[k + 1])]
	return [pts[pts.size() - 1], Vector3.RIGHT]


func _near_corner(s: float, margin: float) -> bool:
	for ci in corner_idx:
		if absf(cum[ci] - s) < margin:
			return true
	return false


# ---- Shared timber kit (the adit uses these too) ---------------------------------------------

## The hewn rock of the adit's tunnel and the descent: a neutral grey cave texture (the old
## cliff texture had a strong horizontal grain that smeared on the walls), projected triplanar
## at a big scale with a hard blend, so there are no stretched edges; the vertex colour carries
## the cracks, wet streaks and pick marks.
static func rock_mat() -> StandardMaterial3D:
	if _rmat == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures_painted/cave_rock/color.png")
		m.albedo_color = Color(1.2, 1.2, 1.2)  # the dark grey scan lifted so the lantern pools can show it
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures_painted/cave_rock/normal.png")
		m.normal_scale = 1.0
		m.vertex_color_use_as_albedo = true
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 10.0
		m.uv1_scale = Vector3(0.22, 0.22, 0.22)
		m.roughness = 0.95
		m.metallic_specular = 0.1
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_rmat = m
	return _rmat


## Oak with a per-beam tint carried in vertex colour: dark aged oak is the old quarry's own
## framing, pale fresh oak is what the outlaws have wedged in since. The wood texture is orange-
## brown, so the vertex colours below are grey-blue and the material multiplies them back up.
static func timber_mat() -> StandardMaterial3D:
	if _tmat == null:
		_tmat = (load("res://assets/hideout/Materials/wood_aged.tres") as StandardMaterial3D).duplicate()
		_tmat.albedo_color = Color(2.4, 2.4, 2.4)
		_tmat.roughness_texture = null
		_tmat.roughness = 0.95
		_tmat.metallic_specular = 0.1
		_tmat.vertex_color_use_as_albedo = true
		_tmat.uv1_triplanar = true
		_tmat.uv1_triplanar_sharpness = 5.0
		_tmat.uv1_scale = Vector3(1.1, 1.1, 1.1)
	return _tmat


## Plain vertex-coloured surface for iron, rope and cord.
static func fixture_mat() -> StandardMaterial3D:
	if _fmat == null:
		_fmat = StandardMaterial3D.new()
		_fmat.vertex_color_use_as_albedo = true
		_fmat.roughness = 1.0
		_fmat.metallic_specular = 0.0
	return _fmat


static func aged_col(rng: RandomNumberGenerator) -> Color:
	var k := rng.randf_range(0.8, 1.15)
	# Grey-brown oak: the wood_aged texture is itself orange, so the tint must pull it toward grey.
	return Color(0.17 * k, 0.21 * k, 0.25 * k)


static func fresh_col(rng: RandomNumberGenerator) -> Color:
	var k := rng.randf_range(0.9, 1.0)
	return Color(0.4 * k, 0.5 * k, 0.55 * k)


const IRON := Color(0.13, 0.125, 0.12)
const ROPE := Color(0.34, 0.28, 0.19)
const TAR := Color(0.025, 0.02, 0.012)


static func box_c(st: SurfaceTool, center: Vector3, basis: Basis, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for i in 8:
		c.append(center + basis * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	var faces := [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	for f: Array in faces:
		var a: Vector3 = c[f[0]]
		var b: Vector3 = c[f[1]]
		var cc: Vector3 = c[f[2]]
		var d: Vector3 = c[f[3]]
		var nrm := (b - a).cross(cc - a)
		var mid := (a + b + cc + d) * 0.25
		var order := [a, cc, b, a, d, cc] if nrm.dot(mid - center) > 0.0 else [a, b, cc, a, cc, d]
		st.set_color(col)
		for v: Vector3 in order:
			st.add_vertex(v)


## A square-ish beam from a to b: w across, t deep (t is the "up" side of a level beam).
static func beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, t: float, col: Color) -> void:
	var dv := b - a
	var l := dv.length()
	if l < 0.001:
		return
	var dn := dv / l
	var upv := Vector3.UP if absf(dn.y) < 0.95 else Vector3.RIGHT
	box_c(st, (a + b) * 0.5, Basis.looking_at(dn, upv), Vector3(w, t, l), col)


## One oak shoring set across a tunnel. `p` is the floor centre, `d` the horizontal direction of
## travel, `hw` half the clear width, `h` the clear height. Variants: 0 full set with cap and knee
## braces, 1 old sagging set with a split cap and a fresh prop wedged under it, 2 a set with
## lagging boards behind it.
static func frame(wood: SurfaceTool, fx: SurfaceTool, p: Vector3, d: Vector3, hw: float, h: float, variant: int, rng: RandomNumberGenerator) -> void:
	var lat := Vector3(d.z, 0.0, -d.x)
	var up := Vector3.UP
	var cap_y := h - 0.1
	var ac := aged_col(rng)
	var pw := rng.randf_range(0.28, 0.36)
	var sag := 0.0
	var split := 0.0
	if variant == 1:
		sag = rng.randf_range(0.1, 0.16) * (1.0 if rng.randf() < 0.5 else -1.0)
		split = rng.randf_range(0.25, 0.5) * (1.0 if rng.randf() < 0.5 else -1.0)
	for side: float in [-1.0, 1.0]:
		var foot := p + lat * side * (hw - 0.15)
		var top := foot + up * cap_y + lat * (sag + rng.randf_range(-0.03, 0.03))
		beam(wood, foot, top, pw, pw, aged_col(rng))
		box_c(wood, foot + up * 0.06, Basis.looking_at(d), Vector3(0.52, 0.12, 0.52), ac * 0.85)  # sill block
	var cap_a := p - lat * (hw + 0.12) + up * cap_y + lat * sag
	var cap_b := p + lat * (hw + 0.12) + up * cap_y + lat * sag
	if variant == 1:
		# Old cap, cracked through and sagging at the break; the outlaws jammed a fresh prop under it.
		var brk := p + lat * split + up * cap_y + lat * sag
		beam(wood, cap_a, brk - lat * 0.03 - up * 0.03, 0.38, 0.34, ac)
		beam(wood, brk + lat * 0.03 - up * 0.13, cap_b + up * 0.04, 0.38, 0.34, ac * 0.92)
		box_c(wood, brk + up * 0.12 + d * 0.05, Basis.looking_at(d), Vector3(0.05, 0.3, 0.1), ac * 0.5)  # splinters
		var near := signf(split)
		# The prop stands upright beside the post (never slanting across the walkway).
		var prop_x := near * (hw - 0.56)
		var prop_foot := p + lat * prop_x
		var prop_top := p + lat * (prop_x + near * 0.03) + up * (cap_y - 0.2)
		beam(wood, prop_foot, prop_top, 0.2, 0.2, fresh_col(rng))
		for k in 2:  # driven wedges, pale
			var wy := prop_top + up * (0.02 + 0.07 * k) + lat * (0.03 if k == 0 else -0.03)
			beam(wood, wy - lat * 0.12, wy + lat * 0.12, 0.2, 0.06, fresh_col(rng))
		beam(wood, prop_foot - lat * 0.14 + up * 0.05, prop_foot + lat * 0.14 + up * 0.09, 0.2, 0.06, fresh_col(rng))
	else:
		beam(wood, cap_a, cap_b, 0.38, 0.34, ac)
		if variant == 0:
			for side: float in [-1.0, 1.0]:
				var k0 := p + lat * side * (hw - 0.15) + up * (cap_y - 1.05)
				var k1 := p + lat * side * (hw - 1.0) + up * (cap_y - 0.17)
				beam(wood, k0, k1, 0.2, 0.2, ac * 1.05)
			if rng.randf() < 0.5:
				var sd := 1.0 if rng.randf() < 0.5 else -1.0
				var wj := p + lat * sd * (hw - 0.15) + up * (cap_y - 0.25)
				beam(wood, wj - lat * 0.16 + d * 0.2, wj + lat * 0.16 + d * 0.2, 0.18, 0.06, fresh_col(rng))
		else:
			# Thin planks (4-6 cm) with narrow gaps, uneven widths, lengths and tilt; a few gone or split,
			# a couple of pale replacements among the dark old ones.
			var run := rng.randf_range(1.8, 2.6)
			for side: float in [-1.0, 1.0]:
				var y := 0.2
				while y < h - 0.3:
					var bw := rng.randf_range(0.15, 0.26)
					if rng.randf() > 0.1:  # else: a missing board
						var blen := rng.randf_range(1.2, run)
						if rng.randf() < 0.12:
							blen *= rng.randf_range(0.35, 0.6)  # snapped short
						var off := rng.randf_range(-0.3, 0.3)
						var col := fresh_col(rng) if rng.randf() < 0.14 else aged_col(rng) * rng.randf_range(0.85, 1.05)
						var tilt := Basis.from_euler(Vector3(rng.randf_range(-0.03, 0.03), 0.0, rng.randf_range(-0.025, 0.025)))
						box_c(wood, p + lat * side * (hw - 0.03) + up * (y + bw * 0.5) + d * off, Basis.looking_at(d) * tilt, Vector3(rng.randf_range(0.04, 0.06), bw, blen), col)
					y += bw + rng.randf_range(0.008, 0.03)
			var z := -run * 0.5
			while z < run * 0.5:
				var rw := rng.randf_range(0.17, 0.27)
				if rng.randf() > 0.1:
					var rcol := fresh_col(rng) if rng.randf() < 0.14 else aged_col(rng) * rng.randf_range(0.8, 1.0)
					var rtilt := Basis.from_euler(Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.02)))
					box_c(wood, p + up * h + d * (z + rw * 0.5), Basis.looking_at(d) * rtilt, Vector3(hw * 2.0 * rng.randf_range(0.9, 1.0) + 0.1, rng.randf_range(0.04, 0.06), rw), rcol)
				z += rw + rng.randf_range(0.01, 0.035)
	# Iron straps on the joints of an old set: a little black at the cap ends.
	for side: float in [-1.0, 1.0]:
		var jp := p + lat * side * (hw - 0.15) + up * (cap_y - 0.22) + lat * sag
		box_c(fx, jp + d * (pw * 0.5 + 0.01), Basis.looking_at(d), Vector3(pw + 0.04, 0.07, 0.025), IRON)


## A spare prop or two stood against a wall, waiting to be set.
static func spare_prop(wood: SurfaceTool, p: Vector3, d: Vector3, hw: float, rng: RandomNumberGenerator) -> void:
	var lat := Vector3(d.z, 0.0, -d.x)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var along := rng.randf_range(-0.8, 0.8)
	var foot := p + lat * side * (hw - 0.4) + d * along
	var top := p + lat * side * (hw - 0.14) + d * (along + 0.02) + Vector3.UP * rng.randf_range(2.4, 3.0)
	beam(wood, foot, top, 0.2, 0.2, fresh_col(rng) if rng.randf() < 0.6 else aged_col(rng))
	if rng.randf() < 0.6:  # a second one beside it, flat to the wall, also leaning only into it
		beam(wood, foot + d * 0.3 + lat * side * 0.06, top + d * 0.3 + lat * side * 0.0, 0.17, 0.17, fresh_col(rng))


func _frames_and_cleats(st: SurfaceTool, fx: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	var total := cum[cum.size() - 1]
	# Oak frames, every 3.6-5.6 m once the walls are solid; three kinds, never the same twice running.
	var s := 12.0
	var last := -1
	var prev_s := -1.0
	while s < total - 6.0:
		if not _near_corner(s, 3.0):
			# Keep a set from standing right at a review camera spot (20, 50, 80 m): nudge it on.
			var sp := s
			for cam_s: float in [20.0, 50.0, 80.0]:
				if absf(sp - cam_s) < 1.6:
					sp = cam_s + 3.6
			var a := _at(sp)
			var p: Vector3 = a[0]
			var d: Vector3 = a[1]
			var variant := rng.randi_range(0, 2)
			if variant == last:
				variant = (variant + 1 + rng.randi_range(0, 1)) % 3
			last = variant
			frame(st, fx, p, d, HW, H, variant, rng)
			if rng.randf() < 0.3:
				spare_prop(st, p, d, HW, rng)
			# A hand-line along the wall between this set and the last one, on the same leg.
			if prev_s > 0.0 and s - prev_s < 6.0:
				var b := _at(prev_s)
				var pa: Vector3 = b[0]
				if (b[1] as Vector3).dot(d) > 0.999:
					_handline(fx, pa, p, d)
			prev_s = s
		else:
			prev_s = -1.0
		s += rng.randf_range(3.6, 5.6)
	# Cleats across the ramp: uneven spacing, some full-width, some part-width, some missing.
	for k in range(1, pts.size() - 1):
		var p0 := pts[k]
		var p1 := pts[k + 1]
		if p0.y - p1.y < 0.01:
			continue
		var f := (p1 - p0).normalized()
		var bas := Basis.looking_at(f, Vector3.UP)
		var l := p0.distance_to(p1)
		var lat := Vector3(f.z, 0, -f.x)
		var t := rng.randf_range(0.1, 0.5)
		while t < l:
			if rng.randf() > 0.18:
				var full := rng.randf() < 0.6
				var wd := (HW * 2.0 - 0.5) if full else rng.randf_range(1.0, 2.0)
				var off := 0.0 if full else rng.randf_range(-0.6, 0.6)
				var col := fresh_col(rng) if rng.randf() < 0.12 else aged_col(rng) * 0.9
				box_c(st, p0 + f * t + lat * off + Vector3.UP * 0.03, bas, Vector3(wd, rng.randf_range(0.05, 0.09), rng.randf_range(0.11, 0.18)), col)
			t += rng.randf_range(0.7, 1.5)


## A rope strung along the wall at hand height between two sets, with a slight sag.
func _handline(fx: SurfaceTool, pa: Vector3, pb: Vector3, d: Vector3) -> void:
	var lat := Vector3(d.z, 0.0, -d.x)
	# Hugs the wall (about 0.1 m off the clear width's edge), hand height, dark tarred hemp.
	var off := lat * (HW - 0.1) + Vector3.UP * 1.0
	var a := pa + off
	var b := pb + off
	var prev := a
	const SEG := 4
	for i in range(1, SEG + 1):
		var t := float(i) / SEG
		var q := a.lerp(b, t) - Vector3.UP * (0.09 * sin(t * PI))
		beam(fx, prev, q, 0.026, 0.026, TAR)
		prev = q
	for q: Vector3 in [a, b]:  # iron staple on the post
		box_c(fx, q + lat * 0.02, Basis.looking_at(d), Vector3(0.05, 0.05, 0.05), IRON)


func _lanterns() -> void:
	var lantern := load("res://assets/hideout/Lighting_Props/lantern.scn") as PackedScene
	var total := cum[cum.size() - 1]
	var s := 16.0
	var side := 1.0
	while s < total - 4.0:
		if not _near_corner(s, 2.5):
			var a := _at(s)
			var p: Vector3 = a[0]
			var d: Vector3 = a[1]
			var lat := Vector3(d.z, 0, -d.x)
			var pos := p + lat * side * (HW - 0.45) + Vector3(0, H - 1.0, 0)
			# Iron arm off the wall that the lantern hangs from.
			var wall := p + lat * side * (HW - 0.04) + Vector3(0, H - 0.62, 0)
			beam(_fx, wall, pos + Vector3(0, 0.3, 0), 0.05, 0.05, IRON)
			beam(_fx, wall + Vector3(0, -0.5, 0), wall + lat * side * -0.3 + Vector3(0, -0.02, 0), 0.04, 0.04, IRON)
			beam(_fx, pos + Vector3(0, 0.3, 0), pos + Vector3(0, 0.12, 0), 0.02, 0.02, IRON)
			if lantern:
				var l := lantern.instantiate() as Node3D
				l.position = pos
				add_child(l)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.8, 0.55)
			light.light_energy = 1.7
			light.omni_range = 5.0
			light.omni_attenuation = 1.6
			light.shadow_enabled = false
			light.distance_fade_enabled = true
			light.distance_fade_begin = 45.0
			light.distance_fade_length = 15.0
			light.position = pos + lat * side * -0.2 + Vector3(0, 0.2, 0)
			add_child(light)
			side = -side
		s += 9.0
