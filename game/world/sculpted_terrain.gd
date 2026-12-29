@tool
class_name SculptedTerrain
extends ZoneTerrain
## A hand-designed zone ground. The shape comes from a "land" script (the
## zone's landform, river, roads, tracks, quarry cuts, flat spots), baked once
## into a 1 m height grid:
##   1. the natural land (hills, ridges, cliffs) from land.natural(x, z)
##   2. roads follow the ground: each road's height profile is the smoothed
##      land under it, so it climbs and dips gently instead of being cut flat
##   3. the river is carved with its own width, depth and water level per point
##   4. cuts (quarry floors, benches, ramps)
##   5. building pads: every child of `pad_root` with a "pad" metadata (Vector2
##      width, depth) gets a level pad under its footprint, blended into the
##      slope, so buildings never float or sink
## Beyond the playable square the land keeps going (lower detail, no
## collision), so the horizon is hills and forest instead of a bowl rim.
##
## Same API as ZoneTerrain (height_at, river_distance, water_level...), so
## everything that already places things on the ground keeps working.

## The zone's land description (a script with natural(), river, roads...).
@export var land_script: Script
## Children of this node with a "pad" metadata (Vector2 w, d) get a level pad.
@export var pad_root: NodePath
## Distances (to a ground chunk's center) where the ground switches to 2 m, then 4 m detail.
const LOD1_FROM := 130.0
const LOD2_FROM := 260.0

## How far the backdrop land reaches beyond the playable edge (meters).
@export var backdrop := 150.0
## Other zones loaded beside this one in the open world (levels/realm/realm.gd), as squares in
## this zone's own metres. The backdrop leaves out whatever lies nearer one of them than this
## zone, so it never covers the next zone's real ground.
var neighbours: Array[Rect2] = []
## Edges this zone shares with a loaded neighbour (levels/realm/realm.gd): the ground within
## `band` metres of the edge blends to the neighbour's own height along it, so the two meet
## without a step. Each: {"side": "south" or "north", "x0", "x1" (the shared stretch, this
## zone's metres), "band", "height": Callable(x) -> the neighbour's ground there, in this zone's metres}.
## "side" may also be "east" or "west": then x0, x1 and the callable's argument are z metres along that edge.
var seams: Array[Dictionary] = []

var land: Object
var _n := 0            # grid points per side
var _half := 0.0
var _h := PackedFloat32Array()    # final ground height
var _rd := PackedFloat32Array()   # distance to nearest road centerline
var _rw := PackedFloat32Array()   # half width of that road
var _td := PackedFloat32Array()   # distance to nearest track
var _vd := PackedFloat32Array()   # distance to the river centerline
var _wl := PackedFloat32Array()   # water level of the nearest river point
var _vw := PackedFloat32Array()   # river half width there
var _pm := PackedFloat32Array()   # 1 inside building pads (and their yards), 0 outside
var _rock := PackedFloat32Array() # extra rock painting (quarry floors)
var _fp := PackedFloat32Array()   # ploughed field furrows (0..1)
var _ns := PackedInt32Array()     # scratch: nearest segment per cell
var _nt := PackedFloat32Array()   # scratch: position on that segment
var _nd := PackedFloat32Array()   # scratch: distance to it
var _road_lines: Array = []       # dense polylines with per-point data
var _river_line: Dictionary = {}
var _grid_ready := false
var _water_mid := 5.6


func _ready() -> void:
	add_to_group(&"zone_terrain")
	_rebuild()


## Ground height at a world x, z (bilinear from the baked grid).
func height_at(x: float, z: float) -> float:
	if not _grid_ready:
		_bake()
	var fx := (x + _half) / cell
	var fz := (z + _half) / cell
	if fx < 0.0 or fz < 0.0 or fx > _n - 1 or fz > _n - 1:
		return _backdrop_height(x, z)
	return _sample(_h, fx, fz)


func water_level() -> float:
	return _water_mid


## The river's water surface nearest to a point.
func water_level_at(x: float, z: float) -> float:
	if not _grid_ready:
		_bake()
	var fx := clampf((x + _half) / cell, 0.0, _n - 1.0)
	var fz := clampf((z + _half) / cell, 0.0, _n - 1.0)
	return _sample(_wl, fx, fz)


func river_distance(x: float, z: float) -> float:
	if not _grid_ready:
		_bake()
	var fx := clampf((x + _half) / cell, 0.0, _n - 1.0)
	var fz := clampf((z + _half) / cell, 0.0, _n - 1.0)
	return _sample(_vd, fx, fz)


## True inside a building pad (or its trampled yard): keep trees and grass off.
func in_pad(x: float, z: float) -> float:
	if not _grid_ready:
		_bake()
	var fx := clampf((x + _half) / cell, 0.0, _n - 1.0)
	var fz := clampf((z + _half) / cell, 0.0, _n - 1.0)
	return _sample(_pm, fx, fz)


## How ploughed the ground is here (0 = not a field).
func in_field(x: float, z: float) -> float:
	if not _grid_ready or absf(x) > _half or absf(z) > _half:
		return 0.0
	return _sample(_fp, (x + _half) / cell, (z + _half) / cell)


func _distance_to_lines(lines: Array[PackedVector2Array], p: Vector2) -> float:
	# Road and track distances come from the baked grid (fast); anything else is measured.
	if _grid_ready and absf(p.x) < _half and absf(p.y) < _half:
		var fx := (p.x + _half) / cell
		var fz := (p.y + _half) / cell
		if is_same(lines, roads):
			return _sample(_rd, fx, fz)
		if is_same(lines, tracks):
			return _sample(_td, fx, fz)
	return super._distance_to_lines(lines, p)


func _sample(arr: PackedFloat32Array, fx: float, fz: float) -> float:
	var ix := mini(int(fx), _n - 2)
	var iz := mini(int(fz), _n - 2)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * _n + ix
	var a := lerpf(arr[i], arr[i + 1], tx)
	var b := lerpf(arr[i + _n], arr[i + _n + 1], tx)
	return lerpf(a, b, tz)


# ---- baking -------------------------------------------------------------------

