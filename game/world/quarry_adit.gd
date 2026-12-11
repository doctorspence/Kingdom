extends Node3D
## The Gullet's way in: a squared opening cut into the quarry's lowest face. The face round it
## is cut limestone laid in working benches (tooled blocks with diagonal chisel marks, darker
## where weathered); the opening is held by a braced oak portal (aged oak posts, head and
## lintel, knee braces, some pale new timber the outlaws added), with a lantern on an iron
## bracket, a chain hoist and rope, and spare props leaning by the jamb waiting to be set. Inside,
## oak shoring sets of three kinds and a plank way run in. Local +z points out of the face
## (toward the quarry floor); the origin is on the floor at the foot of the facade. The CaveDoor
## that leads down stays its own node in front of it.

const W := 3.3      # opening width
const H := 3.6      # opening height
const DEPTH := 9.0  # how far the tunnel runs before it is lost in the dark
const BENCH_H := 2.1   # height of one working bench
const FACE_TOP := 6.3  # the cut face stops here; rough rock above

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1201
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone.set_smooth_group(0xFFFFFFFF)  # flat facets: shared corners must not smear the normals (that was the streaked-wall look)
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	rock.set_smooth_group(0xFFFFFFFF)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_smooth_group(0xFFFFFFFF)
	var fx := SurfaceTool.new()
	fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	fx.set_smooth_group(0xFFFFFFFF)
	_facade(stone)
	_tunnel(rock)
	_timbers(wood, fx)
	_portal(wood, stone, fx)
	_plankway(wood)
	var stone_m := QuarryKit.stone_material().duplicate() as StandardMaterial3D
	stone_m.vertex_color_use_as_albedo = true
	var rock_m := QuarryDescent.rock_mat()
	for pair in [[stone, stone_m], [rock, rock_m], [wood, QuarryDescent.timber_mat()], [fx, QuarryDescent.fixture_mat()]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		st.set_material(pair[1])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		add_child(mi)
	# (the tunnel carries on: quarry_descent.gd continues it, so no dark curtain at the end)
	_collision()
	_props()
	_rope_and_lantern()
	_inner_lantern()


# ---- The cut face -----------------------------------------------------------------------------

## A tooled limestone block: slightly out of square, each face its own tone, and on the front
## face parallel diagonal chisel strokes (the finish a 12th-century mason put on ashlar).
func _cblock(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, marks: bool) -> void:
	var h := s * 0.5
	var v: Array[Vector3] = []
	for i in 8:
		var q := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
		q += Vector3(_rng.randf_range(-1, 1) * s.x, _rng.randf_range(-1, 1) * s.y, _rng.randf_range(-1, 1) * s.z) * 0.04 * 0.5
		v.append(c + q)
	# faces: back, front (+z), bottom, top, left, right
	var faces := [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	var tone := [0.55, 1.0, 0.5, 1.12, 0.82, 0.82]
	for fi in 6:
		var f: Array = faces[fi]
		var a: Vector3 = v[f[0]]
		var b: Vector3 = v[f[1]]
		var cc: Vector3 = v[f[2]]
		var d: Vector3 = v[f[3]]
		var k: float = tone[fi]
		st.set_color(Color(minf(col.r * k, 1.0), minf(col.g * k, 1.0), minf(col.b * k, 1.0)))
		var n := (b - a).cross(cc - a)
		var mid := (a + b + cc + d) * 0.25
		var order := [a, cc, b, a, d, cc] if n.dot(mid - c) > 0.0 else [a, b, cc, a, cc, d]
		for p: Vector3 in order:
			st.add_vertex(p)
	if not marks:
		return
	var n_str := int(s.x / 0.2)
	var ang := 0.95 + _rng.randf_range(-0.08, 0.08)
	var dir := Vector2(cos(ang), sin(ang))
	var perp := Vector2(-dir.y, dir.x)
	var dark := Color(col.r * 0.55, col.g * 0.55, col.b * 0.55)
	var z := c.z + h.z + 0.03
	for j in n_str:
		var cx := c.x - h.x + (j + 0.5) * s.x / n_str + _rng.randf_range(-0.03, 0.03)
		var cy := c.y + _rng.randf_range(-0.12, 0.12) * s.y
		var half := minf(0.11, h.y * 0.8)
		var m := Vector2(cx, cy)
		var p0 := m - dir * half - perp * 0.012
		var p1 := m - dir * half + perp * 0.012
		var p2 := m + dir * half + perp * 0.012
		var p3 := m + dir * half - perp * 0.012
		_quad_to(st, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p2.x, p2.y, z), Vector3(p3.x, p3.y, z), Vector3.BACK, dark)


func _quad_to(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a)
	var order := [a, c, b, a, d, c] if n.dot(toward) > 0.0 else [a, b, c, a, c, d]
	st.set_color(col)
	for v: Vector3 in order:
		st.add_vertex(v)


## Courses of cut limestone stepping back in working benches, a pier of blocks at each jamb that
## stands proud of the benches, a header course over the opening, and rough rock above.
func _facade(st: SurfaceTool) -> void:
	st.set_color(Color.WHITE)
	# Hidden fill behind the courses, so no gap shows to the sky or terrain.
	for side: float in [-1.0, 1.0]:
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 3.9), 3.5, -2.9), Vector3(8.0, 7.2, 2.4), 0.0, _rng, 0.22)
	QuarryKit.rock_box(st, Vector3(0, 5.2, -2.6), Vector3(W + 1.0, 3.2, 2.2), 0.0, _rng, 0.06)
	var y := 0.0
	while y < FACE_TOP - 0.25:
		var hgt := _rng.randf_range(0.55, 0.72)
		if y + hgt > FACE_TOP - 0.2:
			hgt = FACE_TOP - y
		var k := int(y / BENCH_H)
		var front: float = [0.05, -0.3, -0.5][mini(k, 2)]  # in front of the terrain cliff, which lies at about z -0.1..-0.6
		var xout := W * 0.5 + 5.4 - 1.0 * k
		var row_tone := 1.0 - 0.2 * smoothstep(1.4, 0.0, y)  # damp, dirty at the foot
		for side: float in [-1.0, 1.0]:
			var x := W * 0.5
			var first := true
			# Each side and row ends somewhere different, so the worked face is not a symmetric stepped cross.
			var xs := xout + _rng.randf_range(-0.9, 1.3) + 0.6 * side
			while x < xs - 0.15:
				var w := _rng.randf_range(0.9, 1.7)
				var f := front
				if first:
					w = 0.8 if (int(y * 2.0) % 2 == 0) else 1.1
					if y < H + 0.5:
						f = 0.15
				first = false
				w = minf(w, xs - x)
				var dist := x - W * 0.5
				# Ragged top edge: away from the opening the cut face drops in height, with gaps where
				# the quarrymen stopped; the blocks sink back into the cliff toward the outer edge.
				var limit := FACE_TOP - 0.2 - maxf(dist - 1.6, 0.0) * 0.55 - 0.9 * absf(sin(x * 2.1 + side * 2.0 + y))
				var keep := y + hgt <= limit or dist < 1.7
				if y > H and dist > 2.2 and _rng.randf() < 0.2:
					keep = false
				if keep:
					f -= clampf(dist - 2.0, 0.0, 5.0) * 0.1 + _rng.randf_range(0.0, 0.12)
					_block(st, side * (x + w * 0.5), y + hgt * 0.5, f, w, hgt, row_tone)
				x += w
		if y >= H:
			# the header course over the opening
			var x := -W * 0.5
			while x < W * 0.5 - 0.05:
				var w := minf(_rng.randf_range(0.9, 1.5), W * 0.5 - x)
				_block(st, x + w * 0.5, y + hgt * 0.5, front, w, hgt, row_tone)
				x += w
		y += hgt
	# Rough, uncut rock above the dressed face, and a mass at each outer edge so it melts into the cliff.
	st.set_color(Color.WHITE)
	for side: float in [-1.0, 1.0]:
		# Rough rock over the face, stepping down and out toward the cliff at uneven heights (no flat shelf).
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 1.6), 7.2, -2.2), Vector3(3.2, 2.4, 3.0), _rng.randf_range(-0.2, 0.2), _rng, 0.3)
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 4.2), 6.4 + 0.5 * side, -2.2), Vector3(3.0, 1.8, 3.0), _rng.randf_range(-0.4, 0.4), _rng, 0.35)
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 6.5), 5.0 - 0.7 * side, -2.2), Vector3(2.8, 2.2, 3.0), _rng.randf() * TAU, _rng, 0.4)
		# Talus against the plug above, climbing into the cliff.
		QuarryKit.rock_box(st, Vector3(side * 3.8, 9.3 + 0.4 * side, -2.0), Vector3(1.8, 3.0, 3.2), _rng.randf_range(-0.3, 0.3), _rng, 0.3)
		QuarryKit.rock_box(st, Vector3(side * 4.3, 11.8 - 0.8 * side, -2.0), Vector3(1.5, 2.4, 3.0), _rng.randf_range(-0.3, 0.3), _rng, 0.3)
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 5.9), 1.3, -2.3), Vector3(2.4, 2.6, 2.2), _rng.randf() * TAU, _rng, 0.35)
		# Rough, uncut rock grown over the dressed edge at different heights, so the face frays into the cliff.
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 4.6 + 0.5 * side), 3.9 + 0.5 * side, -0.9), Vector3(2.6, 2.4, 1.6), _rng.randf() * TAU, _rng, 0.3)
		QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + 3.3 - 0.4 * side), 5.7, -1.0), Vector3(2.2 + 0.6 * side, 1.6, 1.4), _rng.randf_range(-0.3, 0.3), _rng, 0.3)
	QuarryKit.rock_box(st, Vector3(0, 7.3, -2.2), Vector3(W + 3.0, 2.2, 3.0), _rng.randf_range(-0.08, 0.08), _rng, 0.22)
	# Plug the terrain hole above the facade: it runs up to the cliff top (local y about 14.4), so fill it with rock.
	var plug_rng := RandomNumberGenerator.new()
	plug_rng.seed = 77
	QuarryKit.rock_box(st, Vector3(0, 11.6, -2.3), Vector3(5.8, 8.4, 4.0), 0.0, plug_rng, 0.05)
	QuarryKit.rock_box(st, Vector3(0, 14.0, -2.3), Vector3(6.2, 1.6, 4.4), 0.0, plug_rng, 0.12)


