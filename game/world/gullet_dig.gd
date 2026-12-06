extends RefCounted
## The Excavation (Gullet area 6): quarry work, mining gear and the rope bridge's rails. (The black stone formations
## are in gullet_deep.gd: they serve both this area and the arena.)
## `g` is the Gullet node (game/world/gullet.gd): shared helpers (_box, _timber, _asset, _rock_chunk...), the layout
## tables (Gullet.CARVES...) and the root all nodes are added to. Split out of gullet.gd on 2026-12-04 (architecture
## artist, no visual change): same nodes, same order, same random calls as before.
##
## Round 3 (2026-12-05, look only, nothing here has collision except the rope bridge's two rail bodies, unchanged):
##  - the rope bridge: a plank deck surface, rough pole posts with sagging rope hand-lines, anchor posts and a short
##    plank landing at each end (outside the 1.4 m deck, so the deck and its approach are not narrowed);
##  - quarry work: cut faces and wedge-pit lines against the walls (QuarryKit pieces), block stacks, a lashed lifting
##    tripod with a chain hoist and a block hanging in its sling, carts and barrows, spoil heaps, chips, half-cut
##    blocks with channel cuts and wedges, tools, timber stream banks;
##  - the story reads from tidy (the west end, near the entry: racked tools, a stack on bearers, a standing cart, a
##    whole timber bank) to abandoned (round the two black stones: a tipped cart, dropped tools, an overturned
##    bucket, half-cut blocks, a broken stream bank).
## The wall pieces and floor heights are fitted by rays once the rough rock's collision exists (as the hung lamps do),
## so the dressing appears a moment after the room. Big pieces are merged meshes (Batch of gullet_timbers.gd).

const TIMBERS := preload("res://game/world/gullet_timbers.gd")

var g: Gullet
var art := RandomNumberGenerator.new()
var _space: PhysicsDirectSpaceState3D
var _lime_mat: StandardMaterial3D


func _init(gullet: Gullet) -> void:
	g = gullet
	art.seed = 6006


# ---- Colours ------------------------------------------------------------------------------------------

func _wood(v := 1.0) -> Color:
	var k := art.randf_range(0.74, 1.12) * v
	var r := art.randf()
	if r < 0.25:
		return Color(0.74 * k, 0.74 * k, 0.72 * k)
	if r < 0.5:
		return Color(0.86 * k, 0.76 * k, 0.62 * k)
	return Color(0.8 * k, 0.76 * k, 0.7 * k)


func _pale() -> Color:
	var k := art.randf_range(0.92, 1.1)
	return Color(1.0 * k, 0.9 * k, 0.68 * k)


func _log() -> Color:
	var k := art.randf_range(0.6, 0.85)
	return Color(0.82 * k, 0.76 * k, 0.68 * k)


## Old rope, weathered pale enough to read as a hand-line in the dark.
func _rope_col() -> Color:
	var k := art.randf_range(0.85, 1.15)
	return Color(0.38 * k, 0.31 * k, 0.22 * k)


func _iron() -> Color:
	var k := art.randf_range(0.85, 1.15)
	return Color(0.17 * k, 0.165 * k, 0.16 * k)


## Cut limestone (vertex colour times the pale limestone material).
func _lime(v := 1.0) -> Color:
	var k := art.randf_range(0.66, 0.82) * v
	return Color(0.84 * k, 0.82 * k, 0.76 * k)


func _mat(key: StringName) -> Material:
	if key == &"lime":
		if _lime_mat == null:
			_lime_mat = QuarryKit.stone_material().duplicate() as StandardMaterial3D
			_lime_mat.vertex_color_use_as_albedo = true
			_lime_mat.vertex_color_is_srgb = true
		return _lime_mat
	return TIMBERS.Batch.material(key)


func _mesh(b) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key in b.slots:
		var s = b.slots[key]
		if s.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_COLOR] = s.c
		arr[Mesh.ARRAY_INDEX] = s.i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(key))
	return mesh


