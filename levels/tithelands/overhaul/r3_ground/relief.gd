extends RefCounted
## Tithelands round 3, T1: low terrain relief off the road (env-A).
## Called once from SculptedTerrain's bake (via TithelandsLand.relief_apply) AFTER roads, pads, flats and cuts,
## so it only adds to the final ground and is masked by baked data: road distance, pad mask, track distance,
## ploughed fields, plus hand-listed exclusions. 0 draw calls, 0 runtime cost (it is baked into the height grid).
## Zone metres, x east, z south.

const BOX := Rect2(-110.0, 30.0, 195.0, 140.0)   # x -110..85, z 30..170
const BOX_FEATHER := 12.0
const AMP := 1.9

## Rain hollows: [x, z, depth m, radius m]. Water stands here when it rains (T2 puddles read terrain low spots).
const HOLLOWS := [
	[9.0, 110.3, 0.3, 3.4], [-20.0, 113.5, 0.28, 3.2], [13.5, 88.0, 0.25, 3.0], [-7.0, 74.0, 0.3, 3.4],
	[14.5, 64.0, 0.22, 3.0], [-39.0, 109.0, 0.3, 3.4], [-28.0, 108.5, 0.22, 2.6],
]
## Stump mounds: [x, z, height m, radius m]
const MOUNDS := [[-27.0, 113.0, 0.25, 1.8], [-17.0, 101.5, 0.22, 1.8]]

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite


