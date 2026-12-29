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
	_hill_rocks()
	_north_gate()


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z) if terrain else 0.0


## The boulders on the western hill (Layout.HILL_ROCKS): each lies along the slope and is pushed
## down until no part of its underside hangs in the air.
func _hill_rocks() -> void:
	for r: Array in Layout.HILL_ROCKS:
		var x: float = r[0]
		var z: float = r[1]
		var radius: float = r[2]
		var squash: Vector3 = r[4]
		var slope := Vector3(_ground(x - 1.5, z) - _ground(x + 1.5, z), 3.0, _ground(x, z - 1.5) - _ground(x, z + 1.5))
		var bas := Basis(Quaternion(Vector3.UP, slope.normalized())) * Basis(Vector3.UP, deg_to_rad(float(r[3])))
		var centre := Vector3(x, _ground(x, z), z)
		var drop := 0.0
		# Two rings out to the widest a boulder grows (Boulder stretches each rock up to 1.15x).
		for ring: float in [0.7, 1.15]:
			for i in 16:
				var a := TAU * i / 16.0
				var rim := centre + bas * (Vector3(cos(a) * squash.x * ring, -0.08, sin(a) * squash.z * ring) * radius)
				drop = maxf(drop, rim.y - _ground(rim.x, rim.z))
		var rock := Boulder.new()
		rock.radius = radius
		rock.squash = squash
		rock.scanned = true
		rock.detail = 4 if radius > 2.0 else 3
		rock.transform = Transform3D(bas, centre + Vector3.DOWN * drop)
		add_child(rock)


## The village's north edge (outpost_layout.gd NORTH_GATE): a palisade of sharpened stakes
## along the ridge of the village's land, out to the zone's side edge walls so nobody walks round it, and a timber gatehouse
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
	# The palisade runs: along the north edge both sides of the gate, out to the zone's side edge walls,
	# the east run broken where the bandits got in (Layout.BREACH).
	var bx: float = Layout.BREACH.x
	var bh: float = Layout.BREACH.half
	for run: Array in [[Vector2(-g.half_width, z), Vector2(-half - 2.0, z)], [Vector2(half + 2.0, z), Vector2(bx - bh, z)],
			[Vector2(bx + bh, z), Vector2(g.half_width, z)]]:
		_palisade(b, raw, run[0], run[1], cols)
	_breach(b, raw, Vector2(bx, z), bh)
	# The gatehouse: a tower each side of the road, a covered walk across at 5.2 m.
	var y0 := _ground(0.0, z)
	for s in [-1.0, 1.0]:
		var cx: float = s * (half + 2.0)
		var gy := _ground(cx, z)
		_gate_tower(b, Vector3(cx, gy, z), s)
		# The Order's banner hanging on the road side.
		b.push(Transform3D(Basis(), Vector3(cx - s * 1.5, gy + 4.95, z + 2.36)))
		K.banner(b, K.banner_cloth(), 1.3, 2.7, "dagged", 3 + int(s), 3.0)
		b.pop()
		cols.append(["box", Vector3(cx, gy + 3.0, z), Vector3(4.0, 6.0, 4.0)])
	# The walk over the road, and the two gates folded back open against the towers.
	_gate_walk(b, Vector3(0, y0, z), half)
	for s in [-1.0, 1.0]:
		var hinge := Vector3(s * half, y0, z - 0.4)
		# The best leaves the craftsman ever made, their faces to the road.
		K.craft(b, "door_of", [3.2, 4.2, false, false, int(s)],
				Transform3D(Basis(Vector3.UP, -s * PI * 0.5), hinge + Vector3(-s * 0.15, 2.1, -1.6)), 0.0)
	cols.append(["box", Vector3(0, y0 + 5.2, z), Vector3(half * 2.0, 0.4, 2.4)])
	var node := K.asset("NorthGate", b, cols)
	add_child(node)
	# A lantern under the walk by each tower, lit.
	for s in [-1.0, 1.0]:
		var p := Vector3(s * (half - 1.0), y0 + 4.35, z + 0.9)
		var lamp := (load("res://assets/outpost/castle_approach/CP17_iron_lantern.scn") as PackedScene).instantiate() as Node3D
		lamp.position = p
		add_child(lamp)
		K.flicker_light(self, p + Vector3(0, -0.4, 0.3), 2.2, 11.0)


