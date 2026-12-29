class_name ForestFelling
extends Node3D
## The felled woodland along the last of Mill Lane and round the quarry approach (Gullet overhaul,
## area 0): cut stumps (axe, saw, old grey), felled trunks (limbed, bucked, with their crowns),
## log piles, cordwood, cut rounds, brush heaps and wood chips. The bandit mining camp has eaten this
## forest for props, scaffolds and fuel, so the stumps start sparse where the dense woods end, thicken
## along both verges of the lane, and fill the clearing round (-124, -78).
##
## Everything is drawn with MultiMesh (one per mesh variant), seeded, placed in the zone's own metres
## (x east, z south) and built a few milliseconds per frame so a zone loading as you walk never stalls.
## Collision: only felled trunks, log piles, cordwood and the biggest stumps, never within 6 m of the lane.
## Look: chunky hand-painted shapes, vertex colours over the painted bark texture, pale fresh cut faces
## with growth rings.

@export var terrain: SculptedTerrain

const SLICE_US := 6000
const BARK_TEX := "res://assets/textures_painted/bark/color.png"
const BARK_NRM := "res://assets/textures_painted/bark/normal.png"

## Where the felling is centred, and the woodcutters' work sites (kept for the architecture-artist).
const CLEAR_C := Vector2(-124.0, -78.0)
const CLEAR_R := 25.0
const SITE_A := Vector3(-131.0, -76.0, 7.0)
const SITE_B := Vector3(-106.0, -60.0, 3.5)
## Other places that stay clear: [x, z, radius] (the Quarry Shrine; the two quarry enemy spawns).
const KEEP_EXTRA := [Vector3(-118.0, -92.0, 6.5), Vector3(-116.0, -62.0, 5.0), Vector3(-152.0, -72.0, 5.0)]

static var _meshes := {}
static var _mats := {}

var _land: Object
var _off := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _t0 := 0
var _keeps: Array[Vector3] = []
var _lane := PackedVector2Array()
var _lane_len := 0.0
var _dense := PackedVector2Array()
var _occ := {}
var _xf := {}       # mesh name -> Array[Transform3D]
var _col := {}      # mesh name -> Array[Color]
var _shapes: Array = []   # [Transform3D (node local), Shape3D]
var _saw_stumps := 0
var _stacks: Array[Vector2] = []    # log piles and cordwood: where the drag marks lead
var _fresh: Array[Vector2] = []     # fresh axe stumps: where the drag marks start
var stump_count := 0
var trunk_count := 0
var band_count := 0
var drag_count := 0
var build_ms := 0.0


func _ready() -> void:
	_build.call_deferred()


func _tick() -> bool:
	if Time.get_ticks_usec() - _t0 > SLICE_US:
		await get_tree().process_frame
		_t0 = Time.get_ticks_usec()
		return is_inside_tree()
	return true


func _build() -> void:
	if terrain == null or not is_inside_tree():
		return
	if terrain.land == null:
		terrain.height_at(0, 0)
	_land = terrain.land
	if _land == null or _land.get("roads") == null:
		return
	var started := Time.get_ticks_usec()
	_t0 = started
	_off = terrain.to_local(global_position)
	_rng.seed = 20261201
	var pts: PackedVector2Array = _land.roads[1].points
	_lane = pts.slice(12)
	var dense_all: PackedVector2Array = terrain._densify(pts.slice(8), 0.5)   # the smoothed line the game really draws the lane on
	for i in range(0, dense_all.size(), 3):   # every third point (1.5 m): the distance error is under 2 cm and it is 3x cheaper
		_dense.append(dense_all[i])
	if dense_all.size() > 0:
		_dense.append(dense_all[dense_all.size() - 1])
	for i in _lane.size() - 1:
		_lane_len += _lane[i].distance_to(_lane[i + 1])
	for c: Vector3 in _land.keep_clear:
		if c.x > -190.0 and c.x < -80.0 and c.y > -125.0 and c.y < -15.0:
			_keeps.append(c)
	for c: Vector3 in KEEP_EXTRA:
		_keeps.append(c)
	_keeps.append(SITE_A)
	_keeps.append(SITE_B)
	var ok := true
	# The long pieces first (they need long free runs); the stumps then fill what is left.
	ok = await _place_big()
	if ok:
		ok = await _place_stumps()
	if ok:
		ok = await _place_band()
	if ok:
		ok = await _place_drags()
	if not ok:
		return
	await _commit()
	build_ms = (Time.get_ticks_usec() - started) / 1000.0
	print("ForestFelling: %d stumps, %d trunks, %d band pieces, %d drag marks, %.0f ms (spread over frames)" % [stump_count, trunk_count, band_count, drag_count, build_ms])


# ---- placement ------------------------------------------------------------------------------

func _lane_at(s: float) -> Array:
	var run := 0.0
	for i in _lane.size() - 1:
		var seg := _lane[i].distance_to(_lane[i + 1])
		if s <= run + seg or i == _lane.size() - 2:
			var t := clampf((s - run) / maxf(seg, 0.001), 0.0, 1.0)
			return [_lane[i].lerp(_lane[i + 1], t), (_lane[i + 1] - _lane[i]).normalized()]
		run += seg
	return [_lane[0], Vector2.DOWN]