func _commit(b, node_name: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _mesh(b)
	g.add_child(mi)


# ---- Existing mining gear -------------------------------------------------------------------------------

## Mining gear in the Excavation: carts on a track, a winch, frames, ore and rubble (the hideout pieces kept as
## they were), then the quarry work of round 3 (fitted a moment later, see _work).
func build_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in 4:
		g._asset("Mining_Equipment/track_2m", Vector3(54.0 + i * 2.0, 0, -4.0))
	g._asset("Mining_Equipment/mine_cart_loaded", Vector3(57.0, 0, -4.0), 0.0, true)
	g._asset("Mining_Equipment/mine_cart_empty", Vector3(61.0, 0, -4.0), PI, true)
	g._asset("Mining_Equipment/wheelbarrow_loaded", Vector3(66.0, 0, 1.0), 0.8)
	g._asset("Mining_Equipment/winch", Vector3(40.0, 0, -9.5), 0.3, true)
	g._asset("Mining_Equipment/ore_pile", Vector3(65.0, 0, -9.0), 0.4)
	g._asset("Mining_Equipment/rope_coil", Vector3(41.5, 0, -8.0), 1.0)
	g._asset("Mining_Equipment/support_frame", Vector3(44.0, 0, 4.0))
	g._asset("Mining_Equipment/support_frame_broken", Vector3(62.0, 0, 4.0))
	for p in [Vector3(38.0, 0, -11.0), Vector3(66.0, 0, -11.5), Vector3(36.0, 0, 3.0), Vector3(68.0, 0, 3.0)]:
		g._asset("Mining_Equipment/rubble_large", p, rng.randf() * TAU)
	g._asset("Storage_Containers/barrel_stack", Vector3(68.0, 0, -6.0), 0.3, true)
	g._asset("Storage_Containers/crate_large", Vector3(37.0, 0, -6.0), 0.2, true)
	g._asset("Lighting_Props/brazier", Vector3(52.0, 0, -9.0))
	g._asset("Lighting_Props/brazier", Vector3(64.0, 0, 0.0))
	# Keep this helper alive while its coroutine waits for the rock's collision.
	g.set_meta(&"dig_helper", self)
	_work()


# ---- The rope bridge ------------------------------------------------------------------------------------

## Rope rails on both sides of the bridge (solid, so nobody walks off it), now dressed as rough pole posts with
## sagging rope hand-lines, with an anchor post and a plank landing at each end and a plank surface on the deck.
func build_rails() -> void:
	for z in [-16.65, -15.15]:
		var rail := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.2, 1.0, 0.1)
		cs.shape = box
		rail.add_child(cs)
		rail.position = Vector3(29.0, 4.5, z)
		g.add_child(rail)
	var b = TIMBERS.Batch.new(art)
	_bridge_deck(b)
	for z in [-16.65, -15.15]:
		var out := -1.0 if z < -15.9 else 1.0
		# Anchor posts outside the rails at each end; the hand-lines run from them to the first and last post.
		for ax in [24.75, 33.5]:
			var ap := Vector3(ax, 4.0, z + out * 0.4)
			b.pole(&"wood", ap - Vector3(0, 0.1, 0), ap + Vector3(art.randf_range(-0.02, 0.02), 1.0, 0), 0.115, 0.095, _log(), 8, 0.0)
			for k in 3:
				_lash(b, ap + Vector3(0, 0.55 + k * 0.1, 0), Vector3.UP, 0.11)
			b.rock(&"stone", ap + Vector3(0, 0.0, 0), Vector3(0.5, 0.12, 0.5), Color(0.7, 0.66, 0.6))
		for k in 7:
			var x := 25.6 + k * 1.2
			var top := 5.06 + art.randf_range(-0.05, 0.08)
			var base := Vector3(x, 3.98, z)
			var tip := Vector3(x + art.randf_range(-0.03, 0.03), top, z + art.randf_range(-0.03, 0.03))
			var fresh := art.randf() < 0.14
			b.pole(&"wood", base, tip, 0.068, 0.052, _pale() if fresh else _log(), 7, 0.0)
			for y in [4.98, 4.72, 4.48]:
				_lash(b, Vector3(x, y, z), Vector3.UP, 0.058)
		# Hand-lines: three ropes, each sagging between posts; the first and last run on to the anchor posts.
		for y in [4.98, 4.74, 4.5]:
			var pts: Array[Vector3] = [Vector3(24.75, y + 0.02, z + out * 0.4)]
			for k in 7:
				pts.append(Vector3(25.6 + k * 1.2, y, z))
			pts.append(Vector3(33.5, y + 0.02, z + out * 0.4))
			for i in pts.size() - 1:
				_rope_sag(b, pts[i], pts[i + 1], 0.022, 0.05 if y > 4.9 else 0.07)
		# A loose rope end on the top line.
		var hx := 25.6 + art.randi_range(1, 5) * 1.2 + 0.5
		_rope_line(b, Vector3(hx, 4.95, z), Vector3(hx, 4.5, z + out * 0.03), 0.014)
	_commit(b, "BridgeDress")