## One tower of the north gate on its foot at `at` (3.9 m square, `s` -1 west of the road, 1 east): a rubble footing,
## boarded walls between corner posts with an arrow slit each way, braces under a jettied platform, a breastwork with
## gaps to shoot through, and a hipped shingle roof with a pennant. Its solid box is in _north_gate.
func _gate_tower(b: HK.MB, at: Vector3, s: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + int(s)
	var oak := K.oak()
	var raw := K.oak("weathered")
	b.box(K.rubble(), at + Vector3(0, 0.1, 0), Vector3(4.15, 1.3, 4.15))
	for cx: float in [-1.75, 1.75]:
		for cz: float in [-1.75, 1.75]:
			b.box(oak, at + Vector3(cx, 3.7, cz), Vector3(0.42, 7.4, 0.42), Basis(), 0.01)
	for side in 4:
		var r := Basis(Vector3.UP, side * PI * 0.5)
		for k in 13:   # upright boards, no two the same; the middle one is cut for the slit
			var x := (k - 6) * 0.245
			var tone: Material = oak if rng.randf() < 0.3 else raw
			var off := rng.randf_range(-0.012, 0.012)
			if k == 6:
				b.box(tone, at + r * Vector3(x, 1.55, 1.78 + off), Vector3(0.225, 1.7, 0.07), r)
				b.box(tone, at + r * Vector3(x, 4.35, 1.78 + off), Vector3(0.225, 1.5, 0.07), r)
			else:
				b.box(tone, at + r * Vector3(x, 2.9, 1.78 + off), Vector3(0.225, 4.4, 0.07), r)
		b.box(HK.iron(), at + r * Vector3(0, 3.0, 1.7), Vector3(0.3, 1.3, 0.02), r)   # dark behind the slit
		for y: float in [0.95, 2.2, 3.8]:   # rails, nailed
			b.box(oak, at + r * Vector3(0, y, 1.85), Vector3(3.5, 0.2, 0.09), r, 0.01)
			for k in 6:
				b.box(HK.iron(), at + r * Vector3((k - 2.5) * 0.6, y, 1.905), Vector3(0.05, 0.05, 0.03), r)
		for q: float in [-1.0, 1.0]:   # braces up to the overhang
			var p0 := at + r * Vector3(q * 1.75, 4.1, 1.95)
			var p1 := at + r * Vector3(q * 1.75, 5.05, 2.35)
			b.box(oak, (p0 + p1) * 0.5, Vector3(p0.distance_to(p1), 0.16, 0.16), HK.basis_x(p1 - p0))
		b.box(oak, at + r * Vector3(0, 5.12, 2.25), Vector3(4.9, 0.26, 0.26), r, 0.01)
		for k in 17:   # the breastwork, dipping twice for the bows
			var h := 0.72 if k in [4, 5, 11, 12] else 1.25
			h += rng.randf_range(-0.04, 0.04)
			b.box(oak if rng.randf() < 0.3 else raw, at + r * Vector3((k - 8) * 0.278, 5.2 + h * 0.5, 2.3), Vector3(0.262, h, 0.065), r)
		b.box(oak, at + r * Vector3(0, 5.75, 2.23), Vector3(4.6, 0.12, 0.09), r)
		b.box(oak, at + r * Vector3(0, 7.45, 1.8), Vector3(4.1, 0.24, 0.24), r, 0.01)
		# The roof: this side's slope, laid in courses, and its hip rafter.
		var courses := 9
		for c in courses:
			var t0 := float(c) / courses
			var t1 := float(c + 1) / courses
			var w0 := lerpf(2.75, 0.06, t0)
			var w1 := lerpf(2.75, 0.06, t1)
			var y0 := lerpf(7.25, 9.9, t0)
			var y1 := lerpf(7.25, 9.9, t1)
			b.quad(K.shingles(), at + r * Vector3(-w0, y0, w0 + 0.05), at + r * Vector3(w0, y0, w0 + 0.05), at + r * Vector3(w1, y1 + 0.05, w1), at + r * Vector3(-w1, y1 + 0.05, w1), r * Vector3(0, 0.7, 0.7))
		b.quad(raw, at + r * Vector3(-2.72, 7.2, 2.72), at + r * Vector3(2.72, 7.2, 2.72), at + r * Vector3(0.05, 9.8, 0.05), at + r * Vector3(-0.05, 9.8, 0.05), r * Vector3(0, -0.7, -0.7))
		var h0 := at + r * Vector3(2.8, 7.22, 2.8)
		var h1 := at + Vector3(0, 10.0, 0)
		b.box(oak, (h0 + h1) * 0.5, Vector3(h0.distance_to(h1), 0.13, 0.13), HK.basis_x(h1 - h0))
		b.box(oak, at + r * Vector3(0, 7.2, 2.76), Vector3(5.56, 0.15, 0.08), r)
	for k in 17:
		b.box(raw, at + Vector3((k - 8) * 0.278, 5.22, 0), Vector3(0.262, 0.08, 4.5))   # the deck
	b.cyl(oak, at + Vector3(0, 9.8, 0), at + Vector3(0, 11.6, 0), 0.05, 0.035, 6)
	b.push(Transform3D(Basis(), at + Vector3(0, 11.5, 0)))
	K.pennant(b, K.pennant_cloth(), 1.3, 0.55, 5 + int(s))
	b.pop()


## The covered walk over the road between the towers (its floor 5.2 m up): great beams on braces, joists, planks, a
## boarded breastwork either side, the Order's shields hung on the south face, a low shingle roof on posts.
func _gate_walk(b: HK.MB, at: Vector3, half: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 977
	var oak := K.oak()
	var raw := K.oak("weathered")
	var w := half * 2.0
	for q: float in [-1.0, 1.0]:
		b.box(oak, at + Vector3(0, 4.8, q * 1.0), Vector3(w + 0.8, 0.42, 0.36), Basis(), 0.01)
		for s: float in [-1.0, 1.0]:   # knees against the towers
			var p0 := at + Vector3(s * half, 3.4, q * 1.0)
			var p1 := at + Vector3(s * (half - 1.5), 4.65, q * 1.0)
			b.box(oak, (p0 + p1) * 0.5, Vector3(p0.distance_to(p1), 0.24, 0.24), HK.basis_x(p1 - p0))
		var n := int(w / 0.27)
		for k in n:
			var h := 0.8 if k % 9 in [4, 5] else 1.2
			h += rng.randf_range(-0.04, 0.04)
			b.box(oak if rng.randf() < 0.3 else raw, at + Vector3((k - (n - 1) * 0.5) * 0.27, 5.1 + h * 0.5, q * 1.24), Vector3(0.255, h, 0.06))
		b.box(oak, at + Vector3(0, 5.6, q * 1.18), Vector3(w, 0.13, 0.08))
		b.box(oak, at + Vector3(0, 7.35, q * 1.1), Vector3(w + 0.4, 0.2, 0.18))
		for k in 5:
			b.box(oak, at + Vector3((k - 2) * w * 0.23, 6.3, q * 1.12), Vector3(0.17, 2.2, 0.17))
		for c in 5:   # the roof's courses
			var t0 := float(c) / 5.0
			var t1 := float(c + 1) / 5.0
			b.quad(K.shingles(), at + Vector3(-half, lerpf(7.3, 8.3, t0), q * lerpf(1.6, 0.0, t0) + q * 0.04), at + Vector3(half, lerpf(7.3, 8.3, t0), q * lerpf(1.6, 0.0, t0) + q * 0.04),
				at + Vector3(half, lerpf(7.3, 8.3, t1) + 0.05, q * lerpf(1.6, 0.0, t1)), at + Vector3(-half, lerpf(7.3, 8.3, t1) + 0.05, q * lerpf(1.6, 0.0, t1)), Vector3(0, 0.8, q * 0.6))
		b.quad(raw, at + Vector3(-half, 7.26, q * 1.58), at + Vector3(half, 7.26, q * 1.58), at + Vector3(half, 8.24, 0), at + Vector3(-half, 8.24, 0), Vector3(0, -0.8, -q * 0.6))
	b.box(oak, at + Vector3(0, 8.36, 0), Vector3(w, 0.14, 0.2))
	for k in 12:
		b.box(oak, at + Vector3((k - 5.5) * w / 12.0, 5.06, 0), Vector3(0.16, 0.16, 2.3))
	for k in 8:
		b.box(raw, at + Vector3(0, 5.18, (k - 3.5) * 0.29), Vector3(w, 0.07, 0.275))
	for x: float in [-2.4, 0.0, 2.4]:
		b.push(Transform3D(Basis(), at + Vector3(x, 5.62, 1.34)))
		K.heater(b, 0.62, 0.78)
		b.pop()


## The bandits' way in (Layout.BREACH): the stakes in the gap snapped off near the ground, three
## pulled ones lying where they were dragged, one leaning back against the fence, the rail on the
## east side pried loose and hanging, a pry bar left behind. Nothing here collides: the gap is open.
func _breach(b: HK.MB, wood: Material, c: Vector2, half: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7272
	# Snapped stumps along the line, each with a slanted, splintered top.
	var x := c.x - half + 0.35
	while x < c.x + half - 0.2:
		var y := _ground(x, c.y)
		var h := rng.randf_range(0.18, 0.55)
		b.cyl(wood, Vector3(x, y - 0.3, c.y), Vector3(x, y + h, c.y), 0.2, 0.19, 6)
		b.cyl(wood, Vector3(x, y + h, c.y), Vector3(x + rng.randf_range(-0.06, 0.06), y + h + rng.randf_range(0.12, 0.25), c.y + 0.05), 0.17, 0.03, 5)
		x += rng.randf_range(0.42, 0.55)
	# Pulled stakes lying inside the fence, points toward the village, where they were dragged.
	for s: Array in [[Vector2(-1.6, 1.4), Vector2(-0.4, 4.2)], [Vector2(-0.6, 1.8), Vector2(1.4, 4.6)], [Vector2(1.9, 1.2), Vector2(3.4, 3.6)]]:
		var p0 := c + (s[0] as Vector2)
		var p1 := c + (s[1] as Vector2)
		var a := Vector3(p0.x, _ground(p0.x, p0.y) + 0.17, p0.y)
		var e := Vector3(p1.x, _ground(p1.x, p1.y) + 0.17, p1.y)
		var tip := e + (e - a).normalized() * 0.5
		b.cyl(wood, a, e, 0.2, 0.19, 6)
		b.cyl(wood, e, tip, 0.19, 0.02, 6)
	# One stake pulled half out and leaning back against the fence on the east side.
	var lx := c.x + half + 0.25
	var ly := _ground(lx, c.y + 1.2)
	var top := Vector3(lx + 0.3, ly + 2.75, c.y + 0.45)
	b.cyl(wood, Vector3(lx, ly - 0.2, c.y + 1.2), top, 0.2, 0.19, 6)
	b.cyl(wood, top, top + (top - Vector3(lx, ly - 0.2, c.y + 1.2)).normalized() * 0.5, 0.19, 0.02, 6)
	# The rail on the east side pried off its stakes, one end down in the grass.
	var r0 := Vector3(c.x + half + 0.1, _ground(c.x + half, c.y) + 1.1, c.y + 0.35)
	var r1 := Vector3(c.x + half - 1.9, _ground(c.x + half - 1.9, c.y + 0.9) + 0.1, c.y + 0.9)
	var dir := (r1 - r0)
	b.box(wood, (r0 + r1) * 0.5, Vector3(dir.length(), 0.18, 0.18), HK.basis_x(dir.normalized()))
	# The pry bar, dropped by the stumps; a few splinters.
	var bar := Vector3(c.x + 0.6, _ground(c.x + 0.6, c.y + 0.8) + 0.03, c.y + 0.8)
	b.box(HK.iron(), bar, Vector3(1.2, 0.04, 0.04), Basis(Vector3.UP, 0.5))
	b.box(HK.iron(), bar + Vector3(-0.5, 0.03, -0.27), Vector3(0.16, 0.05, 0.04), Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.6))
	for i in 7:
		var sp := c + Vector2(rng.randf_range(-half, half), rng.randf_range(-0.5, 2.0))
		b.box(wood, Vector3(sp.x, _ground(sp.x, sp.y) + 0.02, sp.y), Vector3(rng.randf_range(0.2, 0.5), 0.04, 0.07), Basis(Vector3.UP, rng.randf() * TAU))


## A run of sharpened stakes (3.2 m, about 0.45 to 0.5 m apart) from a to c, standing on the
## ground, with a waist-high rail behind them, and a wall of collision with no gaps. The run
## goes along x (a.y == c.y). The ground is sampled every 0.5 m and the run is cut into pieces
## where it changes height by more than 0.5 m (down to 0.5 m long on a cliff); each box reaches
## 1 m below the lowest ground under it and 3 m above the highest ground within 3 m of the line
## (a cliff edge crosses the line on a slant, so ground just south of it can be higher), so nothing
## slips under or over. Stakes grow taller where that nearby ground rises above the line.
func _palisade(b: HK.MB, wood: Material, a: Vector2, c: Vector2, cols: Array) -> void:
	var length := a.distance_to(c)
	var spacing := 0.45 if minf(absf(a.x), absf(c.x)) < 60.0 else 0.5   # the long outer stretches are a touch wider
	var n := maxi(int(length / spacing), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 31.0 + a.y * 17.0)
	for i in n + 1:
		var p := a.lerp(c, float(i) / n)
		var y := _ground(p.x, p.y)
		# On a steep face the stake's foot reaches the lower ground either side of it.
		var foot := minf(y, minf(_ground(p.x - 0.25, p.y), _ground(p.x + 0.25, p.y)))
		var hgt := rng.randf_range(2.9, 3.4)
		var top_y := maxf(y + hgt, _near_high(p) + 2.6)
		b.cyl(wood, Vector3(p.x, foot - 0.4, p.y), Vector3(p.x, top_y - 0.5, p.y), 0.2, 0.19, 6)
		b.cyl(wood, Vector3(p.x, top_y - 0.5, p.y), Vector3(p.x, top_y, p.y), 0.19, 0.02, 6)
	# Ground samples every 0.5 m, then greedy pieces up to 6 m with under 0.5 m of height change.
	var steps := maxi(int(ceil(length / 0.5)), 1)
	var hs := PackedFloat32Array()     # highest ground within 3 m of the line, per sample
	var ls := PackedFloat32Array()     # ground on the line itself
	for i in steps + 1:
		var p := a.lerp(c, float(i) / steps)
		ls.append(_ground(p.x, p.y))
		hs.append(maxf(_near_high(p), ls[i]))
	var max_len := int(6.0 / (length / steps))
	var i0 := 0
	while i0 < steps:
		var lo := minf(ls[i0], ls[i0 + 1])
		var hi := maxf(hs[i0], hs[i0 + 1])
		var hlo := minf(hs[i0], hs[i0 + 1])
		var i1 := i0 + 1
		while i1 < steps and i1 - i0 < max_len:
			var nlo := minf(lo, ls[i1 + 1])
			var nhi := maxf(hi, hs[i1 + 1])
			var nhlo := minf(hlo, hs[i1 + 1])
			if nhi - nhlo > 0.5:
				break
			lo = nlo
			hi = nhi
			hlo = nhlo
			i1 += 1
		var p0 := a.lerp(c, float(i0) / steps)
		var p1 := a.lerp(c, float(i1) / steps)
		var mid := (p0 + p1) * 0.5
		var seg := p0.distance_to(p1)
		var bottom := lo - 1.0
		var top := hi + 3.0
		b.box(wood, Vector3(mid.x, (hs[i0] + hs[i1]) * 0.5 + 1.1, mid.y + 0.35), Vector3(seg, 0.18, 0.18))
		cols.append(["box", Vector3(mid.x, (bottom + top) * 0.5, mid.y), Vector3(seg + 0.3, top - bottom, 0.6)])
		i0 = i1


## The highest ground within 3 m (north or south) of a point on the palisade line, sampled every 1 m.
func _near_high(p: Vector2) -> float:
	var h := -1000.0
	for k in 7:
		h = maxf(h, _ground(p.x, p.y - 3.0 + k))
	return h
