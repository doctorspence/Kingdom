extends Node3D
## Tithelands overhaul round 2, owner request: "make more varying bush sizes of smaller size".
## Many small shrubs in natural clusters of mixed species (hawthorn, blackthorn, hazel, elder, gorse, holly,
## bramble) with a wide spread of sizes (knee-high shrubs, small clumps, young saplings, a few medium, very
## few big), scale/squash/turn varied per bush. They gather along road verges, wall feet, field edges and
## hedgerow gaps and leave empty ground between. Non-colliding, visual only (skipped in headless).
## One merged mesh per 48 m patch with the shared round-2 atlas (r2_plants/): about one draw call per patch.
## Fixed seeds only. Owner this round: environment-artist (docs/tithelands_overhaul/ROUND2_PLAN.md).

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const Atlas := preload("res://levels/tithelands/overhaul/r2_plants/r2_atlas.gd")
const Shapes := preload("res://levels/tithelands/overhaul/r2_plants/r2_shapes.gd")
const Rules := preload("res://levels/tithelands/overhaul/r2_plants/r2_rules.gd")

@export var terrain: ZoneTerrain

## Problems found by KeepOut.check for the placed bushes (read by tests).
var violations := PackedStringArray()
var bush_count := 0
var patch_count := 0
var triangles := 0

const AREA := Rect2(-108.0, -48.0, 192.0, 232.0)
const PATCH := 48.0
## Spots the walls node (arch) slumps or mends: no bush on top (x, z, radius).
const WALL_WORK := [
	Vector3(-6.0, 131.0, 3.0), Vector3(6.0, 151.0, 3.0), Vector3(-29.0, 152.0, 2.5), Vector3(-37.0, 142.0, 3.5),
	Vector3(22.0, 157.3, 2.5), Vector3(35.5, 150.0, 2.5), Vector3(-52.9, 122.5, 2.5), Vector3(-72.0, 116.0, 4.0),
	Vector3(-52.0, 48.0, 4.0), Vector3(-40.0, 38.0, 4.0),
]

var _rules: Rules
var _noise := FastNoiseLite.new()
var _segs: Array = []  # wall segments [a, b]


func _ready() -> void:
	if terrain == null:
		return
	assert(position == Vector3.ZERO, "OverhaulBushes must sit at the zone origin")
	if DisplayServer.get_name() == "headless":
		return  # only looks: keep automated checks fast
	terrain.height_at(0, 0)
	_rules = Rules.new(get_parent() as Node3D, terrain)  # reads the round-1 props now, before they are merged
	_build.call_deferred()


