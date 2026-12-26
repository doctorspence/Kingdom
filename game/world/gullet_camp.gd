extends RefCounted
## The Bandit Camp (Gullet area 4): the lived-in layout, the walkway scaffolding under the decks, the west stairs
## and the ladders, and the stair torches.
## `g` is the Gullet node (game/world/gullet.gd): shared helpers (_box, _timber, _asset, _rock_chunk...), the layout
## tables (Gullet.CARVES...) and the root all nodes are added to. Split out of gullet.gd on 2026-12-04 (architecture
## artist, no visual change: same nodes, same order, same random calls as before).
## Round 3 look pass (2026-12-05): the scaffolds, stairs and ladders are scavenged quarry timber (grey-brown, uneven,
## rope-lashed) built as merged meshes with the Batch helper of gullet_timbers.gd; the clean red banners are ragged
## scavenged cloth and two canvas awnings. Decoration only: nothing built here has collision, and the stairs and
## ladders keep exactly the bodies they had.

const TIMBERS := preload("res://game/world/gullet_timbers.gd")

var g: Gullet
## Own random stream for the look of the timber and cloth (so the camp always builds the same way).
var art := RandomNumberGenerator.new()


func _init(gullet: Gullet) -> void:
	g = gullet
	art.seed = 4004


# ---- Colours (vertex colours, sRGB, multiplied by the grey wood texture) -------------------------

## Weathered quarry timber: grey-brown, never red; now and then silvery or a little browner.
func _wood(v := 1.0) -> Color:
	var k := art.randf_range(0.74, 1.12) * v
	var r := art.randf()
	if r < 0.25:
		return Color(0.74 * k, 0.74 * k, 0.72 * k)  # silvered
	if r < 0.5:
		return Color(0.86 * k, 0.76 * k, 0.62 * k)  # browner
	return Color(0.8 * k, 0.76 * k, 0.7 * k)


## A replacement board or pole: fresh and pale.
func _pale() -> Color:
	var k := art.randf_range(0.92, 1.1)
	return Color(1.0 * k, 0.9 * k, 0.68 * k)


## Old log used as an upright: darker, damp.
func _log() -> Color:
	var k := art.randf_range(0.6, 0.85)
	return Color(0.82 * k, 0.76 * k, 0.68 * k)


func _rope_col() -> Color:
	var k := art.randf_range(0.8, 1.15)
	return Color(0.3 * k, 0.23 * k, 0.14 * k)


func _iron() -> Color:
	var k := art.randf_range(0.85, 1.15)
	return Color(0.17 * k, 0.165 * k, 0.16 * k)


func _stone() -> Color:
	var k := art.randf_range(0.85, 1.1)
	return Color(0.78 * k, 0.74 * k, 0.68 * k)


# ---- Camp layout ---------------------------------------------------------------------------------

func build_camp() -> void:
	var fire := Gullet.px(765, 400)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# Gullet._build_lights builds the live fire, stone ring and solid footprint here.
	# A second fire at this spot washed the logs and embers out to white.
	for i in 5:
		var a := TAU * (i + 0.5) / 5.0
		g._asset("Camp_Equipment/stool_%d" % (i % 3), fire + Vector3(cos(a) * 3.0, 0, sin(a) * 3.0), rng.randf() * TAU)
	g._asset("Camp_Equipment/tripod_pot", fire + Vector3(2.6, 0, 1.2))
	g._asset("Camp_Equipment/meat_rack", fire + Vector3(-3.6, 0, -2.2), 0.5)
	# Table with a lantern, utensils and stools.
	var tbl := Vector3(-1.0, 0, -9.5)
	g._asset("Camp_Equipment/table_slab", tbl, 0.0, true)
	g._asset("Camp_Equipment/utensils", tbl + Vector3(-0.5, 0.95, 0.1))
	g._asset("Lighting_Props/lantern", tbl + Vector3(0.6, 0.95, 0.0))
	g._asset("Camp_Equipment/chair_0", tbl + Vector3(-0.6, 0, 1.3), PI)
	g._asset("Camp_Equipment/stool_1", tbl + Vector3(0.9, 0, 1.3), 0.4)
	g._asset("Camp_Equipment/chair_2", tbl + Vector3(2.4, 0, 0.6), -1.2)
	g._torch(tbl + Vector3(1.3, 1.3, -0.2), 2.0)
	# Weapon rack against the north wall.
	g._asset("Environmental_Props/weapon_rack", Vector3(-11.5, 0, -13.1))
	# Lean-to tents along the south wall, each with a bed and a personal area.
	for t in [[-3.0, 6.0, 0.2], [11.0, 6.2, -0.15], [21.0, 4.8, 0.35]]:
		g._asset("Camp_Equipment/tent_small", Vector3(t[0], 0, t[1]), PI + t[2], true)
		g._asset("Camp_Equipment/bedding_%s" % ["rolled", "open", "straw"][rng.randi() % 3], Vector3(t[0] + 2.4, 0, t[1] - 1.8), rng.randf() * TAU)
	g._asset("Camp_Equipment/personal_area", Vector3(-8.0, 0, 5.0), 0.3)
	# Storage clusters: barrels, crates, sacks.
	var cl := 0
	for p in [Vector3(24.5, 0, -9.5), Vector3(-9.5, 0, 3.5), Vector3(25.0, 0, 6.3)]:
		cl += 1
		g._asset("Storage_Containers/barrel_stack", p, rng.randf() * TAU, true)
		g._asset("Storage_Containers/sack_grain", p + Vector3(1.6, 0, 0.5), rng.randf() * TAU)
		g._asset("Storage_Containers/crate_large", p + Vector3(1.0, 0, 1.6), rng.randf() * 3.0, true)
		g._asset("Storage_Containers/crate_small", p + Vector3(1.1, 0.9, 1.5), rng.randf() * 3.0)
		g._asset("Storage_Containers/barrel_%s" % ["water", "grain", "broken"][cl - 1], p + Vector3(-1.2, 0, 0.9), 0.0, true)
	g._asset("Storage_Containers/chest_closed", Vector3(-13.2, 0, 6.8), 1.2, true)
	g._asset("Storage_Containers/mining_box_tools", Vector3(24.0, 0, 2.0), 0.4)
	g._asset("Mining_Equipment/pickaxe", Vector3(-9.0, 0.0, 2.6), 1.0)
	g._asset("Mining_Equipment/shovel", Vector3(23.2, 0.0, -8.3), 2.0)
	# Braziers and standing torches (they carry their own flickering lights).
	for p in [Vector3(-12.6, 0, -0.6), Vector3(25.8, 0, -7.0)]:
		g._asset("Lighting_Props/brazier", p)
	# Ragged scavenged cloth off the walkway edge and two canvas awnings (replaces the four clean red banners).
	_camp_canvas()
	# Floor litter.
	for i in 22:
		var pos := Vector3(rng.randf_range(-12.0, 25.5), 0.0, rng.randf_range(-12.0, 7.5))
		if Vector2(pos.x - fire.x, pos.z - fire.z).length() < 2.0:
			continue
		if i % 3 == 0:
			g._asset("Mining_Equipment/rubble_small", pos, rng.randf() * TAU)
		elif i % 3 == 1:
			g._asset("Mining_Equipment/broken_tools", pos, rng.randf() * TAU)
		else:
			g._rock_chunk(pos + Vector3(0, 0.15, 0), rng.randf_range(0.12, 0.3))


