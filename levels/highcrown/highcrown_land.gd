extends RefCounted
## Highcrown's land, the White Knights' fortress (HIGHCROWN_FORTRESS_PLAN.md). Meters,
## zone-local, x = east, z = south. Level terraces for each part of the fortress (the Siege
## Lines, the ditch, the Outer Bailey, the sunken Gate Yard, the Inner Castle), ramps between
## them, two trench lines in front of the walls, the Crown Water's gorge on the east with a
## cliff under the east wall, a hill in the west. Holes are cut in the ground wherever a
## tunnel or an underground room comes up through it (stairwells, the culvert mouth, the
## stables shaft). The ground is kept smooth under halls and at the drawbridge and ramps (so
## floors meet it without a lip), and it is cut away under the Cliff Path's ledges except at
## their ends (where they meet it). Every position comes from highcrown_layout.gd (layout v3,
## 10% smaller than v2: the numbers here are v2's times 0.9).

const L := preload("res://levels/highcrown/highcrown_layout.gd")
## No tree grows within TREE_CLEAR m of a cut in the ground (a sewer mouth or stairwell), no boulder within ROCK_CLEAR.
const TREE_CLEAR := 7.0
const ROCK_CLEAR := 3.0
## The Gorge Path: the walk from the gorge floor (the sewer mouth) up to the front of the Siege Lines.
## An even slope from GORGE_FOOT (z, height) to GORGE_HEAD, flat across x GORGE_X0..GORGE_X1 (the river
## is east of it, the Cliff Path's first ledge west). Without it the bank here is too steep to climb.
const GORGE_X0 := 149.5
const GORGE_X1 := 154.5
const GORGE_FOOT := Vector2(90.0, 1.35)
const GORGE_HEAD := Vector2(114.0, 6.15)

var noise: FastNoiseLite

var river := {
	"points": PackedVector2Array([Vector2(L.RIVER_X + 3.6, -104), Vector2(L.RIVER_X + 2.0, -60), Vector2(L.RIVER_X - 1.8, -18),
		Vector2(L.RIVER_X + 2.7, 54), Vector2(L.RIVER_X - 0.9, 126), Vector2(L.RIVER_X + 3.6, 230)]),
	"half_widths": PackedFloat32Array([4.5, 5.0, 5.0, 5.5, 5.0, 5.0]),
	"depths": PackedFloat32Array([1.0, 1.1, 1.2, 1.2, 1.1, 1.0]),
	"levels": PackedFloat32Array([1.2, 1.0, 0.8, 0.6, 0.45, 0.3]),
	"banks": PackedFloat32Array([3.0, 3.0, 3.0, 3.0, 3.0, 3.0]),
}

var roads: Array = L.ROADS
var tracks: Array = L.TRACKS
var cuts: Array = []
var fields: Array = []
var walls: Array = []
var flats: PackedVector4Array = L.FLATS
var clearings: PackedVector3Array = L.CLEARINGS
var keep_clear := PackedVector3Array()
## Overlooks (TERRAIN_IMPROVEMENT_PLAN.md P1, game/world/overlook_views.gd): [x, z, yaw, half angle, length, eye].
var view_wedges := [
	[36.0, -108.0, 0.0, 35.0, 40.0, 1.8],  # outside the North Postern, over the Mire
]
var holes: Array = []
var _quiet: Array = []   # [x0, z0, x1, z1] rects with no noise


func setup(n: FastNoiseLite) -> void:
	noise = n


## Distance outside a rectangle (0 inside).
func _out(x: float, z: float, x0: float, z0: float, x1: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - x, x - x1), 0.0)
	var dz := maxf(maxf(z0 - z, z - z1), 0.0)
	return maxf(dx, dz)