## Distance along the lane (m) and across it (m) of a point, for shaping the felling.
func _lane_coords(p: Vector2) -> Vector2:
	var best := INF
	var best_s := 0.0
	var run := 0.0
	for i in _lane.size() - 1:
		var a := _lane[i]
		var ab := _lane[i + 1] - a
		var seg := ab.length()
		var t := clampf((p - a).dot(ab) / maxf(seg * seg, 0.0001), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			best_s = run + seg * t
		run += seg
	return Vector2(best_s, best)


func _free(p: Vector2, road_min: float, margin: float, spacing: float, slope_max: float = 0.75) -> bool:
	if absf(p.x) > 180.0 or absf(p.y) > 180.0:
		return false
	if _road_dist(p) < road_min:
		return false
	for c in _keeps:
		if Vector2(c.x, c.y).distance_to(p) < c.z + margin:
			return false
	if terrain.in_pad(p.x, p.y) > 0.05 or terrain.in_field(p.x, p.y) > 0.05:
		return false
	var h := terrain.height_at(p.x, p.y)
	if h < terrain.water_level_at(p.x, p.y) + 0.4 and terrain.river_distance(p.x, p.y) < 12.0:
		return false
	var sl := Vector2(terrain.height_at(p.x + 1.0, p.y) - h, terrain.height_at(p.x, p.y + 1.0) - h).length()
	if sl > slope_max:
		return false
	if spacing > 0.0:
		var cx := int(floorf(p.x / 1.5))
		var cz := int(floorf(p.y / 1.5))
		var rr := int(ceilf(spacing / 1.5))
		for ix in range(cx - rr, cx + rr + 1):
			for iz in range(cz - rr, cz + rr + 1):
				var l: Variant = _occ.get(Vector2i(ix, iz))
				if l != null:
					for q: Vector3 in l:
						if Vector2(q.x, q.y).distance_to(p) < maxf(spacing, q.z):
							return false
	return true


func _claim(p: Vector2, r: float) -> void:
	var k := Vector2i(int(floorf(p.x / 1.5)), int(floorf(p.y / 1.5)))
	if not _occ.has(k):
		_occ[k] = []
	_occ[k].append(Vector3(p.x, p.y, r))


func _add(kind: String, p: Vector3, yaw: float, scale: Vector3, tint: Color, pitch: float = 0.0, roll: float = 0.0) -> void:
	if not _xf.has(kind):
		_xf[kind] = []
		_col[kind] = []
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	_xf[kind].append(Transform3D(b.scaled(scale), p - _off))
	_col[kind].append(tint)


func _gy(p: Vector2) -> float:
	return terrain.height_at(p.x, p.y)


func _place_stumps() -> bool:
	var a_center := Vector2(SITE_A.x, SITE_A.y)
	# 1. Both verges of Mill Lane: sparse where the dense woods end, thicker through the thinning,
	#    thickest in the clearing, so the line of stumps leads on to the quarry.
	var s := 20.0
	while s < _lane_len - 8.0:
		if not await _tick():
			return false
		var dens: float = lerpf(0.0, 1.3, smoothstep(14.0, 34.0, s)) + 2.4 * smoothstep(30.0, 56.0, s)  # per metre, both sides
		s += 0.5
		var la := _lane_at(s)
		var pos: Vector2 = la[0]
		var tg: Vector2 = la[1]
		var nrm := Vector2(-tg.y, tg.x)
		# Dense clusters of three to six stumps by the verges: a felling party's work, readable from the lane.
		if _rng.randf() < 0.075 * smoothstep(16.0, 44.0, s):
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			var cc := pos + nrm * side * _rng.randf_range(5.7, 9.5)
			for q in _rng.randi_range(3, 6):
				var ang := _rng.randf() * TAU
				_stump_at(cc + Vector2(cos(ang), sin(ang)) * _rng.randf_range(0.5, 2.6), a_center)
		if _rng.randf() > dens * 0.5:
			continue
		var width := lerpf(3.0, 11.0, smoothstep(26.0, 66.0, s))
		var lat := 6.0 + pow(_rng.randf(), 1.5) * width
		var p := pos + nrm * lat * (1.0 if _rng.randf() < 0.5 else -1.0) + tg * _rng.randf_range(-0.6, 0.6)
		_stump_at(p, a_center)
	# 2. Where trees were taken out of the woods' thinning edge, more among the remaining trees.
	var tries := 0
	var got := 0
	while got < 90 and tries < 2500:
		tries += 1
		if tries % 40 == 0 and not await _tick():
			return false
		var p := Vector2(_rng.randf_range(-138.0, -94.0), _rng.randf_range(-76.0, -34.0))
		var lc := _lane_coords(p)
		if lc.x < 24.0 or lc.x > 70.0 or lc.y > 24.0:
			continue
		var want := smoothstep(24.0, 60.0, lc.x) * (1.0 - smoothstep(10.0, 24.0, lc.y)) * 0.8
		if _rng.randf() > want:
			continue
		if _stump_at(p, a_center):
			got += 1
	# 3. The clearing itself, thick toward the middle.
	tries = 0
	got = 0
	while got < 150 and tries < 4000:
		tries += 1
		if tries % 40 == 0 and not await _tick():
			return false
		var ang := _rng.randf() * TAU
		var rad := (CLEAR_R - 1.5) * sqrt(_rng.randf())
		var p := CLEAR_C + Vector2(cos(ang), sin(ang)) * rad
		if _stump_at(p, a_center):
			got += 1
	return true


## A random spot in the thinning band (where the woods give way to the clearing), or INF when none fits.
func _band_pick(lat_min: float, lat_max: float, d_lo: float, d_hi: float) -> Vector2:
	for i in 6:
		var la := _lane_at(_rng.randf_range(16.0, _lane_len - 6.0))
		var tg: Vector2 = la[1]
		var lat := lat_min + (lat_max - lat_min) * pow(_rng.randf(), 1.4)
		var p: Vector2 = la[0] + Vector2(-tg.y, tg.x) * lat * (1.0 if _rng.randf() < 0.5 else -1.0)
		var d := p.distance_to(CLEAR_C)
		if d < d_lo or d > d_hi or p.x < -138.0 or p.x > -82.0 or p.y < -80.0 or p.y > -20.0:
			continue
		return p
	return Vector2(INF, INF)


func _add_basis(kind: String, p: Vector3, b: Basis, tint: Color) -> void:
	if not _xf.has(kind):
		_xf[kind] = []
		_col[kind] = []
	_xf[kind].append(Transform3D(b, p - _off))
	_col[kind].append(tint)


## The thinning band: half-cleared woods with standing dead snags, ivy-strangled trunks, trees half cut
## through (an open notch with a wedge in it) or hung up in their neighbours, saplings, fallen limbs and
## leaf litter. Nothing within 5.4 m of the lane; anything tall and tilted stays well back.
func _place_band() -> bool:
	# [kind, count, lat_min, lat_max, d_lo, d_hi, spacing, variants, leaning, collide, needs trees]
	var plan := [
		["hung", 8, 10.5, 26.0, 22.0, 48.0, 5.0, 2, false, true, false],
		["ivy", 13, 9.0, 28.0, 24.0, 60.0, 4.5, 3, false, true, true],
		["snag", 14, 8.0, 28.0, 24.0, 60.0, 3.5, 3, false, true, true],
		["snag", 9, 10.5, 30.0, 24.0, 60.0, 4.5, 3, true, false, false],
		["sapling", 42, 6.9, 24.0, 22.0, 42.0, 2.2, 3, false, false, false],
		["limb", 48, 7.4, 28.0, 20.0, 62.0, 1.5, 2, false, false, false],
		["litter", 150, 6.9, 30.0, 22.0, 66.0, 1.0, 3, false, false, false],
	]
	for pl: Array in plan:
		var kind_base: String = pl[0]
		var got := 0
		var tries := 0
		var want: int = pl[1]
		while got < want and tries < want * 30:
			tries += 1
			if tries % 20 == 0 and not await _tick():
				return false
			var p := _band_pick(pl[2], pl[3], pl[4], pl[5])
			if p.x == INF:
				continue
			var lean: bool = pl[8]
			if not _free(p, 9.2 if lean else float(pl[2]), 0.3, float(pl[6]), 0.3 if kind_base == "litter" or kind_base == "limb" else 0.3):
				continue
			if pl[10] and float(_land.call("forest", p.x, p.y)) < 0.15:
				continue
			var v := _rng.randi_range(0, int(pl[7]) - 1)
			var kind := "%s_%d" % [kind_base, v]
			var g := _gy(p)
			var tint := Color.WHITE.darkened(_rng.randf_range(0.0, 0.12))
			var yaw := _rng.randf() * TAU
			var collide: bool = pl[9] and (kind_base != "hung" or v == 0)
			# Ground-lying and standing pieces need level footing, or they hang in the air or sink in.
			var hi_flat := g
			var lo_flat := g
			var rr := 1.5 if kind_base == "limb" else (0.9 if kind_base == "litter" else 0.9)
			for o: Vector2 in [Vector2(rr, 0), Vector2(-rr, 0), Vector2(0, rr), Vector2(0, -rr), Vector2(rr, rr) * 0.7, Vector2(-rr, -rr) * 0.7]:
				var gq := _gy(p + o)
				hi_flat = maxf(hi_flat, gq)
				lo_flat = minf(lo_flat, gq)
			if hi_flat - lo_flat > (0.2 if kind_base == "limb" or kind_base == "litter" else 0.3):
				continue
			match kind_base:
				"hung":
					# Facing the lane: the notch is the side you see, the tree leans the way it will fall.
					var lc := _lane_coords(p)
					var lp: Vector2 = _lane_at(lc.x)[0]
					var to := (lp - p).normalized()
					yaw = atan2(-to.y, to.x) + _rng.randf_range(-0.7, 0.7)
					_add(kind, Vector3(p.x, g - 0.02, p.y), yaw, Vector3.ONE * _rng.randf_range(0.9, 1.2), tint, 0.0, -0.09 if v == 0 else 0.0)
				"snag":
					var sc := _rng.randf_range(0.85, 1.3)
					_add(kind, Vector3(p.x, g - 0.05, p.y), yaw, Vector3(sc, _rng.randf_range(0.8, 1.25), sc), tint, 0.0, _rng.randf_range(0.2, 0.36) if lean else 0.0)
				"ivy":
					var sc := _rng.randf_range(0.9, 1.25)
					_add(kind, Vector3(p.x, g - 0.05, p.y), yaw, Vector3(sc, _rng.randf_range(0.85, 1.2), sc), Color.WHITE)
				"sapling":
					var sc := _rng.randf_range(0.8, 1.5)
					_add(kind, Vector3(p.x, g - 0.05, p.y), yaw, Vector3(sc, sc * _rng.randf_range(0.9, 1.3), sc), Color.WHITE)
				"litter":
					_add(kind, Vector3(p.x, hi_flat, p.y), yaw, Vector3.ONE * _rng.randf_range(0.85, 1.25), Color.WHITE)
				_:
					var hi := hi_flat
					_add(kind, Vector3(p.x, hi + 0.03, p.y), yaw, Vector3.ONE * _rng.randf_range(0.8, 1.1), tint)
			_claim(p, float(pl[6]))
			if collide:
				var cyl := CylinderShape3D.new()
				cyl.radius = 0.3
				cyl.height = 3.0
				_shapes.append([Transform3D(Basis.IDENTITY, Vector3(p.x, g + 1.4, p.y) - _off), cyl])
			got += 1
			band_count += 1
	return true


## Drag marks: dark scuffed strips (no collision, low) from the fresh stumps toward the timber stacks and
## the woodyard, where the felled trunks were hauled.
func _place_drags() -> bool:
	if _fresh.is_empty():
		return true
	var targets: Array[Vector2] = [Vector2(SITE_A.x, SITE_A.y), Vector2(SITE_B.x, SITE_B.y)]
	targets.append_array(_stacks)
	var near: Array[Vector2] = []
	for f: Vector2 in _fresh:
		if _lane_coords(f).y < 16.0:
			near.append(f)
	for i in 40:
		var src: Vector2 = near[_rng.randi() % near.size()] if (not near.is_empty() and _rng.randf() < 0.8) else _fresh[_rng.randi() % _fresh.size()]
		var order := targets.duplicate()
		order.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(src) < b.distance_squared_to(src))
		var tgt: Vector2 = order[mini(_rng.randi() % 2, order.size() - 1)]
		var dir := tgt - src
		var dist := dir.length()
		if dist < 6.0 or dist > 56.0:
			continue
		var fwd := dir / dist
		var perp := Vector2(-fwd.y, fwd.x)
		var ph := _rng.randf() * TAU
		var sway := _rng.randf_range(0.3, 1.1)
		var steps := int((dist - 3.0) / 1.1)
		var prev := src
		for k in range(1, steps):
			if k % 8 == 0 and not await _tick():
				return false
			var t := float(k) * 1.1 / dist
			var p := src + fwd * (1.1 * float(k) + 0.9) + perp * sway * sin(t * PI * 1.6 + ph) * sin(minf(t, 1.0) * PI)
			var d2 := p - prev
			if d2.length() < 0.2:
				continue
			prev = p
			if not _free(p, 6.3, 0.0, 0.0, 0.7):
				continue
			var hx := (_gy(p + Vector2(0.5, 0.0)) - _gy(p - Vector2(0.5, 0.0)))
			var hz := (_gy(p + Vector2(0.0, 0.5)) - _gy(p - Vector2(0.0, 0.5)))
			var n := Vector3(-hx, 1.0, -hz).normalized()
			var xa := Vector3(d2.x, 0.0, d2.y)
			xa = (xa - n * xa.dot(n)).normalized()
			var za := xa.cross(n)
			var sc := _rng.randf_range(1.1, 1.5)
			var b := Basis(xa * 1.1, n, za * sc)
			_add_basis("drag_%d" % _rng.randi_range(0, 1), Vector3(p.x, _gy(p) + 0.04, p.y) + n * 0.01, b, Color.WHITE.darkened(_rng.randf_range(0.0, 0.2)))
			drag_count += 1
	return true