# ---- Scavenged cloth, canvas and rope --------------------------------------------------------------

## One merged mesh for the walkway hangings, awnings and suspended quarry canvas.
## The table awning is a shallow lean-to under the deck soffit (z -13.1..-12.3), below the archers lines. Kept clear of: the deck archers' firing lines (B12 at x -5, B13 at x 18: nothing hangs within 3 m of either),
## the west stair top (x -13..-8) and the east ladder (x 21..25), the powder barrels and their 4.5 m rings, the
## campfire ring and every spawn. Nothing here has collision.
func _camp_canvas() -> void:
	var b = TIMBERS.Batch.new(art)
	# Hangings: a horizontal pole lashed under the deck's south edge, cloth tied to it.
	_hanging(b, Vector3(0.7, 3.74, -13.27), 1.05, 1.05, Color(0.4, 0.31, 0.2), 1, 0.34)    # sackcloth
	_hanging(b, Vector3(6.6, 3.74, -13.27), 1.45, 1.95, Color(0.46, 0.42, 0.33), 2, 0.3)   # dirty linen, torn
	_hanging(b, Vector3(12.3, 3.74, -13.27), 1.15, 1.35, Color(0.4, 0.18, 0.14), 1, 0.4) # faded red scrap
	# Awning over the table: lashed under the deck edge at the back, two poles at the front.
	var a1 := Vector3(-3.2, 3.18, -13.1)
	var a2 := Vector3(2.7, 3.22, -13.1)
	var a3 := Vector3(-3.1, 2.42, -12.4)
	var a4 := Vector3(2.5, 2.46, -12.4)
	_awning(b, a1, a2, a3, a4, Color(0.44, 0.35, 0.2), 0.0)
	for k in [a1, a2, Vector3(-0.2, 3.2, -13.1)]:
		_rope_line(b, k + Vector3(0, 0.02, 0), k + Vector3(art.randf_range(-0.05, 0.05), 0.42, -0.15), 0.014)
	# Awning over the west stores, against the south wall.
	var c1 := Vector3(-13.7, 3.3, 8.6)
	var c2 := Vector3(-8.5, 3.36, 8.6)
	var c3 := Vector3(-13.5, 2.62, 3.0)
	var c4 := Vector3(-8.2, 2.9, 3.4)
	_awning(b, c1, c2, c3, c4, Color(0.46, 0.42, 0.33), 0.26)
	for k in [c1, c2, c3]:  # the front-right corner is tied back to the wall: a pole there crosses the deck archers lines
		_pole_to_floor(b, k, 0.06)
	# Keep the stairs and ladders on their original random sequence.
	var saved_state := art.state
	art.seed = 4317
	_quarry_canvas(b)
	art.state = saved_state
	var mi := MeshInstance3D.new()
	mi.name = "CampCanvas"
	mi.mesh = b.to_mesh()
	g.add_child(mi)


## Patched sails hung from old quarry spars. The open strip between them leaves
## the fire's smoke, the roof holes and the archers' views down into camp clear.
func _quarry_canvas(b) -> void:
	var rust := Color(0.85, 0.23, 0.10)
	var ochre := Color(0.92, 0.60, 0.23)
	var linen := Color(0.81, 0.70, 0.49)
	# Two different bolts of cloth stitched over the north stores, tied to the
	# same low spar. A torn strip hangs between the lamps on its leading edge.
	var a := Vector3(0.4, 7.8, -12.9)
	var d := Vector3(11.4, 7.05, -12.6)
	var c := Vector3(1.2, 5.6, -7.85)
	var e := Vector3(11.6, 5.6, -7.85)
	_spar(b, a, d)
	_spar(b, c, e)
	var seam := a.lerp(d, 0.42)
	var hem := c.lerp(e, 0.42)
	_rope_line(b, seam, hem, 0.035)
	_awning(b, a, seam, c, hem, ochre, 0.52)
	_awning(b, seam, d, hem, e, rust, 0.66)
	_hanging(b, Vector3(6.4, 5.51, -7.82), 3.65, 1.28, linen, 2, 0.24)
	_spar_lamp(b, c.lerp(e, 0.16), 0.96)
	_spar_lamp(b, c.lerp(e, 0.83), 0.78)
	# A lower, sun-bleached fly over the south beds, seen across the entrance.
	a = Vector3(1.35, 6.35, 8.3)
	d = Vector3(8.05, 6.95, 8.1)
	c = Vector3(1.1, 4.75, 3.95)
	e = Vector3(8.2, 4.32, 4.15)
	_spar(b, a, d)
	_spar(b, c, e)
	_awning(b, a, d, c, e, rust, 0.46)
	_spar_lamp(b, c.lerp(e, 0.64), 0.84)
	# An old windbreak behind the east stores catches the light at the far
	# end of the room. Its torn hem stops short of the exit to the Excavation.
	a = Vector3(26.65, 7.3, -11.5)
	d = Vector3(26.65, 6.4, -4.65)
	c = Vector3(24.2, 4.25, -11.4)
	e = Vector3(24.2, 4.65, -4.9)
	_spar(b, a, d)
	_spar(b, c, e)
	_awning(b, a, d, c, e, ochre, 0.3)
	_spar_lamp(b, c.lerp(e, 0.59), 0.75)