## The designed ground without noise (also used to find where tunnels break the surface).
func base(x: float, z: float) -> float:
	var h := 8.0
	# The west hill and the far edges rise; the north is level with the inner castle.
	h += 22.0 * smoothstep(-135.0, -180.0, x)
	# (From the inner castle's level outside the north wall, so no ditch is left at its foot.)
	if z < -100.0:
		# The Mire begins at z -118, right behind the wall (2026-12-28; there was a bare slope down to it).
		h = lerpf(h, L.NORTH_EDGE_Y, smoothstep(-100.0, -104.4, z))
	for t: Array in L.TERRACES:
		var d := _out(x, z, t[0], t[1], t[2], t[3])
		h = lerpf(h, t[4], 1.0 - smoothstep(0.0, t[5], d))
	for r: Array in L.RAMPS:
		var d := _out(x, z, r[0], r[1], r[2], r[3])
		if d < 1.5:
			var k := clampf((z - r[1]) / (r[3] - r[1]), 0.0, 1.0)
			h = lerpf(h, lerpf(r[4], r[5], k), 1.0 - smoothstep(0.0, 1.5, d))
	# Two trench lines across the Siege Lines, open where the road passes.
	for tz: float in [118.8, 153.0]:
		var band := 1.0 - smoothstep(1.2, 2.6, absf(z - tz))
		var gap := smoothstep(7.0, 10.0, absf(x))
		h -= 1.5 * band * gap * (1.0 - smoothstep(135.0, 144.0, absf(x)))
	# The gorge: a cliff under the east curtain and the inner castle, a gentler bank further south.
	var cliff_edge := 137.7 if z < 93.6 else 151.2
	if z < -7.2:
		cliff_edge = 106.2
	var fall := smoothstep(cliff_edge, cliff_edge + (7.2 if z < 93.6 else 10.8), x)
	h = lerpf(h, 1.5, fall)
	# Beyond the river: the far bank climbs to hills.
	h += 26.0 * smoothstep(L.RIVER_X + 8.0, L.RIVER_X + 36.0, x)
	# The far south edge: a bank, except where the Tithelands join on (realm x = Highcrown x for
	# |x| < 182, docs/approach/approach_plan.png). There the camp's cleared ground rises gently to
	# 8.1, which is the village road's 13.1 with Highcrown sitting 5 m lower (Net.ZONE_ORIGINS).
	var joined := 1.0 - smoothstep(160.0, 182.0, absf(x))
	h += lerpf(16.0 * smoothstep(196.0, 226.0, z), 0.1 * smoothstep(205.0, 230.0, z), joined)
	# Stage 1, the west: Westfoot and the Midden are level strips with a steep bank, then the
	# North Ravine is cut across the way round (floor at the Midden's level).
	for b: Array in L.BANKS:
		var d := _out(x, z, b[0], b[1], b[2], b[3])
		if d < b[6]:
			var k := clampf((z - b[1]) / (b[3] - b[1]), 0.0, 1.0)
			h = lerpf(h, lerpf(b[4], b[5], k), 1.0 - smoothstep(0.0, b[6], d))
	var rv: Array = L.RAVINE
	var rd := maxf(maxf((rv[0] - x) / rv[5], (x - rv[2]) / rv[6]), maxf((rv[1] - z) / rv[7], (z - rv[3]) / rv[8]))
	if rd < 1.0:
		h = lerpf(h, rv[4], 1.0 - smoothstep(0.0, 1.0, maxf(rd, 0.0)))
	# The gorge and the ravine end in a bank too steep to climb, under the Mire (which lies level with the castle).
	return lerpf(h, maxf(h, L.NORTH_EDGE_Y), smoothstep(-110.0, -118.0, z))