func _stump_at(p: Vector2, a_center: Vector2) -> bool:
	if not _free(p, 5.9, 0.8, 1.1, 0.85):
		return false
	# Ground under the stump: reject steep footings (buried uphill, floating downhill).
	var g0 := _gy(p)
	var gmax := g0
	var gmin := g0
	for o: Vector2 in [Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
		var gq := _gy(p + o)
		gmax = maxf(gmax, gq)
		gmin = minf(gmin, gq)
	if gmax - gmin > 0.5:
		return false
	var fresh := 1.0 - smoothstep(26.0, 80.0, p.distance_to(a_center))   # the cut face is the freshest thing here: now
	var roll := _rng.randf()
	var kind := ""
	if roll > fresh * 0.92 + 0.05:
		kind = "stump_old_%d" % _rng.randi_range(0, 1)
	else:
		var r2 := _rng.randf()
		# Axes fell trees here: no saw-cut tops, except a few by the woodyard's sawpit.
		var da := p.distance_to(a_center)
		if r2 > 0.86 and _road_dist(p) > 6.9:
			kind = "stump_big_0"
		elif r2 > 0.78 and da > 7.5 and da < 16.0 and _saw_stumps < 3:
			kind = "stump_saw_0"
			_saw_stumps += 1
		elif r2 < 0.45:
			kind = "stump_axe_0"
		else:
			kind = "stump_axe_1"
	var y := gmax - 0.04 - 0.3 * clampf((gmax - gmin) / 0.5, 0.0, 1.0)   # sink the root flare on the uphill side
	# Widths and heights vary a lot (thin saplings' worth to a hearty oak's), so no two read alike from the lane.
	var sc := _rng.randf_range(0.85, 1.6)
	if _road_dist(p) < 5.05 + (1.7 if kind == "stump_big_0" else 1.05) * sc:   # its whole footprint, not just its centre, stays 5 m off the lane
		return false
	# A wide stump needs level ground under its whole root flare, or its downhill side hangs in the air.
	var hi := gmax
	var lo := gmin
	for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var gq := _gy(p + o * 0.95 * sc)
		hi = maxf(hi, gq)
		lo = minf(lo, gq)
	if hi - lo > (0.4 if kind == "stump_big_0" else 0.6):
		return false
	var tint := Color.WHITE.darkened(_rng.randf_range(0.0, 0.12))
	_add(kind, Vector3(p.x, y - 0.04, p.y), _rng.randf() * TAU, Vector3(sc, _rng.randf_range(0.8, 1.45), sc), tint)
	_claim(p, 1.1)
	stump_count += 1
	if kind.begins_with("stump_axe") or kind.begins_with("stump_saw"):
		if fresh > 0.3:
			_fresh.append(p)
	# Fresh stumps sit in their own chips and bark.
	if not kind.begins_with("stump_old") and _rng.randf() < 0.75 and fresh > 0.2 and _road_dist(p) > 6.0:
		_chips_at(p, _rng.randf_range(0.9, 1.4))
	if kind == "stump_big_0" and _road_dist(p) > 6.5:
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.7 * sc
		cyl.height = 0.7
		_shapes.append([Transform3D(Basis.IDENTITY, Vector3(p.x, y + 0.2, p.y) - _off), cyl])
	return true


func _along_ok(a: Vector2, b: Vector2, road_min: float, margin: float) -> bool:
	for t in [0.0, 0.25, 0.5, 0.75, 1.0]:
		if not _free(a.lerp(b, t), road_min, margin, 0.0, 0.9):
			return false
	return true


func _place_big() -> bool:
	# Felled trunks: limbed, bucked to length, and with the crown still on.
	var plan := [["trunk_limbed", 7, 6.5], ["trunk_crown", 6, 7.0], ["trunk_bucked", 7, 3.6]]
	for pl: Array in plan:
		var want: int = pl[1]
		var len: float = pl[2]
		var got := 0
		var tries := 0
		while got < want and tries < 220:
			tries += 1
			if tries % 20 == 0 and not await _tick():
				return false
			var p := Vector2.ZERO
			# Two thirds in the clearing, the rest along the thinning verges.
			if _rng.randf() < 0.65:
				var ang := _rng.randf() * TAU
				p = CLEAR_C + Vector2(cos(ang), sin(ang)) * (CLEAR_R - 3.0) * sqrt(_rng.randf())
			else:
				var la := _lane_at(_rng.randf_range(34.0, 76.0))
				var nrm := Vector2(-la[1].y, la[1].x)
				p = la[0] + nrm * _rng.randf_range(8.0, 20.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var yaw := _rng.randf() * TAU
			var d := Vector2(cos(yaw), -sin(yaw))  # Basis(UP, yaw) turns +X to (cos, -sin) on the ground plane
			var a := p - d * len * 0.5
			var b := p + d * len * 0.5
			var ext_b := b + d * (3.8 if pl[0] == "trunk_crown" else 0.0)   # the crown fans out past the tip
			if not _along_ok(a, ext_b, 9.0 if pl[0] == "trunk_crown" else 6.6, 1.0):
				continue
			var okc := true
			for t in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
				if not _free(a.lerp(b, t), 0.0, 0.0, 2.3):
					okc = false
					break
			if not okc:
				continue
			var ha := _gy(a)
			var hb := _gy(b)
			# The trunk is a straight line: skip pieces where the ground under it wanders more than 0.3 m
			# off that line (it would hang in the air over a dip or sink into a hump).
			var dmax := -INF
			var dmin := INF
			for t in 11:
				var tf := float(t) / 10.0
				var dd := _gy(a.lerp(b, tf)) - lerpf(ha, hb, tf)
				dmax = maxf(dmax, dd)
				dmin = minf(dmin, dd)
			if dmax - dmin > 0.3:
				continue
			var base := (ha + hb) * 0.5 + maxf(dmax, 0.0) - 0.04
			var pitch := atan2(hb - ha, len)
			var vr := _rng.randi_range(0, 1)
			var kind := "%s_%d" % [pl[0], vr]
			# Basis(UP, yaw) maps +X to (cos yaw, 0, -sin yaw); a rise toward +x is a pitch about Z.
			_add_pitched(kind, Vector3(p.x, base, p.y), yaw, pitch)
			for tt in [0.0, 0.25, 0.5, 0.75, 1.0]:
				_claim(a.lerp(b, tt), 1.5)
			var cs := CylinderShape3D.new()
			cs.radius = 0.36
			cs.height = len
			var bz := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch) * Basis(Vector3.BACK, PI * 0.5)
			_shapes.append([Transform3D(bz, Vector3(p.x, base + 0.3, p.y) - _off), cs])
			trunk_count += 1
			got += 1
			# Chips and bark where it was bucked.
			_chips_at(a, 1.0)
	# Log piles (big, stacked, chocked) and cordwood between stakes: at the edges, off the lane.
	var piles := [["logpile_0", 3, 4.2, Vector3(4.2, 1.2, 1.5)], ["logpile_1", 2, 4.2, Vector3(4.2, 1.0, 1.4)], ["cordwood_0", 4, 2.4, Vector3(1.4, 1.35, 2.6)], ["cordwood_1", 2, 2.4, Vector3(1.4, 1.35, 2.6)]]
	for pl: Array in piles:
		var got := 0
		var tries := 0
		while got < int(pl[1]) and tries < 200:
			tries += 1
			if tries % 20 == 0 and not await _tick():
				return false
			var ang := _rng.randf() * TAU
			var p := CLEAR_C + Vector2(cos(ang), sin(ang)) * (CLEAR_R - 2.0) * sqrt(_rng.randf())
			if _rng.randf() < 0.3:
				var la := _lane_at(_rng.randf_range(44.0, 70.0))
				var nrm := Vector2(-la[1].y, la[1].x)
				p = la[0] + nrm * _rng.randf_range(8.0, 13.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var yaw := _rng.randf() * TAU
			var d := Vector2(cos(yaw), -sin(yaw))
			var ext: float = pl[2]
			if not _along_ok(p - d * ext * 0.5, p + d * ext * 0.5, 6.4, 1.6):
				continue
			if not _free(p, 0.0, 1.0, 3.2):
				continue
			var h := maxf(_gy(p - d * ext * 0.4), maxf(_gy(p + d * ext * 0.4), _gy(p)))
			_add(pl[0], Vector3(p.x, h - 0.08, p.y), yaw, Vector3.ONE, Color.WHITE)
			for tt in [0.0, 0.5, 1.0]:
				_claim((p - d * ext * 0.5).lerp(p + d * ext * 0.5, tt), 1.6)
			var sz: Vector3 = pl[3]
			var bs := BoxShape3D.new()
			bs.size = sz
			_shapes.append([Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, h + sz.y * 0.5 - 0.1, p.y) - _off), bs])
			got += 1
			_stacks.append(p)
			if pl[0].begins_with("cordwood") or _rng.randf() < 0.5:
				_chips_at(Vector2(p.x + d.y * 2.0, p.y - d.x * 2.0), 1.1)
	# Cut rounds, brush heaps.
	var small := [["round_0", 22, 0.7], ["round_1", 10, 0.7], ["brush_0", 9, 1.6], ["brush_1", 8, 1.6]]
	for pl: Array in small:
		var got := 0
		var tries := 0
		while got < int(pl[1]) and tries < 220:
			tries += 1
			if tries % 25 == 0 and not await _tick():
				return false
			var ang := _rng.randf() * TAU
			var p := CLEAR_C + Vector2(cos(ang), sin(ang)) * (CLEAR_R - 1.0) * sqrt(_rng.randf())
			if _rng.randf() < 0.3:
				var la := _lane_at(_rng.randf_range(36.0, 70.0))
				var nrm := Vector2(-la[1].y, la[1].x)
				p = la[0] + nrm * _rng.randf_range(6.2 if String(pl[0]).begins_with("round") else 8.5, 15.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			if not _free(p, 5.9 if String(pl[0]).begins_with("round") else 8.3, 0.8, pl[2]):
				continue
			var y := _gy(p)
			var hi := y
			var lo := y
			for o: Vector2 in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5), Vector2(1.4, 1.4), Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4)]:
				if o.length() > 1.0 and String(pl[0]).begins_with("round"):
					continue
				var gq := _gy(p + o)
				lo = minf(lo, gq)
				hi = maxf(hi, gq)
			if hi - lo > (0.15 if String(pl[0]).begins_with("round") else 0.3):
				continue
			y = hi
			_claim(p, pl[2])
			var sc := _rng.randf_range(0.85, 1.2)
			if String(pl[0]).begins_with("round"):
				# Upright on its cut face, or lying on its side (resting on the highest ground under it).
				if _rng.randf() < 0.55:
					_add(pl[0], Vector3(p.x, y - 0.05, p.y), _rng.randf() * TAU, Vector3.ONE * sc, Color.WHITE)
				else:
					_add(pl[0], Vector3(p.x, lo + 0.15 * sc, p.y), _rng.randf() * TAU, Vector3.ONE * sc, Color.WHITE, PI * 0.5)
			else:
				_add(pl[0], Vector3(p.x, (lo + hi) * 0.5 - 0.03, p.y), _rng.randf() * TAU, Vector3.ONE * sc, Color.WHITE)
			got += 1
	return true


