extends Node3D
## Tithelands overhaul round 2, item 2 (ROUND2_PLAN.md 6.1 / 6.2): hedgerows H1-H7, crop rows and weeds in the
## four fields that have ridge-and-furrow, weedy field edges and haystacks.
##   A worked (rows, weedy south strip), B pasture (no rows, no hay: grazed tussock, rank thistle band by the east
##   wall), C half worked (rows near the gate, the west half fallow), D wholly gone to weed (furrows still showing).
##   Hay ricks: A non-solid; C (2) and D (1, old and slumped) solid (colliders also exist headless).
##   Hedges are non-solid, layered, chunky; gaps at every gate, lane mouth and irregular breaks.
## Everything visual is merged into one mesh per 64 m patch with the shared atlas (r2_plants/): one draw call
## per patch. Fixed seeds only. Owner this round: environment-artist.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const Atlas := preload("res://levels/tithelands/overhaul/r2_plants/r2_atlas.gd")
const Shapes := preload("res://levels/tithelands/overhaul/r2_plants/r2_shapes.gd")
const Rules := preload("res://levels/tithelands/overhaul/r2_plants/r2_rules.gd")

@export var terrain: ZoneTerrain

## Problems found by KeepOut.check for this node's solid/placed pieces (read by tests).
var violations := PackedStringArray()
## Where the hedges break (the bushes node gathers a few small shrubs there).
var hedge_gaps: Array = []
var lump_count := 0
var crop_count := 0
var weed_count := 0
var rick_count := 0
var solid_ricks := 0
var patch_count := 0
var triangles := 0

const PATCH := 64.0

## Ricks: [name, x, z, scale, variant, solid, yaw_deg]
const RICKS := [
	["RickA", -32.0, 147.0, 1.9, 0, false, 20.0],
	["RickC1", -61.0, 129.0, 1.8, 0, true, 75.0],
	["RickC2", -66.0, 124.0, 1.6, 0, true, 140.0],
	["RickD", -41.0, 46.0, 1.7, 1, true, 200.0],
]

var _rules: Rules
var _noise := FastNoiseLite.new()
var _items: Array = []
var _lump_rects: Array = []
var kept := {}