func _bake() -> void:
	_grid_ready = false
	land = land_script.new() if land_script else null
	if land == null:
		push_error("SculptedTerrain: no land script")
		return
	_noise.seed = noise_seed
	_noise.frequency = 0.006
	_noise.fractal_octaves = 3
	if land.has_method("setup"):
		land.setup(_noise)
	_half = size * 0.5
	_n = int(round(size / cell)) + 1
	var nn := _n * _n
	var cache_key := _cache_key()
	if cache_key != "" and _load_cache(cache_key):
		clearings = land.clearings
		_grid_ready = true
		return
	_h.resize(nn)
	_rd.resize(nn)
	_rw.resize(nn)
	_td.resize(nn)
	_vd.resize(nn)
	_wl.resize(nn)
	_vw.resize(nn)
	_pm.resize(nn)
	_rock.resize(nn)
	_ns.resize(nn)
	_nt.resize(nn)
	_nd.resize(nn)
	_rd.fill(99.0)
	_td.fill(99.0)
	_vd.fill(99.0)
	_rw.fill(3.0)
	_pm.fill(0.0)
	_rock.fill(0.0)
	# 1. Natural land.
	for iz in _n:
		var z := -_half + iz * cell
		for ix in _n:
			_h[iz * _n + ix] = land.natural(-_half + ix * cell, z)
	# 1b. Fields: ridge-and-furrow ripples in ploughland.
	_fp.resize(nn)
	_fp.fill(0.0)
	if land.get("fields") != null:
		for f in land.fields:
			_apply_field(f)
	# 2. Roads: dense lines, height profiles from the land under them, then flatten.
	_road_lines.clear()
	roads.clear()
	for r in land.roads:
		var line := _densify(r.points, 2.0)
		var prof := PackedFloat32Array()
		for p in line:
			prof.append(_raw(p.x, p.y))
		prof = _smooth(prof, int(r.get("smooth", 7)))
		var d := {"pts": line, "h": prof, "w": float(r.width) * 0.5, "shoulder": float(r.get("shoulder", 4.0)), "ditch": float(r.get("ditch", 0.0))}
		_road_lines.append(d)
		roads.append(line)
	var rh := PackedFloat32Array()
	rh.resize(nn)
	var rs := PackedFloat32Array()
	rs.resize(nn)
	var rdt := PackedFloat32Array()
	rdt.resize(nn)
	for d in _road_lines:
		var prof: PackedFloat32Array = d.h
		_nearest(d.pts, d.w + d.shoulder + 3.0)
		for i in nn:
			var s := _ns[i]
			if s >= 0 and _nd[i] < _rd[i]:
				_rd[i] = _nd[i]
				_rw[i] = d.w
				rs[i] = d.shoulder
				rdt[i] = d.ditch
				rh[i] = lerpf(prof[s], prof[s + 1], _nt[i])
	for i in nn:
		var dist := _rd[i]
		var hw := _rw[i]
		var sh := rs[i]
		if dist < hw + sh:
			var crown := 0.07 * maxf(0.0, 1.0 - (dist / maxf(hw, 0.1)) * (dist / maxf(hw, 0.1)))
			var t := smoothstep(hw * 0.85, hw + sh, dist)
			var ditch := 0.0
			if rdt[i] > 0.0:
				ditch = -rdt[i] * clampf(1.0 - absf(dist - hw - 0.9) / 0.9, 0.0, 1.0)
			_h[i] = lerpf(rh[i] + crown, _h[i], t) + ditch
	# Tracks: painted only (they follow the ground as they are).
	tracks.clear()
	for t in land.tracks:
		var line := _densify(t.points, 2.0)
		tracks.append(line)
		_nearest(line, 12.0)
		for i in nn:
			if _ns[i] >= 0 and _nd[i] < _td[i]:
				_td[i] = _nd[i]
	# 3. River.
	_carve_river()
	# 4. Cuts (quarry floors, benches, ramps).
	var pre := _h.duplicate()
	for c in land.cuts:
		if not c.get("late", false):
			_apply_cut(c, pre)
	# 5. Flat spots and building pads.
	for f in land.flats:
		_apply_pad(Vector2(f.x, f.y), Vector2(f.z, f.z), 0.0, f.w, NAN, true)
	if not pad_root.is_empty() and has_node(pad_root):
		for c in get_node(pad_root).get_children():
			var n3 := c as Node3D
			if n3 == null or not n3.has_meta("pad"):
				continue
			var sz: Vector2 = n3.get_meta("pad")
			var y: float = n3.get_meta("pad_y", NAN)
			_apply_pad(Vector2(n3.position.x, n3.position.z), sz * 0.5, n3.rotation.y, float(n3.get_meta("pad_blend", 4.0)), y, false)
	# 6. Late cuts: carved after the pads (trenches beside buildings, like the mill race).
	var after_pads := _h.duplicate()
	for c in land.cuts:
		if c.get("late", false):
			_apply_cut(c, after_pads)
	# 6b. Optional, per land script (only Tithelands defines relief_apply): low ground relief on the final
	# ground, masked by the baked road/pad/track/field data. Other zones skip this entirely.
	if land.has_method("relief_apply"):
		var places: Array = []
		if not pad_root.is_empty() and has_node(pad_root):
			for c in get_node(pad_root).get_children():
				var n3 := c as Node3D
				if n3 != null:
					places.append(Vector2(n3.position.x, n3.position.z))
		_h = land.relief_apply(_h, _rd, _rw, _td, _pm, _fp, _n, _half, cell, places)
	# 7. Seams with the zone next door (the open world): meet its ground exactly at the edge.
	for seam in seams:
		_apply_seam(seam)
	clearings = land.clearings
	_grid_ready = true
	if cache_key != "":
		_save_cache(cache_key)


## Blend the ground near a shared edge to the neighbour's height along it (see `seams`).
## The last band metres go smoothly to its height, which is reached exactly on the edge;
## beyond the shared stretch's ends the blend fades out over 12 m.
func _apply_seam(seam: Dictionary) -> void:
	var band: float = seam.band
	var x0: float = seam.x0
	var x1: float = seam.x1
	var hfn: Callable = seam.height
	var cache := {}
	var r := rect()
	var ew: bool = seam.side == "east" or seam.side == "west"
	for iz in _n:   # lines across the edge (rows for a north or south edge, columns for an east or west one)
		var z := -_half + iz * cell
		var inward: float   # metres from the edge
		match String(seam.side):
			"south": inward = r.end.y - z
			"north": inward = z - r.position.y
			"east": inward = r.end.x - z
			_: inward = z - r.position.x
		if inward > band:
			continue
		var w := 1.0 - smoothstep(0.0, band, inward)
		for ix in _n:
			var x := -_half + ix * cell
			var along := 1.0 - smoothstep(0.0, 12.0, maxf(x0 - x, x - x1))
			if along <= 0.0:
				continue
			if not cache.has(ix):
				cache[ix] = float(hfn.call(clampf(x, x0, x1)))
			var i := ix * _n + iz if ew else iz * _n + ix
			_h[i] = lerpf(_h[i], cache[ix], w * along)


# ---- bake cache ---------------------------------------------------------------
# The bake is deterministic, so its result is stored in user:// and reused while the
# land script, this script, the grid settings and the building pads are unchanged.
# Exported builds (no script source) simply bake every time.

## One file per zone and key: several copies of the game (other branches, the checks) run side by
## side with slightly different land, and one shared file per zone kept being overwritten by the others.
func _cache_path(key := "") -> String:
	return "user://terrain_cache_%s_%s_%s.bin" % [zone_id, name, key.substr(0, 12)]