func _build() -> void:
	var t0 := Time.get_ticks_msec()
	_noise.seed = 9917
	_noise.frequency = 0.035
	_collect_walls()
	var list := _plan()
	var batches := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for b in list:
		var key := Vector2i(floori(b.pos.x / PATCH), floori(b.pos.z / PATCH))
		if not batches.has(key):
			batches[key] = Shapes.Batch.new()
		var tpl := Shapes.template(b.kind, b.variant)
		var basis := Basis(Vector3.UP, b.yaw) * Basis.from_scale(b.scale)
		if b.lean != Vector2.ZERO:
			basis = Basis(Vector3.RIGHT, b.lean.x) * Basis(Vector3.FORWARD, b.lean.y) * basis
		(batches[key] as Shapes.Batch).add(tpl, Transform3D(basis, b.pos), b.tint)
	var mat := Atlas.material()
	for key in batches:
		var batch: Shapes.Batch = batches[key]
		var mi := MeshInstance3D.new()
		mi.name = "Bushes_%d_%d" % [key.x, key.y]
		mi.mesh = batch.mesh(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 88.0
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
		triangles += batch.idx.size() / 3
	patch_count = batches.size()
	bush_count = list.size()
	_check(list)
	var thinned := _thin_old_shrubs()
	print("OverhaulBushes: old Shrubs [kept, removed, shrunk] = ", thinned)
	print("OverhaulBushes: %d bushes in %d patches, %dk triangles, %d keep-out problems, %d ms (dropped %s)" % [bush_count, patch_count, triangles / 1000, violations.size(), Time.get_ticks_msec() - t0, _rules.drops])


## The old "Shrubs" scatter (plant_scatter.gd, not ours) puts down similar, fairly large round blobs. Without
## touching that script: remove about a third of those in the overhaul area and shrink most of the rest by a varied amount (squashed
## a little too), by rewriting their MultiMesh buffers once, deterministically. Returns [kept, removed, shrunk].
func _thin_old_shrubs() -> Array:
	var node := get_parent().get_node_or_null("Shrubs")
	var kept := 0
	var removed := 0
	var shrunk := 0
	if node == null:
		return [0, 0, 0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for c in node.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := c as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		var buf: PackedFloat32Array = mmi.multimesh.buffer
		var n := buf.size() / 12
		var out := PackedFloat32Array()
		for i in n:
			var o := i * 12
			var inst := buf.slice(o, o + 12)
			var ox := inst[3]
			var oz := inst[11]
			if not AREA.has_point(Vector2(ox, oz)):
				out.append_array(inst)  # outside the overhaul area: untouched
				continue
			var r := rng.randf()
			if r < 0.34:
				removed += 1  # dropped from the buffer below
				continue
			var q := rng.randf()
			var f := rng.randf_range(0.38, 0.62) if q < 0.5 else (rng.randf_range(0.62, 0.85) if q < 0.85 else 1.0)
			var fy := f * rng.randf_range(0.8, 1.15)
			kept += 1
			if f < 1.0:
				shrunk += 1
			# scale about the base: the pivot's height above the ground shrinks with the plant
			var g := terrain.height_at(ox, oz)
			inst[7] = g + (inst[7] - g) * fy
			for k in [0, 1, 2, 8, 9, 10]:
				inst[k] *= f
			for k in [4, 5, 6]:
				inst[k] *= fy
			out.append_array(inst)
		mmi.multimesh.instance_count = out.size() / 12
		mmi.multimesh.buffer = out
	return [kept, removed, shrunk]


func _collect_walls() -> void:
	_segs.clear()
	var land: Object = terrain.land
	if land.get("walls") != null:
		for w in land.walls:
			var pts: PackedVector2Array = w.points
			for i in pts.size() - 1:
				_segs.append([pts[i], pts[i + 1]])
	if land.get("fields") != null:
		for f in land.fields:
			var pts: PackedVector2Array = f.poly
			for i in pts.size():
				_segs.append([pts[i], pts[(i + 1) % pts.size()]])


func _wall_dist(p: Vector2) -> float:
	var best := INF
	for s in _segs:
		var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		best = minf(best, q.distance_to(p))
	return best


## Where shrubs like to grow: 0..1.
func _density(p: Vector2, rd: float, dw: float) -> float:
	var verge := smoothstep(3.5, 5.2, rd) * (1.0 - smoothstep(9.0, 15.0, rd))
	var foot := smoothstep(0.8, 1.5, dw) * (1.0 - smoothstep(2.8, 5.0, dw))
	var open := 0.14
	var d := maxf(open, maxf(0.75 * verge, 0.9 * foot))
	var forest := 0.0
	if terrain.land.has_method("forest"):
		forest = float(terrain.land.call("forest", p.x, p.y))
	d *= 1.0 - 0.7 * smoothstep(0.55, 0.85, forest)
	# drifts: some stretches thick with shrubs, others bare
	var n := _noise.get_noise_2d(p.x, p.y)
	var gate := smoothstep(-0.3, 0.2, n)
	return d * gate


func _plan() -> Array:
	var land: Object = terrain.land
	var keep: PackedVector3Array = land.get("keep_clear") if land.get("keep_clear") != null else PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337
	var out: Array = []
	var gaps: Array = []
	var fields_node := get_parent().get_node_or_null("OverhaulFields")
	if fields_node and fields_node.get("hedge_gaps") != null:
		gaps = fields_node.hedge_gaps
	var cell := 5.0
	var z := AREA.position.y
	while z < AREA.end.y:
		var x := AREA.position.x
		while x < AREA.end.x:
			var c := Vector2(x + rng.randf() * cell, z + rng.randf() * cell)
			var roll := rng.randf()
			var species_roll := rng.randf()
			var n_members := 2 + int(rng.randf() * rng.randf() * 9.0)
			var radius := rng.randf_range(1.2, 3.4)
			x += cell
			if c.x > AREA.end.x or c.y > AREA.end.y:
				continue
			var rd := terrain._distance_to_lines(terrain.roads, c)
			var dw := _wall_dist(c)
			var dens := _density(c, rd, dw)
			# bushes also crowd round the mouth of a hedge gap
			for g in gaps:
				var gd: float = (g as Vector2).distance_to(c)
				if gd < 7.0:
					dens = maxf(dens, 0.55 * (1.0 - gd / 7.0) * smoothstep(-0.45, 0.0, _noise.get_noise_2d(c.x, c.y)))
			if roll > dens * 0.85:
				continue
			var near_wall := dw < 4.0
			var species := _pool(species_roll, near_wall, rd < 12.0)
			var second := _pool(rng.randf(), near_wall, rd < 12.0)
			for k in n_members:
				var ang := rng.randf() * TAU
				var rr := sqrt(rng.randf()) * radius
				# along walls and roads the cluster stretches into a loose string
				var off := Vector2.from_angle(ang) * rr
				if near_wall or rd < 12.0:
					off.x *= 1.4
				var p := c + off
				var rollk := rng.randf()
				var kind := species if rollk < 0.62 else (second if rollk < 0.9 else "sapling")
				var s := _size(rng, rr / radius)
				_try(out, rng, p, kind, s, keep, rd)
		z += cell
	# lone small shrubs out in the open
	z = AREA.position.y
	while z < AREA.end.y:
		var x := AREA.position.x
		while x < AREA.end.x:
			var p := Vector2(x + rng.randf() * 9.0, z + rng.randf() * 9.0)
			var roll := rng.randf()
			x += 9.0
			if roll < 0.35 + 0.25 * (0.5 + _noise.get_noise_2d(p.x + 500.0, p.y)):
				var sp := _pool(rng.randf(), false, false)
				_try(out, rng, p, sp if rng.randf() < 0.85 else "sapling", _size(rng, 1.0) * 0.8, keep, 99.0)
		z += 9.0
	return out


func _pool(r: float, wall: bool, road: bool) -> String:
	if wall:
		var w := ["bramble", "elder", "blackthorn", "hawthorn", "gorse", "hazel", "holly"]
		var cum := [0.3, 0.46, 0.64, 0.78, 0.86, 0.94, 1.0]
		for i in w.size():
			if r < cum[i]:
				return w[i]
	var kinds := ["hawthorn", "blackthorn", "bramble", "gorse", "elder", "hazel", "holly"]
	var cuts := [0.22, 0.42, 0.6, 0.74, 0.86, 0.94, 1.0]
	if road:
		cuts = [0.2, 0.4, 0.62, 0.72, 0.86, 0.95, 1.0]
	for i in kinds.size():
		if r < cuts[i]:
			return kinds[i]
	return "hawthorn"


## A size class: mostly small, a spread of mediums, very few big. Smaller out at the edge of a cluster.
func _size(rng: RandomNumberGenerator, edge: float) -> float:
	var r := rng.randf()
	var s := 1.0
	if r < 0.40:
		s = rng.randf_range(0.3, 0.55)
	elif r < 0.62:
		s = rng.randf_range(0.55, 0.8)
	elif r < 0.80:
		s = rng.randf_range(0.8, 1.1)
	elif r < 0.94:
		s = rng.randf_range(1.1, 1.45)
	elif r < 0.985:
		s = rng.randf_range(1.45, 1.9)
	else:
		s = rng.randf_range(1.9, 2.4)
	return s * (1.0 - 0.3 * clampf(edge, 0.0, 1.0))


func _try(out: Array, rng: RandomNumberGenerator, p: Vector2, kind: String, s: float, keep: PackedVector3Array, rd: float) -> void:
	# per-kind natural size
	var k := kind
	var mult := 1.0
	var variant := rng.randi() % 3
	match kind:
		"gorse": mult = 0.9
		"holly": mult = 0.65
		"bramble": mult = 0.85
		"hazel": mult = 1.0
		"sapling":
			k = "sapling_h" if rng.randf() < 0.6 else "sapling_z"
			mult = 1.0
	s *= mult
	if kind == "hawthorn" or kind == "blackthorn" or kind == "elder":
		mult = 1.0
	# horizontal footprint radius and height of the finished shrub
	var half_w := 0.8 * s
	var tall := 1.2 * s
	if kind == "hazel" or kind == "sapling":
		tall = 1.8 * s
	if kind == "gorse" or kind == "bramble":
		tall = 0.8 * s
	if not AREA.has_point(p):
		return
	if terrain.in_pad(p.x, p.y) > 0.05 or _rules.in_any_field(p):
		return
	var h := terrain.height_at(p.x, p.y)
	if h < terrain.water_level_at(p.x, p.y) + 0.25:
		return
	var gx := terrain.height_at(p.x + 1.0, p.y) - terrain.height_at(p.x - 1.0, p.y)
	var gz := terrain.height_at(p.x, p.y + 1.0) - terrain.height_at(p.x, p.y - 1.0)
	if Vector2(gx, gz).length() * 0.5 > 0.8:
		return
	for c in keep:
		if Vector2(c.x, c.y).distance_to(p) < c.z:
			return
	for w in WALL_WORK:
		if Vector2(w.x, w.y).distance_to(p) < w.z + half_w * 0.5:
			return
	var why := _rules.why(p, half_w, tall, 3.5, 1.4)
	if why != "":
		_rules.note(why)
		return
	var sy := s * rng.randf_range(0.72, 1.2)
	var sc := Vector3(s * rng.randf_range(0.85, 1.25), sy, s * rng.randf_range(0.85, 1.25))
	if k.begins_with("sapling"):
		sc = Vector3(s * rng.randf_range(0.8, 1.2), s * rng.randf_range(0.8, 1.35), s * rng.randf_range(0.8, 1.2))
	# muted, slightly varied colour: some yellower, some bluer, some dry
	var tint := Color(1, 1, 1).lerp(Color(rng.randf_range(0.78, 1.05), rng.randf_range(0.8, 1.05), rng.randf_range(0.7, 1.0)), 0.8)
	var lean := Vector2.ZERO
	if rng.randf() < 0.35:
		lean = Vector2(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.08, 0.08))
	out.append({"kind": k, "variant": variant, "pos": Vector3(p.x, h - 0.05 * s, p.y), "yaw": rng.randf() * TAU, "scale": sc, "tint": tint, "lean": lean, "tall": tall, "half": half_w})


func _check(list: Array) -> void:
	if not OS.is_debug_build():
		return
	var zone := get_parent() as Node3D
	for b in list:
		var pos: Vector3 = b.pos
		var hw: float = b.half
		var box := AABB(Vector3(pos.x - hw, pos.y, pos.z - hw), Vector3(hw * 2.0, b.tall, hw * 2.0))
		for v in KeepOut.check(zone, terrain, pos, box, false, ""):
			violations.append("bush @(%.1f,%.1f): %s" % [pos.x, pos.z, v])
	if violations.size() > 0:
		push_warning("OverhaulBushes: %d keep-out problems, first: %s" % [violations.size(), violations[0]])