func _ready() -> void:
	if terrain == null:
		return
	assert(position == Vector3.ZERO, "OverhaulFields must sit at the zone origin")
	terrain.height_at(0, 0)
	_noise.seed = 2207
	_noise.frequency = 1.0
	_rules = Rules.new(get_parent() as Node3D, terrain)  # reads the round-1 props now, before they are merged
	_ricks()
	_build.call_deferred()


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	var headless := DisplayServer.get_name() == "headless"
	_hedges()
	if not headless:
		_fields()
	_check()
	if headless:
		return
	var batches := {}
	for b in _items:
		var key := Vector2i(floori(b.pos.x / PATCH), floori(b.pos.z / PATCH))
		if not batches.has(key):
			batches[key] = Shapes.Batch.new()
		var basis := Basis(Vector3.UP, b.yaw) * Basis.from_scale(b.scale)
		if b.lean != Vector2.ZERO:
			basis = Basis(Vector3.RIGHT, b.lean.x) * Basis(Vector3.FORWARD, b.lean.y) * basis
		(batches[key] as Shapes.Batch).add(Shapes.template(b.kind, b.variant), Transform3D(basis, b.pos), b.tint)
	var mat := Atlas.material()
	for key in batches:
		var batch: Shapes.Batch = batches[key]
		var mi := MeshInstance3D.new()
		mi.name = "Fields_%d_%d" % [key.x, key.y]
		mi.mesh = batch.mesh(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 120.0
		mi.visibility_range_end_margin = 12.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
		triangles += batch.idx.size() / 3
	patch_count = batches.size()
	print("OverhaulFields: %d hedge lumps (%d gaps), %d crop tufts, %d weed tufts, %d ricks (%d solid) in %d patches, %dk triangles, %d keep-out problems, %d ms (dropped %s) kept %s" % [lump_count, hedge_gaps.size(), crop_count, weed_count, rick_count, solid_ricks, patch_count, triangles / 1000, violations.size(), Time.get_ticks_msec() - t0, _rules.drops, kept])


# ---- ricks -----------------------------------------------------------------------------------------

func _ricks() -> void:
	var body: StaticBody3D = null
	for r in RICKS:
		var p := Vector2(r[1], r[2])
		var s: float = r[3]
		var rad := 1.05 * s
		var h := 99.0
		for a in 8:
			var q := p + Vector2.from_angle(a * TAU / 8.0) * rad * 0.8
			h = minf(h, terrain.height_at(q.x, q.y))
		h = minf(h, terrain.height_at(p.x, p.y))
		var pos := Vector3(p.x, h - 0.08 * s, p.y)
		var old := int(r[4]) == 1
		var tint := Color(0.78, 0.76, 0.7) if old else Color(1.0, 0.96, 0.88)
		_items.append({"kind": "rick", "variant": int(r[4]), "pos": pos, "yaw": deg_to_rad(float(r[6])), "scale": Vector3(s, s * (0.9 if old else 1.0), s), "tint": tint, "lean": Vector2.ZERO})
		rick_count += 1
		var solid: bool = r[5]
		var tallh := (1.4 if old else 1.75) * s
		var box := AABB(Vector3(p.x - rad, h, p.y - rad), Vector3(rad * 2.0, tallh, rad * 2.0))
		for v in KeepOut.check(get_parent() as Node3D, terrain, pos, box, solid, ""):
			violations.append("%s: %s" % [r[0], v])
		if solid:
			if body == null:
				body = StaticBody3D.new()
				body.name = "RickColliders"
				add_child(body)
			var shape := CylinderShape3D.new()
			shape.radius = 0.85 * s
			shape.height = tallh * 0.8
			var cs := CollisionShape3D.new()
			cs.name = String(r[0])
			cs.shape = shape
			cs.position = Vector3(p.x, h + tallh * 0.4 - 0.05, p.y)
			body.add_child(cs)
			solid_ricks += 1


# ---- hedgerows -------------------------------------------------------------------------------------

## A line of dense points along a road, between two x values, offset to one side (`hint` picks the side).
func _road_side(road: int, x0: float, x1: float, hint: Vector2, off: float) -> PackedVector2Array:
	var line: PackedVector2Array = terrain.roads[road]
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	var out := PackedVector2Array()
	for i in line.size():
		var p := line[i]
		if p.x < lo or p.x > hi:
			continue
		var a := line[maxi(i - 1, 0)]
		var b := line[mini(i + 1, line.size() - 1)]
		var t := (b - a).normalized()
		var n := t.orthogonal()
		if n.dot(hint) < 0.0:
			n = -n
		out.append(p + n * off)
	# in the direction of increasing x so every hedge runs west to east
	if out.size() > 1 and out[0].x > out[out.size() - 1].x:
		out.reverse()
	return out


## Part of a field's wall line (edge `e`, t0..t1 along it), pushed `off` metres outward.
func _field_edge(f: int, e: int, t0: float, t1: float, off: float) -> PackedVector2Array:
	var poly: PackedVector2Array = terrain.land.fields[f].poly
	var a := poly[e % poly.size()]
	var b := poly[(e + 1) % poly.size()]
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var n := (b - a).normalized().orthogonal()
	if n.dot((a + b) * 0.5 - c) < 0.0:
		n = -n
	var out := PackedVector2Array()
	var steps := maxi(2, int(a.distance_to(b) * absf(t1 - t0) / 1.0))
	for i in steps + 1:
		out.append(a.lerp(b, lerpf(t0, t1, float(i) / steps)) + n * off)
	return out


func _hedges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7007
	var defs := [
		["H1", _road_side(2, 24.0, 52.0, Vector2(0, -1), 6.0), "tidy"],
		["H2", _road_side(1, -43.0, -34.0, Vector2(0, -1), 4.8), "tidy"],
		["H3", _road_side(1, -46.0, -37.0, Vector2(0, 1), 4.8), "tidy"],
		["H4a", _road_side(1, -70.0, -58.0, Vector2(1, 0), 4.9), "wild"],
		["H4b", _road_side(1, -70.0, -58.0, Vector2(-1, 0), 4.9), "wild"],
		["H5a", _field_edge(0, 1, 0.0, 1.0, 1.5), "tidy"],
		["H5b", _field_edge(2, 3, 0.0, 1.0, 1.5), "tidy"],
		["H6a", _field_edge(0, 2, 0.0, 1.0, 1.6), "tidy"],
		["H6b", _field_edge(1, 2, 0.0, 1.0, 1.6), "tidy"],
		["H6c", _field_edge(1, 1, 0.5, 1.0, 1.6), "tidy"],
		["H7a", _field_edge(3, 1, 0.0, 1.0, 1.7), "wild"],
		["H7b", _field_edge(3, 2, 0.0, 1.0, 1.7), "wild"],
	]
	for d in defs:
		_hedge(d[0], d[1], d[2], rng)
	lump_count = 0
	for it in _items:
		if it.has("hedge"):
			lump_count += 1


func _at(pts: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Array:
	var i := 1
	while i < cum.size() - 1 and cum[i] < s:
		i += 1
	var seg := maxf(cum[i] - cum[i - 1], 0.001)
	var t := clampf((s - cum[i - 1]) / seg, 0.0, 1.0)
	var p := pts[i - 1].lerp(pts[i], t)
	return [p, (pts[i] - pts[i - 1]).normalized()]


func _hedge(hname: String, pts: PackedVector2Array, style: String, rng: RandomNumberGenerator) -> void:
	if pts.size() < 2:
		push_warning("OverhaulFields: hedge %s has no line" % hname)
		return
	var wild := style == "wild"
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	var total := cum[cum.size() - 1]
	var seed_off := float(hash(hname) % 997)
	var s := 0.0
	var next_gap := rng.randf_range(9.0, 16.0)
	var gap_end := -1.0
	var next_tree := rng.randf_range(2.0, 5.0)
	var run_species := "hawthorn"
	var run_left := 0
	var base_h := 2.25 if wild else 1.75
	while s < total:
		var step := rng.randf_range(0.95, 1.35)
		var at := _at(pts, cum, s)
		var p: Vector2 = at[0]
		var tan: Vector2 = at[1]
		var nrm := tan.orthogonal()
		# the line wanders a little, the height rises and falls in slow waves
		var wander := _noise.get_noise_1d(s * 0.13 + seed_off) * 0.55
		var hf := 0.75 + 0.5 * (0.5 + 0.5 * _noise.get_noise_1d(s * 0.09 + seed_off + 300.0))
		var taper := minf(1.0, 0.55 + 0.45 * minf(s, total - s) / 1.8)
		if s >= next_gap and gap_end < 0.0:
			gap_end = s + rng.randf_range(2.6, 4.4)
			next_gap = gap_end + rng.randf_range(15.0, 25.0) * (0.8 if wild else 1.0)
			var gp := p
			hedge_gaps.append(gp)
		if gap_end >= 0.0:
			if s < gap_end:
				# open gap: only a few low weeds and a young bramble heap
				if rng.randf() < 0.5:
					_lump(hname, "bramble" if rng.randf() < 0.5 else "dock", p + nrm * rng.randf_range(-0.6, 0.6), Vector3(0.7, 0.6, 0.7) * rng.randf_range(0.6, 1.1), rng, 0.0)
				s += step
				continue
			gap_end = -1.0
		if run_left <= 0:
			run_species = _species(rng, wild)
			run_left = rng.randi_range(3, 8)
		run_left -= 1
		var w := rng.randf_range(1.35, 1.8) * taper
		var h := base_h * hf * taper * rng.randf_range(0.9, 1.1)
		var ps := p + nrm * wander
		_lump(hname, run_species, ps, Vector3(w, h / 1.3, w * rng.randf_range(0.9, 1.15)), rng, 2.0)
		# second layer, lower and a little off the line: gives the hedge depth and a ragged top
		if rng.randf() < (0.85 if wild else 0.65):
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var sp2 := _species(rng, wild)
			_lump(hname, sp2, ps + nrm * side * rng.randf_range(0.6, 0.95), Vector3(w * 0.75, h * rng.randf_range(0.45, 0.75) / 1.3, w * 0.8), rng, 1.5)
		# a standard (a hedgerow tree) now and then
		if s >= next_tree:
			next_tree = s + rng.randf_range(5.0, 8.5) if wild else s + rng.randf_range(7.5, 12.0)
			var tk := "tall_h" if rng.randf() < 0.6 else "tall_z"
			var ts := rng.randf_range(0.85, 1.25)
			_lump(hname, tk, ps + nrm * rng.randf_range(-0.25, 0.25), Vector3(ts, ts * rng.randf_range(0.9, 1.25), ts), rng, 2.0)
		# the base: weeds and bramble on both sides
		if rng.randf() < 0.7:
			var side2 := 1.0 if rng.randf() < 0.5 else -1.0
			var wk: String = ["dock", "parsley", "tussock", "bramble", "thistle"][rng.randi() % 5]
			if wild and rng.randf() < 0.5:
				wk = "bramble"
			_lump(hname, wk, ps + nrm * side2 * rng.randf_range(1.2, 1.8), Vector3.ONE * rng.randf_range(0.8, 1.35), rng, 0.8)
		s += step


func _species(rng: RandomNumberGenerator, wild: bool) -> String:
	var r := rng.randf()
	if wild:
		if r < 0.28: return "hawthorn"
		if r < 0.5: return "blackthorn"
		if r < 0.74: return "elder"
		if r < 0.86: return "hazel"
		return "bramble"
	if r < 0.45: return "hawthorn"
	if r < 0.72: return "blackthorn"
	if r < 0.86: return "hazel"
	if r < 0.94: return "elder"
	return "holly"


## One hedge lump or hedge-foot plant; dropped (and counted) when a rule forbids it.
func _lump(hname: String, kind: String, p: Vector2, sc: Vector3, rng: RandomNumberGenerator, radius: float) -> void:
	var half := maxf(sc.x, sc.z) * 0.8
	var tall := sc.y * 1.3
	var why := _rules.why(p, maxf(radius * 0.5, half * 0.9), tall, 3.6, 1.0)
	if why != "":
		_rules.note(hname + ":" + why)
		return
	if _rules.in_any_field(p):
		_rules.note(hname + ":field")
		return
	var h := terrain.height_at(p.x, p.y)
	if h < terrain.water_level_at(p.x, p.y) + 0.2:
		return
	var tint := Color(1, 1, 1).lerp(Color(rng.randf_range(0.78, 1.0), rng.randf_range(0.8, 1.0), rng.randf_range(0.7, 0.95)), 0.8)
	var lean := Vector2.ZERO
	if rng.randf() < 0.3:
		lean = Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06))
	var tpl_kind := kind
	if kind in ["hawthorn", "blackthorn", "hazel", "elder"]:
		tpl_kind = "hedge_" + kind
	var n_var := 3
	_items.append({"kind": tpl_kind, "variant": rng.randi() % n_var, "pos": Vector3(p.x, h - 0.06, p.y), "yaw": rng.randf() * TAU, "scale": sc, "tint": tint, "lean": lean, "hedge": hname, "tall": tall, "half": half})
	kept[hname] = int(kept.get(hname, 0)) + 1
	_lump_rects.append(Rect2(p.x - half * 0.7, p.y - half * 0.7, half * 1.4, half * 1.4))