func _add_pitched(kind: String, p: Vector3, yaw: float, pitch: float) -> void:
	if not _xf.has(kind):
		_xf[kind] = []
		_col[kind] = []
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
	_xf[kind].append(Transform3D(b, p - _off))
	_col[kind].append(Color.WHITE.darkened(_rng.randf_range(0.0, 0.12)))


# ---- scene nodes ---------------------------------------------------------------------------

func _commit() -> void:
	for kind: String in _xf:
		if not await _tick():
			return
		var list: Array = _xf[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh(kind)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			mm.set_instance_color(i, _col[kind][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = kind.capitalize().replace(" ", "")
		mi.multimesh = mm
		var small_litter := kind.begins_with("chips") or kind.begins_with("brush") or kind.begins_with("round") \
				or kind.begins_with("litter") or kind.begins_with("drag") or kind.begins_with("limb")
		mi.visibility_range_end = 90.0 if small_litter else (130.0 if kind.begins_with("sapling") else 170.0)
		var flat := kind.begins_with("chips") or kind.begins_with("litter") or kind.begins_with("drag") or kind.begins_with("limb") or kind.begins_with("sapling")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if flat else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

		add_child(mi)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		body.name = "FellingCollision"
		add_child(body)
		for sh: Array in _shapes:
			var cs := CollisionShape3D.new()
			cs.shape = sh[1]
			cs.transform = sh[0]
			body.add_child(cs)


# ---- mesh library -------------------------------------------------------------------------------

static func mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + 4471
	var v := int(kind.get_slice("_", kind.get_slice_count("_") - 1))
	var bark := _Surf.new(true)
	var cut := _Surf.new(false)
	var leaf := _Surf.new(false)
	if kind.begins_with("stump_"):
		_stump(kind.get_slice("_", 1), v, rng, bark, cut)
	elif kind.begins_with("trunk_"):
		_trunk(kind.get_slice("_", 1), v, rng, bark, cut, leaf)
	elif kind.begins_with("logpile"):
		_logpile(v, rng, bark, cut)
	elif kind.begins_with("cordwood"):
		_cordwood(v, rng, bark, cut)
	elif kind.begins_with("round"):
		_round(v, rng, bark, cut)
	elif kind.begins_with("brush"):
		_brush(v, rng, bark, leaf)
	elif kind.begins_with("snag"):
		_snag(v, rng, bark, cut)
	elif kind.begins_with("hung"):
		_hung(v, rng, bark, cut, leaf)
	elif kind.begins_with("ivy"):
		_ivy_trunk(v, rng, bark, cut, leaf)
	elif kind.begins_with("sapling"):
		_sapling(v, rng, bark, leaf)
	elif kind.begins_with("limb"):
		_limb(v, rng, bark)
	elif kind.begins_with("litter"):
		_litter(v, rng, cut)
	elif kind.begins_with("drag"):
		_drag(v, rng, cut)
	else:
		_chips(v, rng, cut)
	var m := ArrayMesh.new()
	var flat := kind.begins_with("chips") or kind.begins_with("litter") or kind.begins_with("drag")
	var list: Array = [[bark, material("bark")], [cut, material("litter" if flat else "cut")], [leaf, material("leaf")]]
	for e: Array in list:
		var sf: _Surf = e[0]
		if sf.count > 0:
			sf.commit(m, e[1])
	_meshes[kind] = m
	return m


static func material(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true   # the colours below are authored as sRGB; read as linear they glared white
	m.roughness = 0.95
	m.metallic_specular = 0.1
	match kind:
		"bark":
			m.albedo_texture = load(BARK_TEX)
			m.normal_enabled = true
			m.normal_texture = load(BARK_NRM)
			m.normal_scale = 1.2
			m.albedo_color = Color(0.62, 0.56, 0.48)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.8, 0.8, 0.8)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		"cut":
			m.albedo_color = Color(0.88, 0.83, 0.76)   # pale against the dark bark, but still in the grey light, not glowing
		"litter":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(0.8, 0.76, 0.7)
		"leaf":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 1.0
			# Ivy and saplings between you and the camera give way like the trees' own leaves.
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			m.distance_fade_min_distance = 1.8
			m.distance_fade_max_distance = 2.3
	_mats[kind] = m
	return m


## One surface under construction: triangles with a colour each, oriented away from a reference point.
class _Surf:
	var st := SurfaceTool.new()
	var count := 0
	var smooth := false

	func _init(smooth_normals: bool) -> void:
		smooth = smooth_normals
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a: Vector3, b: Vector3, c: Vector3, ref: Vector3, col: Color, cb: Color = Color(-1, 0, 0), cc: Color = Color(-1, 0, 0)) -> void:
		if cb.r < 0.0:
			cb = col
			cc = col
		var n := (b - a).cross(c - a)
		var o := b
		var oc := cb
		var p := c
		var pc := cc
		# Godot's front faces wind clockwise from outside: emit so (b-a)x(c-a) points toward the reference.
		if n.dot((a + b + c) / 3.0 - ref) > 0.0:
			o = c
			oc = cc
			p = b
			pc = cb
		st.set_color(col)
		st.add_vertex(a)
		st.set_color(oc)
		st.add_vertex(o)
		st.set_color(pc)
		st.add_vertex(p)
		count += 1

	func commit(m: ArrayMesh, mat: Material) -> void:
		if smooth:
			st.index()
		st.generate_normals()
		st.set_material(mat)
		st.commit(m)


# Rings of points (rows of equal length) joined into a tube.
static func _tube(s: _Surf, rows: Array, cols: Array) -> void:
	for i in rows.size() - 1:
		var ra: Array = rows[i]
		var rb: Array = rows[i + 1]
		var n := ra.size()
		var ref := Vector3.ZERO
		for q: Vector3 in ra:
			ref += q
		for q: Vector3 in rb:
			ref += q
		ref /= float(n * 2)
		for k in n:
			var k2 := (k + 1) % n
			var ca: Color = cols[i]
			var cb: Color = cols[i + 1]
			s.tri(ra[k], rb[k], rb[k2], ref, ca, cb, cb)
			s.tri(ra[k], rb[k2], ra[k2], ref, ca, cb, ca)


## A flat-shaded disc (the cut face) with growth rings as colour bands. hf adds a height along w.
static func _disc(s: _Surf, c: Vector3, u: Vector3, v: Vector3, w: Vector3, rseg: PackedFloat32Array, bands: Array, hf: Callable, back: float = 0.4) -> void:
	var n := rseg.size()
	if bands.size() < 2:
		bands = [bands[0], bands[0]]
	var rings := bands.size() - 1
	var ref := c - w * back
	var grid: Array = []
	for j in rings + 1:
		var row: Array = []
		var rf := float(j) / float(rings)
		for k in n:
			var a := float(k) / float(n) * TAU
			var x := cos(a) * rseg[k] * rf
			var z := sin(a) * rseg[k] * rf
			var y := 0.0
			if hf.is_valid():
				y = hf.call(x, z, rf, k, j)
			row.append(c + u * x + v * z + w * y)
		grid.append(row)
	for k in n:
		var k2 := (k + 1) % n
		s.tri(grid[0][0], grid[1][k], grid[1][k2], ref, bands[0])
		for j in range(1, rings):
			var col: Color = bands[j]
			s.tri(grid[j][k], grid[j + 1][k], grid[j + 1][k2], ref, col)
			s.tri(grid[j][k], grid[j + 1][k2], grid[j][k2], ref, col)


## Fresh cut oak/ash: a warm yellow-tan, a little dimmer than it wants to be (sRGB), rings only a few percent apart.
const FRESH := [Color(0.80, 0.64, 0.40), Color(0.76, 0.60, 0.37), Color(0.79, 0.63, 0.39), Color(0.73, 0.57, 0.35), Color(0.78, 0.62, 0.38), Color(0.68, 0.53, 0.32)]
const AGED := [Color(0.42, 0.34, 0.25), Color(0.38, 0.31, 0.23), Color(0.41, 0.33, 0.24), Color(0.36, 0.29, 0.22), Color(0.40, 0.32, 0.24), Color(0.32, 0.26, 0.19)]
const OLD := [Color(0.18, 0.15, 0.11), Color(0.32, 0.28, 0.22), Color(0.38, 0.35, 0.29), Color(0.34, 0.31, 0.26), Color(0.38, 0.35, 0.30), Color(0.30, 0.28, 0.24)]


static func _stump(kind: String, v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf) -> void:
	var r := 0.4
	var h := 0.5
	match kind:
		"axe":
			r = 0.4 + 0.1 * v
			h = 0.6 + 0.2 * v
		"saw":
			r = 0.42
			h = 0.3
		"old":
			r = 0.42 + 0.1 * v
			h = 0.36 + 0.14 * v
		"big":
			r = 0.82
			h = 0.82
	var n := 11
	var phase := rng.randf() * TAU
	var rseg := PackedFloat32Array()
	for k in n:
		rseg.append(r * rng.randf_range(0.9, 1.0))   # never wider than the trunk below: no mushroom cap
	var jit: Array = []
	for j in 7:
		var row := PackedFloat32Array()
		for k in n:
			row.append(rng.randf_range(-1.0, 1.0))
		jit.append(row)
	var spine := r * rng.randf_range(0.1, 0.22)    # the uncut hinge of wood left at the back: a low ridge, not a peak
	var notch := r * rng.randf_range(0.45, 0.7)    # the axe bevel on the fall side
	var tilt := rng.randf_range(-0.12, 0.12)       # axe tops are never level
	# The cut-top height at (x, z) in the stump's own frame; +x is the way it fell.
	var top := func(x: float, z: float, rf: float, k: int, j: int) -> float:
		match kind:
			"saw":
				return h + 0.03 * x + 0.012 * float(jit[min(j, 6)][k])
			"old":
				return h + r * 0.1 * float(jit[min(j, 6)][k]) * rf - r * 0.1 * (1.0 - rf) * (1.0 - rf) + r * 0.14 * maxf(0.0, -x / r) * float(jit[min(j, 6)][k])
			_:
				# A distinct bevel: the fall side is chopped down in a short, steep step to a lower ledge.
				var y := h - notch * smoothstep(0.05 * r, 0.45 * r, x) + tilt * z
				y += 0.045 * r * float(jit[min(j, 6)][k]) * rf   # chopped, uneven
				if x < -0.1 * r:
					y += spine * clampf(1.0 - absf(z) / (0.7 * r), 0.0, 1.0) * (0.6 + 0.4 * float(jit[min(j, 6)][k]))
				return y
	# The sides: root flare below and at the ground, then the trunk to the top edge.
	var ys := [-0.5, -0.02, h * 0.2, h * 0.55, h]
	var amp := [0.28, 0.55, 0.2, 0.05, 0.0]
	var rows: Array = []
	var cols: Array = []
	for j in ys.size():
		var row: Array = []
		for k in n:
			var a := float(k) / float(n) * TAU
			var lobe := pow(0.5 + 0.5 * cos(a * 4.0 + phase), 2.0)
			var rad: float = rseg[k] * (1.0 + float(amp[j]) * (0.25 + lobe) + (0.04 * float(jit[j][k]) if j < ys.size() - 1 else 0.0))
			var x := cos(a) * rad
			var z := sin(a) * rad
			var y: float = ys[j]
			if j == ys.size() - 1:
				y = top.call(cos(a) * rseg[k], sin(a) * rseg[k], 1.0, k, 5)
			row.append(Vector3(x, y, z))
		rows.append(row)
		var shade := 0.4 + 0.07 * j   # dark bark below, so the pale cut top stands out from the lane
		var col := Color(shade, shade * 0.97, shade * 0.92)
		if kind == "old":
			col = Color(0.8, 0.8, 0.76).darkened(0.05 * (4 - j))
			if rng.randf() < 0.5:
				col = Color(0.62, 0.74, 0.5).darkened(0.15)  # moss
		cols.append(col)
	_tube(bark, rows, cols)
	var bands: Array = FRESH
	if kind == "old":
		bands = OLD
	elif kind == "big" and v == 9:
		bands = AGED
	# top() already returns the absolute height (h included), so the disc is centred on the ground, not at h:
	# centring it at h floated every cut face one stump-height above its stump (the white "tents").
	_disc(cut, Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3.UP, rseg, bands, top, 0.3)
	if kind == "axe" or kind == "big":
		# The fall-side notch: a pale chopped wedge face under the cut.
		pass


## A frustum along a segment, with optional pale sawn ends.
static func _frustum(bark: _Surf, cut: _Surf, a: Vector3, b: Vector3, ra: float, rb: float, n: int, col: Color, caps: int, bands: Array, rng: RandomNumberGenerator) -> void:
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.95 else Vector3.RIGHT).normalized()
	var w := ax.cross(u).normalized()
	var ph := rng.randf() * TAU
	var r0: Array = []
	var r1: Array = []
	for k in n:
		var an := float(k) / float(n) * TAU + ph
		var d := u * cos(an) + w * sin(an)
		r0.append(a + d * ra)
		r1.append(b + d * rb)
	_tube(bark, [r0, r1], [col.darkened(0.12), col])
	if caps & 1:
		_cap(cut, a, u, w, -ax, ra, n, bands, rng)
	if caps & 2:
		_cap(cut, b, u, w, ax, rb, n, bands, rng)


static func _cap(cut: _Surf, c: Vector3, u: Vector3, w: Vector3, nrm: Vector3, r: float, n: int, bands: Array, rng: RandomNumberGenerator) -> void:
	var rseg := PackedFloat32Array()
	for k in n:
		rseg.append(r)
	_disc(cut, c, u, w, nrm, rseg, bands, _chop(r, rng), 0.4)


## An axe-chopped end: a slanted, uneven facet (never a flat sawn disc). Heights are along the end's normal.
static func _chop(r: float, rng: RandomNumberGenerator) -> Callable:
	var a0 := rng.randf() * TAU
	var tilt := rng.randf_range(0.28, 0.5)
	var jit := PackedFloat32Array()
	for i in 64:
		jit.append(rng.randf_range(-1.0, 1.0))
	return func(x: float, z: float, rf: float, k: int, j: int) -> float:
		return tilt * (cos(a0) * x + sin(a0) * z) + 0.14 * r * jit[(k * 7 + j * 3) % 64] * rf


static func _blob(leaf: _Surf, c: Vector3, r: float, col: Color, rng: RandomNumberGenerator, squash: float = 0.45) -> void:
	# A flattened, lumpy cluster of leaves (an octahedron with its points pushed about).
	var pts: Array[Vector3] = []
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var q := d * r * rng.randf_range(0.8, 1.25)
		q.y *= squash
		pts.append(c + q)
	var idx := [[0, 2, 4], [4, 2, 1], [1, 2, 5], [5, 2, 0], [4, 3, 0], [1, 3, 4], [5, 3, 1], [0, 3, 5]]
	for t: Array in idx:
		var shade := rng.randf_range(0.85, 1.12)
		leaf.tri(pts[t[0]], pts[t[1]], pts[t[2]], c + Vector3.DOWN * 0.1, Color(col.r * shade, col.g * shade, col.b * shade))


static func _trunk(kind: String, v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf, leaf: _Surf) -> void:
	var length := 6.8
	var r0 := 0.38
	match kind:
		"limbed":
			length = 6.4 + 0.8 * v
			r0 = 0.34 + 0.05 * v
		"crown":
			length = 6.0 + 0.8 * v
			r0 = 0.32 + 0.04 * v
		"bucked":
			length = 3.4 + 0.5 * v
			r0 = 0.3 + 0.06 * v
	var n := 9
	var ts := [0.0, 0.05, 0.28, 0.52, 0.76, 1.0]
	var rows: Array = []
	var cols: Array = []
	var mid_r: Array = []
	var ph := rng.randf() * TAU
	for t: float in ts:
		var rad := r0 * (1.0 - 0.42 * t) * (1.0 + 0.28 * pow(maxf(0.0, 1.0 - t / 0.07), 2.0))
		var cx := (t - 0.5) * length
		var cy := rad * 0.62 + 0.04 * sin(t * 5.0 + ph)
		var cz := 0.1 * sin(t * 4.0 + ph)
		var row: Array = []
		for k in n:
			var a := float(k) / float(n) * TAU
			var q := rad * rng.randf_range(0.95, 1.06)
			row.append(Vector3(cx, cy + sin(a) * q, cz + cos(a) * q))
		rows.append(row)
		mid_r.append(rad)
		cols.append(Color(0.7 + 0.2 * t, 0.68 + 0.2 * t, 0.62 + 0.2 * t))
	_tube(bark, rows, cols)
	# The butt end: a pale sawn face with rings.
	var butt_c := Vector3(-0.5 * length, float(mid_r[0]) * 0.62, 0.0)
	var rs := PackedFloat32Array()
	for k in n:
		rs.append(float(mid_r[0]) * 1.0)
	var rows0: Array = rows[0]
	for k in n:
		rs[k] = Vector2(rows0[k].y - butt_c.y, rows0[k].z - butt_c.z).length()
	_disc(cut, butt_c, Vector3.BACK, Vector3.UP, Vector3.LEFT, rs, FRESH, _chop(r0, rng), 0.4)
	var last: Array = rows[rows.size() - 1]
	var tip_c := Vector3(0.5 * length, float(mid_r[mid_r.size() - 1]) * 0.62, 0.1 * sin(4.0 + ph))
	var rt := PackedFloat32Array()
	for k in n:
		rt.append(Vector2(last[k].y - tip_c.y, last[k].z - tip_c.z).length())
	if kind != "crown":
		_disc(cut, tip_c, Vector3.BACK, Vector3.UP, Vector3.RIGHT, rt, FRESH, _chop(r0 * 0.6, rng), 0.4)
	# Stubs where the limbs were lopped off.
	var stubs := 6 if kind != "crown" else 3
	for i in stubs:
		var t := rng.randf_range(0.1, 0.9 if kind != "crown" else 0.6)
		var xi := (t - 0.5) * length
		var rad := r0 * (1.0 - 0.42 * t)
		var an := rng.randf_range(0.3, TAU - 0.3)
		var d := Vector3(0.0, sin(an), cos(an))
		var base := Vector3(xi, rad * 0.62, 0.0) + d * rad * 0.9
		var dir := (d + Vector3(0.45, 0.0, 0.0)).normalized()
		_frustum(bark, cut, base, base + dir * rng.randf_range(0.2, 0.42), rad * 0.2, rad * 0.14, 5, Color(0.7, 0.66, 0.6), 2, [FRESH[0], FRESH[1], FRESH[3]], rng)
	if kind == "crown":
		# The crown still on: branches fanning out past the tip, each with forks and leaf clusters.
		var origin := tip_c + Vector3(-0.2, 0.0, 0.0)
		for i in 7:
			var dir := Vector3(rng.randf_range(0.55, 1.0), rng.randf_range(-0.05, 0.28), rng.randf_range(-0.8, 0.8)).normalized()
			var bl := rng.randf_range(1.7, 3.0)
			var br := rng.randf_range(0.07, 0.11)
			var p0 := origin + Vector3(0, rng.randf_range(0.0, 0.1), 0)
			var p1 := p0 + dir * bl
			_frustum(bark, cut, p0, p1, br, br * 0.35, 5, Color(0.62, 0.55, 0.46), 2, [FRESH[1]], rng)
			for f in 2:
				var fp := p0 + dir * bl * rng.randf_range(0.45, 0.75)
				var fd := (dir + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.25), rng.randf_range(-0.7, 0.7))).normalized()
				var fe := fp + fd * rng.randf_range(0.9, 1.5)
				_frustum(bark, cut, fp, fe, br * 0.5, br * 0.2, 4, Color(0.6, 0.52, 0.44), 2, [FRESH[1]], rng)
				_blob(leaf, fe + Vector3(0, 0.05, 0), rng.randf_range(0.45, 0.7), _leaf_col(rng), rng)
			_blob(leaf, p1 + Vector3(0, 0.05, 0), rng.randf_range(0.5, 0.8), _leaf_col(rng), rng)
		for i in 5:
			_blob(leaf, origin + Vector3(rng.randf_range(0.4, 2.4), 0.12, rng.randf_range(-1.1, 1.1)), rng.randf_range(0.5, 0.8), _leaf_col(rng), rng)

