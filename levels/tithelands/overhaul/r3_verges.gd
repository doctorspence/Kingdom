extends Node3D
## Tithelands overhaul round 3 (docs/tithelands_overhaul/ROUND3_PLAN.md, T4): verge and woodland-floor plants.
## Clusters (not an even scatter) of bracken, dock, nettle, foxglove, cow parsley and small wildflowers on the Tithe Road
## verges (z 50-100, 6.5-11 m from the centre line), at wall feet, in hedge gaps and under the great oak and the roadside
## trees; root flares at the great oak and a few roadside trees; brown leaf-litter patches under those trees.
## Visual only, non-colliding, skipped in headless, fixed seeds. One merged mesh per 48 m patch with the r3 atlas
## (r3_plants/, built like the round-2 atlas): about one draw call per patch. Owner this round: environment-artist (env-B).
## Tree positions are read at run time (Woods/Oaks scatter placements and the land's landmark trees), ground heights are
## sampled from the terrain at load (never hard-coded).

## Round 6 (A10): cow parsley has gone brown and foxglove to seed, bracken is just starting to brown, small spring flowers are dull.
const SEASON := {"parsley": Color(0.68, 0.62, 0.5), "foxglove": Color(0.76, 0.72, 0.62), "bracken": Color(0.84, 0.8, 0.7), "wild": Color(0.82, 0.8, 0.74)}
const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const Atlas := preload("res://levels/tithelands/overhaul/r3_plants/r3_atlas.gd")
const Shapes := preload("res://levels/tithelands/overhaul/r3_plants/r3_shapes.gd")
const R2Shapes := preload("res://levels/tithelands/overhaul/r2_plants/r2_shapes.gd")
const Rules := preload("res://levels/tithelands/overhaul/r2_plants/r2_rules.gd")

@export var terrain: ZoneTerrain

## Problems found by KeepOut.check for anything placed (read by tests).
var violations := PackedStringArray()
var plant_count := 0
var root_count := 0
var litter_count := 0
var patch_count := 0
var triangles := 0

const PATCH := 48.0
const Roadside := preload("res://levels/tithelands/overhaul/dressing_r3_roadside.gd")
## Scripts the cached result depends on (their source text goes into the cache key).
const KEY_SCRIPTS := [
	"res://game/world/forest_scatter.gd", "res://game/world/plant_kit.gd", "res://levels/tithelands/overhaul/r3_verges.gd", "res://levels/tithelands/overhaul/r3_plants/r3_shapes.gd",
	"res://levels/tithelands/overhaul/r3_plants/r3_atlas.gd", "res://levels/tithelands/overhaul/r2_plants/r2_rules.gd",
	"res://levels/tithelands/overhaul/keep_out.gd", "res://levels/tithelands/overhaul/dressing_r3_roadside.gd",
	"res://levels/tithelands/overhaul/dressing_spawn.gd", "res://levels/tithelands/overhaul/dressing_village.gd",
	"res://levels/tithelands/overhaul/dressing_camp.gd", "res://levels/tithelands/overhaul/overhaul_dressing.gd",
	"res://levels/tithelands/overhaul/r2_fields.gd", "res://levels/tithelands/tithelands_land.gd",
]

## Things other round-3 builders put near the road (x, z, radius), read from env-C's roadside dressing so they cannot drift.
var AVOID: Array = []
const GREAT_OAK := Vector2(-10.0, 103.0)
## Trunk radius guesses by tree kind when the real collider is not found (m, at scale 1).
const TRUNK := {"oak_ancient": 1.7, "oak": 0.55, "oak_dead": 0.5, "yew": 0.7, "beech": 0.5, "ash": 0.4, "birch": 0.3}

var _rules: Rules
var _key := ""
var _cached: Variant = null
var _noise := FastNoiseLite.new()
var _segs: Array = []  # wall segments [a, b]
var _walls: Array = []