func _block(st: SurfaceTool, x: float, y: float, front: float, w: float, hgt: float, row_tone: float) -> void:
	var t := _rng.randf_range(0.8, 1.0) * row_tone
	if _rng.randf() < 0.12:
		t *= 0.72  # a weathered, stained block
	var col := Color(0.93 * t, 0.89 * t, 0.8 * t)
	_cblock(st, Vector3(x, y, front - 0.45), Vector3(maxf(w - 0.025, 0.1), hgt - 0.025, 0.9), col, w > 0.45)


# ---- Inside -----------------------------------------------------------------------------------

func _tunnel(st: SurfaceTool) -> void:
	var z := -0.6
	var i := 0
	while z > -DEPTH:
		var seg := _rng.randf_range(0.9, 2.0)
		seg = minf(seg, z + DEPTH)
		var jag := 0.18 + 0.1 * float(i % 2)
		for side: float in [-1.0, 1.0]:
			var thick := _rng.randf_range(0.8, 1.3)
			QuarryKit.rock_box(st, Vector3(side * (W * 0.5 + thick * 0.5), H * 0.5, z - seg * 0.5), Vector3(thick, H + 0.4, seg), 0.0, _rng, jag)
		QuarryKit.rock_box(st, Vector3(0, H + 0.5, z - seg * 0.5), Vector3(W + 1.6, _rng.randf_range(0.8, 1.2), seg), 0.0, _rng, jag * 0.8)
		QuarryKit.rock_box(st, Vector3(0, -0.15, z - seg * 0.5), Vector3(W + 0.6, 0.3, seg), 0.0, _rng, 0.04)
		z -= seg
		i += 1