func natural(x: float, z: float) -> float:
	var h := base(x, z)
	var inside := _out(x, z, -136.8, -104.4, 136.8, 99.0) < 0.5
	var amp := 0.04 if inside else 1.4
	if z < -104.0:   # behind the castle: even ground, a little above the Mire's water, so no pool ends at the border
		amp = lerpf(0.15, amp, smoothstep(0.0, 8.0, maxf(-92.0 - x, x - 104.0)))
	for q: Array in _quiet:
		var d := _out(x, z, q[0], q[1], q[2], q[3])
		if d < 3.0:
			amp *= smoothstep(0.0, 3.0, d)
	h += noise.get_noise_2d(x * 1.6, z * 1.6) * amp
	# Where a tunnel comes out at the surface (the culvert mouth in the gorge), the ground in
	# front of it is level with its floor.
	for m: Array in _mouths:
		var p: Vector3 = m[0]
		var out: Vector2 = m[1]
		var hw: float = m[2]
		var rel := Vector2(x - p.x, z - p.z)
		var ahead := rel.dot(out)
		var lat := absf(rel.cross(out))
		if ahead > 0.0 and ahead < 8.0 and lat < hw + 4.0:
			var w := (1.0 - smoothstep(4.0, 8.0, ahead)) * (1.0 - smoothstep(hw + 1.0, hw + 4.0, lat))
			h = lerpf(h, p.y - 0.02, w)
		elif ahead <= 0.0 and ahead > -2.5 and lat < hw + 0.8:
			# Just inside the mouth the ground never pokes up into the tunnel.
			h = minf(h, p.y - 0.05)
	return _gorge_path(x, z, _ledges(x, z, h))


func _gorge_path(x: float, z: float, h: float) -> float:
	var past := maxf(maxf(GORGE_FOOT.x - z, z - GORGE_HEAD.x), 0.0)
	if past >= 3.0 or x < GORGE_X0 - 3.5 or x > GORGE_X1 + 5.0:
		return h
	var y := lerpf(GORGE_FOOT.y, GORGE_HEAD.y, clampf((z - GORGE_FOOT.x) / (GORGE_HEAD.x - GORGE_FOOT.x), 0.0, 1.0))
	var along := 1.0 - smoothstep(0.0, 3.0, past)
	# The shoulders only ever lower the ground, so no fin of the old bank is left standing beside the
	# path. East, it falls away to the river. West, only north of the Cliff Path's first ledge (whose
	# foot stays on the camp's level).
	if x > GORGE_X1:
		return lerpf(h, minf(h, y - (x - GORGE_X1) * 0.45), along)
	if x < GORGE_X0:
		var w := smoothstep(GORGE_X0 - 3.5, GORGE_X0 - 1.5, x) * (1.0 - smoothstep(96.5, 99.0, z))
		return lerpf(h, minf(h, y), along * w)
	return lerpf(h, y, along)


## Is (x, z) on the Gorge Path, or within `margin` of it? (No trees or rocks there.)
func _on_gorge_path(x: float, z: float, margin: float) -> bool:
	return _out(x, z, GORGE_X0, GORGE_FOOT.x, GORGE_X1, GORGE_HEAD.x) < margin


var _mouths: Array = []   # [end point, outward direction, half width] of tunnels ending at the surface


## The Cliff Path: the ground meets each ledge at its ends and falls away under the rest.
func _ledges(x: float, z: float, h: float) -> float:
	for l: Array in L.LEDGES:
		var total := 0.0
		for i in l.size() - 1:
			total += Vector2(l[i].x, l[i].z).distance_to(Vector2(l[i + 1].x, l[i + 1].z))
		var along := 0.0
		for i in l.size() - 1:
			var a: Vector3 = l[i]
			var b: Vector3 = l[i + 1]
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			var seg := a2.distance_to(b2)
			var t := clampf((Vector2(x, z) - a2).dot(b2 - a2) / (seg * seg), 0.0, 1.0)
			var d := (a2 + (b2 - a2) * t).distance_to(Vector2(x, z))
			if d < 2.6:
				var ly := lerpf(a.y, b.y, t)
				var from_end := minf(along + seg * t, total - along - seg * t)
				var w := 1.0 - smoothstep(1.4, 2.6, d)
				if from_end < 2.5:
					h = lerpf(h, ly - 0.03, w)
				else:
					var cut := ly - lerpf(0.03, 1.6, smoothstep(2.5, 5.0, from_end))
					h = lerpf(h, minf(h, cut), w)
			along += seg
	return h