func _cache_key() -> String:
	var own: Script = get_script()
	if land_script == null or land_script.source_code.is_empty() or own.source_code.is_empty():
		return ""
	var s: String = land_script.source_code + get_script().source_code
	if land.get_script() != land_script:
		return ""
	s += "|%d|%f|%f|%d" % [noise_seed, size, cell, backdrop]
	s += "|trim %s" % rect()
	if land.has_method("cache_extra"):
		s += "|" + String(land.cache_extra())
		if not pad_root.is_empty() and has_node(pad_root):
			for c in get_node(pad_root).get_children():
				var n3 := c as Node3D
				if n3 != null:
					s += "|p %s" % n3.position
	# Seams: the neighbour's heights along the edge are part of the result.
	for seam in seams:
		var hs := PackedFloat32Array()
		var x: float = seam.x0
		while x <= float(seam.x1):
			hs.append(snappedf(float((seam.height as Callable).call(x)), 0.01))
			x += cell * 4.0
		s += "|seam %s %s %s %s %s" % [seam.side, seam.x0, seam.x1, seam.band, hs]
	if not pad_root.is_empty() and has_node(pad_root):
		for c in get_node(pad_root).get_children():
			var n3 := c as Node3D
			if n3 != null and n3.has_meta("pad"):
				s += "|%s %s %f %s %s %s" % [n3.name, n3.position, n3.rotation.y, n3.get_meta("pad"), n3.get_meta("pad_y", NAN), n3.get_meta("pad_blend", 4.0)]
	return s.sha256_text()


## Grids already read, by key: the open world makes each ground more than once (its oracle, then the zone itself).
static var _grids := {}


func _load_cache(key: String) -> bool:
	if _grids.has(key):
		_take_grid(_grids[key])
		return true
	var f := FileAccess.open(_cache_path(key), FileAccess.READ)
	if f == null:
		return false
	var raw_size := int(f.get_64())
	var d: Variant = bytes_to_var(f.get_buffer(f.get_length() - 8).decompress(raw_size, FileAccess.COMPRESSION_ZSTD))
	if not (d is Dictionary) or d.get("key", "") != key:
		return false
	_grids[key] = d
	_take_grid(d)
	return true


func _take_grid(d: Dictionary) -> void:
	_h = d.h.duplicate()
	_rd = d.rd.duplicate()
	_rw = d.rw.duplicate()
	_td = d.td.duplicate()
	_vd = d.vd.duplicate()
	_wl = d.wl.duplicate()
	_vw = d.vw.duplicate()
	_pm = d.pm.duplicate()
	_rock = d.rock.duplicate()
	_fp = d.fp.duplicate()
	_road_lines = d.road_lines
	_river_line = d.river_line
	_water_mid = d.water_mid
	roads.clear()
	for p in d.roads:
		roads.append(p)
	tracks.clear()
	for p in d.tracks:
		tracks.append(p)


