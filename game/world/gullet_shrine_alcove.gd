extends RefCounted
## The Halfway Shrine alcove dressing (Gullet area 5 in docs/gullet_overhaul/AUDIT.md, round 3).
## Plain dressed limestone framing the alcove mouth in the corridor, a flagged floor patch round the shrine,
## a low stone bench against the back wall, a niche ledge with candle stubs, two small candle lights.
## No symbols, carvings or story (the shrine's origin is OPEN in WORLD_BIBLE.md).
## Decoration only: nothing here has collision. The shrine scene is shared by every shrine and is not touched.
## Built a few physics frames after the cave shell exists, so each piece can be set against the rock actually
## there (rays at the walls, the ceiling and the floor); every piece is one merged mesh (Batch helper).
## `g` is the Gullet node (game/world/gullet.gd).

const TIM := preload("res://game/world/gullet_timbers.gd")

const SHRINE := Vector3(20.0, 0.0, 17.6)
## Corridor (x 15.3..18.7) meets the alcove (z from 14.2): the frame stands in the last metre of the corridor.
const FRAME_Z := 13.7

var g: Gullet
var rng := RandomNumberGenerator.new()
var _space: PhysicsDirectSpaceState3D


func _init(gullet: Gullet) -> void:
	g = gullet
	rng.seed = 5005


func build() -> void:
	# A coroutine nobody awaits: keep ourselves alive until it is done.
	g.set_meta("shrine_alcove_builder", self)
	# The rough rock (and its walkable collision) replaces the flat CSG a moment after load: wait for that.
	var waited := 0
	while waited < 900 and not _rough_ready():
		await g.get_tree().physics_frame
		waited += 1
	for i in 3:
		await g.get_tree().physics_frame
	if not g.is_inside_tree():
		return
	_space = g.get_world_3d().direct_space_state
	var wax := StandardMaterial3D.new()
	wax.vertex_color_use_as_albedo = true
	wax.vertex_color_is_srgb = true
	wax.roughness = 0.65
	TIM.Batch._mats[&"wax"] = wax
	# Dressed limestone: the same painted cliff texture the quarry's cut stone uses (triplanar, with its normal
	# map for tooling and pitting), tinted per block and per height by vertex colour.
	var lime := StandardMaterial3D.new()
	lime.vertex_color_use_as_albedo = true
	lime.vertex_color_is_srgb = true
	lime.albedo_texture = load("res://assets/textures_painted/cliff/color.png")
	lime.albedo_color = Color(1.3, 1.27, 1.18)
	lime.normal_enabled = true
	lime.normal_texture = load("res://assets/textures_painted/cliff/normal.png")
	lime.normal_scale = 1.0
	lime.uv1_triplanar = true
	lime.uv1_scale = Vector3.ONE * 0.8
	lime.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lime.roughness = 0.93
	TIM.Batch._mats[&"lime"] = lime
	var b := TIM.Batch.new(rng)
	_frame(b)
	_flags(b)
	var bench_light := _bench(b)
	var ledge_light := _niche(b)
	var mi := MeshInstance3D.new()
	mi.name = "ShrineAlcoveDressing"
	mi.mesh = b.to_mesh()
	g.add_child(mi)
	_candle_light(ledge_light, Color(1.0, 0.68, 0.36), 0.8, 3.6)
	_candle_light(bench_light, Color(1.0, 0.7, 0.38), 0.8, 2.9)


# ---- Rays (the Gullet's own coordinates in and out) -------------------------------------------------

## First hit from `from` along `dir` within `len`, in Gullet-local coordinates; Vector3.INF when nothing is hit.
func _cast(from: Vector3, dir: Vector3, len: float) -> Vector3:
	var o := g.to_global(from)
	var d := g.global_transform.basis * dir
	var h := g._ray(_space, o, d, len)
	if h.has("position"):
		return g.to_local(h["position"] as Vector3)
	return Vector3.INF


func _stone(lo := 0.88, hi := 1.08) -> Color:
	var v := rng.randf_range(lo, hi)
	return Color(0.6 * v, 0.585 * v, 0.55 * v)


func _floor_y(x: float, z: float) -> float:
	var p := _cast(Vector3(x, 1.0, z), Vector3.DOWN, 2.0)
	if p == Vector3.INF or absf(p.y) > 0.4:
		return 0.0
	return p.y


