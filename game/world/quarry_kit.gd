class_name QuarryKit
extends RefCounted
## The Greenwood's worked-stone kit, built in code: squared limestone blocks
## (whole, broken, half-cut), flat slabs and angular rubble for scree, and the
## materials they share (pale limestone matched to the terrain's quarry faces,
## old oak for timbers). Meshes are built once and cached.
##
## mesh(name, variant) -> ArrayMesh for "block", "block_broken", "slab", "rubble".
## Base sits at y = 0, centered on x/z.

const STONE_TEX := "res://assets/textures_painted/tithe_rock/color.png"
const STONE_NRM := "res://assets/textures_painted/tithe_rock/normal.png"

static var _cache := {}
static var _mats := {}


static func mesh(kind: String, variant: int) -> ArrayMesh:
	var key := "%s%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"block":
			var s := Vector3(rng.randf_range(1.2, 1.8), rng.randf_range(0.6, 0.8), rng.randf_range(0.7, 0.9))
			rock_box(st, Vector3(0, s.y * 0.5, 0), s, 0.0, rng, 0.03)
		"block_broken":
			var s := Vector3(rng.randf_range(0.9, 1.5), rng.randf_range(0.5, 0.75), rng.randf_range(0.6, 0.85))
			rock_box(st, Vector3(0, s.y * 0.5, 0), s, 0.0, rng, 0.14)
		"slab":
			var s := Vector3(rng.randf_range(1.4, 2.4), rng.randf_range(0.18, 0.32), rng.randf_range(1.0, 1.7))
			rock_box(st, Vector3(0, s.y * 0.5, 0), s, rng.randf_range(-0.3, 0.3), rng, 0.1)
		_:  # rubble: a few angular chunks in a heap
			for i in rng.randi_range(4, 7):
				var s := Vector3.ONE * rng.randf_range(0.25, 0.6) * Vector3(rng.randf_range(0.8, 1.4), rng.randf_range(0.6, 1.0), rng.randf_range(0.8, 1.3))
				var p := Vector3(rng.randf_range(-0.7, 0.7), s.y * 0.35, rng.randf_range(-0.7, 0.7))
				rock_box(st, p, s, rng.randf() * TAU, rng, 0.22)
	st.generate_normals()
	st.index()
	st.set_material(stone_material())
	var m := st.commit()
	_cache[key] = m
	return m


## A box with every corner pushed about a little (jag = how much, as a share of size),
## so blocks read as hewn stone rather than perfect cubes. Flat-shaded faces.
static func rock_box(st: SurfaceTool, center: Vector3, size: Vector3, yaw: float, rng: RandomNumberGenerator, jag: float) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for i in 8:
		var v := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
		v += Vector3(rng.randf_range(-1, 1) * size.x, rng.randf_range(-1, 1) * size.y, rng.randf_range(-1, 1) * size.z) * jag * 0.5
		c.append(center + v.rotated(Vector3.UP, yaw))
	var faces := [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	for f: Array in faces:
		var a: Vector3 = c[f[0]]
		var b: Vector3 = c[f[1]]
		var cc: Vector3 = c[f[2]]
		var d: Vector3 = c[f[3]]
		var n := (b - a).cross(cc - a)
		var mid := (a + b + cc + d) * 0.25
		# Godot faces are clockwise from outside: flip if the normal points inward.
		if n.dot(mid - center) > 0.0:
			for v in [a, cc, b, a, d, cc]:
				st.add_vertex(v)
		else:
			for v in [a, b, cc, a, cc, d]:
				st.add_vertex(v)


static func stone_material() -> StandardMaterial3D:
	if _mats.has("stone"):
		return _mats.stone
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(STONE_TEX)
	m.albedo_color = Color(1.35, 1.32, 1.22)  # the dark scan lifted to pale limestone (#B5B1A3 / #777C78)
	m.normal_enabled = true
	m.normal_texture = load(STONE_NRM)
	m.normal_scale = 0.8
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.45, 0.45, 0.45)
	m.roughness = 0.92
	m.metallic_specular = 0.2
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats.stone = m
	return m


static func timber_material() -> Material:
	if not _mats.has("timber"):
		_mats.timber = load("res://assets/hideout/Materials/wood_aged.tres")
	return _mats.timber