# ---- crop rows, weeds, field edges --------------------------------------------------------------------

func _fields() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8128
	var fields: Array = terrain.land.fields
	for fi in 4:
		if fi >= fields.size():
			break
		var f: Dictionary = fields[fi]
		if String(f.get("kind", "")) == "plough":
			_plough(fi, f, rng)
		else:
			_pasture(fi, f, rng)
	# F: B is index 1 (pasture): handled in the loop above. Edge weeds for all four.
	for fi in 4:
		if fi < fields.size():
			_edge_weeds(fi, fields[fi], rng)


func _edge_dist(poly: PackedVector2Array, p: Vector2) -> float:
	var e := INF
	for k in poly.size():
		e = minf(e, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])))
	return e


func _tuft(kind: String, p: Vector2, sc: Vector3, rng: RandomNumberGenerator, tint: Color, radius: float, tall: float, tag: String) -> bool:
	var why := _rules.why(p, radius, tall, 3.4, 0.4)
	if why != "":
		_rules.note(tag + ":" + why)
		return false
	var h := terrain.height_at(p.x, p.y)
	var item := {"kind": kind, "variant": rng.randi() % 3, "pos": Vector3(p.x, h - 0.03, p.y), "yaw": rng.randf() * TAU, "scale": sc, "tint": tint, "lean": Vector2.ZERO}
	_items.append(item)
	return true