func _save_cache(key: String) -> void:
	var f := FileAccess.open(_cache_path(key), FileAccess.WRITE)
	if f == null:
		return
	var d := {"key": key, "h": _h, "rd": _rd, "rw": _rw, "td": _td, "vd": _vd, "wl": _wl, "vw": _vw, "pm": _pm,
		"rock": _rock, "fp": _fp, "road_lines": _road_lines, "river_line": _river_line, "water_mid": _water_mid,
		"roads": Array(roads), "tracks": Array(tracks)}
	var raw := var_to_bytes(d)
	f.store_64(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()


## Height before roads, used for road profiles (natural land only).
func _raw(x: float, z: float) -> float:
	var fx := clampf((x + _half) / cell, 0.0, _n - 1.0)
	var fz := clampf((z + _half) / cell, 0.0, _n - 1.0)
	if absf(x) > _half or absf(z) > _half:
		return land.natural(x, z)
	return _sample(_h, fx, fz)


func _densify(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	# Catmull-Rom through the control points, resampled every `step` meters.
	var out := PackedVector2Array()
	if pts.size() < 2:
		return pts
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		var steps := maxi(1, int(ceil(p1.distance_to(p2) / step)))
		for s in steps:
			var t := float(s) / steps
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[pts.size() - 1])
	return out


func _smooth(a: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(a.size())
	for i in a.size():
		var s := 0.0
		var wsum := 0.0
		for k in range(-r, r + 1):
			var j := clampi(i + k, 0, a.size() - 1)
			var w := exp(-float(k * k) / maxf(1.0, r * r * 0.5))
			s += a[j] * w
			wsum += w
		out[i] = s / wsum
	return out


## For every cell within `radius` of the line: the distance to it (_nd), the
## nearest segment (_ns, -1 = none) and where on that segment (_nt, 0..1).
## With stride > 1 the line is sampled every `stride` points (a coarser, faster
## measure for far cells; segment and position are mapped back to the full line)
## and only cells still unassigned (_ns < 0) are filled in.
func _nearest(full: PackedVector2Array, radius: float, stride := 1) -> void:
	var nn := _n * _n
	var fixed := PackedByteArray()
	var pts := full
	if stride > 1:
		fixed.resize(nn)
		for i in nn:
			fixed[i] = 1 if _ns[i] >= 0 else 0
			if _ns[i] < 0:
				_nd[i] = radius + 1.0
		pts = PackedVector2Array()
		for i in range(0, full.size(), stride):
			pts.append(full[i])
		if (full.size() - 1) % stride != 0:
			pts.append(full[full.size() - 1])
	else:
		_ns.fill(-1)
		_nd.fill(radius + 1.0)
	for si in pts.size() - 1:
		var a := pts[si]
		var b := pts[si + 1]
		var ab := b - a
		var len2 := maxf(ab.length_squared(), 0.0001)
		var x0 := maxi(0, int(floor((minf(a.x, b.x) - radius + _half) / cell)))
		var x1 := mini(_n - 1, int(ceil((maxf(a.x, b.x) + radius + _half) / cell)))
		var z0 := maxi(0, int(floor((minf(a.y, b.y) - radius + _half) / cell)))
		var z1 := mini(_n - 1, int(ceil((maxf(a.y, b.y) + radius + _half) / cell)))
		for iz in range(z0, z1 + 1):
			var pz := -_half + iz * cell
			for ix in range(x0, x1 + 1):
				var i := iz * _n + ix
				if stride > 1 and fixed[i] == 1:
					continue
				var px := -_half + ix * cell
				var t := clampf(((px - a.x) * ab.x + (pz - a.y) * ab.y) / len2, 0.0, 1.0)
				var qx := a.x + ab.x * t - px
				var qz := a.y + ab.y * t - pz
				var d := sqrt(qx * qx + qz * qz)
				if d < _nd[i]:
					_nd[i] = d
					if stride > 1:
						var ft := t * stride
						var k := mini(int(ft), stride - 1)
						_ns[i] = mini(si * stride + k, full.size() - 2)
						_nt[i] = clampf(ft - k, 0.0, 1.0)
					else:
						_ns[i] = si
						_nt[i] = t


func _carve_river() -> void:
	var r: Dictionary = land.river
	var ctrl: PackedVector2Array = r.points
	var line := _densify(ctrl, 2.0)
	# Per-point values follow the control points by arc length.
	var hw := PackedFloat32Array()
	var dep := PackedFloat32Array()
	var lvl := PackedFloat32Array()
	var bank := PackedFloat32Array()
	var ctrl_s := PackedFloat32Array([0.0])
	for i in range(1, ctrl.size()):
		ctrl_s.append(ctrl_s[i - 1] + ctrl[i].distance_to(ctrl[i - 1]))
	var s := 0.0
	for i in line.size():
		if i > 0:
			s += line[i].distance_to(line[i - 1])
		var f := s / maxf(ctrl_s[ctrl_s.size() - 1], 0.001) * ctrl_s[ctrl_s.size() - 1]
		var k := 0
		while k < ctrl_s.size() - 2 and ctrl_s[k + 1] < f:
			k += 1
		var t := clampf((f - ctrl_s[k]) / maxf(ctrl_s[k + 1] - ctrl_s[k], 0.001), 0.0, 1.0)
		var st := smoothstep(0.0, 1.0, t)
		hw.append(lerpf(r.half_widths[k], r.half_widths[k + 1], st))
		dep.append(lerpf(r.depths[k], r.depths[k + 1], st))
		lvl.append(lerpf(r.levels[k], r.levels[k + 1], t))
		bank.append(lerpf(r.banks[k], r.banks[k + 1], st))
	_river_line = {"pts": line, "hw": hw, "lvl": lvl}
	river = line
	river_width = 9.0
	var nn := _n * _n
	var bk := PackedFloat32Array()
	bk.resize(nn)
	var dp := PackedFloat32Array()
	dp.resize(nn)
	_vw.fill(5.0)
	_wl.fill(lvl[0])
	_nearest(line, 20.0)          # exact near the river ...
	_nearest(line, 60.0, 6)       # ... and a coarser measure for the far cells
	for i in nn:
		var si := _ns[i]
		if si < 0:
			continue
		var t := _nt[i]
		_vd[i] = _nd[i]
		_wl[i] = lerpf(lvl[si], lvl[si + 1], t)
		_vw[i] = lerpf(hw[si], hw[si + 1], t)
		bk[i] = lerpf(bank[si], bank[si + 1], t)
		dp[i] = lerpf(dep[si], dep[si + 1], t)
	# Cells farther away keep the water level of the nearest point on their column.
	for ix in _n:
		var last := lvl[0]
		for iz in _n:
			var i := iz * _n + ix
			if _ns[i] >= 0:
				last = _wl[i]
		for iz in _n:
			var i := iz * _n + ix
			if _ns[i] < 0:
				_wl[i] = last
	_water_mid = _sample(_wl, (0.0 + _half) / cell, (0.0 + _half) / cell)
	for i in nn:
		var d := _vd[i]
		var w := _vw[i]
		var b := bk[i]
		if d > w + b:
			continue
		var wl := _wl[i]
		var target: float
		if d <= w:
			var q := d / maxf(w, 0.1)
			target = wl - dp[i] * (1.0 - q * q) - 0.05
		else:
			target = wl - 0.05 + (d - w) * 0.25
		var tt := smoothstep(w, w + b, d)
		var h := _h[i]
		var carved := minf(h, target) if d <= w else lerpf(minf(h, target), h, tt)
		_h[i] = carved


func _rect_sd(p: Vector2, c: Vector2, half: Vector2, yaw: float) -> Vector2:
	# Returns (signed distance to the rectangle, position along its x axis 0..1).
	var q := (p - c).rotated(-yaw)
	var dx := absf(q.x) - half.x
	var dz := absf(q.y) - half.y
	var outside := Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()
	var inside := minf(maxf(dx, dz), 0.0)
	return Vector2(outside + inside, (q.x + half.x) / maxf(2.0 * half.x, 0.001))


func _apply_cut(c: Dictionary, pre: PackedFloat32Array) -> void:
	var center: Vector2 = c.center
	var half: Vector2 = c.half
	var yaw := deg_to_rad(float(c.get("yaw", 0.0)))
	var edge := float(c.get("edge", 1.5))
	var fl := float(c.floor)
	var fl_end := float(c.get("floor_end", fl))
	var mode: String = c.get("mode", "carve")
	var rock := float(c.get("rock", 0.6))
	var rough := float(c.get("rough", 0.0))
	# Rounded corners (meters): no spikes where two steep cut walls meet.
	var round_r := clampf(float(c.get("round", 0.0)), 0.0, maxf(0.0, minf(half.x, half.y) - 0.5))
	var reach := half.length() + edge + 2.0 + rough
	var x0 := maxi(0, int((center.x - reach + _half) / cell))
	var x1 := mini(_n - 1, int((center.x + reach + _half) / cell) + 1)
	var z0 := maxi(0, int((center.y - reach + _half) / cell))
	var z1 := mini(_n - 1, int((center.y + reach + _half) / cell) + 1)
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var p := Vector2(-_half + ix * cell, -_half + iz * cell)
			var sd := _rect_sd(p, center, half - Vector2(round_r, round_r), yaw)
			sd.x -= round_r
			# Ragged, quarried edges instead of a ruler-straight box.
			sd.x += _noise.get_noise_2d(p.x * 9.0 + 300.0, p.y * 9.0) * rough + _noise.get_noise_2d(p.x * 31.0, p.y * 31.0 + 70.0) * rough * 0.35
			var m := 1.0 - smoothstep(-edge, 0.0, sd.x)
			if m <= 0.0:
				continue
			var i := iz * _n + ix
			var f := lerpf(fl, fl_end, clampf(sd.y, 0.0, 1.0))
			if mode == "carve":
				_h[i] = lerpf(_h[i], minf(_h[i], f), m)
			else:  # "fill": raise to the floor, never above the original land
				_h[i] = lerpf(_h[i], minf(pre[i], maxf(_h[i], f)), m)
			_rock[i] = maxf(_rock[i], rock * m)


func _apply_field(f: Dictionary) -> void:
	var poly: PackedVector2Array = f.poly
	if f.get("kind", "plough") != "plough":
		return
	var dir := Vector2.from_angle(deg_to_rad(float(f.get("dir", 0.0))))
	var across := dir.orthogonal()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	for iz in range(maxi(0, int((lo.y + _half) / cell)), mini(_n - 1, int((hi.y + _half) / cell) + 1) + 1):
		for ix in range(maxi(0, int((lo.x + _half) / cell)), mini(_n - 1, int((hi.x + _half) / cell) + 1) + 1):
			var p := Vector2(-_half + ix * cell, -_half + iz * cell)
			if not Geometry2D.is_point_in_polygon(p, poly):
				continue
			# Distance to the field's edge: a 3 m headland of plain ground.
			var e := INF
			for k in poly.size():
				e = minf(e, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])))
			var m := smoothstep(1.0, 4.0, e)
			var stripe := 0.5 + 0.5 * sin(p.dot(across) * TAU / 4.5)
			var i := iz * _n + ix
			_h[i] += (stripe - 0.5) * 0.3 * m
			_fp[i] = maxf(_fp[i], m * (0.55 + 0.45 * stripe))