## Oak shoring sets of three kinds (full set with knee braces, old sagging set with a split cap and
## a fresh prop, a set with lagging boards behind it) and a spare prop leaning by the wall.
func _timbers(wood: SurfaceTool, fx: SurfaceTool) -> void:
	var d := Vector3(0, 0, -1)
	var kinds := [[-2.6, 0], [-4.9, 1], [-7.2, 2]]
	for kv in kinds:
		QuarryDescent.frame(wood, fx, Vector3(0, 0, kv[0]), d, W * 0.5 + 0.05, H, kv[1], _rng)
	QuarryDescent.spare_prop(wood, Vector3(0, 0, -3.8), d, W * 0.5 + 0.05, _rng)


func _collision() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var boxes := [
		[Vector3(-(W * 0.5 + 3.0), 4.0, -1.9), Vector3(6.0, 8.0, 2.6)],   # facade left of the opening
		[Vector3(W * 0.5 + 3.0, 4.0, -1.9), Vector3(6.0, 8.0, 2.6)],      # facade right
		[Vector3(0, H + 2.2, -1.9), Vector3(W + 0.2, 4.4, 2.6)],          # over the opening
		[Vector3(-(W * 0.5 + 0.5), H * 0.5, -DEPTH * 0.5), Vector3(1.0, H, DEPTH)],
		[Vector3(W * 0.5 + 0.5, H * 0.5, -DEPTH * 0.5), Vector3(1.0, H, DEPTH)],
		[Vector3(0, -0.2, -4.9), Vector3(W + 1.0, 0.4, 9.6)],            # the floor (the ground surface is cut away here, see tithelands_land.gd holes)
		[Vector3(0, 14.3, -2.3), Vector3(6.0, 1.0, 4.4)],                # cap over the terrain hole at the cliff top (nothing to fall into)
	]
	for b in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		body.add_child(cs)