func _weed_kind(rng: RandomNumberGenerator, rank: bool) -> String:
	var r := rng.randf()
	if rank:
		if r < 0.36: return "tussock"
		if r < 0.58: return "thistle"
		if r < 0.78: return "dock"
		if r < 0.9: return "bramble"
		return "parsley"
	if r < 0.5: return "tussock"
	if r < 0.72: return "dock"
	if r < 0.9: return "thistle"
	return "parsley"


func _plough(fi: int, f: Dictionary, rng: RandomNumberGenerator) -> void:
	var poly: PackedVector2Array = f.poly
	var dir := Vector2.from_angle(deg_to_rad(float(f.get("dir", 0.0))))
	var across := dir.orthogonal()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in poly:
		var uv := Vector2(q.dot(dir), q.dot(across))
		lo = lo.min(uv)
		hi = hi.max(uv)
	var k0 := int(floor((lo.y - 1.125) / 4.5)) - 1
	var k1 := int(ceil((hi.y - 1.125) / 4.5)) + 1
	var offs := [-1.5, -0.5, 0.5, 1.5]
	var seed_off := float(fi) * 71.0
	for k in range(k0, k1 + 1):
		var crest := 1.125 + 4.5 * k
		for oi in offs.size():
			var c: float = crest + offs[oi]
			var u := lo.x
			while u < hi.x:
				var step := 0.55 + rng.randf() * 0.22
				var uu := u + rng.randf_range(-0.15, 0.15)
				u += step
				var p := dir * uu + across * (c + rng.randf_range(-0.1, 0.1))
				if not Geometry2D.is_point_in_polygon(p, poly):
					continue
				var e := _edge_dist(poly, p)
				if e < 2.2:
					continue
				var n1 := _noise.get_noise_2d(p.x * 0.11 + seed_off, p.y * 0.11)
				var kind := ""
				var weedy := false
				var tint := Color(1, 1, 1)
				match fi:
					0:  # A worked: rows, with a weedy strip along the south wall (z 147-153)
						weedy = p.y > 148.2 or (p.y > 147.0 and n1 > -0.1)
						if not weedy and n1 < -0.55 and rng.randf() < 0.7:
							continue  # a bare patch
					2:  # C half worked: rows near the gate, the west half fallow
						var edge_x := -64.0 + n1 * 5.0
						weedy = p.x < edge_x
					3:  # D: all weed
						weedy = true
				if weedy:
					var rank := fi != 0 or p.y > 150.0
					# the abandoned ground still shows its rows: weeds follow the crest/shoulder lines but in broken drifts
					var drift := _noise.get_noise_2d(p.x * 0.23 + seed_off + 40.0, p.y * 0.23)
					var keep_p := 0.72 if fi == 3 else 0.5
					if drift < -0.35 and fi != 3:
						continue
					if rng.randf() > keep_p + 0.3 * drift:
						continue
					var sk := _weed_kind(rng, rank)
					if fi == 3 and e < 5.0 and rng.randf() < 0.45:
						sk = "bramble"  # bramble creeping in from the walls
					var s := rng.randf_range(0.9, 1.5) if sk != "bramble" else rng.randf_range(0.7, 1.2)
					if sk == "tussock":
						s *= 1.15
					var wt := Color(1, 1, 1).lerp(Color(rng.randf_range(0.82, 1.05), rng.randf_range(0.85, 1.0), rng.randf_range(0.7, 0.95)), 0.8)
					if _tuft(sk, p, Vector3(s * rng.randf_range(0.9, 1.2), s * rng.randf_range(0.85, 1.3), s * rng.randf_range(0.9, 1.2)), rng, wt, 0.4, 1.0, "W%d" % fi):
						weed_count += 1
				else:
					if rng.randf() < 0.07:
						continue  # a missed seed
					var gold := n1 > 0.28
					var h := rng.randf_range(0.85, 1.3)
					var ct := Color(1, 1, 1).lerp(Color(rng.randf_range(0.88, 1.05), rng.randf_range(0.9, 1.05), rng.randf_range(0.8, 1.0)), 0.8)
					if _tuft("crop_gold" if gold else "crop", p, Vector3(rng.randf_range(0.95, 1.2), h, rng.randf_range(0.95, 1.2)), rng, ct, 0.4, 0.8, "C%d" % fi):
						crop_count += 1