static func _leaf_col(rng: RandomNumberGenerator) -> Color:
	# Cut days ago: mostly wilting olive and brown, a little dark green left.
	var r := rng.randf()
	if r < 0.2:
		return Color(0.17, 0.2, 0.09)
	if r < 0.5:
		return Color(0.26, 0.24, 0.1)
	if r < 0.8:
		return Color(0.33, 0.25, 0.12)
	return Color(0.28, 0.2, 0.1)


static func _logpile(v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf) -> void:
	# Big sawn logs in a stack, lying along x, chocked at the foot by two stakes.
	var length := 4.0
	var rows := [[-0.7, 0.0], [0.0, 0.0], [0.7, 0.0], [-0.35, 0.58], [0.35, 0.58], [0.0, 1.14]]
	if v == 1:
		rows = [[-0.35, 0.0], [0.35, 0.0], [0.0, 0.58]]
	for e: Array in rows:
		var lr := rng.randf_range(0.27, 0.34)
		var xo := rng.randf_range(-0.2, 0.2)
		var l := length * rng.randf_range(0.88, 1.0)
		var a := Vector3(-l * 0.5 + xo, lr + float(e[1]), float(e[0]))
		var b := Vector3(l * 0.5 + xo, lr + float(e[1]), float(e[0]))
		_frustum(bark, cut, a, b, lr * 1.05, lr * 0.92, 8, Color(0.72, 0.68, 0.6).darkened(rng.randf_range(0.0, 0.15)), 3, FRESH.slice(0, 4), rng)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if v == 1 and sz > 0.0 and false:
				continue
			var zz: float = sz * (0.95 if v == 0 else 0.62)
			_frustum(bark, cut, Vector3(sx * 1.3, -0.15, zz), Vector3(sx * 1.3, 0.9, zz), 0.07, 0.06, 5, Color(0.6, 0.52, 0.42), 2, [FRESH[1]], rng)