func _ready() -> void:
	if terrain == null:
		return
	assert(position == Vector3.ZERO, "OverhaulVerges must sit at the zone origin")
	_solid_near_cards()
	if DisplayServer.get_name() == "headless":
		return  # only looks: keep automated checks fast
	terrain.height_at(0, 0)
	_key = BakeCache.key(KEY_SCRIPTS, [terrain._cache_key(), "verges3"]) if terrain._cache_key() != "" else ""
	_cached = BakeCache.fetch("r3_verges", _key)
	if _cached == null:
		_rules = Rules.new(get_parent() as Node3D, terrain)  # reads the round-1 props now, before they are merged
	_build.call_deferred()


## Round 5: the round-2 plant atlas (bushes, ferns, field weeds; r2_atlas.gd) dithered every card between 0.9 and
## 2.2 m, which is exactly where the gameplay camera looks at the hero's feet: big checkerboard leaf cards. It is one
## shared material, so tighten it here (this file is Tithelands-only): cards stay solid and only what is almost
## inside the lens dissolves. (The clean fix is the two numbers in r2_atlas.gd; r2_plants/ is not in veg's list.)
func _solid_near_cards() -> void:
	var m: StandardMaterial3D = (load("res://levels/tithelands/overhaul/r2_plants/r2_atlas.gd") as GDScript).call("material")
	m.distance_fade_min_distance = 0.1
	m.distance_fade_max_distance = 0.5


