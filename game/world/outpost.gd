extends Node3D
## Places the White Knights Outpost in the zone from levels/tithelands/outpost_layout.gd: every
## asset (baked scenes in assets/outpost/) stands on the terrain under it. Also builds the
## village's palisade and its north gate on the road to Highcrown's war camp
## (docs/approach/approach_plan.png). Everyone sees the same layout (no randomness). Loaded
## with preload, no class_name.

const Layout := preload("res://levels/tithelands/outpost_layout.gd")
const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const WATER := preload("res://levels/common/materials/water.tres")

@export var terrain: ZoneTerrain

var placed := 0


func _ready() -> void:
	if terrain == null:
		terrain = get_node_or_null("../Terrain") as ZoneTerrain
	var cache := {}
	for g: Array in Layout.GROUPS:
		var centre := Vector2(g[0], g[1])
		var turn := deg_to_rad(float(g[2]))
		var group := Node3D.new()
		group.name = "Group%d" % get_child_count()
		add_child(group)
		for it: Array in g[3]:
			var path := "res://assets/outpost/%s.scn" % it[0]
			if not cache.has(path):
				cache[path] = load(path)
			var ps := cache[path] as PackedScene
			if ps == null:
				push_warning("Outpost: missing %s" % path)
				continue
			var local := Vector2(it[1], it[2])
			var off := Vector2(local.x * cos(turn) + local.y * sin(turn), -local.x * sin(turn) + local.y * cos(turn))
			var p := centre + off
			var n := ps.instantiate() as Node3D
			n.position = Vector3(p.x, _ground(p.x, p.y) + float(it[4]), p.y)
			n.rotation.y = turn + deg_to_rad(float(it[3]))
			group.add_child(n)
			placed += 1
	_north_gate()


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z) if terrain else 0.0


## The village's north edge (outpost_layout.gd NORTH_GATE): a palisade of sharpened stakes
## along the ridge of the village's land, turning south at both ends, and a timber gatehouse
## where the road leaves for the war camp: two towers, a fighting walk over the road, the
## gates standing open. Real castle towns closed their edge like this; the castle's own
## defences (barbican, ditch, drawbridge) are up the road, in front of its walls.
func _north_gate() -> void:
	var g: Dictionary = Layout.NORTH_GATE
	var z: float = g.z
	var half: float = g.half_opening
	var oak := K.oak()
	var raw := K.oak("weathered")
	var b := HK.MB.new(1700)
	var cols: Array = []
	# The palisade runs: along the north edge both sides of the gate, then south at the ends.
	for run: Array in [[Vector2(-g.half_width, z + g.return_depth), Vector2(-g.half_width, z)], [Vector2(-g.half_width, z), Vector2(-half - 2.0, z)],
			[Vector2(half + 2.0, z), Vector2(g.half_width, z)], [Vector2(g.half_width, z), Vector2(g.half_width, z + g.return_depth)]]:
		_palisade(b, raw, run[0], run[1], cols)
	# The gatehouse: a tower each side of the road, a covered walk across at 5.2 m.
	var y0 := _ground(0.0, z)
	for s in [-1.0, 1.0]:
		var cx: float = s * (half + 2.0)
		var gy := _ground(cx, z)
		for corner in [Vector2(-1.7, -1.7), Vector2(1.7, -1.7), Vector2(-1.7, 1.7), Vector2(1.7, 1.7)]:
			b.box(oak, Vector3(cx + corner.x, gy + 3.6, z + corner.y), Vector3(0.45, 7.6, 0.45), Basis(), 0.01)
		for lvl in [1.4, 3.0]:
			b.box(raw, Vector3(cx, gy + lvl, z), Vector3(3.9, 1.5, 3.9), Basis(), 0.02)   # plank walls, lower storey
		b.box(oak, Vector3(cx, gy + 5.2, z), Vector3(4.6, 0.3, 4.6))                     # the platform
		for side in [Vector3(0, 0, -2.2), Vector3(0, 0, 2.2), Vector3(-2.2, 0, 0), Vector3(2.2, 0, 0)]:
			var long := absf(side.z) > 0.0
			b.box(raw, Vector3(cx, gy + 5.85, z) + side, Vector3(4.6 if long else 0.2, 1.0, 0.2 if long else 4.6))   # breastwork
		# A pyramid roof of planks on four posts.
		for corner in [Vector2(-2.1, -2.1), Vector2(2.1, -2.1), Vector2(-2.1, 2.1), Vector2(2.1, 2.1)]:
			b.box(oak, Vector3(cx + corner.x, gy + 7.1, z + corner.y), Vector3(0.25, 2.6, 0.25))
		b.cyl(K.shingles(), Vector3(cx, gy + 8.3, z), Vector3(cx, gy + 10.3, z), 3.4, 0.15, 4)
		# The Order's banner hanging on the road side.
		b.box(K.banner_cloth(), Vector3(cx - s * 2.0, gy + 3.6, z + 2.3), Vector3(1.2, 2.6, 0.05))
		cols.append(["box", Vector3(cx, gy + 3.0, z), Vector3(4.0, 6.0, 4.0)])
	# The walk over the road, with its rail, and the two gates folded back open against the towers.
	b.box(oak, Vector3(0, y0 + 5.2, z), Vector3(half * 2.0 + 0.2, 0.35, 2.4))
	for side in [-1.15, 1.15]:
		b.box(raw, Vector3(0, y0 + 5.85, z + side), Vector3(half * 2.0, 1.0, 0.18))
	b.box(oak, Vector3(0, y0 + 4.7, z), Vector3(half * 2.0 + 0.6, 0.5, 0.5))   # the lintel beam
	for s in [-1.0, 1.0]:
		var hinge := Vector3(s * half, y0, z - 0.4)
		b.box(oak, hinge + Vector3(-s * 0.15, 2.1, -1.6), Vector3(0.22, 4.2, 3.2), Basis(), 0.01)
		for k in 3:
			b.box(K.iron(), hinge + Vector3(-s * 0.28, 0.8 + k * 1.4, -1.6), Vector3(0.04, 0.12, 3.0))
	cols.append(["box", Vector3(0, y0 + 5.2, z), Vector3(half * 2.0, 0.4, 2.4)])
	var node := K.asset("NorthGate", b, cols)
	add_child(node)