static func _cordwood(v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf) -> void:
	# Split firewood in rows between four stakes: logs run along x (1.2 m), rows stack across z.
	var cols := 8 if v == 0 else 6
	var layers := 5 if v == 0 else 4
	var lr := 0.12
	var half := (cols - 1) * lr * 1.05
	for j in layers:
		for i in cols:
			var z := (i - (cols - 1) * 0.5) * lr * 2.1 + (lr if j % 2 == 1 else 0.0) - (lr * 0.5)
			var y := lr + j * lr * 1.85
			var rr := lr * rng.randf_range(0.8, 1.15)
			var a := Vector3(-0.6 + rng.randf_range(-0.04, 0.04), y, z)
			var b := Vector3(0.6 + rng.randf_range(-0.04, 0.04), y, z)
			var shade := rng.randf_range(0.65, 1.0)
			_frustum(bark, cut, a, b, rr, rr, 6, Color(shade, shade * 0.95, shade * 0.88), 3, [FRESH[0], FRESH[2], FRESH[1]] if rng.randf() < 0.7 else [AGED[0], AGED[2], AGED[1]], rng)
	var zs := half + 0.28
	for sx in [-0.72, 0.72]:
		for sz in [-zs, zs]:
			_frustum(bark, cut, Vector3(sx, -0.15, sz), Vector3(sx, lr * 1.85 * layers + 0.1, sz), 0.06, 0.05, 5, Color(0.6, 0.52, 0.42), 2, [FRESH[1]], rng)


static func _round(v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf) -> void:
	# A sawn round of trunk standing on its end (rotate it for a lying one).
	var r := 0.27 if v == 0 else 0.34
	var h := 0.5 if v == 0 else 0.62
	_frustum(bark, cut, Vector3(0, -0.04, 0), Vector3(0, h, 0), r * 1.04, r, 8, Color(0.74, 0.7, 0.62), 2, FRESH if rng.randf() < 0.7 else AGED, rng)


static func _brush(v: int, rng: RandomNumberGenerator, bark: _Surf, leaf: _Surf) -> void:
	# A heap of lopped branches and leafy tops.
	var count := 12 if v == 0 else 16
	for i in count:
		var yaw := rng.randf() * TAU
		var dir := Vector3(cos(yaw), rng.randf_range(0.0, 0.35), sin(yaw)).normalized()
		var len := rng.randf_range(1.2, 2.3)
		var p0 := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.08, 0.42), rng.randf_range(-0.3, 0.3))
		_frustum(bark, bark, p0 - dir * 0.2, p0 + dir * len, 0.05, 0.02, 4, Color(0.62, 0.52, 0.4).darkened(rng.randf_range(0.0, 0.2)), 0, [], rng)
		# Many small wilted leaf tufts, scattered irregularly along the outer two thirds of the branch.
		for k in rng.randi_range(3, 6):
			var t := rng.randf_range(0.3, 1.0)
			var side := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.02, 0.1), rng.randf_range(-0.12, 0.12))
			_blob(leaf, p0 + dir * len * t + side, rng.randf_range(0.07, 0.15), _leaf_col(rng), rng)
	for i in 8:
		_blob(leaf, Vector3(rng.randf_range(-0.6, 0.6), 0.14, rng.randf_range(-0.6, 0.6)), rng.randf_range(0.1, 0.2), _leaf_col(rng), rng)


static func _chips(v: int, rng: RandomNumberGenerator, cut: _Surf) -> void:
	# Wood chips, sawdust and torn bark scattered round a cut. v: 0 pale chips, 1 mixed, 2 bark and rot.
	# Small, dark and tightly clustered, half sunk in the leaf litter (the ground hides the lower side).
	var count := 11
	for i in count:
		var ang := rng.randf() * TAU
		var rad := 0.2 + 0.6 * pow(rng.randf(), 1.4)
		var c := Vector3(cos(ang) * rad, -0.01 + rng.randf() * 0.025, sin(ang) * rad)
		var yaw := rng.randf() * TAU
		var sz := Vector2(rng.randf_range(0.04, 0.12), rng.randf_range(0.025, 0.06))
		var ex := Vector3(cos(yaw), 0.25 * rng.randf_range(-1.0, 1.0), sin(yaw)) * sz.x
		var ez := Vector3(-sin(yaw), 0, cos(yaw)) * sz.y
		var col := Color(0.5, 0.38, 0.23)
		var roll := rng.randf()
		if v == 1 and roll < 0.45:
			col = Color(0.36, 0.26, 0.16)
		elif v == 2 and roll < 0.75:
			col = Color(0.22, 0.16, 0.11)
		elif roll < 0.3:
			col = Color(0.42, 0.31, 0.2)
		cut.tri(c - ex - ez, c + ex - ez, c + ex + ez, c + Vector3.DOWN, col)
		cut.tri(c - ex - ez, c + ex + ez, c - ex + ez, c + Vector3.DOWN, col)


# ---- the thinning band's pieces ---------------------------------------------------------------

static func _live_col(rng: RandomNumberGenerator) -> Color:
	var r := rng.randf()
	if r < 0.3:
		return Color(0.14, 0.2, 0.08)
	if r < 0.65:
		return Color(0.19, 0.26, 0.1)
	if r < 0.85:
		return Color(0.26, 0.3, 0.11)
	return Color(0.3, 0.24, 0.1)


static func _ivy_col(rng: RandomNumberGenerator) -> Color:
	var r := rng.randf()
	if r < 0.4:
		return Color(0.09, 0.17, 0.08)
	if r < 0.8:
		return Color(0.13, 0.22, 0.1)
	return Color(0.19, 0.27, 0.12)


## Tube with a colour per point (so a notch can be pale on one side only).
static func _tube2(s: _Surf, rows: Array, cols: Array) -> void:
	for i in rows.size() - 1:
		var ra: Array = rows[i]
		var rb: Array = rows[i + 1]
		var n := ra.size()
		var ref := Vector3.ZERO
		for q: Vector3 in ra:
			ref += q
		for q: Vector3 in rb:
			ref += q
		ref /= float(n * 2)
		for k in n:
			var k2 := (k + 1) % n
			var ca: Array = cols[i]
			var cb: Array = cols[i + 1]
			s.tri(ra[k], rb[k], rb[k2], ref, ca[k], cb[k], cb[k2])
			s.tri(ra[k], rb[k2], ra[k2], ref, ca[k], cb[k2], ca[k2])


## A tapered stem that wanders a little; returns [end centre, u, w, axis].
static func _stem(bark: _Surf, a: Vector3, b: Vector3, ra: float, rb: float, n: int, segs: int, c0: Color, c1: Color, rng: RandomNumberGenerator, wob: float) -> Array:
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.95 else Vector3.RIGHT).normalized()
	var w := ax.cross(u).normalized()
	var ph := rng.randf() * TAU
	var rows: Array = []
	var cols: Array = []
	var last := a
	for j in segs + 1:
		var t := float(j) / float(segs)
		var c := a.lerp(b, t) + (u * sin(t * 3.1 + ph) + w * cos(t * 2.4 + ph)) * wob * sin(t * PI)
		var rad := lerpf(ra, rb, t)
		var row: Array = []
		for k in n:
			var an := float(k) / float(n) * TAU
			row.append(c + (u * cos(an) + w * sin(an)) * rad * rng.randf_range(0.94, 1.06))
		rows.append(row)
		cols.append(c0.lerp(c1, t))
		last = c
	_tube(bark, rows, cols)
	return [last, u, w, ax]