## Trees: the west hill, the gorge banks, the far side of the river, the edges of the camp.
func forest(x: float, z: float) -> float:
	if _out(x, z, -140.4, -108.0, 140.4, 100.8) < 1.0:
		return 0.0
	if _out(x, z, -154.0, -134.0, -100.0, 102.0) < 1.0 or _out(x, z, -252.0, -134.0, -92.0, -100.0) < 1.0:
		return 0.0  # Westfoot, the Midden and the North Ravine are bare
	if z > 90.0 and absf(x) < 156.6:
		return 0.0  # the Siege Lines, and the cleared ground south of them up to the village (no treeline across the road)
	if absf(x - 145.0) < 5.0 and z > -10.0 and z < 102.0:
		return 0.0  # the Cliff Path
	var f := 0.12
	f = maxf(f, 0.75 * smoothstep(-144.0, -166.5, x))
	f = maxf(f, 0.6 * smoothstep(L.RIVER_X + 9.0, L.RIVER_X + 27.0, x))
	f = maxf(f, 0.5 * smoothstep(180.0, 193.5, z))
	f = maxf(f, 0.5 * smoothstep(-108.0, -112.0, z))
	if absf(x - L.RIVER_X) < 8.1:
		f = 0.0
	if _on_gorge_path(x, z, 4.0):
		return 0.0
	if _near_opening(x, z, TREE_CLEAR):
		return 0.0  # no trunks, roots or low boughs in a sewer mouth or stairwell
	return f


func woodland(x: float, z: float) -> float:
	return forest(x, z)


func tree_kind(_x: float, _z: float, roll: float) -> String:
	return "oak" if roll < 0.45 else ("ash" if roll < 0.7 else ("birch" if roll < 0.9 else "oak_dead"))


func rocks(x: float, z: float) -> float:
	var r := 0.02
	if x > 135.0:
		r = 0.35
	if absf(x - 143.0) < 4.0 and z > -10.0 and z < 102.0:
		r = 0.0  # keep the Cliff Path clear
	if z > 86.4 and z < 99.0:
		r = maxf(r, 0.15)
	if _out(x, z, -136.8, -104.4, 136.8, 86.4) < 0.1:
		r = 0.0
	if absf(x) < 8.0 and z > 80.0 and z < 110.0:
		r = 0.0  # the drawbridge
	if _in_camp(x, z):
		r = 0.0  # cleared by the army that lives there
	for t: Array in L.TUNNELS:
		for p: Vector3 in t[1]:
			if Vector2(x - p.x, z - p.z).length() < 9.0 and x > 130.0:
				r = 0.0  # keep boulders off the culvert mouth
	if _near_opening(x, z, ROCK_CLEAR) or _on_gorge_path(x, z, 3.0):
		r = 0.0
	return r


## Is (x, z) within `margin` of a place where the ground is cut open for a tunnel or a room?
func _near_opening(x: float, z: float, margin: float) -> bool:
	for hl: Dictionary in holes:
		if _out(x, z, hl.x0, hl.z0, hl.x1, hl.z1) < margin:
			return true
	return false


## No scattered rubble: the walls and the war camp bring their own props (highcrown_yards.gd, highcrown_siege.gd).
func clutter(_x: float, _z: float) -> float:
	return 0.0


## The war camp's own ground, from the barbican to the last wagons.
func _in_camp(x: float, z: float) -> bool:
	return absf(x) < 124.0 and z > 104.0 and z < 200.0


## The road end of the drawbridge: nothing grows up through its boards.
func _on_bridge_end(x: float, z: float) -> bool:
	return absf(x) < 4.0 and z > 98.0 and z < 101.5


func undergrowth(x: float, z: float) -> float:
	if _on_bridge_end(x, z):
		return 0.0
	if _out(x, z, -136.8, -104.4, 136.8, 86.4) < 0.1 and not _overgrown(x, z):
		return 0.0
	return 0.05 + 0.4 * forest(x, z)


func ferns(x: float, z: float) -> float:
	return 0.3 * forest(x, z)


func weeds(x: float, z: float) -> float:
	if _on_bridge_end(x, z):
		return 0.0
	if _out(x, z, -136.8, -104.4, 136.8, 86.4) < 0.1:
		return 0.12 if _overgrown(x, z) else 0.0   # the yards are trodden bare (highcrown_ground.tres)
	return 0.03 if _in_camp(x, z) else 0.15