static func _noises() -> void:
	if _n1 != null:
		return
	_n1 = FastNoiseLite.new()
	_n1.seed = 4417
	_n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n1.frequency = 0.1          # about 10 m between bumps
	_n1.fractal_octaves = 2
	_n2 = FastNoiseLite.new()
	_n2.seed = 9123
	_n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n2.frequency = 0.05         # long, 20 m swells
	_n2.fractal_octaves = 1


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## `land` is the Tithelands land (walls, fields, flats, holloway, spawn markers). `places` are the positions
## of every child of the Places node (buildings, vendors, props, fences...). Returns the new height grid.
static func apply(land: Object, h: PackedFloat32Array, rd: PackedFloat32Array, rw: PackedFloat32Array,
		td: PackedFloat32Array, pm: PackedFloat32Array, fp: PackedFloat32Array, n: int, half: float,
		cell: float, places: Array) -> PackedFloat32Array:
	_noises()
	var out := h.duplicate()
	var x0 := maxi(1, int((BOX.position.x + half) / cell))
	var x1 := mini(n - 2, int((BOX.end.x + half) / cell))
	var z0 := maxi(1, int((BOX.position.y + half) / cell))
	var z1 := mini(n - 2, int((BOX.end.y + half) / cell))
	var w := x1 - x0 + 1
	var hh := z1 - z0 + 1
	# 1. Pad mask, widened by about 5 m (the pads blend into the land over 4-5 m).
	var pad := PackedFloat32Array()
	pad.resize(w * hh)
	for iz in hh:
		for ix in w:
			pad[iz * w + ix] = pm[(z0 + iz) * n + x0 + ix]
	for _pass in 5:
		var nxt := pad.duplicate()
		for iz in range(1, hh - 1):
			for ix in range(1, w - 1):
				var i := iz * w + ix
				nxt[i] = maxf(pad[i], maxf(maxf(pad[i - 1], pad[i + 1]), maxf(pad[i - w], pad[i + w])))
		pad = nxt
	# 2. Exclusion discs: [x, z, r_zero, r_full, hollow_r_zero, hollow_r_full]
	var discs: Array = []
	discs.append([-9.0, 116.0, 6.0, 11.0, 6.0, 8.0])        # shrine paving
	discs.append([40.0, 128.0, 16.0, 22.0, 16.0, 20.0])     # Camp Hearth
	for s: Vector2 in land.SPAWN_CLEAR:
		if BOX.grow(6.0).has_point(s):
			discs.append([s.x, s.y, 5.0, 9.0, 5.0, 7.0])
	for p: Vector2 in places:
		discs.append([p.x, p.y, 2.5, 6.0, 1.5, 3.5])
	for f: Vector4 in land.flats:
		if f.x == -4.0 and f.y == 111.0:
			continue                                         # the green keeps its hollows and mounds
		var rf := f.z + minf(f.w, 8.0)
		discs.append([f.x, f.y, f.z, rf, f.z, rf])
	# 3. Exclusion lines: [a, b, r_zero, r_full, hollow_r_zero, hollow_r_full]
	var lines: Array = []
	lines.append([Vector2(-2.8, 120.4), Vector2(2.8, 120.4), 4.0, 8.0, 4.0, 6.0])
	for wl: Dictionary in land.walls:
		var pts: PackedVector2Array = wl.points
		for k in pts.size() - 1:
			lines.append([pts[k], pts[k + 1], 1.5, 4.0, 1.5, 3.0])
	for f: Dictionary in land.fields:
		var poly: PackedVector2Array = f.poly
		for k in poly.size():
			lines.append([poly[k], poly[(k + 1) % poly.size()], 1.5, 4.0, 1.5, 3.0])
	var hl: PackedVector2Array = land.holloway
	for k in hl.size() - 1:
		lines.append([hl[k], hl[k + 1], 3.0, 7.0, 3.0, 5.0])
	# 4. Bake.
	for iz in hh:
		var gz := z0 + iz
		var z := -half + gz * cell
		for ix in w:
			var gx := x0 + ix
			var i := gz * n + gx
			var x := -half + gx * cell
			var edge := minf(minf(x - BOX.position.x, BOX.end.x - x), minf(z - BOX.position.y, BOX.end.y - z))
			var box_m := smoothstep(0.0, BOX_FEATHER, edge)
			if box_m <= 0.0:
				continue
			var p := Vector2(x, z)
			var m := box_m * (1.0 - pad[iz * w + ix]) * (1.0 - smoothstep(0.02, 0.25, fp[i])) * smoothstep(1.6, 4.5, td[i])
			var mh := m
			for d: Array in discs:
				var dx: float = x - d[0]
				var dz: float = z - d[1]
				var dd2 := dx * dx + dz * dz
				var r1: float = d[3]
				if dd2 < r1 * r1:
					var dd := sqrt(dd2)
					m *= smoothstep(d[2], r1, dd)
					mh *= smoothstep(d[4], d[5], dd)
			if m > 0.0 or mh > 0.0:
				for ln: Array in lines:
					var a: Vector2 = ln[0]
					var b: Vector2 = ln[1]
					var rf2: float = ln[3]
					if x < minf(a.x, b.x) - rf2 or x > maxf(a.x, b.x) + rf2 or z < minf(a.y, b.y) - rf2 or z > maxf(a.y, b.y) + rf2:
						continue
					var sd := _seg_dist(p, a, b)
					m *= smoothstep(ln[2], rf2, sd)
					mh *= smoothstep(ln[4], ln[5], sd)
			# Both stay flat under the whole road ribbon (span = half width + 2.45 m on the Tithe Road) plus a margin:
			# relief under the ribbon pokes terrain triangles up through its shoulders as flat green patches.
			var road_soft := smoothstep(rw[i] + 3.0, rw[i] + 7.0, rd[i])      # undulation fades toward the road
			var road_hollow := smoothstep(rw[i] + 3.0, rw[i] + 4.5, rd[i])    # hollows start just past the shoulder
			var dh := (_n1.get_noise_2d(x, z) * 0.2 + _n2.get_noise_2d(x * 1.3 + 40.0, z * 1.3) * 0.14) * AMP * m * road_soft
			var hm := mh * road_hollow
			if hm > 0.0:
				for hp: Array in HOLLOWS:
					var q: float = ((x - hp[0]) * (x - hp[0]) + (z - hp[1]) * (z - hp[1])) / (hp[3] * hp[3])
					if q < 4.0:
						dh -= hp[2] * exp(-q * 1.6) * hm
				for mp: Array in MOUNDS:
					var q2: float = ((x - mp[0]) * (x - mp[0]) + (z - mp[1]) * (z - mp[1])) / (mp[3] * mp[3])
					if q2 < 4.0:
						dh += mp[2] * exp(-q2 * 1.8) * hm
			out[i] = h[i] + dh
	return out