## Buttress roots: the trunk's foot flaring into lobes that sink into the ground.
static func _flare(bark: _Surf, r: float, col: Color, rng: RandomNumberGenerator, top: float = 0.9) -> void:
	var n := 10
	var ph := rng.randf() * TAU
	var ys := [-0.45, 0.0, 0.3, top]
	var gr := [1.7, 1.45, 1.12, 1.0]
	var rows: Array = []
	var cols: Array = []
	for j in ys.size():
		var row: Array = []
		for k in n:
			var an := float(k) / float(n) * TAU
			var lobe := pow(0.5 + 0.5 * cos(an * 3.0 + ph), 2.0)
			var rad := r * (1.0 + (float(gr[j]) - 1.0) * (0.35 + 0.9 * lobe))
			row.append(Vector3(cos(an) * rad, float(ys[j]), sin(an) * rad))
		rows.append(row)
		cols.append(col.darkened(0.12 * (3 - j)))
	_tube(bark, rows, cols)


## Branch stubs and dead limbs off a stem between heights, outward and up.
static func _limbs(bark: _Surf, base: Vector3, r: float, h0: float, h1: float, count: int, len_lo: float, len_hi: float, col: Color, rng: RandomNumberGenerator, leaf: _Surf = null, leaf_col: Callable = Callable()) -> void:
	for i in count:
		var y := rng.randf_range(h0, h1)
		var an := rng.randf() * TAU
		var d := Vector3(cos(an), rng.randf_range(0.25, 0.8), sin(an)).normalized()
		var p0 := base + Vector3(0, y, 0) + Vector3(cos(an), 0, sin(an)) * r * 0.8
		var ln := rng.randf_range(len_lo, len_hi)
		var p1 := p0 + d * ln
		_frustum(bark, bark, p0, p1, r * 0.2, r * 0.07, 5, col, 0, [], rng)
		if ln > 1.0:
			var fp := p0 + d * ln * 0.6
			var fd := (d + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, 0.4), rng.randf_range(-0.6, 0.6))).normalized()
			_frustum(bark, bark, fp, fp + fd * ln * 0.5, r * 0.1, r * 0.04, 4, col, 0, [], rng)
		if leaf != null:
			_blob(leaf, p1 + Vector3(0, 0.1, 0), rng.randf_range(0.5, 0.9), leaf_col.call(rng), rng)


## A dead tree still standing: grey, barkless-ish, with a broken, splintered top and bare limbs.
static func _snag(v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf) -> void:
	var H := 5.2 + 1.4 * float(v)
	var r0 := 0.3 + 0.05 * float(v)
	var grey := Color(0.5, 0.48, 0.44)
	_flare(bark, r0, grey.darkened(0.15), rng)
	var top_r := r0 * 0.6
	var st := _stem(bark, Vector3(0, 0.9, 0), Vector3(rng.randf_range(-0.25, 0.25), H, rng.randf_range(-0.25, 0.25)), r0, top_r, 8, 5, grey.darkened(0.1), grey.lightened(0.12), rng, 0.12)
	var tc: Vector3 = st[0]
	var ax: Vector3 = st[3]
	# The broken top: a splintered stump of the crown that fell.
	_frustum(bark, cut, tc, tc + ax * rng.randf_range(0.35, 0.9) + Vector3(0.1, 0, 0), top_r, top_r * 0.3, 6, grey.lightened(0.05), 2, [OLD[2], OLD[3]], rng)
	_limbs(bark, Vector3.ZERO, r0, H * 0.35, H * 0.95, 5 + v, 0.7, 1.9, grey.darkened(0.05), rng)


## A tree half cut through (v0: an open felling notch with a wedge in it, leaning the way it will fall)
## or a felled tree hung up in its neighbours' branches (v1), butt kicked off its stump.
static func _hung(v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf, leaf: _Surf) -> void:
	var live := Color(0.46, 0.42, 0.36)
	if v == 0:
		var r := 0.36
		var H := 7.0
		var n := 10
		_flare(bark, r, live.darkened(0.15), rng, 0.9)
		var yb := 1.15
		var yt := 1.5
		var ys := [0.9, yb, yt - 0.12, yt, yt + 0.03, 3.2, 5.4, H]
		var rows: Array = []
		var cols: Array = []
		var ph := rng.randf() * 0.2
		for j in ys.size():
			var y: float = ys[j]
			var rad := r * (1.0 - 0.35 * (y - 0.9) / (H - 0.9))
			var row: Array = []
			var crow: Array = []
			for k in n:
				var an := float(k) / float(n) * TAU + ph
				var front := cos(an) > 0.3
				var px := cos(an) * rad * rng.randf_range(0.96, 1.04)
				var pz := sin(an) * rad * rng.randf_range(0.96, 1.04)
				var col := live.lightened(0.04 * float(j) / float(ys.size()))
				if front and j >= 1 and j <= 4:
					if j == 2 or j == 3:
						px = -0.12 * rad     # the notch's inner wall: the cut goes in almost to the heart
						pz *= 0.8
					col = [FRESH[1], FRESH[3], Color(0.28, 0.2, 0.13), FRESH[0]][j - 1]
				row.append(Vector3(px, y, pz))
				crow.append(col)
			rows.append(row)
			cols.append(crow)
		_tube2(bark, rows, cols)
		# The wedge driven into the back of the cut.
		_frustum(bark, cut, Vector3(0.05, yt - 0.14, 0.0), Vector3(r + 0.24, yt - 0.05, 0.03), 0.09, 0.035, 4, Color(0.85, 0.72, 0.5), 2, [FRESH[0], FRESH[1]], rng)
		_limbs(bark, Vector3.ZERO, r, 3.0, 5.6, 5, 0.9, 1.8, live, rng, leaf, _live_col)
		for i in 11:
			var an := rng.randf() * TAU
			var rr := 2.3 * sqrt(rng.randf())
			_blob(leaf, Vector3(cos(an) * rr, H + rng.randf_range(-1.6, 0.6), sin(an) * rr), rng.randf_range(0.9, 1.5), _live_col(rng), rng)
	else:
		# The stump it was cut from, and the trunk kicked up off it into the crowns beside.
		_frustum(bark, cut, Vector3(0, -0.2, 0), Vector3(0, 0.62, 0), 0.43, 0.38, 8, Color(0.4, 0.36, 0.31), 2, FRESH.slice(0, 4), rng)
		var a := Vector3(0.55, 0.78, 0.0)
		var b := Vector3(4.1, 6.5, 0.4)
		var st := _stem(bark, a, b, 0.3, 0.12, 8, 5, live.darkened(0.1), live.lightened(0.05), rng, 0.1)
		var ax: Vector3 = st[3]
		_cap(cut, a, st[1], st[2], -ax, 0.3, 8, FRESH.slice(0, 4), rng)
		for i in 5:
			var t := rng.randf_range(0.25, 0.9)
			var p0 := a.lerp(b, t)
			var d := (Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.2, 0.9), rng.randf_range(-0.8, 0.8)) + ax * 0.3).normalized()
			var ln := rng.randf_range(0.9, 1.9)
			_frustum(bark, bark, p0, p0 + d * ln, 0.07, 0.03, 4, live, 0, [], rng)
			_blob(leaf, p0 + d * ln, rng.randf_range(0.55, 0.9), _live_col(rng), rng)
		for i in 7:
			_blob(leaf, b + Vector3(rng.randf_range(-1.6, 1.0), rng.randf_range(-1.2, 0.5), rng.randf_range(-1.4, 1.4)), rng.randf_range(0.8, 1.3), _live_col(rng), rng)


## A dead trunk wrapped in ivy: dark leaf diamonds climbing it, clumps of ivy up the bare limbs.
static func _ivy_trunk(v: int, rng: RandomNumberGenerator, bark: _Surf, cut: _Surf, leaf: _Surf) -> void:
	var H := 5.6 + 0.9 * float(v)
	var r0 := 0.42 + 0.04 * float(v)
	var base := Color(0.44, 0.4, 0.34)
	_flare(bark, r0, base.darkened(0.15), rng, 0.9)
	var st := _stem(bark, Vector3(0, 0.9, 0), Vector3(rng.randf_range(-0.3, 0.3), H, rng.randf_range(-0.3, 0.3)), r0, r0 * 0.6, 8, 5, base, base.lightened(0.08), rng, 0.1)
	var tc: Vector3 = st[0]
	_frustum(bark, cut, tc, tc + Vector3(0.1, rng.randf_range(0.3, 0.7), 0), r0 * 0.6, r0 * 0.3, 6, base, 2, [OLD[2], OLD[3]], rng)
	_limbs(bark, Vector3.ZERO, r0, H * 0.5, H * 0.95, 4, 1.2, 2.4, base, rng, leaf, _ivy_col)
	for i in 70:
		var y := rng.randf_range(0.4, H * 0.9)
		var an := rng.randf() * TAU
		var rad := r0 * (1.0 - 0.4 * y / H) + 0.03
		var c := Vector3(cos(an) * rad, y, sin(an) * rad)
		var t1 := Vector3(-sin(an), 0.0, cos(an))
		var sz := rng.randf_range(0.2, 0.46)
		var col := _ivy_col(rng)
		var ref := Vector3(0, y, 0)
		leaf.tri(c - t1 * sz, c + t1 * sz, c + Vector3.UP * sz * 1.3, ref, col)
		leaf.tri(c - t1 * sz, c + t1 * sz, c - Vector3.UP * sz * 1.1, ref, col)
	for i in 6:
		var y := rng.randf_range(1.0, H * 0.85)
		var an := rng.randf() * TAU
		var rad := r0 * (1.0 - 0.4 * y / H)
		_blob(leaf, Vector3(cos(an) * (rad + 0.2), y, sin(an) * (rad + 0.2)), rng.randf_range(0.3, 0.5), _ivy_col(rng), rng)