## The plank surface on the bridge deck (uneven boards over a dark underlay, a few pale replacements), rim boards,
## underslung ties and stringers, and a short plank landing at each end. Everything stays within 7 cm of the slab's
## top (y 4.0) and outside the 1.4 m deck's walking width.
func _bridge_deck(b) -> void:
	var x0 := 25.4
	var x1 := 32.5
	b.box(&"wood", Vector3((x0 + x1) * 0.5, 4.006, -15.9), Vector3(x1 - x0, 0.012, 1.4), Color(0.16, 0.14, 0.12), Basis.IDENTITY, 0.0)
	var x := x0
	while x < x1 - 0.05:
		var wd := minf(art.randf_range(0.17, 0.32), x1 - x)
		var xc := x + wd * 0.5
		x += wd + art.randf_range(0.006, 0.026)
		var col := _wood()
		var roll := art.randf()
		if roll < 0.13:
			col = _pale()
		elif roll < 0.27:
			col = _wood(0.58)
		var th := 0.05 if art.randf() < 0.8 else 0.038
		b.box(&"wood", Vector3(xc, 4.046 - th * 0.5 - art.randf_range(0.0, 0.014), -15.9 + art.randf_range(-0.01, 0.01)),
				Vector3(wd, th, 1.44 + art.randf_range(0.0, 0.06)), col, Basis(Vector3.UP, art.randf_range(-0.014, 0.014)), 0.0)
	# Rim boards over the slab's sides, underslung transoms with rope lashings, two stringers.
	for z in [-16.63, -15.17]:
		b.box(&"wood", Vector3((x0 + x1) * 0.5, 3.8, z), Vector3(x1 - x0 + 0.1, 0.36, 0.05), _wood(0.75), Basis.IDENTITY, 0.0)
	for i in 6:
		var tx := x0 + 0.4 + i * 1.3 + art.randf_range(-0.1, 0.1)
		b.pole(&"wood", Vector3(tx, 3.52, -16.95), Vector3(tx + art.randf_range(-0.03, 0.03), 3.52, -14.85), 0.075, 0.07, _log(), 7, 0.0)
		for z in [-16.6, -15.2]:
			_lash(b, Vector3(tx, 3.52, z), Vector3(0, 0, 1), 0.075)
	for z in [-16.4, -15.4]:
		b.pole(&"wood", Vector3(x0 - 0.1, 3.4, z), Vector3(x1 + 0.2, 3.4, z), 0.08, 0.08, _log(), 7, 0.0)
	# The landing at each end: boards laid across a little wider than the deck, a shoved-under stone at each side.
	for end in 2:
		var lx0 := 23.9 if end == 0 else 32.62
		var lx1 := 25.4 if end == 0 else 34.1
		var lx := lx0
		while lx < lx1 - 0.05:
			var wd := minf(art.randf_range(0.22, 0.34), lx1 - lx)
			var col := _pale() if art.randf() < 0.18 else _wood(0.9)
			b.box(&"wood", Vector3(lx + wd * 0.5, 4.054, -15.9 + art.randf_range(-0.02, 0.02)),
					Vector3(wd, 0.044, 2.1 + art.randf_range(-0.05, 0.05)), col, Basis(Vector3.UP, art.randf_range(-0.02, 0.02)), 0.0)
			lx += wd + art.randf_range(0.008, 0.022)
		# A heavy sleeper across the landing's outer edge, and a rope coil by one anchor post.
		var sx := lx0 + 0.06 if end == 0 else lx1 - 0.06
		b.pole(&"wood", Vector3(sx, 4.12, -16.95), Vector3(sx, 4.12, -14.85), 0.065, 0.065, _log(), 7, 0.0)
		var cx := 24.35 if end == 0 else 33.85
		for k in 2:
			b.pole(&"rope", Vector3(cx, 4.07 + k * 0.05, -17.05), Vector3(cx, 4.1 + k * 0.05, -17.05), 0.15 - k * 0.04, 0.15 - k * 0.04, _rope_col(), 9, 0.0)