## Where the yards are left to grow: the graveyard, the orchard, the walled garden, the strip at the walls' feet.
func _overgrown(x: float, z: float) -> bool:
	if _out(x, z, -97.0, -48.0, -75.0, -14.0) < 0.1 or _out(x, z, 65.0, -99.0, 91.0, -81.0) < 0.1 or _out(x, z, 74.0, -48.0, 92.0, -30.0) < 0.1:
		return true
	return _out(x, z, -131.0, -1.5, 131.0, 80.5) > 0.0 and _out(x, z, -97.0, -98.5, 97.0, -9.0) > 0.0


func scree(x: float, _z: float) -> float:
	return 0.4 if x > 136.8 and x < 154.8 else 0.0


func cliffs(_x: float, _z: float) -> float:
	return 0.6


func deadwood(x: float, z: float) -> float:
	return 0.05 + 0.3 * forest(x, z)


func ground_extra(x: float, z: float) -> Vector3:
	# Worn stone paving inside the walls, trampled camp ground outside.
	var worked := 0.0
	if _out(x, z, -135.0, -102.6, 135.0, 84.6) < 0.1:
		worked = 0.55 + 0.2 * noise.get_noise_2d(x * 3.0, z * 3.0)
	return Vector3(0.2 * forest(x, z), 0.1, clampf(worked, 0.0, 1.0))


func mood(x: float, z: float) -> Vector3:
	var graves := 1.0 - smoothstep(9.0, 21.6, Vector2(x, z).distance_to(Vector2(-90, -28.8)))
	return Vector3(0.0, 0.0, graves)


## Smoke and spray: [x, z, radius, height, density].
var mist_spots := [
	[-54.0, 145.8, 20.0, 3.0, 0.02], [54.0, 145.8, 20.0, 3.0, 0.02],
	[L.RIVER_X, 54.0, 13.0, 4.0, 0.07], [L.RIVER_X, -36.0, 13.0, 4.0, 0.07], [L.RIVER_X, 126.0, 13.0, 4.0, 0.06],
	[0.0, 68.4, 12.6, 3.0, 0.05], [0.0, -112.0, 27.0, 4.0, 0.06],
]


func _init() -> void:
	for c: Vector3 in L.KEEP_CLEAR:
		keep_clear.append(c)
	for q: Array in L.QUIET:
		_quiet.append(q)
	for h: Array in L.HALLS:
		_quiet.append([h[1] - h[4] * 0.5 - 1.5, h[2] - h[5] * 0.5 - 1.5, h[1] + h[4] * 0.5 + 1.5, h[2] + h[5] * 0.5 + 1.5])
	for s: Array in L.STAIRS:
		var a: Vector3 = s[0]
		_quiet.append([a.x - 3.0, a.z - 3.0, a.x + 3.0, a.z + 3.0])
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		for e: int in [0, pts.size() - 1]:
			var p: Vector3 = pts[e]
			var q: Vector3 = pts[1 if e == 0 else e - 1]
			if absf(base(p.x, p.z) - p.y) < 2.5:
				_mouths.append([p, Vector2(p.x - q.x, p.z - q.z).normalized(), float(t[2]) * 0.5])
	_find_holes()
	# Stage 5: ground cut out under a hollow tower that stands on the Rule Wall's step (the Armoury Tower).
	for pit: Array in L.PITS:
		holes.append({"x0": pit[0], "z0": pit[1], "x1": pit[2], "z1": pit[3]})
		# No tree, plant or rock grows over it either.
		var pc := Vector2((pit[0] + pit[2]) * 0.5, (pit[1] + pit[3]) * 0.5)
		keep_clear.append(Vector3(pc.x, pc.y, Vector2(pit[2] - pit[0], pit[3] - pit[1]).length() * 0.5 + 0.5))