func _pasture(fi: int, f: Dictionary, rng: RandomNumberGenerator) -> void:
	# B: no rows, no hay. Grazed tussock round the gate (13,146), going rank toward the camp along the east wall.
	var poly: PackedVector2Array = f.poly
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	var gate := Vector2(13.0, 146.0)
	var p := Vector2.ZERO
	var z := lo.y
	while z < hi.y:
		var x := lo.x
		while x < hi.x:
			p = Vector2(x + rng.randf() * 2.0, z + rng.randf() * 2.0)
			x += 2.0
			if not Geometry2D.is_point_in_polygon(p, poly):
				continue
			var e := _edge_dist(poly, p)
			var near_gate := 1.0 - smoothstep(4.0, 12.0, p.distance_to(gate))
			var east := smoothstep(26.0, 33.0, p.x)  # rank band along the east wall (x 30-36)
			var n1 := _noise.get_noise_2d(p.x * 0.17 + 900.0, p.y * 0.17)
			var dens := 0.1 + 0.4 * near_gate * smoothstep(-0.5, 0.2, n1) + 0.55 * east * smoothstep(-0.4, 0.3, n1)
			if e < 1.0:
				dens *= 0.5
			if rng.randf() > dens:
				continue
			var kind := "tussock"
			var s := rng.randf_range(0.5, 0.85)  # grazed short
			if east > 0.3:
				kind = ["thistle", "dock", "tussock", "thistle"][rng.randi() % 4]
				s = rng.randf_range(1.0, 1.55)
			elif rng.randf() < 0.18:
				kind = "dock"
				s = rng.randf_range(0.7, 1.0)
			var wt := Color(1, 1, 1).lerp(Color(rng.randf_range(0.85, 1.05), rng.randf_range(0.88, 1.02), rng.randf_range(0.75, 0.95)), 0.8)
			if _tuft(kind, p, Vector3(s, s * rng.randf_range(0.85, 1.25), s), rng, wt, 0.4, 0.9, "P"):
				weed_count += 1
		z += 2.0