func _apply_pad(center: Vector2, half: Vector2, yaw: float, blend: float, y: float, round_pad: bool) -> void:
	var margin := 0.8
	# Target height: the mean of the ground over the footprint.
	if is_nan(y):
		var sum := 0.0
		var cnt := 0
		for gz in range(-2, 3):
			for gx in range(-2, 3):
				var q := Vector2(gx / 2.0 * half.x, gz / 2.0 * half.y)
				if round_pad and q.length() > half.x:
					continue
				var w := center + q.rotated(yaw)
				sum += _raw(w.x, w.y)
				cnt += 1
		y = sum / maxf(cnt, 1)
	var reach := half.length() + margin + blend + 1.0
	var x0 := maxi(0, int((center.x - reach + _half) / cell))
	var x1 := mini(_n - 1, int((center.x + reach + _half) / cell) + 1)
	var z0 := maxi(0, int((center.y - reach + _half) / cell))
	var z1 := mini(_n - 1, int((center.y + reach + _half) / cell) + 1)
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var p := Vector2(-_half + ix * cell, -_half + iz * cell)
			var sd: float
			if round_pad:
				sd = p.distance_to(center) - half.x
			else:
				sd = _rect_sd(p, center, half, yaw).x
			var m := 1.0 - smoothstep(margin, margin + blend, sd)
			if m <= 0.0:
				continue
			var i := iz * _n + ix
			_h[i] = lerpf(_h[i], y, m)
			if not round_pad:
				_pm[i] = maxf(_pm[i], 1.0 - smoothstep(0.5, 3.5, sd))


func _backdrop_height(x: float, z: float) -> float:
	if land == null:
		return 0.0
	var h: float = land.natural(x, z)
	# Rivers continue beyond the edge.
	if not _river_line.is_empty():
		var p := Vector2(x, z)
		var pts: PackedVector2Array = _river_line.pts
		var best := INF
		var bi := 0
		var a := pts[0]
		var b := pts[pts.size() - 1]
		# The river only leaves the square at its two ends.
		for end_i in [0, pts.size() - 1]:
			var e := pts[end_i]
			var dir := (e - pts[end_i + (4 if end_i == 0 else -4)]).normalized()
			var far := e + dir * 400.0
			var q := Geometry2D.get_closest_point_to_segment(p, e, far)
			var d := q.distance_to(p)
			if d < best:
				best = d
				bi = end_i
		var hw: float = _river_line.hw[bi]
		var lvl: float = _river_line.lvl[bi]
		if best < hw + 10.0:
			var tt := smoothstep(hw, hw + 10.0, best)
			h = lerpf(minf(h, lvl - 0.8), h, tt)
	return h


# ---- meshes -------------------------------------------------------------------

func _rebuild() -> void:
	_rebuild_queued = false
	if not is_inside_tree():
		return
	var t0 := Time.get_ticks_msec()
	_bake()
	if not _grid_ready:
		return
	_load_holes()
	if _built:
		_built.queue_free()
	# Built before with the same land, settings and neighbours: load that (BakeScene).
	var skey := scene_key()
	var held := BakeScene.load_holder(scene_kind(), skey) as Node3D
	if held:
		_built = held
		add_child(_built)
		_quarry_layer()
		print("SculptedTerrain: loaded %dx%d in %d ms" % [_n, _n, Time.get_ticks_msec() - t0])
		return
	_built = Node3D.new()
	_built.name = "Built"
	var t_bake := Time.get_ticks_msec() - t0
	# Ground mesh in chunks (so off-screen parts are skipped when drawing). Farther
	# chunks are drawn with every 2nd, then every 4th, grid cell. The meshes only
	# change with the grid, so they come from the disk cache when it is current.
	var lods: Array = [1] if DisplayServer.get_name() == "headless" else [1, 2, 4]
	var gk := _cache_key()
	var mkey := "" if gk == "" else BakeCache.key([], [gk, lods, LOD1_FROM, LOD2_FROM])
	var saved: Variant = BakeCache.fetch("terrain_mesh_%s_%s" % [zone_id, name], mkey)
	var from_cache := saved is Array
	var made: Array = []
	if not from_cache:
		_bake_extra()
	var t_extra := Time.get_ticks_msec() - t0 - t_bake
	var chunk := 52
	var j := 0
	var gr := _grid_rect()   # only the playable ground (trimmed sides are the next zone's)
	var c0 := gr.position.x
	while c0 < gr.end.x:
		var r0 := gr.position.y
		while r0 < gr.end.y:
			var c1 := mini(c0 + chunk, gr.end.x)
			var r1 := mini(r0 + chunk, gr.end.y)
			for step: int in lods:
				var arrays: Array = saved[j] if from_cache else _chunk_arrays(c0, r0, c1, r1, step)
				j += 1
				if not from_cache:
					made.append(arrays)
				var mi := _chunk_instance(arrays, step)
				if lods.size() > 1:
					match step:
						1:
							mi.visibility_range_end = LOD1_FROM
						2:
							mi.visibility_range_begin = LOD1_FROM - 10.0
							mi.visibility_range_end = LOD2_FROM
						_:
							mi.visibility_range_begin = LOD2_FROM - 10.0
				_built.add_child(mi)
			r0 += chunk
		c0 += chunk
	if not from_cache:
		BakeCache.store("terrain_mesh_%s_%s" % [zone_id, name], mkey, made)
	# Collision: a height field (fast and exact for this grid).
	var body := StaticBody3D.new()
	var hs := HeightMapShape3D.new()
	hs.map_width = _n
	hs.map_depth = _n
	hs.map_data = _collision_heights()
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3(cell, 1.0, cell)
	body.add_child(cs)
	var patch := _hole_patch_shape()
	if patch != null:
		var pcs := CollisionShape3D.new()
		pcs.shape = patch
		body.add_child(pcs)
	_built.add_child(body)
	_built.add_child(_water_mesh())
	if land.get("brook") != null:
		_built.add_child(_brook())
	if DisplayServer.get_name() != "headless":
		_built.add_child(_backdrop_mesh())
	BakeScene.save(_built, scene_kind(), skey)
	add_child(_built)
	_quarry_layer()
	print("SculptedTerrain: built %dx%d in %d ms (grid %d, ground extras %d, meshes %d)" % [_n, _n, Time.get_ticks_msec() - t0, t_bake, t_extra, Time.get_ticks_msec() - t0 - t_bake - t_extra])