## The ground is also cut over every piece CastleWorks._tunnel leaves open to the sky (the same
## 1.5 m pieces), and a little way under the end wall, so no ground juts out over a stairwell.
func _open_pieces(pts: Array, hw: float, hh: float) -> void:
	var half := hw - 0.35   # the tunnel's own half width
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var len_ := Vector2(b.x - a.x, b.z - a.z).length()
		var s0 := half if i > 0 else 0.0
		var s1 := len_ - (half if i < pts.size() - 2 else 0.0)
		if s1 - s0 < 0.05:
			continue
		var pa := a.lerp(b, s0 / len_)
		var pb := a.lerp(b, s1 / len_)
		pa.y = a.y
		pb.y = b.y
		var d2 := Vector2(b.x - a.x, b.z - a.z) / len_
		var side := Vector2(-d2.y, d2.x) * hw
		var pieces := maxi(1, ceili((s1 - s0) / 1.5))
		for k in pieces:
			var q0 := pa.lerp(pb, float(k) / pieces)
			var q1 := pa.lerp(pb, float(k + 1) / pieces)
			var m := (q0 + q1) * 0.5
			var ground := minf(base(m.x, m.z), minf(base(q0.x, q0.z), base(q1.x, q1.z)))
			if maxf(q0.y, q1.y) + hh < ground - 0.3 or minf(q0.y, q1.y) > ground + 0.3:
				continue
			# (Not past the tunnel's own ends: the stone sill there only covers so much.)
			var back := 0.0 if (i == 0 and k == 0) else 0.6
			var fwd := 0.0 if (i == pts.size() - 2 and k == pieces - 1) else 0.6
			var c0 := Vector2(q0.x, q0.z) - d2 * back
			var c1 := Vector2(q1.x, q1.z) + d2 * fwd
			var r := Rect2(c0 + side, Vector2.ZERO).expand(c0 - side).expand(c1 + side).expand(c1 - side)
			holes.append({"x0": r.position.x, "z0": r.position.y, "x1": r.end.x, "z1": r.end.y})


## Where a tunnel or underground room comes up through the ground, leave the surface out.
func _find_holes() -> void:
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		var hw: float = t[2] * 0.5 + 0.35
		var hh: float = t[3]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var n := maxi(1, ceili(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) / 0.5))
			var d2 := Vector2(b.x - a.x, b.z - a.z).normalized()
			var side := Vector2(-d2.y, d2.x) * hw
			var run := Rect2()
			var open := false
			for k in n + 1:
				var p := a.lerp(b, float(k) / n)
				var g := minf(base(p.x, p.z), minf(base(p.x - d2.x, p.z - d2.y), base(p.x + d2.x, p.z + d2.y)))
				# (Also where the floor is at the ground: an open trench must have no ground in it.)
				var cut := p.y < g + 0.3 and p.y + hh > g - 0.5
				# Across the tunnel's width (and its walls), but not past its open ends.
				var q := Vector2(p.x, p.z)
				var back := 0.0 if (i == 0 and k == 0) else 0.3
				var fwd := 0.0 if (i == pts.size() - 2 and k == n) else 0.3
				var r := Rect2(q + side - d2 * back, Vector2.ZERO).expand(q - side - d2 * back).expand(q + side + d2 * fwd).expand(q - side + d2 * fwd)
				if cut:
					run = run.merge(r) if open else r
					open = true
				elif open:
					holes.append({"x0": run.position.x, "z0": run.position.y, "x1": run.end.x, "z1": run.end.y})
					open = false
			if open:
				holes.append({"x0": run.position.x, "z0": run.position.y, "x1": run.end.x, "z1": run.end.y})
		_open_pieces(pts, hw, hh)
	for r: Array in L.ROOMS:
		var g := base(r[1], r[2])
		if r[3] < g - 0.2 and r[3] + r[6] > g - 0.5:
			holes.append({"x0": r[1] - r[4] * 0.5 - 0.2, "z0": r[2] - r[5] * 0.5 - 0.2, "x1": r[1] + r[4] * 0.5 + 0.2, "z1": r[2] + r[5] * 0.5 + 0.2})