func _spar(b, a: Vector3, end: Vector3) -> void:
	var axis := (end - a).normalized()
	b.pole(&"wood", a - axis * 0.25, end + axis * 0.25, 0.12, 0.09, _wood(), 8, 0.0)
	for p: Vector3 in [a, end]:
		_lash(b, p, axis, 0.115)
		_rope_line(b, p, Vector3(p.x, 11.0, p.z), 0.037)


## Open-sided iron cages. Only the small pool below each lamp needs a light.
func _spar_lamp(b, hook: Vector3, drop: float) -> void:
	var centre := hook - Vector3.UP * drop
	_rope_line(b, hook, centre + Vector3.UP * 0.24, 0.023)
	b.box(&"flame", centre, Vector3(0.22, 0.38, 0.22), Color.WHITE)
	for side in [-1.0, 1.0]:
		b.box(&"iron", centre + Vector3.UP * (side * 0.215), Vector3(0.39, 0.06, 0.39), _iron())
		for edge in [-1.0, 1.0]:
			b.box(&"iron", centre + Vector3(side * 0.14, 0, edge * 0.14), Vector3(0.034, 0.4, 0.034), _iron())
	var lamp := OmniLight3D.new()
	lamp.position = centre
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 4.5
	lamp.omni_range = 6.8
	lamp.shadow_enabled = false
	g.add_child(lamp)


## One torn two-sided triangle pair per cell; `s` is the cloth slot of the batch.
func _cloth_quad(s, p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, col: Color, out: Vector3, b) -> void:
	b._tri(s, p00, p10, p11, out, col)
	b._tri(s, p00, p11, p01, out, col)
	b._tri(s, p00, p10, p11, -out, col)
	b._tri(s, p00, p11, p01, -out, col)


## Cloth hanging from a pole, faces north/south. `at` = (centre x, top y, plane z). `tears` slits run up from the
## ragged bottom edge; `fray` how uneven the bottom is.
func _hanging(b, at: Vector3, w: float, length: float, col: Color, tears: int, fray: float) -> void:
	var cols := maxi(3, roundi(w / 0.2))
	var rows := 4
	var s = b.slot(&"cloth")
	var bottoms: Array[float] = []
	var slant := art.randf_range(0.15, 0.4)
	var flip := art.randf() < 0.5
	for i in cols + 1:
		bottoms.append(length * (1.0 - art.randf_range(0.0, fray) - slant * float(cols - i if flip else i) / cols))
	var tear_cols: Array[int] = []
	for k in tears:
		tear_cols.append(art.randi_range(1, cols - 2))
	var stain := art.randi_range(0, cols - 1)
	var x0 := at.x - w * 0.5
	var grid := []
	for i in cols + 1:
		var colv := []
		for j in rows + 1:
			var t := float(j) / rows
			var x := x0 + w * float(i) / cols
			var z := at.z + 0.07 * t + sin(float(i) * 1.7 + at.x) * 0.085 * t
			colv.append(Vector3(x + art.randf_range(-0.05, 0.05) * t, at.y - bottoms[i] * t + art.randf_range(-0.03, 0.03) * t, z + art.randf_range(-0.03, 0.03) * t))
		grid.append(colv)
	for i in cols:
		for j in rows:
			if j >= 1 and tear_cols.has(i):
				continue  # a slit
			if j == rows - 1 and art.randf() < 0.3:
				continue  # frayed bottom edge
			var shade := (1.0 - 0.09 * j) * art.randf_range(0.7, 1.05)
			var c := col * shade
			if (absi(i - stain) <= 1 and j >= 2) or art.randf() < 0.08:
				c = Color(col.r * 0.62, col.g * 0.55, col.b * 0.45)  # a dark water stain
			c.a = 1.0
			_cloth_quad(s, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], c, Vector3(0, 0, 1), b)
	# The pole it hangs from, lashed to the deck edge with short rope loops, rope ties through the top of the cloth.
	var a := Vector3(at.x - w * 0.5 - 0.2, at.y + 0.04, at.z - 0.03)
	var e := Vector3(at.x + w * 0.5 + 0.2, at.y + 0.07, at.z - 0.03)
	b.pole(&"wood", a, e, 0.042, 0.036, _log(), 6, 0.0)
	for k in 2:
		var px := lerpf(a.x, e.x, 0.12 + 0.76 * k)
		_rope_line(b, Vector3(px, at.y + 0.05, at.z - 0.03), Vector3(px, at.y + 0.1, at.z - 0.19), 0.016)
	for k in 3:
		var px := x0 + w * (0.12 + 0.38 * k)
		_rope_line(b, Vector3(px, at.y + 0.07, at.z - 0.03), Vector3(px, at.y - 0.06, at.z + 0.01), 0.012)