## The Gullet's quarry wears its own rock and stony ground (terrain_pbr.gdshader, `quarry_on`; art pass 2026-12-29). Only the
## Tithelands: the scans go on the shared material (copied with it by the land script), the switch on the chunks that reach the quarry.
func _quarry_layer() -> void:
	var m := material as ShaderMaterial
	if m == null or Engine.is_editor_hint() or land_script == null or not land_script.resource_path.ends_with("tithelands_land.gd"):
		return
	var dir := "res://assets/quarry_mouth/polyhaven/"
	for t: Array in [["q_rock", "rock_face_03", "diff"], ["q_rock_n", "rock_face_03", "nor"], ["q_rock_arm", "rock_face_03", "arm"],
			["q_pale", "rock_08", "diff"], ["q_pale_n", "rock_08", "nor"], ["q_earth", "rocks_ground_02", "diff"],
			["q_earth_n", "rocks_ground_02", "nor"], ["q_grit", "rock_ground_02", "diff"], ["q_grit_n", "rock_ground_02", "nor"]]:
		m.set_shader_parameter(t[0], load(dir + "%s/%s_%s.jpg" % [t[1], t[1], t[2]]))
	var reach := Rect2(-180.0, -131.0, 68.0, 60.0)   # zone metres: the shader's mask (quarry_centre, quarry_half) and its soft edge
	for mi: MeshInstance3D in _built.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b := mi.mesh.get_aabb()
		if reach.intersects(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)):
			mi.set_instance_shader_parameter(&"quarry_on", 1.0)


## The playable ground as grid lines (first and last column and row).
func _grid_rect() -> Rect2i:
	var r := rect()
	var a := Vector2i(roundi((r.position.x + _half) / cell), roundi((r.position.y + _half) / cell))
	var b := Vector2i(roundi((r.end.x + _half) / cell), roundi((r.end.y + _half) / cell))
	return Rect2i(a, b - a)


## The saved copy of the built ground (BakeScene): what kind, and its key (everything the
## meshes, collision, water and backdrop depend on; "" = not cached). The grid itself is
## baked first (from its own cache), so this can be asked before the terrain is in the tree.
func scene_kind() -> String:
	return "terrain_%s_%s" % [zone_id, name]


func scene_key() -> String:
	if not _grid_ready:
		_bake()
	var gk := _cache_key()
	if gk == "":
		return ""
	var lods: Array = [1] if DisplayServer.get_name() == "headless" else [1, 2, 4]
	return BakeCache.key(["res://game/world/sculpted_terrain.gd", "res://game/world/bake_scene.gd"],
			[gk, lods, LOD1_FROM, LOD2_FROM, str(neighbours), DisplayServer.get_name() == "headless"])


## One chunk of ground at the given LOD: step 1 = every grid cell, 2 = every other
## cell, 4 = every fourth. Coarser versions sit a hair lower and get a skirt so
## the seams against neighbours of another detail level stay closed.
func _chunk_mesh(cx0: int, cz0: int, cx1: int, cz1: int, step := 1) -> MeshInstance3D:
	return _chunk_instance(_chunk_arrays(cx0, cz0, cx1, cz1, step), step)


func _chunk_instance(arrays: Array, step: int) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	if step > 1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if step > 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