## A weedy strip along every wall, inside and outside; thicker on the shady (north) side of the wall.
func _edge_weeds(fi: int, f: Dictionary, rng: RandomNumberGenerator) -> void:
	var poly: PackedVector2Array = f.poly
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var gate := int(f.get("gate", 0))
	for e in poly.size():
		var a := poly[e]
		var b := poly[(e + 1) % poly.size()]
		var len := a.distance_to(b)
		var n := (b - a).normalized().orthogonal()
		if n.dot((a + b) * 0.5 - c) < 0.0:
			n = -n  # outward
		for side in [-1, 1]:  # inside, outside
			var shady := 0.0
			# the wall's north face is the shady one: inside strip is north of a south wall (n.y > 0), outside strip north of a north wall (n.y < 0)
			var normal_z: float = n.y * (-1.0 if side == -1 else 1.0)  # direction this strip lies from the wall
			shady = 1.0 if normal_z < 0.0 else 0.0
			var dens := 0.4 + 0.5 * shady
			if fi == 3:
				dens += 0.2
			var t := rng.randf() * 1.5
			while t < len:
				# side -1: inside (against the outward normal); side 1: outside
				var p := a.lerp(b, t / len) + n * (float(side) * rng.randf_range(0.6, 1.9))
				t += rng.randf_range(0.9, 2.0)
				if rng.randf() > dens:
					continue
				if side == 1 and _near_hedge(p):
					continue
				if side == -1 and e == gate and p.distance_to(a.lerp(b, 0.5)) < 4.0:
					continue
				var n1 := _noise.get_noise_2d(p.x * 0.2 + 77.0, p.y * 0.2)
				if n1 < -0.45:
					continue  # bare stretch
				var kind: String = ["dock", "tussock", "thistle", "parsley", "tussock", "bramble"][rng.randi() % 6]
				if fi == 3 or (fi == 2 and p.x < -64.0):
					kind = _weed_kind(rng, true)
				var s := rng.randf_range(0.85, 1.4)
				var wt := Color(1, 1, 1).lerp(Color(rng.randf_range(0.8, 1.05), rng.randf_range(0.85, 1.0), rng.randf_range(0.7, 0.95)), 0.8)
				if _tuft(kind, p, Vector3(s, s * rng.randf_range(0.85, 1.3), s), rng, wt, 0.4, 0.9, "E"):
					weed_count += 1


func _near_hedge(p: Vector2) -> bool:
	for rc: Rect2 in _lump_rects:
		if rc.grow(0.5).has_point(p):
			return true
	return false


func _check() -> void:
	if not OS.is_debug_build():
		return
	var zone := get_parent() as Node3D
	for b in _items:
		if not b.has("hedge"):
			continue
		var pos: Vector3 = b.pos
		var hw: float = b.half
		var box := AABB(Vector3(pos.x - hw, pos.y, pos.z - hw), Vector3(hw * 2.0, b.tall, hw * 2.0))
		for v in KeepOut.check(zone, terrain, pos, box, false, ""):
			violations.append("%s lump @(%.1f,%.1f): %s" % [b.hedge, pos.x, pos.z, v])
	if violations.size() > 0:
		push_warning("OverhaulFields: %d keep-out problems, first: %s" % [violations.size(), violations[0]])