# ---- The braced oak mouth ---------------------------------------------------------------------

func _portal(wood: SurfaceTool, stone: SurfaceTool, fx: SurfaceTool) -> void:
	var r := _rng
	var aged := QuarryDescent.aged_col
	var fresh := QuarryDescent.fresh_col
	var pz := 0.3  # the portal stands in front of the face (face front is about z 0.05)
	var hx := W * 0.5
	# Posts (old, dark) on stone footings.
	for side: float in [-1.0, 1.0]:
		var x := side * hx
		QuarryDescent.beam(wood, Vector3(x, 0.0, pz), Vector3(x + side * 0.02, H + 0.1, pz), 0.46, 0.46, aged.call(r) * 0.85)
		st_footing(stone, Vector3(x, 0.14, pz), r)
	# Head beam and the great lintel above it.
	QuarryDescent.beam(wood, Vector3(-hx - 0.4, H - 0.05, pz), Vector3(hx + 0.4, H - 0.05, pz), 0.5, 0.4, aged.call(r) * 0.8)
	QuarryDescent.beam(wood, Vector3(-hx - 0.7, H + 0.4, pz + 0.05), Vector3(hx + 0.7, H + 0.42, pz + 0.05), 0.55, 0.5, aged.call(r) * 0.75)
	# Corbel blocks under the lintel ends.
	for side: float in [-1.0, 1.0]:
		QuarryDescent.box_c(wood, Vector3(side * (hx + 0.45), H + 0.1, pz + 0.02), Basis.IDENTITY, Vector3(0.5, 0.3, 0.52), aged.call(r) * 0.7)
	# Knee braces: heavy old oak on the left, a fresh pale replacement on the right.
	QuarryDescent.beam(wood, Vector3(-hx + 0.05, H - 1.45, pz + 0.02), Vector3(-hx + 1.05, H - 0.25, pz + 0.02), 0.3, 0.26, aged.call(r))
	QuarryDescent.beam(wood, Vector3(hx - 0.05, H - 1.45, pz + 0.02), Vector3(hx - 1.05, H - 0.25, pz + 0.02), 0.28, 0.24, fresh.call(r))
	# Wedges the outlaws drove in at the joints (pale), and iron straps (black).
	for k in 2:
		var wy := Vector3(-hx - 0.05, H - 0.3 - 0.0, pz + 0.27) + Vector3(0, 0.07 * k, 0)
		QuarryDescent.beam(wood, wy + Vector3(-0.2, 0, 0), wy + Vector3(0.2, 0, 0), 0.2, 0.07, fresh.call(r))
	QuarryDescent.beam(wood, Vector3(hx + 0.55, H - 0.35, pz + 0.3), Vector3(hx + 0.2, H - 0.35, pz + 0.3), 0.18, 0.07, fresh.call(r))
	for side: float in [-1.0, 1.0]:
		QuarryDescent.box_c(fx, Vector3(side * hx, H - 0.05, pz + 0.255), Basis.IDENTITY, Vector3(0.5, 0.42, 0.03), QuarryDescent.IRON)
		QuarryDescent.box_c(fx, Vector3(side * (hx + 0.45), H + 0.12, pz + 0.285), Basis.IDENTITY, Vector3(0.5, 0.3, 0.03), QuarryDescent.IRON)
		QuarryDescent.box_c(fx, Vector3(side * hx, 0.9, pz + 0.235), Basis.IDENTITY, Vector3(0.48, 0.06, 0.02), QuarryDescent.IRON)
	# Raking shores from the lintel ends to the ground: the stage that holds the mouth open.
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * (hx + 0.55), H + 0.1, pz + 0.3)
		var foot := Vector3(side * (hx + 1.15), 0.0, pz + 1.35)
		QuarryDescent.beam(wood, foot, top, 0.24, 0.24, fresh.call(r) if side > 0.0 else aged.call(r))
		QuarryDescent.box_c(wood, foot + Vector3(0, 0.06, 0), Basis.IDENTITY, Vector3(0.5, 0.12, 0.5), aged.call(r) * 0.8)
		QuarryDescent.beam(wood, foot + Vector3(side * 0.2, 0.2, -0.2), foot + Vector3(side * 0.2, 0.2, 0.25), 0.16, 0.12, fresh.call(r))
	# Spare timbers leaning on the left pier, waiting to be set; planks stacked on the right.
	var lx := -(hx + 1.9)
	QuarryDescent.beam(wood, Vector3(lx, 0.0, 0.7), Vector3(lx - 0.15, 2.9, 0.05), 0.2, 0.2, fresh.call(r))
	QuarryDescent.beam(wood, Vector3(lx - 0.45, 0.0, 0.75), Vector3(lx - 0.65, 2.6, 0.05), 0.17, 0.17, aged.call(r))
	QuarryDescent.beam(wood, Vector3(lx + 0.4, 0.0, 0.8), Vector3(lx + 0.5, 2.4, 0.05), 0.16, 0.16, fresh.call(r))
	var rx := hx + 2.1
	for i in 5:
		var off := r.randf_range(-0.06, 0.06)
		QuarryDescent.box_c(wood, Vector3(rx + off, 0.05 + 0.08 * i, 1.0), Basis.IDENTITY.rotated(Vector3.UP, r.randf_range(-0.08, 0.08)), Vector3(0.28, 0.07, 1.6), fresh.call(r) if i % 2 == 0 else aged.call(r))
	for zz: float in [-0.1, 1.1]:
		QuarryDescent.box_c(wood, Vector3(rx, 0.015, 1.0 + zz * 0.5), Basis.IDENTITY, Vector3(0.45, 0.03, 0.1), aged.call(r) * 0.8)