## Floor height under a flag (centre and four corners averaged).
func _floor_top(x: float, z: float, w: float, d: float) -> float:
	# The mean of the centre and the four corners (not the highest): the flag beds into the floor and the
	# odd bump pokes through, instead of the stone standing proud where feet would sink into it (QA, round 3).
	var sum := _floor_y(x, z)
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.5, 0.5]:
			sum += _floor_y(x + sx * w, z + sz * d)
	return sum / 5.0


## X of the corridor wall at a height: the most intruding of three spots across the frame's depth.
func _wall_x(side: float, y: float) -> float:
	var best: float = 15.3 if side < 0.0 else 18.7
	for zz: float in [FRAME_Z - 0.3, FRAME_Z, FRAME_Z + 0.3]:
		var wall := _cast(Vector3(17.0, y, zz), Vector3(side, 0, 0), 3.0)
		if wall != Vector3.INF:
			best = maxf(best, wall.x) if side < 0.0 else minf(best, wall.x)
	return best


# ---- Dressed stone framing the alcove mouth ---------------------------------------------------------------

## Block tone by height: damp and darker at the foot, grimy and sooted toward the ceiling, a little per-block spread.
func _tone(y: float, lo := 0.85, hi := 1.1) -> Color:
	var v := rng.randf_range(lo, hi)
	v *= lerpf(0.68, 1.0, smoothstep(0.0, 0.6, y))
	v *= lerpf(1.0, 0.55, smoothstep(2.0, 3.9, y))
	return Color(0.68 * v, 0.665 * v, 0.62 * v)


## One dressed block: three overlapping boxes give the worn, chamfered edge. `face_x` is +1 when the corridor
## face is the high-x side, -1 for the low-x side, 0 when no x end is exposed. Ends along z are always exposed.
func _blk(b, lo: Vector3, hi: Vector3, face_x: int, col: Color, c := 0.018) -> void:
	var xl := lo.x + (c if face_x < 0 else 0.0)
	var xh := hi.x - (c if face_x > 0 else 0.0)
	var yl := lo.y + c
	var yh := hi.y - c
	var zl := lo.z + c
	var zh := hi.z - c
	_bx(b, Vector3(lo.x, yl, zl), Vector3(hi.x, yh, zh), col)
	_bx(b, Vector3(xl, lo.y, zl), Vector3(xh, hi.y, zh), col * 0.94)
	_bx(b, Vector3(xl, yl, lo.z), Vector3(xh, yh, hi.z), col * 0.94)


func _bx(b, lo: Vector3, hi: Vector3, col: Color) -> void:
	if hi.x - lo.x < 0.01 or hi.y - lo.y < 0.01 or hi.z - lo.z < 0.01:
		return
	col.a = 1.0
	b.box(&"lime", (lo + hi) * 0.5, hi - lo, col, Basis.IDENTITY, 0.0)