func _read_avoid() -> void:
	AVOID.clear()
	var radius := {"dead_tree": 2.4, "wooden_cart": 3.2, "wheel": 1.4, "sack": 1.0, "basket": 1.0, "branches": 1.7}
	for g in Roadside.groups():
		for it in g[3]:
			var nm := String(it[0]).get_file()
			var r := 1.2
			for k in radius:
				if nm.contains(k):
					r = radius[k]
			AVOID.append(Vector3(float(it[1]), float(it[2]), r))
	for d in Roadside.debris():
		AVOID.append(Vector3(float(d[2]), float(d[3]), float(d[4]) + 0.8))


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z)


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	var items: Array = []  # plants {kind, variant, pos, yaw, scale, tint, tall, half}
	var fixed: Array = []  # world-space templates {t, at(Vector3), tint, tall, half}
	var tree_count := 0
	var drops := {}
	if _cached != null:
		items = _cached.items
		fixed = _cached.fixed
		violations = _cached.violations
		root_count = _cached.roots
		litter_count = _cached.litter
		tree_count = _cached.trees
		drops = _cached.drops
	else:
		# the scatters finish their trees over a few frames: give them a moment before reading them
		for i in 8:
			await get_tree().process_frame
		_read_avoid()
		_noise.seed = 6613
		_noise.frequency = 0.05
		_collect_walls()
		var trees := _read_trees()
		tree_count = trees.size()
		var rng := RandomNumberGenerator.new()
		rng.seed = 60606
		_plan_verges(rng, items)
		_plan_walls(rng, items)
		_plan_gaps(rng, items)
		_plan_trees(rng, trees, items, fixed)
		_check(items, fixed)
		drops = _rules.drops
		# Round 5: when the tree cache is cold the trees are placed over several frames and this runs before most
		# exist (150 read instead of 1380): that result must never be saved, or the thin verges stick for good.
		if tree_count >= 300:
			BakeCache.store("r3_verges", _key, {"items": items, "fixed": fixed, "violations": violations, "roots": root_count, "litter": litter_count, "trees": tree_count, "drops": drops})
	var batches := {}
	for b in items:
		var key := Vector2i(floori(b.pos.x / PATCH), floori(b.pos.z / PATCH))
		if not batches.has(key):
			batches[key] = R2Shapes.Batch.new()
		var tpl := Shapes.template(b.kind, b.variant)
		var basis := Basis(Vector3.UP, b.yaw) * Basis.from_scale(b.scale)
		(batches[key] as R2Shapes.Batch).add(tpl, Transform3D(basis, b.pos), b.tint)
	for f in fixed:
		var key := Vector2i(floori(f.at.x / PATCH), floori(f.at.z / PATCH))
		if not batches.has(key):
			batches[key] = R2Shapes.Batch.new()
		(batches[key] as R2Shapes.Batch).add(f.t, Transform3D(), f.tint)
	var mat := Atlas.material()
	for key in batches:
		var batch: R2Shapes.Batch = batches[key]
		var mi := MeshInstance3D.new()
		mi.name = "Verges_%d_%d" % [key.x, key.y]
		mi.mesh = batch.mesh(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 80.0
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
		triangles += batch.idx.size() / 3
	patch_count = batches.size()
	plant_count = items.size()
	print("OverhaulVerges: %d plants, %d roots, %d litter patches in %d patches, %dk triangles, %d keep-out problems, %d trees read, %d ms (%s, dropped %s)" % [plant_count, root_count, litter_count, patch_count, triangles / 1000, violations.size(), tree_count, Time.get_ticks_msec() - t0, "cached" if _cached != null else "built", drops])


# ---- reading the scene ---------------------------------------------------------------------

func _collect_walls() -> void:
	_segs.clear()
	_walls.clear()
	var land: Object = terrain.land
	if land.get("walls") != null:
		for w in land.walls:
			var pts: PackedVector2Array = w.points
			_walls.append(pts)
			for i in pts.size() - 1:
				_segs.append([pts[i], pts[i + 1]])


## Trees as [pos Vector2, trunk radius, scale, kind]: the real scatter placements when readable, else the landmark trees.
func _read_trees() -> Array:
	var out: Array = []
	var seen := {}
	var zone := get_parent()
	for nn in ["Woods", "Oaks"]:
		var node := zone.get_node_or_null(nn)
		if node == null:
			continue
		if true:
			# the real trunk colliders (position and radius of every tree, also when the placements came from the disk cache)
			for c in node.find_children("*", "CollisionShape3D", true, false):
				var cs := c as CollisionShape3D
				if cs == null or not (cs.shape is CapsuleShape3D):
					continue
				var gp := cs.global_position
				var p := Vector2(gp.x, gp.z)
				var k := Vector2i(roundi(p.x), roundi(p.y))
				if seen.has(k):
					continue
				seen[k] = true
				var rr := (cs.shape as CapsuleShape3D).radius
				out.append([p, rr, clampf(rr / 0.5, 0.6, 3.0), "oak" if rr < 1.2 else "oak_ancient"])
		var list = node.get("_trees")
		if list is Array:
			for t in list:
				var p := Vector2((t[1] as Vector3).x, (t[1] as Vector3).z)
				var k := Vector2i(roundi(p.x), roundi(p.y))
				if seen.has(k):
					continue
				seen[k] = true
				var kind := String(t[0])
				out.append([p, float(TRUNK.get(kind, 0.5)) * float(t[3]), float(t[3]), kind])
	var land: Object = terrain.land
	if land.get("landmark_trees") != null:
		for lt: Array in land.landmark_trees:
			var p := Vector2(float(lt[1]), float(lt[2]))
			var k := Vector2i(roundi(p.x), roundi(p.y))
			if seen.has(k):
				continue
			seen[k] = true
			out.append([p, float(TRUNK.get(String(lt[0]), 0.5)) * float(lt[4]), float(lt[4]), String(lt[0])])
	return out


func _wall_dist(p: Vector2) -> float:
	var best := INF
	for s in _segs:
		var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		best = minf(best, q.distance_to(p))
	return best


# ---- planning -------------------------------------------------------------------------------

func _kind_pick(rng: RandomNumberGenerator, kinds: Array, cum: Array) -> String:
	var r := rng.randf()
	for i in kinds.size():
		if r < cum[i]:
			return kinds[i]
	return kinds[kinds.size() - 1]


## One cluster of plants round c: n members within radius (stretched along `along` when given).
func _cluster(rng: RandomNumberGenerator, items: Array, c: Vector2, n: int, radius: float, kinds: Array, cum: Array, along := Vector2.ZERO, size := 1.0) -> void:
	for i in n:
		var off := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * radius
		if along != Vector2.ZERO:
			off = along * off.x * 1.5 + Vector2(-along.y, along.x) * off.y * 0.6
		_try(items, rng, c + off, _kind_pick(rng, kinds, cum), size * rng.randf_range(0.7, 1.15))


func _try(items: Array, rng: RandomNumberGenerator, p: Vector2, kind: String, s: float) -> void:
	var variant := rng.randi() % 3
	var nominal := Shapes.height_of(kind)
	var rd := terrain._distance_to_lines(terrain.roads, p)
	# nothing taller than 1.2 m within about 4 m of a road edge (centre line + 3 m half width + 4 m)
	if rd < 7.5 + 3.0:
		s = minf(s, 1.15 / nominal)
		if kind == "foxglove" or kind == "parsley":
			s = minf(s, 1.0 / nominal)
	var half := 0.4 * s * maxf(0.6, nominal)
	var tall := nominal * s
	if terrain.in_pad(p.x, p.y) > 0.05 or _rules.in_any_field(p):
		return
	var h := _ground(p.x, p.y)
	if h < terrain.water_level_at(p.x, p.y) + 0.2:
		return
	var gx := _ground(p.x + 1.0, p.y) - _ground(p.x - 1.0, p.y)
	var gz := _ground(p.x, p.y + 1.0) - _ground(p.x, p.y - 1.0)
	if Vector2(gx, gz).length() * 0.5 > 0.7:
		return
	for c in (terrain.land.get("keep_clear") if terrain.land.get("keep_clear") != null else PackedVector3Array()):
		if Vector2(c.x, c.y).distance_to(p) < c.z:
			return
	for a in AVOID:
		if Vector2(a.x, a.y).distance_to(p) < a.z + half:
			return
	var lane := 3.6 if tall < 0.7 else 6.0
	var why := _rules.why(p, half, tall, lane, 0.8)
	if why != "":
		_rules.note(why)
		return
	var tint := Color(1, 1, 1).lerp(Color(rng.randf_range(0.78, 1.05), rng.randf_range(0.8, 1.05), rng.randf_range(0.7, 1.0)), 0.7)
	tint *= SEASON.get(kind, Color(1, 1, 1))  # round 6: a dark late summer (dull, never warmer or brighter)
	var sc := Vector3(s * rng.randf_range(0.85, 1.2), s * rng.randf_range(0.85, 1.15), s * rng.randf_range(0.85, 1.2))
	items.append({"kind": kind, "variant": variant, "pos": Vector3(p.x, h - 0.03, p.y), "yaw": rng.randf() * TAU, "scale": sc, "tint": tint, "tall": tall, "half": half})


## Tithe Road verges, z 50-100: clusters 6.5-11 m from the centre line, in drifts (noise gates whole stretches).
func _plan_verges(rng: RandomNumberGenerator, items: Array) -> void:
	var themes := [
		[["bracken", "foxglove", "wild", "dock"], [0.5, 0.65, 0.85, 1.0]],
		[["nettle", "dock", "nettle", "wild"], [0.4, 0.62, 0.85, 1.0]],
		[["wild", "parsley", "dock", "wild"], [0.4, 0.6, 0.75, 1.0]],
		[["bracken", "nettle", "bracken", "dock"], [0.4, 0.6, 0.85, 1.0]],
	]
	var z := 50.0
	while z < 100.0:
		for side: float in [-1.0, 1.0]:
			var zz := z + rng.randf() * 4.0
			var rd_want := rng.randf_range(6.5, 11.0)
			var cx := _road_x(zz) + side * rd_want
			var c := Vector2(cx + rng.randf_range(-0.8, 0.8), zz)
			var gate := _noise.get_noise_2d(c.x * 1.3, c.y)
			var roll := rng.randf()
			var theme: Array = themes[rng.randi() % themes.size()]
			var n := 3 + int(rng.randf() * rng.randf() * 7.0)
			var radius := rng.randf_range(1.2, 2.6)
			if roll > 0.5 + 0.5 * smoothstep(-0.25, 0.25, gate):
				continue
			_cluster(rng, items, c, n, radius, theme[0], theme[1], Vector2(0, 1), 1.0)
		z += 3.0
	# a few small flower drifts closer in (low only) and further out
	z = 52.0
	while z < 98.0:
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.3:
				var c := Vector2(_road_x(z) + side * rng.randf_range(5.0, 7.0), z + rng.randf() * 4.0)
				_cluster(rng, items, c, 4, 1.2, ["wild"], [1.0], Vector2(0, 1), 0.9)
		z += 5.0


func _road_x(z: float) -> float:
	# Tithe Road centre line (terrain.roads[0]) at z: find by walking its segments
	var pts: PackedVector2Array = terrain.roads[0]
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if (z - a.y) * (z - b.y) <= 0.0 and absf(b.y - a.y) > 0.01:
			return lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
	return 0.0


## Wall feet (x -110..85, z 30..170): nettles, dock and a little bracken against the stone, where the mower never reaches.
func _plan_walls(rng: RandomNumberGenerator, items: Array) -> void:
	var area := Rect2(-110.0, 30.0, 195.0, 140.0)
	for pts in _walls:
		var carry := 0.0
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var len := a.distance_to(b)
			if len < 0.1:
				continue
			var dir := (b - a) / len
			var nrm := Vector2(-dir.y, dir.x)
			var d := carry
			while d < len:
				var p := a + dir * d
				d += rng.randf_range(4.0, 7.0)
				if not area.has_point(p):
					continue
				var gate := _noise.get_noise_2d(p.x * 0.8 + 200.0, p.y * 0.8)
				if rng.randf() > 0.1 + 0.5 * smoothstep(-0.1, 0.35, gate):
					continue
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				var c := p + nrm * side * rng.randf_range(0.9, 1.7)
				var pick := rng.randf()
				var kinds := ["nettle", "dock", "wild"] if pick < 0.5 else (["nettle", "bracken", "dock"] if pick < 0.8 else ["dock", "wild", "parsley"])
				_cluster(rng, items, c, 3 + rng.randi() % 4, 1.1, kinds, [0.45, 0.75, 1.0], dir, 0.95)
			carry = d - len


func _plan_gaps(rng: RandomNumberGenerator, items: Array) -> void:
	var fields_node := get_parent().get_node_or_null("OverhaulFields")
	if fields_node == null or fields_node.get("hedge_gaps") == null:
		return
	for g in fields_node.hedge_gaps:
		var gp: Vector2 = g
		if gp.y < 25.0 or gp.y > 175.0 or gp.x < -112.0 or gp.x > 90.0:
			continue
		for k in 2:
			var c := gp + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 4.0)
			_cluster(rng, items, c, 4, 1.6, ["wild", "dock", "nettle", "parsley", "foxglove"], [0.35, 0.55, 0.75, 0.9, 1.0], Vector2.ZERO, 0.95)