func _chunk_arrays(cx0: int, cz0: int, cx1: int, cz1: int, step := 1) -> Array:
	var xs := PackedInt32Array()
	var zs := PackedInt32Array()
	var k := cx0
	while k < cx1:
		xs.append(k)
		k += step
	xs.append(cx1)
	k = cz0
	while k < cz1:
		zs.append(k)
		k += step
	zs.append(cz1)
	var w := xs.size()
	var hgt := zs.size()
	var lower := 0.0 if step == 1 else 0.15 * step
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	for iz in zs:
		for ix in xs:
			var i := iz * _n + ix
			var v := Vector3(-_half + ix * cell, _h[i] - lower, -_half + iz * cell)
			verts.append(v)
			var hl := _h[i - 1] if ix > 0 else _h[i]
			var hr := _h[i + 1] if ix < _n - 1 else _h[i]
			var hu := _h[i - _n] if iz > 0 else _h[i]
			var hd := _h[i + _n] if iz < _n - 1 else _h[i]
			var nrm := Vector3(hl - hr, 2.0 * cell, hu - hd).normalized()
			norms.append(nrm)
			var slope := Vector2(hr - hl, hd - hu).length() / (2.0 * cell)
			cols.append(_weights_at(i, v, slope))
			var ex := _extra_at(ix, iz)
			uvs.append(Vector2(ex.x, ex.y))
			# UV2.y: distance from the road centre (meters) for wheel ruts; +100 marks a lane (grass strip).
			uv2s.append(Vector2(ex.z, _rd[i] + (100.0 if _rw[i] < 2.4 else 0.0)))
	var idx := PackedInt32Array()
	for z in hgt - 1:
		for x in w - 1:
			var a := z * w + x
			var b := a + 1
			var c := a + w
			var d := c + 1
			if _holes.is_empty():
				idx.append_array([a, b, d, a, d, c])
			else:
				if not _tri_in_hole(verts[a], verts[b], verts[d]):
					idx.append_array([a, b, d])
				if not _tri_in_hole(verts[a], verts[d], verts[c]):
					idx.append_array([a, d, c])
	if step > 1:
		# Skirt: a strip dropping 2 m down along all four edges of the chunk.
		var edge: Array = []
		for x in w:
			edge.append(x)
		var first := edge.size()
		for x in w:
			edge.append((hgt - 1) * w + x)
		for z in hgt:
			edge.append(z * w)
		for z in hgt:
			edge.append(z * w + w - 1)
		var runs := [[0, w], [first, w], [first * 2, hgt], [first * 2 + hgt, hgt]]
		for run in runs:
			var base := verts.size()
			for j in run[1]:
				var src: int = edge[run[0] + j]
				verts.append(verts[src] + Vector3.DOWN * 2.0)
				norms.append(norms[src])
				cols.append(cols[src])
				uvs.append(uvs[src])
				uv2s.append(uv2s[src])
			for j in run[1] - 1:
				var a2: int = edge[run[0] + j]
				var b2: int = edge[run[0] + j + 1]
				var c2: int = base + j
				var d2: int = base + j + 1
				idx.append_array([a2, b2, d2, a2, d2, c2, a2, d2, b2, a2, c2, d2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


## A small brook (land.brook): a shallow water ribbon laid along its carved bed,
## sampled every 3 m so it follows the ground down to the river. Wading slows a little.
func _brook() -> Node3D:
	var line: PackedVector2Array = _densify(land.get("brook"), 3.0)
	var pts := PackedVector3Array()
	var last := INF
	for p in line:
		# Lowest point within half a meter (the bed), never flowing uphill.
		var y := minf(height_at(p.x, p.y), minf(height_at(p.x + 0.5, p.y), height_at(p.x, p.y + 0.5)))
		y = minf(y + 0.3, last)
		last = y
		pts.append(Vector3(p.x, y, p.y))
	var ws := WaterStream.new()
	ws.name = "Brook"
	ws.points = pts
	ws.width = 1.9
	ws.wade_speed = 0.85
	var n1 := FastNoiseLite.new()
	n1.frequency = 0.03
	n1.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.noise = n1
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	nt.seamless = true
	var n2 := FastNoiseLite.new()
	n2.frequency = 0.025
	n2.seed = 9
	var nn := NoiseTexture2D.new()
	nn.noise = n2
	nn.seamless = true
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/world/shaders/cave_water.gdshader")
	sm.set_shader_parameter("normal_tex", nt)
	sm.set_shader_parameter("noise_tex", nn)
	sm.set_shader_parameter("shallow", Color(0.16, 0.22, 0.2))
	ws.shader_material = sm
	return ws


var _extra := PackedVector3Array()  # per 2 m cell: (leaf litter, sandstone, worked stone), each 0..1
var _extra_n := 0


## Extra ground data from the land script, sampled every 2 m: how much leaf
## litter lies there (under the canopy) and how much the rock is sandstone
## rather than limestone. Goes into the ground mesh's UV for the shader.
func _bake_extra() -> void:
	_extra_n = _n / 2 + 1
	_extra.resize(_extra_n * _extra_n)
	var has := land != null and land.has_method("ground_extra")
	for jz in _extra_n:
		for jx in _extra_n:
			var x := -_half + jx * 2.0 * cell
			var z := -_half + jz * 2.0 * cell
			var e: Variant = land.call("ground_extra", x, z) if has else Vector3.ZERO
			_extra[jz * _extra_n + jx] = Vector3(e.x, e.y, 0.0) if e is Vector2 else e


func _extra_at(ix: int, iz: int) -> Vector3:
	if _extra.is_empty():
		return Vector3.ZERO
	return _extra[mini(iz / 2, _extra_n - 1) * _extra_n + mini(ix / 2, _extra_n - 1)]


func _weights_at(i: int, v: Vector3, slope: float) -> Color:
	var mud := clampf(_noise.get_noise_2d(v.x * 4.0, v.z * 4.0) * 0.8 + 0.2, 0.0, 1.0) * 0.45
	var hw := _rw[i]
	var road := 1.0 - smoothstep(hw * 0.55, hw * 1.05 + 0.3, _rd[i])
	road = maxf(road, (1.0 - smoothstep(0.5, 1.25, _td[i])) * 0.85)
	var bank := 1.0 - smoothstep(_vw[i] * 0.9, _vw[i] * 1.6 + 1.5, _vd[i])
	mud = maxf(mud, bank)
	mud = maxf(mud, _pm[i] * 0.85)
	mud = maxf(mud, _fp[i] * 0.95)
	var p := Vector2(v.x, v.z)
	for c in clearings:
		var d := Vector2(c.x, c.y).distance_to(p)
		mud = maxf(mud, (1.0 - smoothstep(c.z * 0.55, c.z, d)) * 0.9)
	var rock := maxf(smoothstep(0.6, 1.0, slope), _rock[i])
	if v.y < _wl[i] - 0.6 and _vd[i] < _vw[i] * 1.2:
		rock = maxf(rock, 0.35)  # stony riverbed
	var grass := maxf(0.0, 1.0 - mud - road)
	return Color(grass * (1.0 - rock), mud * (1.0 - rock), road * (1.0 - rock), rock)


func _ground_weights(v: Vector3, slope: float) -> Color:
	if not _grid_ready or absf(v.x) > _half or absf(v.z) > _half:
		return super._ground_weights(v, slope)
	var ix := clampi(int(round((v.x + _half) / cell)), 0, _n - 1)
	var iz := clampi(int(round((v.z + _half) / cell)), 0, _n - 1)
	return _weights_at(iz * _n + ix, v, slope)


func _water_mesh() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: PackedVector2Array = _river_line.pts
	var hw: PackedFloat32Array = _river_line.hw
	var lvl: PackedFloat32Array = _river_line.lvl
	# Extend both ends beyond the edge so the river runs off into the backdrop.
	var ext_pts := PackedVector2Array()
	var ext_hw := PackedFloat32Array()
	var ext_lvl := PackedFloat32Array()
	var d0 := (pts[0] - pts[4]).normalized()
	for k in range(6, 0, -1):
		ext_pts.append(pts[0] + d0 * 20.0 * k)
		ext_hw.append(hw[0])
		ext_lvl.append(lvl[0] - 0.8)
	ext_pts.append_array(pts)
	ext_hw.append_array(hw)
	ext_lvl.append_array(lvl)
	var last := pts.size() - 1
	var d1 := (pts[last] - pts[last - 4]).normalized()
	for k in range(1, 7):
		ext_pts.append(pts[last] + d1 * 20.0 * k)
		ext_hw.append(hw[last])
		ext_lvl.append(lvl[last] - 0.8)
	for i in ext_pts.size() - 1:
		var p0 := ext_pts[i]
		var p1 := ext_pts[i + 1]
		var dir0 := (ext_pts[mini(i + 1, ext_pts.size() - 1)] - ext_pts[maxi(i - 1, 0)]).normalized()
		var dir1 := (ext_pts[mini(i + 2, ext_pts.size() - 1)] - ext_pts[i]).normalized()
		var n0 := dir0.orthogonal() * ext_hw[i] * 1.15
		var n1 := dir1.orthogonal() * ext_hw[i + 1] * 1.15
		var v0 := Vector3(p0.x - n0.x, ext_lvl[i], p0.y - n0.y)
		var v1 := Vector3(p0.x + n0.x, ext_lvl[i], p0.y + n0.y)
		var v2 := Vector3(p1.x - n1.x, ext_lvl[i + 1], p1.y - n1.y)
		var v3 := Vector3(p1.x + n1.x, ext_lvl[i + 1], p1.y + n1.y)
		for v in [v0, v2, v1, v1, v2, v3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = st.commit()
	water.material_override = water_material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return water


## Is this point (zone metres, outside the playable square) nearer a loaded neighbour's square
## than this zone's? Then the neighbour's ground or backdrop is drawn there, not ours.
func _neighbour_side(p: Vector2) -> bool:
	var own := outside(p.x, p.y)
	for r in neighbours:
		var c := r.get_center()
		var out := maxf(absf(p.x - c.x) - r.size.x * 0.5, absf(p.y - c.y) - r.size.y * 0.5)
		if out < own:
			return true
	return false


## Lower-detail land beyond the playable square: the horizon.
func _backdrop_mesh() -> MeshInstance3D:
	var step := 4.0
	var ring := int(backdrop / step)
	var inner := int(round(size / step))
	var m := inner + 2 * ring + 1
	var start := -_half - ring * step
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(m * m)
	cols.resize(m * m)
	for iz in m:
		for ix in m:
			var x := start + ix * step
			var z := start + iz * step
			var on_inner := absf(x) <= _half + 0.01 and absf(z) <= _half + 0.01
			var y: float
			if on_inner:
				y = height_at(clampf(x, -_half, _half), clampf(z, -_half, _half)) - 0.15
			else:
				y = _backdrop_height(x, z)
			verts[iz * m + ix] = Vector3(x, y, z)
	for iz in m:
		for ix in m:
			var i := iz * m + ix
			var v := verts[i]
			var hr := verts[i + 1].y if ix < m - 1 else v.y
			var hd := verts[i + m].y if iz < m - 1 else v.y
			var slope := Vector2(hr - v.y, hd - v.y).length() / step
			var road := 0.0
			for d in _road_lines:
				var pts: PackedVector2Array = d.pts
				for e in [pts[0], pts[pts.size() - 1]]:
					if absf(e.x) > _half - 4.0 or absf(e.y) > _half - 4.0:
						if Vector2(v.x, v.z).distance_to(e) < 400.0:
							var dir: Vector2 = (e - (pts[4] if e == pts[0] else pts[pts.size() - 5])).normalized()
							var q := Geometry2D.get_closest_point_to_segment(Vector2(v.x, v.z), e, e + dir * 400.0)
							road = maxf(road, 1.0 - smoothstep(1.5, 4.0, q.distance_to(Vector2(v.x, v.z))))
			var rock := smoothstep(0.6, 1.0, slope)
			var grass := maxf(0.0, 1.0 - road - 0.25)
			cols[i] = Color(grass * (1.0 - rock), 0.25 * (1.0 - rock), road * (1.0 - rock), rock)
	var idx := PackedInt32Array()
	var pr := rect()
	for iz in m - 1:
		for ix in m - 1:
			var x := start + ix * step
			var z := start + iz * step
			# Skip quads inside the playable square (the real ground is there).
			if x >= pr.position.x - 0.01 and x + step <= pr.end.x + 0.01 and z >= pr.position.y - 0.01 and z + step <= pr.end.y + 0.01:
				continue
			if _neighbour_side(Vector2(x + step * 0.5, z + step * 0.5)):
				continue
			var a := iz * m + ix
			idx.append_array([a, a + 1, a + m + 1, a, a + m + 1, a + m])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Backdrop"
	mi.mesh = st.commit()
	mi.material_override = material
	return mi


# ---- map ----------------------------------------------------------------------

func map_image(px := 256) -> Image:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var step := size / px
	for j in px:
		for i in px:
			var x := -_half + (i + 0.5) * step
			var z := -_half + (j + 0.5) * step
			var h := height_at(x, z)
			var dx := height_at(x + step, z) - h
			var dz := height_at(x, z + step) - h
			var slope := Vector2(dx, dz).length() / step
			var w := _ground_weights(Vector3(x, h, z), slope)
			var c := Color(0.24, 0.27, 0.16) * w.r + Color(0.24, 0.2, 0.15) * w.g + Color(0.33, 0.28, 0.21) * w.b + Color(0.36, 0.35, 0.33) * w.a
			if river_distance(x, z) < _sample(_vw, (x + _half) / cell, (z + _half) / cell) and h < water_level_at(x, z):
				c = Color(0.2, 0.26, 0.3)
			var shade := clampf(1.0 + (-dx - dz) * 0.35, 0.55, 1.45)
			c = Color(c.r * shade, c.g * shade, c.b * shade).lightened(0.12)
			img.set_pixel(i, j, c)
	return img


# ---- holes (doorways through the ground) ----------------------------------------------------
# land.holes: [{"x0","z0","x1","z1"}] rectangles (world meters) where the ground surface is
# left out so a tunnel can pass through a cliff (the quarry descent). Ground triangles whose
# centre is inside a rectangle are dropped from the drawn mesh. For collision, the height
# field marks every grid point of those cells as a hole (Jolt then drops all triangles touching
# them) and the surrounding triangles are put back, minus the ones inside the rectangle,
# as a small separate shape.

var _holes: Array = []


func _load_holes() -> void:
	_holes = []
	var h: Variant = land.get("holes")
	if h is Array:
		_holes = h


func _tri_in_hole(a: Vector3, b: Vector3, c: Vector3) -> bool:
	var cx := (a.x + b.x + c.x) / 3.0
	var cz := (a.z + b.z + c.z) / 3.0
	for r: Dictionary in _holes:
		if cx >= r.x0 and cx <= r.x1 and cz >= r.z0 and cz <= r.z1:
			return true
	return false


func _hole_cell_range(r: Dictionary) -> Array:
	# Grid cells (min ix, min iz, max ix, max iz) whose triangle centres can fall inside the rectangle.
	return [maxi(0, int(floor((r.x0 + _half) / cell)) - 1), maxi(0, int(floor((r.z0 + _half) / cell)) - 1),
			mini(_n - 2, int(floor((r.x1 + _half) / cell)) + 1), mini(_n - 2, int(floor((r.z1 + _half) / cell)) + 1)]


## Height-field data for collision: NaN where a hole rectangle touches a cell.
func _collision_heights() -> PackedFloat32Array:
	var gr := _grid_rect()
	var whole := gr == Rect2i(0, 0, _n - 1, _n - 1)
	if _holes.is_empty() and whole:
		return _h
	var d := _h.duplicate()
	if not whole:  # no ground to stand on past the trimmed sides: the next zone's is there
		for iz in _n:
			for ix in _n:
				if ix < gr.position.x or ix > gr.end.x or iz < gr.position.y or iz > gr.end.y:
					d[iz * _n + ix] = NAN
	for r: Dictionary in _holes:
		var cr := _hole_cell_range(r)
		for iz in range(cr[1], cr[3] + 1):
			for ix in range(cr[0], cr[2] + 1):
				var tri_a := Vector3(-_half + (ix + 0.5) * cell, 0, -_half + (iz + 0.5) * cell)
				if _tri_in_hole(tri_a, tri_a, tri_a) or _cell_touches_hole(ix, iz):
					for dz in 2:
						for dx in 2:
							d[(iz + dz) * _n + ix + dx] = NAN
	return d


func _cell_touches_hole(ix: int, iz: int) -> bool:
	var v := _cell_tris(ix, iz)
	for i in range(0, v.size(), 3):
		if _tri_in_hole(v[i], v[i + 1], v[i + 2]):
			return true
	return false


func _cell_tris(ix: int, iz: int) -> PackedVector3Array:
	var p := func(x: int, z: int) -> Vector3:
		return Vector3(-_half + x * cell, _h[z * _n + x], -_half + z * cell)
	var a: Vector3 = p.call(ix, iz)
	var b: Vector3 = p.call(ix + 1, iz)
	var c: Vector3 = p.call(ix, iz + 1)
	var dd: Vector3 = p.call(ix + 1, iz + 1)
	return PackedVector3Array([a, b, dd, a, dd, c])


## The ground around a hole, put back as triangles minus those inside the hole rectangle.
func _hole_patch_shape() -> ConcavePolygonShape3D:
	if _holes.is_empty():
		return null
	var faces := PackedVector3Array()
	for r: Dictionary in _holes:
		var cr := _hole_cell_range(r)
		for iz in range(maxi(0, cr[1] - 1), mini(_n - 2, cr[3] + 1) + 1):
			for ix in range(maxi(0, cr[0] - 1), mini(_n - 2, cr[2] + 1) + 1):
				var t := _cell_tris(ix, iz)
				for i in range(0, 6, 3):
					if not _tri_in_hole(t[i], t[i + 1], t[i + 2]):
						faces.append_array(PackedVector3Array([t[i], t[i + 1], t[i + 2]]))
	if faces.is_empty():
		return null
	var s := ConcavePolygonShape3D.new()
	s.set_faces(faces)
	s.backface_collision = true
	return s