## A rope lashing round a timber at `p` whose axis runs along `dir`: two tilted bands.
func _lash(b, p: Vector3, dir: Vector3, r: float) -> void:
	var n := dir.normalized()
	for k in 2:
		var tilt := Vector3(art.randf_range(-0.03, 0.03), art.randf_range(-0.03, 0.03), art.randf_range(-0.03, 0.03))
		var c := p + n * (0.045 * k - 0.02)
		b.pole(&"rope", c - n * 0.032 + tilt, c + n * 0.032 - tilt, r + 0.016, r + 0.016, _rope_col(), 6, 0.0)


func _rope_line(b, a: Vector3, e: Vector3, r: float) -> void:
	b.pole(&"rope", a, e, r, r, _rope_col(), 4, 0.0)


## A rope between two points, sagging at the middle.
func _rope_sag(b, a: Vector3, e: Vector3, r: float, sag: float) -> void:
	var m := (a + e) * 0.5 - Vector3(0, sag * (1.0 + art.randf_range(-0.2, 0.3)), 0)
	var col := _rope_col()
	b.pole(&"rope", a, m, r, r, col, 5, 0.0)
	b.pole(&"rope", m, e, r, r, col, 5, 0.0)


# ---- Fitting by rays ------------------------------------------------------------------------------------

## Floor height at x, z (the floor is bumpy by up to about 0.2 m); 0 if the rays find nothing sensible.
func _fy(x: float, z: float) -> float:
	var h := g._lray(_space, Vector3(x, 1.6, z), Vector3.DOWN, 3.2)
	if h.is_finite() and h.y > -0.5 and h.y < 0.45:
		return h.y
	return 0.0


## Where a wall piece's origin goes: casts toward the wall (direction -n, n pointing into the room) from inside, at
## three spots along the wall and two heights, takes the most protruding hit, and puts the piece's back `back` m in
## front of it. Falls back to the nominal wall.
func _wall_origin(nominal: Vector2, n: Vector2, half: float, back: float) -> Vector2:
	var p_in := nominal + n * 1.4
	var t := Vector2(-n.y, n.x)
	var best := 99.0
	for k in [-1.0, 0.0, 1.0]:
		for y in [0.7, 1.9]:
			var from := Vector3(p_in.x + t.x * k * half, y, p_in.y + t.y * k * half)
			var h := g._lray(_space, from, Vector3(-n.x, 0.0, -n.y), 6.0)
			if h.is_finite():
				best = minf(best, Vector2(h.x - from.x, h.z - from.z).length())
	if best > 90.0:
		return nominal + n * back
	return p_in - n * (best - back)


## One QuarryKit piece standing against a wall (n points into the room).
func _wall_piece(kind: String, variant: int, nominal: Vector2, n: Vector2, scl: float, back: float) -> Vector2:
	var half := 1.6 * scl
	var o := _wall_origin(nominal, n, half, back * scl)
	var mi := QuarryKit.place(g, QuarryKit.piece(kind, variant), Vector3(o.x, _fy(o.x, o.y) - 0.02, o.y), atan2(n.x, n.y), false)
	mi.scale = Vector3.ONE * scl
	mi.name = "Dig_%s%d" % [kind, variant]
	return o


## One free-standing QuarryKit piece.
func _piece(kind: String, variant: int, p: Vector2, yaw: float, scl: float, roll := 0.0) -> MeshInstance3D:
	var mi := QuarryKit.place(g, QuarryKit.piece(kind, variant), Vector3(p.x, 0.0, p.y), yaw, false)
	mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, roll) * Basis.from_scale(Vector3.ONE * scl)
	# Rest it on the floor: lift or sink until its lowest corner is at the ground there.
	var box := mi.mesh.get_aabb()
	var low := INF
	for i in 8:
		low = minf(low, (mi.basis * box.get_endpoint(i)).y)
	mi.position = Vector3(p.x, _fy(p.x, p.y) - low - 0.03, p.y)
	mi.name = "Dig_%s%d" % [kind, variant]
	return mi


## Re-tints a cart's wood to weathered grey-brown (per-instance overrides; the shared mesh is untouched), so the tipped
## one reads as old planks and not as a red crate under the orange light.
func _weather_cart(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s)
		if m is StandardMaterial3D and not (m as StandardMaterial3D).metallic > 0.3:
			var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
			var lum := (d.albedo_color.r + d.albedo_color.g + d.albedo_color.b) / 3.0
			d.albedo_color = Color(0.62, 0.7, 0.74) * clampf(lum, 0.5, 1.3)
			d.roughness = 1.0
			mi.set_surface_override_material(s, d)