## A run of sharpened stakes (3.2 m, about 0.45 m apart) from a to b, standing on the ground,
## with a waist-high rail behind them and a collision box per 6 m.
func _palisade(b: HK.MB, wood: Material, a: Vector2, c: Vector2, cols: Array) -> void:
	var length := a.distance_to(c)
	var n := maxi(int(length / 0.45), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 31.0 + a.y * 17.0)
	for i in n + 1:
		var p := a.lerp(c, float(i) / n)
		var y := _ground(p.x, p.y)
		var hgt := rng.randf_range(2.9, 3.4)
		b.cyl(wood, Vector3(p.x, y - 0.4, p.y), Vector3(p.x, y + hgt - 0.5, p.y), 0.2, 0.19, 6)
		b.cyl(wood, Vector3(p.x, y + hgt - 0.5, p.y), Vector3(p.x, y + hgt, p.y), 0.19, 0.02, 6)
	var dir := (c - a).normalized()
	var back := Vector2(-dir.y, dir.x) * 0.35
	var segs := maxi(int(ceil(length / 6.0)), 1)
	for k in segs:
		var p0 := a.lerp(c, float(k) / segs)
		var p1 := a.lerp(c, float(k + 1) / segs)
		var mid := (p0 + p1) * 0.5
		var y := (_ground(p0.x, p0.y) + _ground(p1.x, p1.y)) * 0.5
		b.box(wood, Vector3(mid.x + back.x, y + 1.1, mid.y + back.y), Vector3(p0.distance_to(p1) if absf(dir.x) > 0.5 else 0.18, 0.18, p0.distance_to(p1) if absf(dir.x) <= 0.5 else 0.18))
		cols.append(["box", Vector3(mid.x, y + 1.4, mid.y), Vector3(p0.distance_to(p1) + 0.3 if absf(dir.x) > 0.5 else 0.6, 3.6, p0.distance_to(p1) + 0.3 if absf(dir.x) <= 0.5 else 0.6)])