func _frame(b) -> void:
	var zl := FRAME_Z - 0.31
	var zh := FRAME_Z + 0.31
	# One clean vertical face per jamb: the most intruding rock along its height sets the plane.
	var face := {}
	for side: float in [-1.0, 1.0]:
		var f: float = 15.3 if side < 0.0 else 18.7
		for y: float in [0.2, 0.6, 1.0, 1.4, 1.8, 2.2, 2.6, 3.0, 3.4]:
			var wx := _wall_x(side, y)
			f = maxf(f, wx) if side < 0.0 else minf(f, wx)
		face[side] = f
	# Jambs: courses of dressed ashlar 0.30-0.38 m high, all with the same face; the rubble and mortar behind
	# them fills out to the rock (dark core, set back so the joints read as shadow).
	var jamb_top := 0.0
	for side: float in [-1.0, 1.0]:
		var fx: float = face[side]
		var rock_x := fx
		var y := 0.0
		var k := 0
		while y < 2.2:
			var h := rng.randf_range(0.30, 0.38)
			var wx := _wall_x(side, y + h * 0.5)
			rock_x = minf(rock_x, wx) if side < 0.0 else maxf(rock_x, wx)
			var depth := clampf(absf(fx - wx) + 0.22, 0.3, 1.1)
			var off := rng.randf_range(-0.012, 0.012)
			var z0 := zl + (0.0 if k % 2 == 0 else 0.03)
			var z1 := zh - (0.03 if k % 2 == 0 else 0.0)
			var lo_x: float = fx - depth if side < 0.0 else fx
			var hi_x: float = fx if side < 0.0 else fx + depth
			if side < 0.0:
				hi_x += off
			else:
				lo_x += off
			_blk(b, Vector3(lo_x, y + 0.006, z0), Vector3(hi_x, y + h - 0.006, z1), int(-side), _tone(y + h * 0.5))
			y += h
			k += 1
		jamb_top = maxf(jamb_top, y)
		# The mortar and rubble core behind the facing.
		var cx0: float = minf(rock_x, fx) - 0.2 if side < 0.0 else fx + 0.03
		var cx1: float = fx - 0.03 if side < 0.0 else maxf(rock_x, fx) + 0.2
		_bx(b, Vector3(cx0, 0.0, zl + 0.03), Vector3(cx1, y, zh - 0.03), Color(0.2, 0.19, 0.17))
	var left_x: float = face[-1.0]
	var right_x: float = face[1.0]
	# Three corbel courses step in 0.3 m each side, then a lintel stone spans what is left (about 1.6 m).
	var y := jamb_top
	for i in 3:
		var h := rng.randf_range(0.24, 0.28)
		var proj := 0.3 * (i + 1)
		var wl := _wall_x(-1.0, y + h * 0.5)
		var wr := _wall_x(1.0, y + h * 0.5)
		_blk(b, Vector3(minf(wl, left_x) - 0.25, y + 0.005, zl - 0.02), Vector3(left_x + proj, y + h - 0.005, zh + 0.02), 1, _tone(y + h * 0.5))
		_blk(b, Vector3(right_x - proj, y + 0.005, zl - 0.02), Vector3(maxf(wr, right_x) + 0.25, y + h - 0.005, zh + 0.02), -1, _tone(y + h * 0.5))
		y += h
	var lin_h := 0.36
	_blk(b, Vector3(left_x + 0.82, y + 0.005, zl - 0.02), Vector3(right_x - 0.82, y + lin_h - 0.005, zh + 0.02), 0, _tone(y + lin_h * 0.5, 0.9, 1.0), 0.022)
	var lin_top := y + lin_h
	# Plain ashlar over the lintel up to the rock: smaller stones, staggered, sootier.
	var ceil := _cast(Vector3(17.0, 3.0, FRAME_Z), Vector3.UP, 3.0)
	var top: float = ceil.y if ceil != Vector3.INF else lin_top + 0.4
	y = lin_top
	var course := 0
	while y < top + 0.05 and course < 3:
		var h := minf(rng.randf_range(0.30, 0.36), top + 0.12 - y)
		if h < 0.12:
			break
		var x := left_x - 0.6 - (0.0 if course % 2 == 0 else 0.35)
		var end_x := right_x + 0.6
		while x < end_x - 0.05:
			var w := minf(rng.randf_range(0.5, 0.85), end_x - x)
			_blk(b, Vector3(x + 0.006, y + 0.005, zl), Vector3(x + w - 0.006, y + h - 0.005, zh), 0, _tone(y + h * 0.5, 0.8, 1.0))
			x += w
		y += h
		course += 1


# ---- The flagged floor ------------------------------------------------------------------------------------

func _flag(b, x: float, z: float, w: float, d: float, yaw: float, grime: float) -> void:
	var fy := _floor_top(x, z, w, d)
	var col := _stone(0.7, 0.92)
	# 1.5 cm above the dirt, the rest sunk into it.
	if rng.randf() < 0.18:
		# Cracked: two pieces, one a little lower and turned.
		var s := Basis(Vector3.UP, yaw)
		var along := s * Vector3.RIGHT
		var f := rng.randf_range(0.35, 0.6)
		var w0 := w * f
		var w1 := w * (1.0 - f)
		b.box(&"lime", Vector3(x, fy + 0.015 - 0.07, z) - along * (w * 0.5 - w0 * 0.5), Vector3(w0 - 0.012, 0.14, d), col, s, grime)
		b.box(&"lime", Vector3(x, fy + 0.008 - 0.07, z) + along * (w * 0.5 - w1 * 0.5), Vector3(w1 - 0.012, 0.14, d),
				col * 0.94, Basis(Vector3.UP, yaw + rng.randf_range(-0.05, 0.05)), grime)
	else:
		b.box(&"lime", Vector3(x, fy + 0.015 - 0.07, z), Vector3(w, 0.14, d), col, Basis(Vector3.UP, yaw), grime)