## Root flares and litter under the great oak and 4-8 roadside / green trees; woodland-floor plants round them.
func _plan_trees(rng: RandomNumberGenerator, trees: Array, items: Array, fixed: Array) -> void:
	var chosen: Array = []
	var great: Array = []
	for t in trees:
		var p: Vector2 = t[0]
		if p.distance_to(GREAT_OAK) < 1.5:
			great = t
			continue
		if p.x < -105.0 or p.x > 85.0 or p.y < 30.0 or p.y > 165.0:
			continue
		if String(t[3]) == "oak_dead" and t[2] < 0.8:
			continue
		var rd := terrain._distance_to_lines(terrain.roads, p)
		if rd < 6.0 or rd > 30.0:
			continue
		chosen.append([rd + rng.randf() * 3.0, t])
	chosen.sort_custom(func(a, b): return a[0] < b[0])
	var picked: Array = []
	for c in chosen:
		var t: Array = c[1]
		var ok := true
		for q in picked:
			if (q[0] as Vector2).distance_to(t[0]) < 10.0:
				ok = false
				break
		if ok:
			picked.append(t)
		if picked.size() >= 7:
			break
	if great.is_empty():
		great = [GREAT_OAK, 1.7, 1.0, "oak_ancient"]
	_tree_floor(rng, great, items, fixed, true)
	for t in picked:
		_tree_floor(rng, t, items, fixed, false)