## A scatter of angular chips (dark limestone) round a point.
func _chips(b, c: Vector2, r: float, n: int, scl := 1.0) -> void:
	for i in n:
		var a := art.randf() * TAU
		var d := sqrt(art.randf()) * r
		var px := c.x + cos(a) * d
		var pz := c.y + sin(a) * d
		var s := Vector3(art.randf_range(0.12, 0.4), art.randf_range(0.06, 0.2), art.randf_range(0.1, 0.34)) * scl
		b.rock(&"lime", Vector3(px, _fy(px, pz) + s.y * 0.3, pz), s, _lime(1.45))


# ---- The quarry work ------------------------------------------------------------------------------------

## Waits for the rough rock's collision (as the hung lamps do), then fits and builds the quarry work.
func _work() -> void:
	for i in 90:
		await g.get_tree().physics_frame
		if i >= 6 and g._rough_collision_ready():
			break
	for i in 2:
		await g.get_tree().physics_frame
	if not g.is_inside_tree():
		return
	_space = g.get_world_3d().direct_space_state
	var bw = TIMBERS.Batch.new(art)  # west half: the tidy work and the first black stone
	var be = TIMBERS.Batch.new(art)  # east half: the lifting gear and the second black stone
	var bs = TIMBERS.Batch.new(art)  # the stream banks

	# -- West, near the entry: tidy. A cut face on the west wall, tools racked, a stack on bearers, a cart waiting.
	var face_w := _wall_piece("cut_face", 0, Vector2(30.0, -7.2), Vector2(1, 0), 1.15, 0.17)
	_wall_piece("rack", 0, Vector2(30.0, -12.2), Vector2(1, 0), 1.2, 0.0)
	_piece("stack_cut", 0, Vector2(32.6, -9.5), 0.06, 1.0)  # close to the west face, out of the gallery archers' view
	_piece("cart", 1, Vector2(33.0, -5.9), 0.0, 1.15)
	_piece("bucket", 1, Vector2(35.9, -10.0), 0.4, 1.2)
	var face_s := _wall_piece("cut_face", 1, Vector2(34.6, 5.0), Vector2(0, -1), 1.15, 0.17)
	_piece("spoil", 1, Vector2(31.3, 2.3), 0.5, 0.8)
	_piece("stack_cut", 1, Vector2(41.8, -19.3), -0.05, 1.15)
	_chips(bw, face_w + Vector2(1.5, 0.0), 1.7, 12)
	_chips(bw, face_s + Vector2(0.0, -1.3), 1.5, 8)
	_chips(bw, Vector2(35.2, -8.9), 2.6, 7, 0.8)
	_tool_pick(bw, Vector3(35.0, 0, -4.9), 0.2)  # laid tidily by the stack's end
	_timber_bank(bs, 34.8, 43.2, true, true)

	# -- Round the first black stone (39, -5): the work stopped here.
	var tipped := _piece("cart", 0, Vector2(42.4, -3.6), 2.8, 0.95, -1.5)  # tipped on its side, its load spilled beside it
	_weather_cart(tipped)
	_piece("spoil", 0, Vector2(42.0, -2.15), 0.9, 0.3)  # the load, tipped out of its mouth
	_chips(bw, Vector2(41.8, -2.3), 1.0, 9, 1.5)
	_chips(bw, Vector2(41.4, -2.6), 1.3, 9, 1.1)
	_piece("bucket", 0, Vector2(40.9, -6.4), 1.0, 1.2, 1.75)  # overturned
	_half_cut(bw, Vector3(38.5, 0, -7.7), 0.4)
	_tool_pick(bw, Vector3(37.8, 0, -3.4), 0.7)
	_tool_wedges(bw, Vector3(40.2, 0, -2.9), 1.9)
	_tool_mallet(bw, Vector3(37.1, 0, -2.5), 0.3)
	_chips(bw, Vector2(38.2, -6.3), 1.6, 9, 0.9)

	# -- East and middle: the lifting tripod between the two archers' lanes, cut faces and a stack on the east wall, spoil, then the second black stone.
	_wall_piece("cut_face", 1, Vector2(68.0, -17.6), Vector2(-1, 0), 1.15, 0.17)
	var lamp := _tripod(be, Vector3(53.6, 0.0, -14.2), 0.0)
	var light := OmniLight3D.new()
	light.name = "DigTripodLantern"
	light.position = lamp
	light.light_color = Color(1.0, 0.64, 0.32)
	light.light_energy = 2.6
	light.omni_range = 8.0
	light.omni_attenuation = 2.0
	light.shadow_enabled = false
	g.add_child(light)
	_piece("stack_cut", 0, Vector2(66.7, -13.0), PI * 0.5 + 0.05, 1.1)
	_chips(be, Vector2(66.0, -14.8), 1.6, 6)
	_wall_piece("cut_face", 1, Vector2(66.4, 5.0), Vector2(0, -1), 1.0, 0.17)
	_wall_piece("cut_face", 0, Vector2(41.3, 5.0), Vector2(0, -1), 0.8, 0.17)
	_piece("spoil", 1, Vector2(66.8, -3.2), 2.4, 0.8)
	_piece("barrow", 1, Vector2(62.8, -2.15), 0.5, 1.15, 1.2)  # a hand barrow thrown on its side
	_half_cut(be, Vector3(65.7, 0, -5.4), -0.5)
	_tool_pick(be, Vector3(62.9, 0, 0.6), 2.2)
	_tool_wedges(be, Vector3(65.2, 0, -2.0), 0.4)
	_tool_crow(be, Vector3(61.9, 0, -0.9), 0.9)
	_chips(be, Vector2(64.6, -3.4), 1.8, 8, 0.9)
	_timber_bank(bs, 61.6, 65.8, false, false)

	_commit(bw, "DigWorkWest")
	_commit(be, "DigWorkEast")
	_commit(bs, "DigStreamBanks")