## Stretched canvas between four corners (a back-left, bb back-right, c front-left, d front-right): a sag in the
## middle, scalloped edges, a few rips and frayed cells at the front edge, patched with other cloth.
func _awning(b, a: Vector3, bb: Vector3, c: Vector3, d: Vector3, col: Color, sag: float) -> void:
	var nu := 6
	var nv := 5
	var s = b.slot(&"cloth")
	var grid := []
	for i in nu + 1:
		var colv := []
		for j in nv + 1:
			var su := float(i) / nu
			var sv := float(j) / nv
			var p := a.lerp(bb, su).lerp(c.lerp(d, su), sv)
			p.y -= sag * sin(PI * su) * sin(PI * sv) + 0.06 * sin(float(i) * 2.3) * sin(PI * sv)
			# scalloped hems: the edge sags between the ties
			if j == 0 or j == nv:
				p.y -= 0.1 * sin(PI * su)
			if i == 0 or i == nu:
				p.y -= 0.1 * sin(PI * sv)
			p += Vector3(art.randf_range(-0.03, 0.03), art.randf_range(-0.025, 0.025), art.randf_range(-0.03, 0.03))
			colv.append(p)
		grid.append(colv)
	var patch := art.randi_range(1, nu - 2)
	for i in nu:
		for j in nv:
			if art.randf() < 0.1:
				continue  # a rip
			if j == nv - 1 and art.randf() < 0.2:
				continue  # frayed front edge
			var cc := col * art.randf_range(0.68, 1.06)
			if i == patch and j >= 1 and j <= 3:
				cc = Color(0.38, 0.18, 0.14) * art.randf_range(0.9, 1.1)  # a faded red patch
			elif art.randf() < 0.14:
				cc = Color(0.46, 0.42, 0.33) * art.randf_range(0.85, 1.05)  # a linen patch
			if j >= 1 and (i >= nu - 2 or art.randf() < 0.12) and art.randf() < 0.45:
				cc = cc * 0.62  # stained
			cc.a = 1.0
			_cloth_quad(s, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], cc, Vector3.UP, b)
	# Rope ties from each hem corner and along the front.
	for k in [a, bb, c, d]:
		b.pole(&"rope", k - Vector3(0, 0.05, 0), k + Vector3(0, 0.08, 0), 0.04, 0.04, _rope_col(), 6, 0.0)
	_rope_line(b, c, c.lerp(d, 0.5) + Vector3(0, -0.12, 0), 0.012)
	_rope_line(b, c.lerp(d, 0.5) + Vector3(0, -0.12, 0), d, 0.012)


## A rough pole from the floor up to a canvas corner, leaning a touch, with a rope lashing at the head.
func _pole_to_floor(b, top: Vector3, r: float) -> void:
	var foot := Vector3(top.x + art.randf_range(-0.06, 0.06), -0.05, top.z + art.randf_range(-0.06, 0.06))
	b.pole(&"wood", foot, top + Vector3(0, 0.15, 0), r * 1.15, r * 0.85, _log(), 7, 0.5)
	b.pole(&"rope", top - Vector3(0, 0.1, 0), top + Vector3(0, 0.03, 0), r + 0.02, r + 0.02, _rope_col(), 6, 0.0)
	b.rock(&"stone", Vector3(foot.x, 0.07, foot.z), Vector3(0.4, 0.14, 0.36), _stone())


func _rope_line(b, a: Vector3, e: Vector3, r: float) -> void:
	b.pole(&"rope", a, e, r, r, _rope_col(), 4, 0.0)


# ---- Scaffolding under the decks ---------------------------------------------------------------------

## Real-looking scaffolding for the two-story walkways, from scavenged quarry timber: log uprights and braces
## lashed with rope, spliced ledgers and transoms under the deck, uneven weathered boards with pale replacements
## and nailed patches, rails of rough poles. Each deck is one merged mesh.
const SCAFFOLD_GAPS := [Vector2(-10.5, -13.4), Vector2(23.2, -13.4), Vector2(64.2, -21.5)]


func _deck_pt(d: Array, along_x: bool, u: float, v: float, y: float) -> Vector3:
	return Vector3(d[0] + u, y, d[1] + v) if along_x else Vector3(d[0] + v, y, d[1] + u)


## True where a point sits over a different deck than deck `di` (rails must not cross walkways).
func _in_other_deck(di: int, p: Vector3) -> bool:
	for j in Gullet.DECKS.size():
		if j == di:
			continue
		var o: Array = Gullet.DECKS[j]
		if p.x > o[0] - 0.2 and p.x < o[2] + 0.2 and p.z > o[1] - 0.2 and p.z < o[3] + 0.2:
			return true
	return false


## True where a point is well inside a deck of a lower number (that deck already covers the spot).
func _under_lower_deck(di: int, p: Vector3) -> bool:
	for j in di:
		var o: Array = Gullet.DECKS[j]
		if p.x > o[0] + 0.3 and p.x < o[2] - 0.3 and p.z > o[1] + 0.3 and p.z < o[3] - 0.3:
			return true
	return false


func _sz(along_x: bool, a: float, t: float, c: float) -> Vector3:
	return Vector3(a, t, c) if along_x else Vector3(c, t, a)


## A rope lashing round a timber at `p` whose axis runs along `dir`: two tilted bands.
func _lash(b, p: Vector3, dir: Vector3, r: float) -> void:
	var n := dir.normalized()
	for k in 2:
		var tilt := Vector3(art.randf_range(-0.03, 0.03), art.randf_range(-0.03, 0.03), art.randf_range(-0.03, 0.03))
		var c := p + n * (0.045 * k - 0.02)
		b.pole(&"rope", c - n * 0.032 + tilt, c + n * 0.032 - tilt, r + 0.022, r + 0.022, _rope_col(), 6, 0.0)


func build_scaffolds() -> void:
	for di in Gullet.DECKS.size():
		var d: Array = Gullet.DECKS[di]
		var w: float = d[2] - d[0]
		var dd: float = d[3] - d[1]
		if maxf(w, dd) < 8.0:
			continue  # the rope bridge has its own rails
		var b = TIMBERS.Batch.new(art)
		_scaffold(b, di, d, w >= dd)
		var mi := MeshInstance3D.new()
		mi.name = "Scaffold%d" % di
		mi.mesh = b.to_mesh()
		g.add_child(mi)