func st_footing(st: SurfaceTool, c: Vector3, r: RandomNumberGenerator) -> void:
	_cblock(st, c + Vector3(0, 0, 0.0), Vector3(0.78, 0.28, 0.78), Color(0.75, 0.72, 0.65) * r.randf_range(0.85, 1.0), false)


## A plank way running into the tunnel (boards on sleepers), in place of an iron-railed track.
func _plankway(wood: SurfaceTool) -> void:
	# Boards laid across the way, a little uneven, some pale from recent mending: a barrow path, not a rail.
	var aged := QuarryDescent.aged_col
	var z := 3.2
	while z > -8.6:
		var col: Color = QuarryDescent.fresh_col(_rng) if _rng.randf() < 0.15 else aged.call(_rng) * 0.8
		QuarryDescent.box_c(wood, Vector3(_rng.randf_range(-0.05, 0.05), 0.03, z), Basis.IDENTITY.rotated(Vector3.UP, _rng.randf_range(-0.04, 0.04)), Vector3(_rng.randf_range(1.2, 1.5), 0.06, 0.2), col)
		z -= _rng.randf_range(0.24, 0.3)


func _props() -> void:
	var rubble := load("res://assets/hideout/Mining_Equipment/rubble_small.scn") as PackedScene
	if rubble:
		for p: Vector3 in [Vector3(-2.6, 0, 0.6), Vector3(2.9, 0, 0.4), Vector3(-4.5, 0, 0.9)]:
			var r := rubble.instantiate() as Node3D
			r.position = p
			r.rotation.y = _rng.randf() * TAU
			add_child(r)