## A river centre line height (z) at x, straight lines between Gullet.RIVER's points.
func _river_z(x: float) -> float:
	var pts: Array = Gullet.RIVER[0]
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var c: Array = pts[i + 1]
		if x >= a[0] and x <= c[0]:
			return lerpf(a[1], c[1], (x - a[0]) / (c[0] - a[0]))
	return pts[pts.size() - 1][1]


## Timber stream banks: stakes with a board nailed behind them, a hand-width above the floor. `whole` = kept up
## (the west end); otherwise boards are missing and stakes lean. `both` = both banks (the south bank skips the falls
## and the pool under the first fall at x 36.6..39.4).
func _timber_bank(b, x0: float, x1: float, whole: bool, both: bool) -> void:
	for s in ([-1.0, 1.0] if both else [-1.0]):
		var prev := Vector3.INF
		var x := x0
		while x < x1:
			var z: float = _river_z(x) + s * 1.3
			var skip: bool = s > 0.0 and x > 36.6 and x < 39.4
			var fy := _fy(x, z)
			var lean := 0.0 if whole else art.randf_range(-0.1, 0.1)
			var top := fy + (0.4 if whole else art.randf_range(0.22, 0.42))
			var cur := Vector3(x, top, z)
			if not skip:
				b.pole(&"wood", Vector3(x, fy - 0.12, z), Vector3(x + lean, top, z), 0.055, 0.045, _log(), 6, 0.2)
				if prev.is_finite() and (whole or art.randf() > 0.4):
					var a := Vector3(prev.x, prev.y - 0.13, prev.z + s * 0.06)
					var e := Vector3(cur.x, cur.y - 0.13 - (0.0 if whole else art.randf_range(0.0, 0.1)), cur.z + s * 0.06)
					b.beam(&"wood", a, e, 0.2, 0.04, _wood(0.8), 0.2)
				if whole and prev.is_finite() and art.randf() < 0.5:
					_lash(b, Vector3(x, top - 0.08, z), Vector3.UP, 0.05)
			prev = Vector3.INF if skip else cur
			x += art.randf_range(0.85, 1.05)


# ---- Pieces built in place ------------------------------------------------------------------------------

func _R(yaw: float) -> Basis:
	return Basis(Vector3.UP, yaw)