func _scaffold(b, di: int, d: Array, along_x: bool) -> void:
	var w: float = d[2] - d[0]
	var dd: float = d[3] - d[1]
	var L := w if along_x else dd
	var W := dd if along_x else w
	var top: float = d[4]
	var n := maxi(1, ceili((L - 0.7) / 3.0))
	var step := (L - 0.7) / n
	var sides := [0.28, W - 0.28]
	# Where each upright stands (a little off its even spacing), or -1 where a walkway crosses.
	var ups := [[], []]
	for si in 2:
		var v: float = sides[si]
		for i in n + 1:
			var u := 0.35 + i * step
			if _in_other_deck(di, _deck_pt(d, along_x, u, v, top)):
				ups[si].append(-1.0)
			else:
				ups[si].append(clampf(u + art.randf_range(-0.14, 0.14), 0.25, L - 0.25))
	for i in n + 1:
		var u := 0.35 + i * step
		# Transom across the width under the deck: squared or round, never quite level.
		var tu := u + art.randf_range(-0.1, 0.1)
		var ty := top - 0.55 + art.randf_range(-0.03, 0.03)
		var ta := _deck_pt(d, along_x, tu, -0.12, ty)
		var tb := _deck_pt(d, along_x, tu + art.randf_range(-0.03, 0.03), W + 0.12, ty + art.randf_range(-0.04, 0.04))
		if art.randf() < 0.4:
			b.pole(&"wood", ta, tb, 0.1, 0.09, _log(), 7, 0.0)
		else:
			b.beam(&"wood", ta, tb, art.randf_range(0.17, 0.23), art.randf_range(0.15, 0.2), _wood(0.85), 0.0)
		for si in 2:
			var v: float = sides[si]
			var inward := 0.2 if si == 0 else -0.2
			var over: bool = ups[si][i] < 0.0
			var uu: float = ups[si][i]
			if not over:
				_upright(b, d, along_x, uu, v, top)
			# Diagonal bracing, alternating direction bay to bay, lashed at both ends.
			if i < n:
				var ua := u + art.randf_range(-0.1, 0.1)
				var ub := u + step + art.randf_range(-0.1, 0.1)
				var low := _deck_pt(d, along_x, ua, v - inward, 0.35)
				var high := _deck_pt(d, along_x, ub, v - inward, top - 0.72)
				if (i + si) % 2 == 1:
					low = _deck_pt(d, along_x, ub, v - inward, 0.35)
					high = _deck_pt(d, along_x, ua, v - inward, top - 0.72)
				if art.randf() < 0.55:
					var t := art.randf_range(0.12, 0.19)
					b.beam(&"wood", low, high, t, t * art.randf_range(0.75, 1.0), _wood(0.8), 0.45)
				else:
					var r := art.randf_range(0.07, 0.1)
					b.pole(&"wood", low, high, r * 1.1, r * 0.9, _log(), 7, 0.45)
				var bd := (high - low).normalized()
				_lash(b, low + bd * 0.25, bd, 0.07)
				_lash(b, high - bd * 0.25, bd, 0.07)
				# A loose horizontal strut between uprights, in some bays.
				var ua_up: float = ups[si][i]
				var ub_up: float = ups[si][i + 1]
				if ua_up >= 0.0 and ub_up >= 0.0 and art.randf() < 0.45:
					var sy := art.randf_range(1.5, 2.0)
					var sa := _deck_pt(d, along_x, ua_up, v, sy)
					var sb := _deck_pt(d, along_x, ub_up, v, sy + art.randf_range(-0.06, 0.08))
					b.pole(&"wood", sa, sb, 0.06, 0.05, _log(), 6, 0.45)
					_lash(b, sa.lerp(sb, 0.08), sb - sa, 0.06)
					_lash(b, sa.lerp(sb, 0.92), sb - sa, 0.06)
				# Hand rails between uprights (skipped where stairs and ladders arrive).
				var mid := _deck_pt(d, along_x, u + step * 0.5, v, top)
				var open := not _in_other_deck(di, mid)
				for gap in SCAFFOLD_GAPS:
					if Vector2(mid.x, mid.z).distance_to(gap) < 2.9:
						open = false
				if open:
					_rail_bay(b, d, along_x, ups[si][i] if ups[si][i] >= 0.0 else u,
							ups[si][i + 1] if ups[si][i + 1] >= 0.0 else u + step, v, top)
			if i % 3 == 1 and si == 1 and not over:
				_lantern(b, d, along_x, u, v + inward * 1.4, top, uu, v)
	# Ledgers under the deck, one on each side: two spliced lengths each.
	for si in 2:
		var v: float = sides[si] + (0.2 if si == 0 else -0.2)
		var ly := top - 0.62
		var cut := L * art.randf_range(0.42, 0.58)
		b.beam(&"wood", _deck_pt(d, along_x, -0.05, v, ly), _deck_pt(d, along_x, cut + 0.35, v + 0.03, ly + 0.02),
				0.22, 0.2, _wood(0.8), 0.0)
		b.beam(&"wood", _deck_pt(d, along_x, cut - 0.35, v - 0.03, ly - 0.02), _deck_pt(d, along_x, L + 0.05, v, ly),
				0.22, 0.2, _wood(0.75), 0.0)
		_lash(b, _deck_pt(d, along_x, cut, v, ly), _deck_pt(d, along_x, 1.0, 0.0, 0.0) - _deck_pt(d, along_x, 0.0, 0.0, 0.0), 0.11)
	_deck_surface(b, di, d, along_x, L, W, top)