func _tree_floor(rng: RandomNumberGenerator, t: Array, items: Array, fixed: Array, great: bool) -> void:
	var p: Vector2 = t[0]
	var tr: float = maxf(float(t[1]), 0.35)
	var sc: float = t[2]
	# root flares
	var n_roots := 7 if great else 4 + rng.randi() % 3
	var a0 := rng.randf() * TAU
	for i in n_roots:
		var ang := a0 + TAU * i / n_roots + rng.randf_range(-0.25, 0.25)
		var length := (rng.randf_range(1.6, 2.8) if great else rng.randf_range(0.7, 1.3)) * (1.0 if great else sc)
		var width := (rng.randf_range(0.32, 0.5) if great else rng.randf_range(0.14, 0.22) * sc)
		var hgt := (rng.randf_range(0.7, 1.0) if great else rng.randf_range(0.32, 0.5) * sc)
		var r0 := tr * 0.78
		var endp := p + Vector2.from_angle(ang) * (r0 + length)
		var why := _rules.why(endp, 0.3, 0.5, 3.4, 0.5)
		if why != "" and why != "prop":
			_rules.note(why)
			continue
		if terrain.in_pad(endp.x, endp.y) > 0.05:
			continue
		var tpl := Shapes.root(p, ang, r0, length, width, hgt, _ground)
		fixed.append({"t": tpl, "at": Vector3(p.x, 0.0, p.y), "tint": Color(1, 1, 1), "tall": hgt, "half": width, "kind": "root", "pos": Vector3(endp.x, _ground(endp.x, endp.y), endp.y)})
		root_count += 1
	# leaf litter
	var spread := (6.5 if great else 3.0 + 2.0 * sc)
	var n_lit := 14 if great else 6
	var tries := 0
	var made := 0
	while made < n_lit and tries < n_lit * 5:
		tries += 1
		var q := p + Vector2.from_angle(rng.randf() * TAU) * (tr + 0.8 + sqrt(rng.randf()) * spread)
		var s := rng.randf_range(0.7, 1.3) * (1.3 if great else 1.0)
		var why := _rules.why(q, s * 0.6, 0.05, 3.2, 0.5)
		if why != "":
			_rules.note(why)
			continue
		if terrain.in_pad(q.x, q.y) > 0.05 or _rules.in_any_field(q):
			continue
		if _ground(q.x, q.y) < terrain.water_level_at(q.x, q.y) + 0.2:
			continue
		var blocked := false
		for a in AVOID:
			if Vector2(a.x, a.y).distance_to(q) < a.z + s * 0.6:
				blocked = true
		if blocked:
			continue
		var tpl := Shapes.litter(q, s, rng.randf() * TAU, _ground)
		var shade := rng.randf_range(0.62, 0.85)
		fixed.append({"t": tpl, "at": Vector3(q.x, 0.0, q.y), "tint": Color(shade, shade * 0.97, shade * 0.9), "tall": 0.05, "half": s * 0.6, "kind": "litter", "pos": Vector3(q.x, _ground(q.x, q.y), q.y)})
		litter_count += 1
		made += 1
	# woodland-floor plants: bracken and foxglove in drifts round the base, dock and wildflowers at the edge of the shade
	var drifts := (5 if great else 2) + rng.randi() % 2
	for i in drifts:
		var c := p + Vector2.from_angle(rng.randf() * TAU) * (tr + rng.randf_range(2.0, spread))
		var theme := rng.randf()
		if theme < 0.55:
			_cluster(rng, items, c, 4 + rng.randi() % 4, 1.8, ["bracken", "foxglove", "dock"], [0.65, 0.88, 1.0], Vector2.ZERO, 1.0)
		else:
			_cluster(rng, items, c, 3 + rng.randi() % 3, 1.5, ["wild", "dock", "parsley", "bracken"], [0.35, 0.55, 0.7, 1.0], Vector2.ZERO, 0.95)


# ---- keep-out check (debug) -------------------------------------------------------------------

func _check(items: Array, fixed: Array) -> void:
	if not OS.is_debug_build():
		return
	var zone := get_parent() as Node3D
	var all: Array = items.duplicate()
	for f in fixed:
		all.append(f)
	for b in all:
		var pos: Vector3 = b.pos
		var hw: float = b.half
		var box := AABB(Vector3(pos.x - hw, pos.y, pos.z - hw), Vector3(hw * 2.0, b.tall, hw * 2.0))
		for v in KeepOut.check(zone, terrain, pos, box, false, ""):
			violations.append("%s @(%.1f,%.1f): %s" % [String(b.get("kind", "plant")), pos.x, pos.z, v])
	if violations.size() > 0:
		push_warning("OverhaulVerges: %d keep-out problems, first: %s" % [violations.size(), violations[0]])