## A round-ish leaf ball: three octahedra turned against each other (a star of 24 facets, so it does not
## read as a flat diamond the way a single blob does).
static func _ball(leaf: _Surf, c: Vector3, r: float, col: Color, rng: RandomNumberGenerator) -> void:
	var idx := [[0, 2, 4], [4, 2, 1], [1, 2, 5], [5, 2, 0], [4, 3, 0], [1, 3, 4], [5, 3, 1], [0, 3, 5]]
	for k in 3:
		var b := Basis(Vector3.UP, float(k) * PI / 6.0 + rng.randf() * 0.3) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
		var pts: Array[Vector3] = []
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			pts.append(c + b * (d * r * rng.randf_range(0.85, 1.15)))
		for t: Array in idx:
			var shade := rng.randf_range(0.8, 1.15)
			leaf.tri(pts[t[0]], pts[t[1]], pts[t[2]], c, Color(col.r * shade, col.g * shade, col.b * shade))


## A leafy mass: a few overlapping balls.
static func _clump(leaf: _Surf, c: Vector3, r: float, rng: RandomNumberGenerator, count: int = 3) -> void:
	for i in count:
		var off := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.45), rng.randf_range(-0.5, 0.5)) * r
		_ball(leaf, c + off, r * rng.randf_range(0.6, 0.85), _live_col(rng), rng)


## Small single leaves (diamonds) scattered round a point: light and airy, they read as foliage at a glance
## without the hard dark silhouette a faceted ball gives.
static func _leaves(leaf: _Surf, c: Vector3, spread: Vector3, count: int, rng: RandomNumberGenerator) -> void:
	for i in count:
		var p := c + Vector3(rng.randf_range(-1, 1) * spread.x, rng.randf_range(-1, 1) * spread.y, rng.randf_range(-1, 1) * spread.z)
		var yaw := rng.randf() * TAU
		var tilt := rng.randf_range(-0.7, 0.7)
		var e1 := Vector3(cos(yaw) * cos(tilt), sin(tilt), sin(yaw) * cos(tilt)) * rng.randf_range(0.12, 0.2)
		var e2 := e1.cross(Vector3.UP).normalized() * e1.length() * 0.6
		var col := _live_col(rng).lightened(0.1)
		leaf.tri(p - e1, p + e2, p + e1, c + Vector3.DOWN * 2.0, col)
		leaf.tri(p - e1, p + e1, p - e2, c + Vector3.DOWN * 2.0, col)


## A young tree among the tall ones: one to three thin wandering stems, each hung with small leaves.
static func _sapling(v: int, rng: RandomNumberGenerator, bark: _Surf, leaf: _Surf) -> void:
	var col := Color(0.52, 0.48, 0.4)
	for s in 1 + v:
		var H := 3.3 - 0.6 * float(v) + rng.randf_range(-0.2, 0.5)
		var base := Vector3(rng.randf_range(-0.2, 0.2), -0.1, rng.randf_range(-0.2, 0.2)) if s > 0 else Vector3(0, -0.1, 0)
		var top := Vector3(base.x + rng.randf_range(-0.4, 0.4), H, base.z + rng.randf_range(-0.4, 0.4))
		var st := _stem(bark, base, top, 0.05, 0.022, 5, 4, col.darkened(0.15), col, rng, 0.12)
		var tc: Vector3 = st[0]
		for i in 3:
			var t := rng.randf_range(0.45, 0.95)
			var p0 := base.lerp(tc, t)
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.3, 0.8), rng.randf_range(-1, 1)).normalized()
			var ln := rng.randf_range(0.5, 0.9)
			_frustum(bark, bark, p0, p0 + d * ln, 0.022, 0.008, 4, col, 0, [], rng)
			_leaves(leaf, p0 + d * ln * 0.8, Vector3(0.28, 0.22, 0.28), 14, rng)
		_leaves(leaf, tc + Vector3(0, 0.1, 0), Vector3(0.35, 0.4, 0.35), 22, rng)


## A dead limb fallen to the ground, with forks.
static func _limb(v: int, rng: RandomNumberGenerator, bark: _Surf) -> void:
	var col := Color(0.46, 0.43, 0.38).darkened(rng.randf_range(0.0, 0.2))
	var ln := 2.2 + 0.8 * float(v)
	_frustum(bark, bark, Vector3(-ln * 0.5, 0.07, 0), Vector3(ln * 0.5, 0.11, rng.randf_range(-0.2, 0.2)), 0.08, 0.03, 5, col, 0, [], rng)
	for i in 2 + v:
		var x := rng.randf_range(-0.4, 0.5) * ln
		var d := Vector3(rng.randf_range(0.3, 0.9), 0.1, rng.randf_range(-1.0, 1.0)).normalized()
		var p0 := Vector3(x, 0.09, 0)
		_frustum(bark, bark, p0, p0 + d * rng.randf_range(0.6, 1.2), 0.04, 0.015, 4, col, 0, [], rng)


## A flat mat of fallen leaves and bark flakes (reads against the pale ground as a dark, mottled patch).
static func _litter(v: int, rng: RandomNumberGenerator, cut: _Surf) -> void:
	var cols := [Color(0.3, 0.21, 0.1), Color(0.24, 0.17, 0.09), Color(0.17, 0.12, 0.07), Color(0.36, 0.26, 0.12), Color(0.2, 0.19, 0.09)]
	for i in 16 + 4 * v:
		var ang := rng.randf() * TAU
		var rad := 0.85 * sqrt(rng.randf())
		var c := Vector3(cos(ang) * rad, 0.015 + rng.randf() * 0.03, sin(ang) * rad)
		var yaw := rng.randf() * TAU
		var sz := rng.randf_range(0.14, 0.34)
		var ex := Vector3(cos(yaw), 0, sin(yaw)) * sz
		var ez := Vector3(-sin(yaw), 0, cos(yaw)) * sz * 0.6
		var col: Color = cols[rng.randi() % cols.size()]
		cut.tri(c - ex, c + ez, c + ex, c + Vector3.DOWN, col)
		cut.tri(c - ex, c + ex, c - ez, c + Vector3.DOWN, col)


## A drag mark: a 1.5 m run of gouged ground along +x. Two near-black grooves (where the butt ends bit in)
## with torn pale earth between and beside them, and pale strips of peeled bark, so it reads from the lane
## on the dark loam. Low and flat, no collision.
static func _drag(v: int, rng: RandomNumberGenerator, cut: _Surf) -> void:
	var dark := Color(0.04, 0.03, 0.02)
	var earth := Color(0.4, 0.3, 0.19)
	var strips := [[-0.34, 0.26, true], [-0.05, 0.3, false], [0.3, 0.26, true]]
	for s: Array in strips:
		var x0 := rng.randf_range(-0.85, -0.7)
		var x1 := rng.randf_range(0.7, 0.85)
		var z := float(s[0]) + rng.randf_range(-0.04, 0.04)
		var w := float(s[1]) * 0.5
		var col := dark if s[2] else earth
		var y := 0.012 if s[2] else 0.01
		cut.tri(Vector3(x0, y, z - w), Vector3(x0 + 0.1, y, z + w * 1.2), Vector3(x1, y, z + w), Vector3.DOWN, col)
		cut.tri(Vector3(x0, y, z - w), Vector3(x1, y, z + w), Vector3(x1 - 0.1, y, z - w * 1.1), Vector3.DOWN, col)
	for i in 4:
		var c := Vector3(rng.randf_range(-0.7, 0.7), 0.02, rng.randf_range(-0.55, 0.55))
		var sz := rng.randf_range(0.1, 0.24)
		cut.tri(c + Vector3(-sz, 0, -sz * 0.5), c + Vector3(sz * 0.4, 0, sz), c + Vector3(sz, 0, -sz * 0.3), Vector3.DOWN, earth.darkened(0.15))
	# Strips of peeled bark and chips, pale against the dark grooves.
	for i in 5 + v:
		var c := Vector3(rng.randf_range(-0.7, 0.7), 0.025, rng.randf_range(-0.5, 0.5))
		var yaw := rng.randf_range(-0.5, 0.5) if i % 2 == 0 else rng.randf() * TAU
		var ex := Vector3(cos(yaw), 0, sin(yaw)) * rng.randf_range(0.08, 0.2)
		var ez := Vector3(-sin(yaw), 0, cos(yaw)) * 0.04
		var col := Color(0.66, 0.54, 0.34)
		cut.tri(c - ex - ez, c + ex - ez, c + ex + ez, Vector3.DOWN, col)
		cut.tri(c - ex - ez, c + ex + ez, c - ex + ez, Vector3.DOWN, col)


## Distance (m) from the lane's smoothed centreline (what the road is drawn on); the baked road grid
## measures the raw control polyline, which can sit 1 m or more off it on the bends.
func _road_dist(p: Vector2) -> float:
	var best := terrain._distance_to_lines(terrain.roads, p)
	if p.x > -200.0 and p.x < -70.0 and p.y < -8.0 and p.y > -130.0:
		for i in _dense.size() - 1:
			var a := _dense[i]
			if absf(a.x - p.x) > 12.0 or absf(a.y - p.y) > 12.0:
				continue
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, _dense[i + 1])))
	return best


## A small cluster of chips, only where the ground is flat enough that it cannot sink or hover.
func _chips_at(p: Vector2, sc: float) -> void:
	var g := _gy(p)
	var hi := g
	var lo := g
	for o: Vector2 in [Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8), Vector2(0.6, 0.6), Vector2(-0.6, -0.6)]:
		var q := _gy(p + o * sc)
		hi = maxf(hi, q)
		lo = minf(lo, q)
	if hi - lo > 0.1 or _road_dist(p) < 6.0:
		return
	_add("chips_%d" % _rng.randi_range(0, 2), Vector3(p.x, hi + 0.0, p.y), _rng.randf() * TAU, Vector3.ONE * sc, Color.WHITE)