func _flags(b) -> void:
	var lamp_candles := Vector2(22.4, 17.2)
	for ix in range(-5, 6):
		for iz in range(-5, 5):
			var cx: float = SHRINE.x + ix * 0.82 + rng.randf_range(-0.05, 0.05)
			var cz: float = SHRINE.z + iz * 0.78 + rng.randf_range(-0.05, 0.05)
			var dx := (cx - SHRINE.x) / 3.9
			var dz := (cz - SHRINE.z) / 2.9
			var d := dx * dx + dz * dz
			# The path in from the frame: two stones wide, straight down from the sill to the patch.
			var path: bool = cx > 16.2 and cx < 18.7 and cz > 13.4 and cz < 16.6
			if (d > 1.0 - rng.randf_range(0.0, 0.3) and not path) or cz > 19.55:
				continue
			if Vector2(cx, cz).distance_to(Vector2(SHRINE.x, SHRINE.z)) < 1.0:
				continue
			if Vector2(cx, cz).distance_to(lamp_candles) < 0.45:
				continue
			# Worn ones in the middle, dirtier ones toward the edge; now and then a stone missing.
			if rng.randf() < 0.07 and not path:
				continue
			_flag(b, cx, cz, rng.randf_range(0.62, 0.74), rng.randf_range(0.6, 0.7), rng.randf_range(-0.07, 0.07),
					0.1 + minf(d, 1.0) * 0.25)
	# Swept grit along the patch edge.
	for k in 9:
		var a := rng.randf() * TAU
		var p := Vector2(SHRINE.x + cos(a) * rng.randf_range(3.6, 4.2), SHRINE.z + sin(a) * rng.randf_range(2.5, 3.0))
		if p.y > 20.7 or p.y < 14.5:
			continue
		var sz := rng.randf_range(0.04, 0.09)
		b.rock(&"lime", Vector3(p.x, _floor_y(p.x, p.y) + sz * 0.2, p.y), Vector3(sz * 1.3, sz, sz), _stone(0.6, 0.8))


# ---- The bench ----------------------------------------------------------------------------------------------

## A low stone bench along the back (south) wall, behind the shrine. Returns where its candle light goes.
func _bench(b) -> Vector3:
	var wz := 21.0
	for x: float in [16.8, 18.0, 19.2]:
		var wall := _cast(Vector3(x, 0.6, 19.8), Vector3.BACK, 2.0)
		if wall != Vector3.INF:
			wz = minf(wz, wall.z)
	# Keep the bench out of the shrine's 1.8 m ring (z up to 19.4).
	var back := maxf(wz - 0.03, 20.0)
	var depth := 0.46
	var zc := back - depth * 0.5
	var fy := _floor_y(18.0, zc)
	var len := 2.8
	var x0 := 16.7
	for ex: float in [x0 + 0.22, x0 + len - 0.22]:
		b.box(&"lime", Vector3(ex, fy + 0.19, zc), Vector3(0.38, 0.4, depth - 0.04), _stone(0.85, 1.0), Basis(Vector3.UP, rng.randf_range(-0.02, 0.02)), 0.3)
	b.box(&"lime", Vector3(x0 + len * 0.5, fy + 0.46, zc), Vector3(len, 0.11, depth), _stone(0.92, 1.08), Basis.IDENTITY, 0.15)
	# A worn dip and a chipped corner on the seat.
	b.box(&"lime", Vector3(x0 + len * 0.45, fy + 0.52, zc), Vector3(0.9, 0.012, depth - 0.14), _stone(1.02, 1.12), Basis.IDENTITY, 0.0)
	b.box(&"lime", Vector3(x0 + len * 0.5, fy + 0.29, zc), Vector3(len - 0.5, 0.2, depth - 0.12), _stone(0.55, 0.7), Basis.IDENTITY, 0.5)
	# Candles on the east end of the seat (the end toward the shrine), with wax run onto the stone.
	var seat_top := fy + 0.515
	_candle(b, Vector3(x0 + len - 0.3, seat_top, zc - 0.04), 0.17, 0.024, true, true)
	_candle(b, Vector3(x0 + len - 0.52, seat_top, zc + 0.05), 0.09, 0.026, true, false)
	_candle(b, Vector3(x0 + len - 0.66, seat_top, zc - 0.07), 0.05, 0.022, false, false)
	return Vector3(x0 + len - 0.36, seat_top + 0.3, zc - 0.05)


# ---- The niche ledge ------------------------------------------------------------------------------------------