## One upright: usually a rough log, now and then a squared reused timber; it leans a hair, ends at an uneven
## height, stands on a flat stone and carries two rope lashings (at the ledger and under the rail).
func _upright(b, d: Array, along_x: bool, u: float, v: float, top: float) -> void:
	var base := _deck_pt(d, along_x, u, v, -0.05)
	var h := top + 1.15 + art.randf_range(-0.14, 0.08)
	var tip := _deck_pt(d, along_x, u + art.randf_range(-0.05, 0.05), v + art.randf_range(-0.04, 0.04), h)
	if art.randf() < 0.7:
		var r := art.randf_range(0.12, 0.17)
		b.pole(&"wood", base, tip, r * 1.12, r * 0.85, _log(), 8, 0.5)
	else:
		var t := art.randf_range(0.22, 0.3)
		b.beam(&"wood", base, tip, t, t * art.randf_range(0.8, 1.0), _wood(0.75), 0.5)
	if art.randf() < 0.4:
		b.rock(&"stone", _deck_pt(d, along_x, u, v, 0.08), Vector3(0.62, 0.15, 0.5), _stone())
	_lash(b, _deck_pt(d, along_x, u, v, top - 0.62), Vector3.UP, 0.15)
	_lash(b, _deck_pt(d, along_x, u, v, top + 0.55 + art.randf_range(-0.04, 0.04)), Vector3.UP, 0.15)


## The two rails of one bay: rough poles lashed to the uprights, a little uneven; the odd fresh replacement pole,
## a rope strung in place of the lower pole now and then, a loose rope end.
func _rail_bay(b, d: Array, along_x: bool, ua: float, ub: float, v: float, top: float) -> void:
	var vi := v + (0.12 if v < 0.5 * (d[3] - d[1] if along_x else d[2] - d[0]) else -0.12)
	var ya := top + 1.05 + art.randf_range(-0.05, 0.05)
	var yb := top + 1.05 + art.randf_range(-0.05, 0.05)
	var a := _deck_pt(d, along_x, ua - 0.08, vi, ya)
	var e := _deck_pt(d, along_x, ub + 0.08, vi, yb)
	var r := art.randf_range(0.05, 0.07)
	var fresh := art.randf() < 0.18
	b.pole(&"wood", a, e, r * 1.1, r * 0.9, _pale() if fresh else _log() * 1.15, 7, 0.0)
	_lash(b, _deck_pt(d, along_x, ua + 0.02, vi, ya), e - a, r)
	_lash(b, _deck_pt(d, along_x, ub - 0.02, vi, yb), e - a, r)
	var ma := top + 0.55 + art.randf_range(-0.05, 0.04)
	var mb := top + 0.55 + art.randf_range(-0.05, 0.04)
	if art.randf() < 0.14:
		# A rope strung between the uprights, sagging.
		var m := _deck_pt(d, along_x, (ua + ub) * 0.5, vi, minf(ma, mb) - 0.12)
		_rope_line(b, _deck_pt(d, along_x, ua, vi, ma), m, 0.02)
		_rope_line(b, m, _deck_pt(d, along_x, ub, vi, mb), 0.02)
	else:
		var r2 := art.randf_range(0.04, 0.055)
		b.pole(&"wood", _deck_pt(d, along_x, ua - 0.06, vi, ma), _deck_pt(d, along_x, ub + 0.06, vi, mb), r2 * 1.1, r2 * 0.9,
				_wood(0.85), 6, 0.0)
		_lash(b, _deck_pt(d, along_x, ua + 0.02, vi, ma), e - a, r2)
		_lash(b, _deck_pt(d, along_x, ub - 0.02, vi, mb), e - a, r2)
	if art.randf() < 0.15:
		# A loose rope end hanging off the top pole.
		var hp := _deck_pt(d, along_x, ua + (ub - ua) * art.randf_range(0.3, 0.7), vi, top + 1.04)
		_rope_line(b, hp, hp - Vector3(0, art.randf_range(0.3, 0.55), 0), 0.014)


## The hanging lamp: an iron cage and a warm glow on an arm lashed to the upright. The light itself is added
## by the caller of the old code and stays exactly as it was (position, colour, energy, range).
func _lantern(b, d: Array, along_x: bool, u: float, v: float, top: float, upright_u: float, upright_v: float) -> void:
	var lp := _deck_pt(d, along_x, u, v, top + 0.95)
	b.box(&"iron", lp, Vector3(0.2, 0.3, 0.2), _iron(), Basis.IDENTITY, 0.0)
	b.box(&"flame", lp, Vector3(0.14, 0.2, 0.14), Color.WHITE)
	var arm_from := _deck_pt(d, along_x, upright_u, upright_v, top + 1.1)
	b.pole(&"wood", arm_from, lp + Vector3(0, 0.16, 0), 0.03, 0.03, _log(), 5, 0.0)
	_rope_line(b, lp + Vector3(0, 0.15, 0), lp + Vector3(0, 0.2, 0), 0.02)
	var ll := OmniLight3D.new()
	ll.position = lp
	ll.light_color = Color(1.0, 0.65, 0.32)
	ll.light_energy = 2.4
	ll.omni_range = 9.0
	g.add_child(ll)