# ---------------------------------------------------------------------------------------------
# Quarry works pieces (Gullet art overhaul, areas 1-2). Built once from the hideout mesh builder
# (meters, one surface per material), cached, shared by quarry_works.gd and gullet_yard.gd.
# Period kit only: wooden carts and barrows, hand tools, rope, a lashed crane, mixed block
# stacks on bearers, spoil heaps, a drainage gutter, a plank cart way. Two timbers: "old" and
# "grey" are the old quarry's dark oak; "fresh" is the pale cut wood of the outlaws' repairs.
# Local frame: origin on the ground, long axis along x, "front" (the side you look at) +z.
# ---------------------------------------------------------------------------------------------
const Kit := preload("res://assets/hideout/Materials/kit.gd")

static var _pieces := {}


static func piece(kind: String, variant := 0) -> ArrayMesh:
	var key := "%s#%d" % [kind, variant]
	if _pieces.has(key):
		return _pieces[key]
	var b = Kit.MB.new((hash(key) & 0xffff) + 11)
	var old := Kit.wood("dark")
	var grey := Kit.wood("grey")
	var dark := Kit.wood("burnt")
	var fresh := Kit.wood("fresh")
	var iron := Kit.iron()
	var rope := Kit.rope()
	var stone := stone_material()
	var mud := Kit.plain(Color(0.3, 0.23, 0.16), 0.4)
	var pit := Kit.plain(Color(0.05, 0.045, 0.04), 0.95)
	var rng: RandomNumberGenerator = b.rng
	match kind:
		"spoil":
			# A tipped heap of waste chips: a faceted mound with lumps and loose spalls round its foot.
			var sz: Vector3 = [Vector3(2.5, 1.0, 1.9), Vector3(2.0, 0.8, 1.6), Vector3(3.0, 1.15, 2.2)][variant % 3]
			b.blob(stone, Vector3(0, -0.1, 0), sz, variant * 13 + 3, 0.3, 1.7, 7, 12, Basis(), true, 0.0)
			b.blob(stone, Vector3(sz.x * 0.55, -0.1, sz.z * 0.25), sz * 0.5, variant * 13 + 5, 0.3, 1.7, 6, 10, Basis(), true, 0.0)
			b.blob(stone, Vector3(-sz.x * 0.5, -0.1, -sz.z * 0.3), sz * 0.45, variant * 13 + 8, 0.3, 1.7, 6, 10, Basis(), true, 0.0)
			for i in 9:
				var a := rng.randf() * TAU
				var rr := rng.randf_range(0.85, 1.25)
				b.box(stone, Vector3(cos(a) * sz.x * rr, 0.07, sin(a) * sz.z * rr), Vector3(rng.randf_range(0.2, 0.5), rng.randf_range(0.1, 0.24), rng.randf_range(0.2, 0.45)), Basis(Vector3.UP, rng.randf() * TAU), 0.05)
		"sledge":
			# A stone-sledge: two runners, a plank bed, log rollers laid ahead. variant 0 carries a lashed block.
			for s in [-1.0, 1.0]:
				b.box(old, Vector3(-0.05, 0.09, s * 0.46), Vector3(1.9, 0.14, 0.15), Basis(), 0.01)
				b.box(old, Vector3(1.0, 0.15, s * 0.46), Vector3(0.34, 0.12, 0.15), Basis(Vector3.BACK, 0.5), 0.01)
			for x in [-0.7, 0.0, 0.7]:
				b.box(old, Vector3(x, 0.2, 0), Vector3(0.16, 0.09, 1.2), Basis(), 0.008)
			for i in 4:
				b.box(grey, Vector3(-0.05, 0.27, -0.36 + i * 0.24), Vector3(1.7, 0.05, 0.22), Basis(), 0.008)
			for x in [1.55, 2.25]:
				b.cyl(old, Vector3(x, 0.1, -0.62), Vector3(x, 0.1, 0.62), 0.09, 0.09, 8, 0.01)
			if variant == 0:
				b.box(stone, Vector3(-0.05, 0.66, 0), Vector3(1.35, 0.7, 0.85), Basis(Vector3.UP, 0.04), 0.025)
				for x in [-0.4, 0.4]:
					b.cyl(rope, Vector3(x, 0.3, -0.5), Vector3(x, 1.03, -0.45), 0.022, 0.022, 5, 0.0, false)
					b.cyl(rope, Vector3(x, 1.03, -0.45), Vector3(x, 1.03, 0.45), 0.022, 0.022, 5, 0.0, false)
					b.cyl(rope, Vector3(x, 1.03, 0.45), Vector3(x, 0.3, 0.5), 0.022, 0.022, 5, 0.0, false)
				b.cyl(iron, Vector3(0.6, 0.31, 0.7), Vector3(-0.6, 0.38, 0.95), 0.03, 0.03, 6)  # an iron crow laid by
		"cart":
			# A two-wheeled wooden cart, solid plank wheels, shafts forward (+x). variant 1 carries rubble.
			b.box(old, Vector3(0, 0.66, 0), Vector3(1.5, 0.07, 1.0), Basis(), 0.008)
			for s in [-1.0, 1.0]:
				for i in 2:
					b.box(grey if i == 0 else old, Vector3(0, 0.78 + i * 0.17, s * 0.5), Vector3(1.5, 0.15, 0.04), Basis(), 0.006)
				b.box(old, Vector3(s * 0.75, 0.86, 0), Vector3(0.04, 0.34, 1.0), Basis(), 0.006)
				b.cyl(old, Vector3(0, 0.46, s * 0.62 - 0.04), Vector3(0, 0.46, s * 0.62 + 0.04), 0.46, 0.46, 14, 0.012)
				b.box(grey, Vector3(0, 0.46, s * 0.62 + s * 0.05), Vector3(0.88, 0.07, 0.03), Basis(), 0.004)
				b.box(grey, Vector3(0, 0.46, s * 0.62 + s * 0.05), Vector3(0.88, 0.07, 0.03), Basis(Vector3.BACK, PI * 0.5), 0.004)
				b.cyl(dark, Vector3(0, 0.46, s * 0.62), Vector3(0, 0.46, s * 0.62 + s * 0.12), 0.09, 0.075, 8)
				b.cyl(old, Vector3(0.6, 0.7, s * 0.38), Vector3(2.0, 0.2, s * 0.38), 0.04, 0.035, 7, 0.006)
			b.cyl(dark, Vector3(0, 0.46, -0.72), Vector3(0, 0.46, 0.72), 0.04, 0.04, 8)
			b.cyl(old, Vector3(2.0, 0.2, -0.38), Vector3(2.0, 0.2, 0.38), 0.03, 0.03, 6)
			b.box(fresh, Vector3(-0.2, 0.95, 0.5), Vector3(0.62, 0.15, 0.045), Basis(), 0.004)  # a patched board
			if variant == 1:
				b.blob(stone, Vector3(0, 0.74, 0), Vector3(0.7, 0.34, 0.42), 17, 0.3, 1.6, 6, 10, Basis(), true, 0.0)
		"barrow":
			# A two-man hand barrow: slatted bed between two long handles, legs at the back. variant 1 is loaded.
			for s in [-1.0, 1.0]:
				b.cyl(old, Vector3(-1.0, 0.42, s * 0.34), Vector3(0.95, 0.42, s * 0.34), 0.032, 0.03, 6, 0.004)
				b.cyl(old, Vector3(-0.78, 0.42, s * 0.34), Vector3(-0.8, 0.0, s * 0.34), 0.03, 0.03, 6)
			for i in 6:
				b.box(grey, Vector3(-0.5 + i * 0.2, 0.45, 0), Vector3(0.17, 0.04, 0.78), Basis(), 0.005)
			for s in [-1.0, 1.0]:
				b.box(old, Vector3(0, 0.5, s * 0.4), Vector3(1.1, 0.12, 0.03), Basis(), 0.004)
			if variant == 1:
				b.blob(stone, Vector3(0, 0.52, 0), Vector3(0.5, 0.2, 0.32), 23, 0.3, 1.6, 5, 9, Basis(), true, 0.0)
		"bucket":
			# Staved wooden buckets with hoops and a rope bail. variant 1: a second one beside it.
			for k in (2 if variant == 1 else 1):
				var o := Vector3(0.42 * k, 0, 0.12 * k)
				b.cyl(old, o, o + Vector3(0, 0.32, 0), 0.15, 0.19, 10, 0.008)
				for y in [0.07, 0.26]:
					b.cyl(grey, o + Vector3(0, y, 0), o + Vector3(0, y + 0.03, 0), 0.172 if y < 0.1 else 0.19, 0.173 if y < 0.1 else 0.192, 10, 0.0, false)
				b.cyl(rope, o + Vector3(-0.19, 0.3, 0), o + Vector3(-0.1, 0.5, 0), 0.012, 0.012, 4, 0.0, false)
				b.cyl(rope, o + Vector3(-0.1, 0.5, 0), o + Vector3(0.1, 0.5, 0), 0.012, 0.012, 4, 0.0, false)
				b.cyl(rope, o + Vector3(0.1, 0.5, 0), o + Vector3(0.19, 0.3, 0), 0.012, 0.012, 4, 0.0, false)
		"rack":
			# A tool rack against a wall (the wall is at z = 0): two posts, rails, picks, spades, a beetle, a rope coil.
			for s in [-1.0, 1.0]:
				b.cyl(dark, Vector3(s * 1.0, -0.05, 0.07), Vector3(s * 1.0, 2.0, 0.07), 0.065, 0.055, 7, 0.006)
			b.box(old, Vector3(0, 1.7, 0.07), Vector3(2.1, 0.07, 0.07), Basis(), 0.004)
			b.box(old, Vector3(0, 1.0, 0.07), Vector3(2.1, 0.06, 0.07), Basis(), 0.004)
			for x in [-0.65, -0.3]:  # picks
				b.cyl(old, Vector3(x, 1.62, 0.16), Vector3(x, 0.5, 0.16), 0.026, 0.02, 6, 0.004)
				b.box(iron, Vector3(x, 1.62, 0.16), Vector3(0.58, 0.05, 0.045), Basis(), 0.004)
				b.box(iron, Vector3(x - 0.3, 1.6, 0.16), Vector3(0.1, 0.04, 0.04), Basis(Vector3.BACK, 0.4), 0.002)
				b.box(iron, Vector3(x + 0.3, 1.6, 0.16), Vector3(0.1, 0.04, 0.04), Basis(Vector3.BACK, -0.4), 0.002)
			for x in [0.1, 0.45]:  # spades: wooden blade, iron shoe
				b.cyl(old, Vector3(x, 1.62, 0.16), Vector3(x, 0.72, 0.16), 0.026, 0.022, 6, 0.004)
				b.box(grey, Vector3(x, 0.56, 0.16), Vector3(0.21, 0.34, 0.025), Basis(), 0.004)
				b.box(iron, Vector3(x, 0.4, 0.16), Vector3(0.22, 0.03, 0.035), Basis(), 0.002)
			b.cyl(old, Vector3(0.82, 1.62, 0.16), Vector3(0.82, 0.95, 0.16), 0.025, 0.022, 6, 0.004)
			b.cyl(fresh, Vector3(0.82, 1.65, 0.05), Vector3(0.82, 1.65, 0.3), 0.085, 0.085, 8, 0.006)  # beetle
			b.cyl(rope, Vector3(-0.9, 1.22, 0.13), Vector3(-0.9, 1.22, 0.24), 0.2, 0.2, 10, 0.02)
			b.cyl(rope, Vector3(-0.9, 1.22, 0.23), Vector3(-0.9, 1.22, 0.3), 0.13, 0.13, 8, 0.02)
		"props_lean":
			# Timber props waiting to be set: three fresh-cut poles leaning on the wall (wall at z = 0), one lashed.
			for i in 3:
				var x := -0.45 + i * 0.45
				b.cyl(fresh, Vector3(x, 0.0, 0.58 - i * 0.04), Vector3(x + 0.05, 2.9, 0.1), 0.115, 0.09, 8, 0.012)
			b.cyl(rope, Vector3(-0.5, 1.5, 0.28), Vector3(0.5, 1.5, 0.3), 0.045, 0.045, 5, 0.0, false)
			b.box(fresh, Vector3(0.95, 0.12, 0.5), Vector3(0.18, 0.18, 1.0), Basis(Vector3.UP, 0.15), 0.01)  # a squared offcut
		"timber_pile":
			# Hewn beams (variant 0) or round props (variant 1) stacked on two bearers.
			for x in [-0.95, 0.95]:
				b.box(old, Vector3(x, 0.07, 0), Vector3(0.14, 0.14, 1.1), Basis(), 0.006)
			for r in 3:
				var n := 4 - r
				for i in n:
					var z := (i - (n - 1) * 0.5) * 0.25
					var o := rng.randf_range(-0.12, 0.12)
					if variant == 0:
						b.box(fresh, Vector3(o, 0.25 + r * 0.22, z), Vector3(2.6, 0.2, 0.2), Basis(), 0.01)
					else:
						b.cyl(fresh, Vector3(-1.3 + o, 0.25 + r * 0.22, z), Vector3(1.3 + o, 0.25 + r * 0.22, z), 0.105, 0.09, 7, 0.012)
		"tools":
			# Tools dropped on the floor: a beetle, wedges, a crow, a pick.
			b.cyl(old, Vector3(-0.4, 0.05, 0), Vector3(0.1, 0.05, 0.06), 0.025, 0.022, 6)
			b.cyl(fresh, Vector3(-0.45, 0.1, -0.1), Vector3(-0.45, 0.1, 0.1), 0.085, 0.085, 8, 0.006)
			for i in 3:
				b.box(iron, Vector3(0.3 + i * 0.16, 0.03, -0.25 + i * 0.07), Vector3(0.17, 0.05, 0.065), Basis(Vector3.UP, 0.4 * i + 0.3), 0.004)
			b.cyl(iron, Vector3(-0.2, 0.025, 0.4), Vector3(0.85, 0.025, 0.55), 0.022, 0.022, 6)
			b.cyl(old, Vector3(0.0, 0.03, -0.55), Vector3(0.95, 0.03, -0.45), 0.024, 0.02, 6)
			b.box(iron, Vector3(-0.05, 0.05, -0.56), Vector3(0.5, 0.045, 0.04), Basis(Vector3.UP, -0.1), 0.004)
		"stack_cut":
			# Dressed blocks on timber bearers: a mixed stack (long and short, shifted joints, a skipped slot, a loose block), not a pyramid.
			for z in [-0.5, 0.5]:
				b.box(old, Vector3(0, 0.06, z), Vector3(3.8, 0.12, 0.14), Basis(), 0.006)
			var y := 0.12
			for r in 3:
				var h := rng.randf_range(0.5, 0.68)
				var cursor: float = -1.8 + [0.0, 0.55, -0.1][r] + rng.randf_range(0.0, 0.15)
				var count := 3 if r == 0 else 2
				for i in count:
					var w := rng.randf_range(0.95, 1.4)
					b.box(stone, Vector3(cursor + w * 0.5, y + h * 0.5, rng.randf_range(-0.04, 0.04)), Vector3(w, h, rng.randf_range(0.78, 0.95)), Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), 0.022)
					cursor += w + 0.04
				y += h + 0.01
			b.box(stone, Vector3(2.05, 0.29, 0.25), Vector3(0.85, 0.58, 0.6), Basis(Vector3.UP, 0.5 + variant), 0.05)
			b.box(stone, Vector3(-2.0, 0.12, -0.2), Vector3(0.5, 0.24, 0.4), Basis(Vector3.UP, 1.0), 0.06)
		"cut_face":
			# A dressed quarry face, set into a rough wall (the wall is at z = 0; the face stands out about 0.6-0.8 m).
			# Stepped courses of hewn blocks with a few cut out, and a row of wedge pits along a split line.
			var w_total: float = [4.4, 3.2, 5.2][variant % 3]
			var rows: int = [4, 3, 4][variant % 3]
			var y := 0.0
			for r in rows:
				var h := rng.randf_range(0.5, 0.72)
				var span := w_total - r * 0.25
				var cursor := -span * 0.5 + (r % 2) * 0.1
				var end := span * 0.5
				while cursor < end - 0.3:
					var bw := minf(rng.randf_range(0.9, 1.6), end - cursor)
					if end - cursor - bw < 0.9:
						bw = end - cursor
					var d := rng.randf_range(0.75, 0.95)
					var zc := 0.3 + rng.randf_range(-0.03, 0.1) - r * 0.05
					b.box(stone, Vector3(cursor + bw * 0.5, y + h * 0.5, zc), Vector3(bw, h, d), Basis(Vector3.UP, rng.randf_range(-0.02, 0.02)), 0.02)
					if r == 0 and variant == 2:
						b.box(pit, Vector3(cursor + bw * 0.5, y + h - 0.14, zc + d * 0.5 + 0.002), Vector3(0.12, 0.07, 0.03), Basis(), 0.0)
					cursor += bw + 0.03
				y += h + 0.02
		"gutter":
			# A drainage channel cut along the floor, 2 m a piece, stone lips and a dark wet bed. variant 1: a plank across.
			for s in [-1.0, 1.0]:
					var ds := _dark_stone()
					var cx := -1.0
					while cx < 0.95:
						var lw := minf(rng.randf_range(0.5, 0.95), 1.0 - cx)
						b.box(ds, Vector3(cx + lw * 0.5, rng.randf_range(0.06, 0.1), s * 0.36 + rng.randf_range(-0.04, 0.04)), Vector3(lw, rng.randf_range(0.14, 0.24), rng.randf_range(0.2, 0.3)), Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), 0.05)
						cx += lw + 0.03
			b.box(mud, Vector3(0, 0.012, 0), Vector3(2.0, 0.03, 0.52), Basis(), 0.0)
			if variant == 1:
				b.box(grey, Vector3(0.2, 0.19, 0), Vector3(0.5, 0.05, 1.0), Basis(Vector3.UP, 0.1), 0.008)
		"runway":
			# A worn cart way: cross-laid boards with gaps (a plank road, not rails), churned mud either side and between.
			b.box(mud, Vector3(0, 0.01, 0), Vector3(2.0, 0.03, 2.1), Basis(), 0.0)
			for i in 5:
				b.box(grey if i % 3 != 1 else old, Vector3(-0.8 + i * 0.4 + rng.randf_range(-0.02, 0.02), 0.022, rng.randf_range(-0.03, 0.03)), Vector3(0.42, 0.04, 1.5), Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), 0.006)
		"ruts":
			# Cart ruts: two low, dark strips of wet churned mud, rounded and overlapping so they read as worn ground, not boards.
			var wet := Kit.plain(Color(0.17, 0.125, 0.085), 0.95)
			for s in [-1.0, 1.0]:
				for k in 4:
					b.blob(wet, Vector3(-1.05 + k * 0.7 + rng.randf_range(-0.1, 0.1), -0.02, s * rng.randf_range(0.42, 0.55)), Vector3(rng.randf_range(0.6, 0.85), 0.05, rng.randf_range(0.24, 0.34)), variant * 7 + k + int(s) + 20, 0.2, 1.4, 5, 12, Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), true, 0.0)
		"mudpatch":
			b.blob(mud, Vector3(0, -0.05, 0), Vector3(1.5, 0.13, 1.0), variant + 4, 0.3, 1.5, 4, 10, Basis(), true, 0.0)
		"tripod":
			# A lashed three-pole lifting tripod with a hand windlass, a rope over a wooden block and a stone resting in its sling.
			# Back leg toward -z (put that against the wall); the two front legs spread to +z.
			var apex := Vector3(0, 4.1, 0)
			var feet := [Vector3(0, 0, -1.7), Vector3(-1.5, 0, 0.85), Vector3(1.5, 0, 0.85)]
			for f: Vector3 in feet:
				b.cyl(old, f, apex + Vector3(f.x * 0.04, 0.25, f.z * 0.04), 0.1, 0.07, 7, 0.01)
			for k in 3:
				b.cyl(rope, Vector3(0, 3.78 + k * 0.1, 0), Vector3(0, 3.84 + k * 0.1, 0), 0.19, 0.19, 10)
			b.box(dark, Vector3(0, 3.55, 0), Vector3(0.14, 0.3, 0.1), Basis(), 0.004)
			b.cyl(rope, Vector3(0, 3.7, 0), Vector3(0, 0.62, 0), 0.025, 0.025, 5, 0.0, false)
			b.box(stone, Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 0.7), Basis(Vector3.UP, 0.3), 0.025)
			for s in [-1.0, 1.0]:
				b.cyl(rope, Vector3(0, 0.66, 0), Vector3(s * 0.45, 0.4, 0.2), 0.02, 0.02, 4, 0.0, false)
				b.cyl(rope, Vector3(0, 0.66, 0), Vector3(s * 0.45, 0.4, -0.2), 0.02, 0.02, 4, 0.0, false)
			# windlass between the front legs (about 1 m up), crank at one end, rope paying off to the block
			var wy := 1.0
			var wx := 1.5 * (1.0 - wy / 4.1)
			var wz := 0.85 * (1.0 - wy / 4.1)
			b.cyl(old, Vector3(-wx, wy, wz), Vector3(wx, wy, wz), 0.1, 0.1, 8, 0.01)
			b.cyl(rope, Vector3(-0.35, wy, wz), Vector3(0.35, wy, wz), 0.14, 0.14, 8, 0.015)
			b.cyl(old, Vector3(wx, wy, wz), Vector3(wx + 0.3, wy + 0.4, wz), 0.03, 0.03, 5)
			b.cyl(old, Vector3(-wx, wy, wz), Vector3(-wx - 0.3, wy - 0.4, wz), 0.03, 0.03, 5)
			b.cyl(rope, Vector3(0, wy + 0.14, wz), Vector3(0, 3.62, 0.04), 0.025, 0.025, 5, 0.0, false)
		"crane":
			# The high bench's shear-legs: two lashed oak legs leaning out over the floor, a cross brace, a hand windlass,
			# a back-stay, a block-and-fall and a hewn stone in its sling. Feet at x = +-1.8 on the ground; apex 7 m up, 3.4 m out (+z).
			var apex := Vector3(0, 7.0, 3.4)
			for s in [-1.0, 1.0]:
				b.cyl(old, Vector3(s * 1.8, 0, 0), apex + Vector3(s * 0.12, 0.3, 0), 0.15, 0.11, 8, 0.01)
			for k in 3:
				b.cyl(rope, apex + Vector3(-0.35, 0.1 - k * 0.13, 0), apex + Vector3(0.35, 0.1 - k * 0.13, 0), 0.13, 0.13, 8)
			b.cyl(old, Vector3(-1.3, 2.19, 1.02), Vector3(1.3, 2.19, 1.02), 0.06, 0.06, 6, 0.006)
			b.cyl(old, Vector3(-1.565, 1.02, 0.476), Vector3(1.565, 1.02, 0.476), 0.11, 0.11, 8, 0.01)
			b.cyl(rope, Vector3(-0.5, 1.02, 0.476), Vector3(0.5, 1.02, 0.476), 0.15, 0.15, 8, 0.015)
			b.cyl(old, Vector3(1.565, 1.02, 0.476), Vector3(1.8, 1.5, 0.476), 0.03, 0.03, 5)
			b.cyl(old, Vector3(-1.565, 1.02, 0.476), Vector3(-1.8, 0.55, 0.476), 0.03, 0.03, 5)
			b.cyl(rope, Vector3(0, 1.2, 0.5), apex + Vector3(0, -0.25, 0), 0.028, 0.028, 5, 0.0, false)
			b.box(dark, apex + Vector3(0, -0.2, 0), Vector3(0.16, 0.28, 0.12), Basis(), 0.004)
			var hook := apex + Vector3(0, -4.2, 0)
			b.cyl(rope, apex + Vector3(0, -0.3, 0), hook, 0.028, 0.028, 5, 0.0, false)
			b.box(stone, hook + Vector3(0, -0.4, 0), Vector3(1.4, 0.7, 0.8), Basis(Vector3.UP, 0.3), 0.03)
			for s in [-1.0, 1.0]:
				b.cyl(rope, hook, hook + Vector3(s * 0.6, -0.1, 0.25), 0.02, 0.02, 4, 0.0, false)
				b.cyl(rope, hook, hook + Vector3(s * 0.6, -0.1, -0.25), 0.02, 0.02, 4, 0.0, false)
			b.cyl(rope, apex, Vector3(0, 0.3, -4.5), 0.028, 0.028, 5, 0.0, false)
			b.cyl(fresh, Vector3(-2.35, 0, -0.9), Vector3(-1.62, 1.1, -0.05), 0.07, 0.065, 7, 0.01)  # a fresh prop under the left foot
	var m: ArrayMesh = b.build()
	_pieces[key] = m
	return m


## Puts a piece into the world: a MeshInstance3D under `parent`, at `local_pos`, turned `yaw` radians,
## with one box collider from the piece's bounds when `solid` (only for big pieces against walls and
## stacks that nobody walks through).
static func place(parent: Node3D, m: Mesh, local_pos: Vector3, yaw: float, solid := false, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = local_pos
	mi.rotation.y = yaw
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		var box := m.get_aabb()
		sh.size = box.size * Vector3(0.94, 1.0, 0.94)
		cs.shape = sh
		cs.position = box.get_center()
		body.add_child(cs)
		mi.add_child(body)
	return mi


## Limestone for the gutter lips: the block stone, darker and wetter.
static func _dark_stone() -> StandardMaterial3D:
	if _mats.has("dark_stone"):
		return _mats.dark_stone
	var m := stone_material().duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.78, 0.74, 0.66)
	m.roughness = 0.75
	_mats.dark_stone = m
	return m