## A dressed niche on the east wall: a dark back plate, two jambs, a lintel and a ledge with candle stubs.
## Returns where its candle light goes.
func _niche(b) -> Vector3:
	var wx := 25.0
	for z: float in [18.8, 19.2, 19.6]:
		var wall := _cast(Vector3(23.8, 1.3, z), Vector3.RIGHT, 2.0)
		if wall != Vector3.INF:
			wx = minf(wx, wall.x)
	var fy := _floor_y(24.0, 19.2)
	var zc := 19.2
	# Back plate (dark, recessed look), jambs, lintel: proud of the rock by 4 cm at most.
	b.box(&"lime", Vector3(wx - 0.03, fy + 1.3, zc), Vector3(0.12, 0.98, 0.84), _stone(0.45, 0.55), Basis.IDENTITY, 0.1)
	for dz: float in [-0.5, 0.5]:
		b.box(&"lime", Vector3(wx - 0.09, fy + 1.3, zc + dz), Vector3(0.24, 1.08, 0.18), _stone(0.95, 1.1), Basis.IDENTITY, 0.1)
	b.box(&"lime", Vector3(wx - 0.11, fy + 1.9, zc), Vector3(0.28, 0.17, 1.28), _stone(0.95, 1.1), Basis.IDENTITY, 0.1)
	# The ledge: a slab out from the wall, under the opening.
	var ledge_y := fy + 0.78
	b.box(&"lime", Vector3(wx - 0.19, ledge_y, zc), Vector3(0.38, 0.1, 1.2), _stone(1.0, 1.12), Basis.IDENTITY, 0.1)
	var top := ledge_y + 0.05
	_candle(b, Vector3(wx - 0.24, top, zc - 0.3), 0.14, 0.026, true, true)
	_candle(b, Vector3(wx - 0.2, top, zc - 0.02), 0.09, 0.028, true, false)
	_candle(b, Vector3(wx - 0.27, top, zc + 0.24), 0.2, 0.025, true, true)
	_candle(b, Vector3(wx - 0.17, top, zc + 0.4), 0.05, 0.024, false, false)
	return Vector3(wx - 0.3, top + 0.38, zc)


# ---- A candle ----------------------------------------------------------------------------------------------------

## A tallow candle stub: leaning a hair, a wick, wax run down one side and pooled at the foot. `lit` adds a flame.
func _candle(b, at: Vector3, h: float, r: float, lit: bool, drips: bool) -> void:
	var tilt := Vector3(rng.randf_range(-0.012, 0.012), 0.0, rng.randf_range(-0.012, 0.012))
	var wax := Color(0.9, 0.84, 0.66) * rng.randf_range(0.9, 1.05)
	wax.a = 1.0
	b.pole(&"wax", at, at + Vector3(0, h, 0) + tilt, r, r * 0.9, wax, 7, 0.0)
	b.pole(&"iron", at + Vector3(0, h, 0) + tilt, at + Vector3(0, h + 0.022, 0) + tilt, 0.003, 0.002, Color(0.1, 0.09, 0.08), 4, 0.0)
	# The pool of wax at the foot.
	b.blob(&"wax", at + Vector3(0, 0.004, 0), Vector3(r * 2.4, 0.007, r * 2.2), wax * 0.95, 0.0)
	if drips:
		for k in 2:
			var a := rng.randf() * TAU
			var dl := h * rng.randf_range(0.35, 0.7)
			var dp := at + Vector3(cos(a) * r * 0.95, h - dl * 0.5, sin(a) * r * 0.95)
			b.pole(&"wax", dp + Vector3(0, dl * 0.5, 0), dp - Vector3(0, dl * 0.5, 0), r * 0.3, r * 0.4, wax * 1.04, 5, 0.0)
	if lit:
		b.blob(&"flame", at + Vector3(0, h + 0.05, 0) + tilt, Vector3(0.011, 0.028, 0.011), Color.WHITE)


func _candle_light(at: Vector3, col: Color, energy: float, range_: float) -> void:
	var light := OmniLight3D.new()
	light.name = "ShrineAlcoveCandleLight"
	light.position = at
	light.light_color = col
	light.light_energy = energy
	light.omni_range = range_
	light.omni_attenuation = 2.0
	light.shadow_enabled = false
	g.add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", energy * 1.15, rng.randf_range(0.18, 0.4))
	tw.tween_property(light, "light_energy", energy * 0.85, rng.randf_range(0.18, 0.4))


## True once the Gullet has built its rough-rock walking collision (a StaticBody3D with a trimesh child).
func _rough_ready() -> bool:
	for c in g.get_children():
		if c is StaticBody3D and c.get_child_count() > 0:
			var cs := c.get_child(0) as CollisionShape3D
			if cs != null and cs.shape is ConcavePolygonShape3D:
				return true
	return false