## Deck top, edge fascia and the underside: boards of uneven width and length laid with uneven gaps over a dark
## underlay (so a gap never shows the bright slab below), pale replacement boards, a few nailed patches, rim
## boards that cover the slab's sides and plank soffit that covers its underside. The collision slab (a CSG box in
## gullet.gd) is unchanged; the boards stay within 5 cm of its top as the old ones did.
func _deck_surface(b, di: int, d: Array, along_x: bool, L: float, W: float, top: float) -> void:
	# Dark underlay just above the slab (its top face), so gaps read as shadow between boards.
	b.box(&"wood", _deck_pt(d, along_x, L * 0.5, W * 0.5, top + 0.006), _sz(along_x, L, 0.012, W), Color(0.16, 0.14, 0.12), Basis.IDENTITY, 0.0)
	var u := 0.0
	var patches := 0
	while u < L - 0.06:
		var wd := minf(art.randf_range(0.17, 0.34), L - u)
		var uc := u + wd * 0.5
		u += wd + art.randf_range(0.006, 0.028)
		if _under_lower_deck(di, _deck_pt(d, along_x, uc, W * 0.5, top)):
			continue
		var segs := [[-0.04, W + art.randf_range(0.0, 0.08)]]
		if art.randf() < 0.2:
			var cut := W * art.randf_range(0.3, 0.7)
			segs = [[-0.04, cut - 0.01], [cut + 0.012, W + art.randf_range(0.0, 0.08)]]
		for sg in segs:
			var vlo: float = sg[0]
			var vhi: float = sg[1]
			var col := _wood()
			var roll := art.randf()
			if roll < 0.13:
				col = _pale()
			elif roll < 0.27:
				col = _wood(0.58)  # damp, dark
			var th := 0.05 if art.randf() < 0.8 else 0.038
			var ytop := top + 0.046 - art.randf_range(0.0, 0.016)
			var yaw := art.randf_range(-0.016, 0.016)
			b.box(&"wood", _deck_pt(d, along_x, uc, (vlo + vhi) * 0.5, ytop - th * 0.5), _sz(along_x, wd, th, vhi - vlo), col,
					Basis(Vector3.UP, yaw), 0.0)
		if patches < 5 and wd > 0.2 and art.randf() < 0.035 and not _near_gap(_deck_pt(d, along_x, uc, W * 0.5, top), 2.5):
			patches += 1
			_patch(b, d, along_x, uc, W, top, wd)
	# Rim boards over the slab's side faces and ends.
	for side in 2:
		var vc := -0.025 if side == 0 else W + 0.025
		var uu := 0.0
		while uu < L:
			var ln := minf(art.randf_range(2.2, 5.2), L - uu)
			var c := _deck_pt(d, along_x, uu + ln * 0.5, vc, top - 0.2)
			uu += maxf(ln - 0.02, 0.05)
			if _under_lower_deck(di, c):
				continue
			var ht := art.randf_range(0.34, 0.4)
			b.box(&"wood", c + Vector3(0, art.randf_range(-0.02, 0.01), 0), _sz(along_x, ln, ht, 0.05), _wood(0.8),
					Basis.IDENTITY, 0.0)
	for end in 2:
		var ue := -0.025 if end == 0 else L + 0.025
		var c := _deck_pt(d, along_x, ue, W * 0.5, top - 0.2)
		if not _under_lower_deck(di, c):
			b.box(&"wood", c, _sz(along_x, 0.05, 0.38, W + 0.1), _wood(0.75), Basis.IDENTITY, 0.0)
	# Soffit: broad planks under the slab.
	var us := 0.0
	while us < L:
		var wd := minf(art.randf_range(0.5, 1.0), L - us)
		var c := _deck_pt(d, along_x, us + wd * 0.5, W * 0.5, top - 0.425)
		us += wd
		if _under_lower_deck(di, c):
			continue
		b.box(&"wood", c, _sz(along_x, wd - 0.015, 0.03, W), _wood(0.65), Basis.IDENTITY, 0.0)


func _near_gap(p: Vector3, r: float) -> bool:
	for gap in SCAFFOLD_GAPS:
		if Vector2(p.x, p.z).distance_to(gap) < r:
			return true
	return false