## The lantern on its iron bracket, a chain hoist and rope hanging from the lintel and a coil of
## rope on a peg.
func _rope_and_lantern() -> void:
	var fx := SurfaceTool.new()
	fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	fx.set_smooth_group(0xFFFFFFFF)
	var hx := W * 0.5
	var pz := 0.3
	var iron := QuarryDescent.IRON
	# Bracket off the right post, with a diagonal stay, and a short chain down to the lantern.
	var bx := hx + 0.0
	var by := H - 0.45
	QuarryDescent.beam(fx, Vector3(bx, by, pz + 0.25), Vector3(bx, by, pz + 0.95), 0.05, 0.05, iron)
	QuarryDescent.beam(fx, Vector3(bx, by - 0.65, pz + 0.25), Vector3(bx, by - 0.04, pz + 0.85), 0.04, 0.04, iron)
	QuarryDescent.beam(fx, Vector3(bx, by, pz + 0.95), Vector3(bx, by - 0.12, pz + 0.95), 0.05, 0.05, iron)
	for i in 3:
		QuarryDescent.box_c(fx, Vector3(bx, by - 0.2 - 0.09 * i, pz + 0.95), Basis.IDENTITY.rotated(Vector3.UP, 0.5 * (i % 2)), Vector3(0.025, 0.07, 0.025), iron)
	# Chain hoist: an eye bolt in the lintel, chain, a hook; rope tail beside it.
	var cx := -0.45
	for i in 7:
		QuarryDescent.box_c(fx, Vector3(cx, H - 0.1 - 0.1 * i, pz + 0.35), Basis.IDENTITY.rotated(Vector3.UP, 0.5 * (i % 2)), Vector3(0.03, 0.09, 0.03), iron)
	QuarryDescent.beam(fx, Vector3(cx, H - 0.8, pz + 0.35), Vector3(cx + 0.08, H - 0.98, pz + 0.35), 0.035, 0.035, iron)
	QuarryDescent.beam(fx, Vector3(cx + 0.08, H - 0.98, pz + 0.35), Vector3(cx + 0.14, H - 0.88, pz + 0.35), 0.035, 0.035, iron)
	QuarryDescent.box_c(fx, Vector3(cx, H + 0.0, pz + 0.35), Basis.IDENTITY, Vector3(0.1, 0.1, 0.06), iron)
	# Rope: a hanging coil on a peg at the left post, with a tail.
	var px := -hx - 0.02
	QuarryDescent.box_c(fx, Vector3(px - 0.0, 2.1, pz + 0.3), Basis.IDENTITY, Vector3(0.06, 0.06, 0.18), iron)
	for i in 3:  # the coil: rings of rope hung over the peg
		var ring := Vector3(px, 1.95, pz + 0.22 + 0.04 * i)
		var rad := 0.16 - 0.015 * i
		for s in 8:
			var a0 := TAU * s / 8.0
			var a1 := TAU * (s + 1) / 8.0
			QuarryDescent.beam(fx, ring + Vector3(cos(a0), sin(a0), 0) * rad, ring + Vector3(cos(a1), sin(a1), 0) * rad, 0.045, 0.045, QuarryDescent.ROPE)
	QuarryDescent.beam(fx, Vector3(px, 1.8, pz + 0.3), Vector3(px + 0.02, 1.1, pz + 0.32), 0.04, 0.04, QuarryDescent.ROPE)
	fx.generate_normals()
	fx.set_material(QuarryDescent.fixture_mat())
	var mi := MeshInstance3D.new()
	mi.mesh = fx.commit()
	add_child(mi)
	var lantern := load("res://assets/hideout/Lighting_Props/lantern.scn") as PackedScene
	if lantern:
		var l := lantern.instantiate() as Node3D
		l.position = Vector3(bx, by - 0.6, pz + 0.95)
		add_child(l)


## The one light inside the adit: a lantern on an iron arm off the left wall between the first
## and second oak set, so the timber and the walls read at the edge of its pool and the way
## on stays dark.
func _inner_lantern() -> void:
	var fx := SurfaceTool.new()
	fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	fx.set_smooth_group(0xFFFFFFFF)
	var iron := QuarryDescent.IRON
	var wx := -(W * 0.5 + 0.02)
	var z := -3.75
	var y := H - 0.75
	QuarryDescent.beam(fx, Vector3(wx, y, z), Vector3(wx + 0.5, y + 0.02, z), 0.05, 0.05, iron)
	QuarryDescent.beam(fx, Vector3(wx, y - 0.55, z), Vector3(wx + 0.36, y - 0.03, z), 0.04, 0.04, iron)
	QuarryDescent.beam(fx, Vector3(wx + 0.5, y, z), Vector3(wx + 0.5, y - 0.12, z), 0.03, 0.03, iron)
	fx.generate_normals()
	fx.set_material(QuarryDescent.fixture_mat())
	var mi := MeshInstance3D.new()
	mi.mesh = fx.commit()
	add_child(mi)
	var pos := Vector3(wx + 0.5, y - 0.4, z)
	var lantern := load("res://assets/hideout/Lighting_Props/lantern.scn") as PackedScene
	if lantern:
		var l := lantern.instantiate() as Node3D
		l.position = pos
		add_child(l)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.3)
	light.light_energy = 1.7
	light.omni_range = 6.0
	light.shadow_enabled = true
	light.position = pos + Vector3(0.12, 0.2, 0)
	add_child(light)