## A lifting tripod: three lashed poles, a rope-wrapped head, a pulley block and chain, a windlass, and a squared
## block hanging in a rope sling a little above the floor, a second block waiting on timber bearers.
func _tripod(b, o: Vector3, yaw: float) -> Vector3:
	var R := _R(yaw)
	o.y = _fy(o.x, o.z)
	var apex := o + R * Vector3(0, 4.0, 0)
	for f in [Vector3(0, 0, -1.7), Vector3(-1.5, 0, 0.9), Vector3(1.5, 0, 0.9)]:
		var fp: Vector3 = o + R * f
		fp.y = _fy(fp.x, fp.z)
		b.pole(&"wood", fp - Vector3(0, 0.05, 0), apex + R * Vector3(f.x * 0.05, 0.25, f.z * 0.05), 0.11, 0.075, _log(), 8, 0.4)
		b.rock(&"lime", fp + Vector3(0, 0.04, 0), Vector3(0.55, 0.14, 0.5), _lime())
	for k in 3:
		b.pole(&"rope", apex + Vector3(0, 0.18 - k * 0.1, 0), apex + Vector3(0, 0.23 - k * 0.1, 0), 0.19, 0.19, _rope_col(), 10, 0.0)
	b.box(&"iron", apex + Vector3(0, -0.2, 0), Vector3(0.2, 0.34, 0.12), _iron(), R, 0.0)
	var hook_y := o.y + 1.85
	var link_top := apex.y - 0.4
	var n := int((link_top - hook_y) / 0.085)
	for i in n:
		var ly := link_top - i * 0.085
		var sz := Vector3(0.055, 0.1, 0.02) if i % 2 == 0 else Vector3(0.02, 0.1, 0.055)
		b.box(&"iron", Vector3(o.x, ly, o.z), sz, _iron(), R, 0.0)
	b.box(&"iron", Vector3(o.x, hook_y - 0.06, o.z), Vector3(0.09, 0.16, 0.06), _iron(), R, 0.0)
	# the hanging block in its sling
	var bc := Vector3(o.x, hook_y - 0.78, o.z)
	var tilt := Basis(Vector3.BACK, 0.04) * Basis(Vector3.RIGHT, 0.03)
	b.box(&"lime", bc, Vector3(1.25, 0.72, 0.82), _lime(), R * tilt, 0.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.pole(&"rope", Vector3(o.x, hook_y - 0.12, o.z), bc + R * Vector3(sx * 0.56, 0.3, sz * 0.36), 0.02, 0.02, _rope_col(), 4, 0.0)
	# a windlass between the front legs and its rope up to the pulley
	var wy := 1.0
	var wx := 1.5 * (1.0 - wy / 4.0)
	var wz := 0.9 * (1.0 - wy / 4.0)
	var wl := o + R * Vector3(-wx, wy, wz)
	var wr := o + R * Vector3(wx, wy, wz)
	b.pole(&"wood", wl, wr, 0.1, 0.1, _log(), 8, 0.0)
	b.pole(&"rope", o + R * Vector3(-0.35, wy, wz), o + R * Vector3(0.35, wy, wz), 0.14, 0.14, _rope_col(), 8, 0.0)
	b.pole(&"wood", wr, wr + R * Vector3(0.28, 0.4, 0), 0.03, 0.03, _log(), 5, 0.0)
	b.pole(&"rope", o + R * Vector3(0.0, wy + 0.14, wz), apex + Vector3(0, -0.3, 0) + R * Vector3(0, 0, 0.05), 0.022, 0.022, _rope_col(), 4, 0.0)
	# waiting on bearers beside it
	var wp := o + R * Vector3(-2.9, 0, 0.5)
	wp.y = _fy(wp.x, wp.z)
	for z in [-0.28, 0.28]:
		b.box(&"wood", wp + R * Vector3(0, 0.06, z), Vector3(1.6, 0.12, 0.13), _log(), R, 0.0)
	b.box(&"lime", wp + R * Vector3(0, 0.45, 0), Vector3(1.3, 0.66, 0.82), _lime(), R * Basis(Vector3.UP, 0.05), 0.1)
	# the work lantern: an iron cage and a warm glow hung from the head on a rope (its light is added by the caller)
	var lp := apex + R * Vector3(0.5, -0.95, 0.12)
	b.pole(&"rope", apex + R * Vector3(0.12, -0.05, 0.05), lp + Vector3(0, 0.2, 0), 0.016, 0.016, _rope_col(), 4, 0.0)
	b.box(&"iron", lp, Vector3(0.2, 0.3, 0.2), _iron(), R, 0.0)
	b.box(&"flame", lp, Vector3(0.14, 0.2, 0.14), Color.WHITE, R, 0.0)
	return lp


## A block with its top course half cut: a channel cut down one side, a line of wedge pits with iron wedges
## standing in two of them, and the loosened top half shifted a finger's width.
func _half_cut(b, o: Vector3, yaw: float) -> void:
	var R := _R(yaw)
	o.y = _fy(o.x, o.z)
	b.box(&"lime", o + R * Vector3(0, 0.3, 0), Vector3(1.7, 0.62, 0.95), _lime(), R, 0.12)
	b.box(&"lime", o + R * Vector3(-0.02, 0.73, 0.03), Vector3(1.64, 0.24, 0.9), _lime(1.05), R * Basis(Vector3.UP, 0.02), 0.0)
	var pit := Color(0.05, 0.045, 0.04)
	b.box(&"lime", o + R * Vector3(0.28, 0.855, 0.03), Vector3(0.07, 0.012, 0.9), pit, R, 0.0)  # channel cut along the top
	b.box(&"lime", o + R * Vector3(0.28, 0.73, 0.49), Vector3(0.07, 0.24, 0.01), pit, R, 0.0)  # ...running down the face
	for i in 4:
		var px := -0.55 + i * 0.3
		b.box(&"lime", o + R * Vector3(px, 0.857, -0.15), Vector3(0.12, 0.012, 0.07), pit, R, 0.0)  # wedge pits
	for i in [0, 2]:
		var px: float = -0.55 + i * 0.3
		b.box(&"iron", o + R * Vector3(px, 0.9, -0.15), Vector3(0.05, 0.11, 0.1), _iron(), R * Basis(Vector3.BACK, art.randf_range(-0.12, 0.12)), 0.0)
	b.rock(&"lime", o + R * Vector3(1.05, 0.0, 0.3), Vector3(0.4, 0.2, 0.34), _lime(0.78))


func _tool_pick(b, o: Vector3, yaw: float) -> void:
	var R := _R(yaw)
	o.y = _fy(o.x, o.z) + 0.03
	b.pole(&"wood", o + R * Vector3(-0.45, 0, 0), o + R * Vector3(0.45, 0.02, 0.03), 0.026, 0.02, _wood(0.9), 6, 0.0)
	b.box(&"iron", o + R * Vector3(0.45, 0.03, 0.03), Vector3(0.58, 0.05, 0.045), _iron(), R * Basis(Vector3.UP, 0.1), 0.0)
	b.box(&"iron", o + R * Vector3(0.72, 0.03, 0.0), Vector3(0.12, 0.04, 0.04), _iron(), R * Basis(Vector3.UP, 0.45), 0.0)


func _tool_wedges(b, o: Vector3, yaw: float) -> void:
	var R := _R(yaw)
	o.y = _fy(o.x, o.z) + 0.03
	for i in 4:
		b.box(&"iron", o + R * Vector3(i * 0.15, 0, art.randf_range(-0.12, 0.12)), Vector3(0.16, 0.05, 0.065), _iron(),
				R * Basis(Vector3.UP, art.randf_range(-0.7, 0.7)), 0.0)


func _tool_mallet(b, o: Vector3, yaw: float) -> void:
	var R := _R(yaw)
	o.y = _fy(o.x, o.z) + 0.08
	b.pole(&"wood", o + R * Vector3(-0.3, -0.04, 0), o + R * Vector3(0.2, -0.03, 0.04), 0.026, 0.022, _wood(0.9), 6, 0.0)
	b.pole(&"wood", o + R * Vector3(0.3, -0.04, -0.1), o + R * Vector3(0.3, -0.04, 0.1), 0.09, 0.09, _pale(), 8, 0.0)
	b.pole(&"iron", o + R * Vector3(0.3, -0.04, -0.1), o + R * Vector3(0.3, -0.04, -0.07), 0.095, 0.095, _iron(), 8, 0.0)


func _tool_crow(b, o: Vector3, yaw: float) -> void:
	var R := _R(yaw)
	o.y = _fy(o.x, o.z) + 0.03
	b.pole(&"iron", o + R * Vector3(-0.6, 0, 0), o + R * Vector3(0.7, 0.01, 0.1), 0.022, 0.02, _iron(), 6, 0.0)
	b.pole(&"iron", o + R * Vector3(0.7, 0.01, 0.1), o + R * Vector3(0.82, 0.05, 0.2), 0.02, 0.016, _iron(), 5, 0.0)