## A thin pale offcut nailed over a worn board, four dark nail heads.
func _patch(b, d: Array, along_x: bool, u: float, W: float, top: float, wd: float) -> void:
	var plen := art.randf_range(0.5, 0.9)
	var vc := art.randf_range(plen * 0.5, W - plen * 0.5)
	var y := top + 0.056
	var ww := wd * 0.9
	b.box(&"wood", _deck_pt(d, along_x, u, vc, y), _sz(along_x, ww, 0.016, plen), _pale(), Basis(Vector3.UP, art.randf_range(-0.05, 0.05)), 0.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(&"iron", _deck_pt(d, along_x, u + sx * ww * 0.33, vc + sz * (plen * 0.5 - 0.06), y + 0.01),
					Vector3(0.03, 0.012, 0.03), _iron(), Basis.IDENTITY, 0.0)


# ---- Stairs and ladders --------------------------------------------------------------------------------

## Grey-brown weathered wood for the stair blocks and ladders (a copy of the shared wood with its red taken out).
var _worn_mat: StandardMaterial3D


func _worn_wood() -> StandardMaterial3D:
	if _worn_mat == null:
		_worn_mat = (TIMBERS.Batch.material(&"wood") as StandardMaterial3D).duplicate() as StandardMaterial3D
		_worn_mat.vertex_color_use_as_albedo = false
		_worn_mat.albedo_color = Color(0.6, 0.55, 0.49)
	return _worn_mat


func build_stairs_and_ladders() -> void:
	# West stairs up to the camp walkway: 20 steps, 4 m up, running north.
	var stairs := GrayboxStairs.new()
	stairs.steps = 20
	stairs.rise = 0.2
	stairs.tread = 0.36
	stairs.width = 3.4
	stairs.material = _worn_wood()
	stairs.position = Vector3(-10.5, 0.0, -6.0)
	stairs.rotation_degrees = Vector3(0, 90, 0)
	g.add_child(stairs)
	_dress_stairs(stairs)
	# East ladder up to the camp walkway.
	_ladder(Vector3(23.2, 0.0, -13.0))
	# Ladder at the east end of the Excavation's north gallery.
	_ladder(Vector3(64.2, 0.0, -21.0))


## Worn tread boards, risers, side stringers and a rope hand-line, all on the stairs' local frame (x up the run,
## y up, z across). Visual only: the stairs' own body and ramp collision are untouched.
func _dress_stairs(stairs: GrayboxStairs) -> void:
	var b = TIMBERS.Batch.new(art)
	var tread := 0.36
	var rise := 0.2
	var steps := 20
	var width := 3.4
	for i in steps:
		var ytop := rise * (i + 1)
		# Tread boards: one or two lengths, the nosing overhanging the step below, some pale replacements.
		var segs := [[-width * 0.5 - 0.02, width * 0.5 + 0.02]]
		if art.randf() < 0.4:
			var cut := art.randf_range(-0.6, 0.6)
			segs = [[-width * 0.5 - 0.02, cut - 0.008], [cut + 0.01, width * 0.5 + 0.02]]
		for sg in segs:
			var col := _pale() if art.randf() < 0.1 else _wood(0.95)
			var zl: float = sg[0]
			var zh: float = sg[1]
			b.box(&"wood", Vector3(tread * (i + 0.5) - 0.015 + art.randf_range(-0.01, 0.01), ytop + 0.011, (zl + zh) * 0.5),
					Vector3(tread + 0.03, 0.022, zh - zl), col, Basis(Vector3.UP, art.randf_range(-0.01, 0.01)), 0.0)
		# A worn dip in the middle of the tread: a darker strip, polished by feet.
		b.box(&"wood", Vector3(tread * (i + 0.5), ytop + 0.0225, art.randf_range(-0.2, 0.2)), Vector3(tread * 0.5, 0.002, 1.1),
				_wood(0.62), Basis.IDENTITY, 0.0)
		# The riser board on the front face.
		if i > 0:
			b.box(&"wood", Vector3(tread * i - 0.012, ytop - rise * 0.5 - 0.01, 0.0), Vector3(0.02, rise - 0.015, width + 0.02),
					_wood(0.7), Basis.IDENTITY, 0.0)
	# Side stringers: rough timbers along the slope, a little proud of the stair blocks.
	var run := tread * steps
	var slope := rise / tread
	for side in [-1.0, 1.0]:
		var z: float = side * (width * 0.5 + 0.05)
		b.beam(&"wood", Vector3(-0.2, slope * -0.2 + 0.1, z), Vector3(run + 0.1, slope * (run + 0.1) + 0.1, z), 0.32, 0.12, _wood(0.75), 0.5)
		for k in 4:
			var x := 0.9 + k * 1.9
			_lash(b, Vector3(x, slope * x + 0.1, z + side * 0.07), Vector3(0, 0, side), 0.06)
	# Hand-line: stakes outside the stringers with a sagging rope between them, both sides.
	var xs := [0.4, 2.2, 4.0, 5.8, 7.05]
	for side in [-1.0, 1.0]:
		var z: float = side * (width * 0.5 + 0.2)
		var prev := Vector3.INF
		for x in xs:
			var surf: float = slope * x + 0.2
			var head := Vector3(x + art.randf_range(-0.03, 0.03), surf + 1.0 + art.randf_range(-0.04, 0.04), z)
			b.pole(&"wood", Vector3(x, surf - 0.4, z), head, 0.055, 0.045, _log(), 6, 0.0)
			_lash(b, head - Vector3(0, 0.08, 0), Vector3.UP, 0.05)
			if prev != Vector3.INF:
				var mid := prev.lerp(head, 0.5) - Vector3(0, 0.1, 0)
				_rope_line(b, prev, mid, 0.017)
				_rope_line(b, mid, head, 0.017)
			prev = head
		# The rope's end hangs loose below the last stake.
		_rope_line(b, prev, prev - Vector3(0.0, 0.5, 0.0), 0.017)
	var mi := MeshInstance3D.new()
	mi.name = "StairDressing"
	mi.mesh = b.to_mesh()
	stairs.add_child(mi)


func _ladder(at: Vector3) -> void:
	var l := Ladder.new()
	l.height = 4.0
	l.top_exit = Vector3(0, 4.0, -0.9)
	l.position = at
	g.add_child(l)
	_worn_ladder(l)


## A worn ladder in place of the clean one (the ladder has no collision: it is climbed by script, so only the look
## changes; rails at x +-0.3 and rungs every 0.35 m from 0.3 stay where they were).
func _worn_ladder(l: Ladder) -> void:
	if l._visual:
		l._visual.visible = false
	var b = TIMBERS.Batch.new(art)
	var h := l.height
	for side in [-0.3, 0.3]:
		var bow := art.randf_range(-0.012, 0.012)
		var mid := Vector3(side + art.randf_range(-0.01, 0.01), (h + 0.8) * 0.5, bow)
		b.pole(&"wood", Vector3(side, -0.03, 0.0), mid, 0.05, 0.043, _log(), 6, 0.5)
		b.pole(&"wood", mid, Vector3(side + art.randf_range(-0.012, 0.012), h + 0.8, 0.0), 0.043, 0.04, _log(), 6, 0.2)
		b.rock(&"stone", Vector3(side, 0.03, 0.0), Vector3(0.3, 0.08, 0.26), _stone())
	var rungs := int(h / 0.35)
	for i in rungs:
		var y := 0.3 + i * 0.35 + art.randf_range(-0.012, 0.012)
		var col := _pale() if art.randf() < 0.14 else _wood(0.85)
		var r := art.randf_range(0.022, 0.03)
		b.pole(&"wood", Vector3(-0.32, y - art.randf_range(0.0, 0.02), 0.0), Vector3(0.32, y + art.randf_range(-0.015, 0.015), 0.0),
				r, r, col, 6, 0.3)
		if i % 2 == 0:
			for side in [-0.3, 0.3]:
				_lash(b, Vector3(side, y, 0.0), Vector3.UP, 0.045)
	var mi := MeshInstance3D.new()
	mi.name = "WornLadder"
	mi.mesh = b.to_mesh()
	l.add_child(mi)


## The west stairs run under the walkway and were left in its shadow: stand torches beside them.
func light_stairs() -> void:
	g._asset("Lighting_Props/torch_stand", Vector3(-8.3, 0, -5.4))
	g._asset("Lighting_Props/torch_stand", Vector3(-12.5, 0, -8.5))
