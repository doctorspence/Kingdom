extends RefCounted
## Damp (Gullet area 8, round 3): everything wet that sits ON the rock or the floor. Mud and sediment banks along the
## stream, bank stones and flat crossing stones, wet rock where the stream touches a wall, the spring's seep stain, the
## dark wet streaks beside the three falls, puddles in low spots, and a few drips.
## Look only. Every piece is a non-solid mesh or a tiny particle emitter; nothing here touches walking collision, the
## stream's path/width/slow or its trigger boxes (game/world/water_stream.gd).
## The wall and floor shapes only exist once the rough rock's collision is built (a few frames after _ready), so this
## waits for it like the lantern ropes do, then lays the surfaces by ray: each decal vertex sits on the real rock.
## All the wet surfaces are one mesh with one shader (one draw call); the stones are one merged mesh.

const SHADER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Wet ground and wet rock decals. Vertex colour: r = standing water (puddle sheen), g = wall (streaky, cool, dark),
// b = how far from the waterline (0 = dark wet mud, 1 = damp dirt), a = how much of it.
// The mesh is pushed a hair toward the camera so it never z-fights with the lumpy rock under it.
uniform float push = 0.04;
varying vec3 wp;
varying vec4 vc;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 tc = normalize(CAMERA_POSITION_WORLD - w);
	VERTEX += (vec4(tc, 0.0) * MODEL_MATRIX).xyz * push;
	wp = w;
	vc = COLOR;
}

void fragment() {
	float wallk = vc.g;
	vec2 fl = mix(wp.xz, vec2(wp.x + wp.z, wp.y), wallk);
	float n = vn(fl * 2.6) * 0.6 + vn(fl * 8.5 + 3.0) * 0.4;
	// Wall: long vertical streaks that break up. Floor: soft blotches.
	float streak = smoothstep(0.22, 0.7, vn(vec2((wp.x + wp.z) * 6.0, wp.y * 0.7 + 2.0)) * 0.7 + vn(vec2((wp.x + wp.z) * 17.0, wp.y * 1.3)) * 0.3);
	float a = vc.a * (0.75 + 0.5 * n);
	a *= mix(1.0, 0.35 + 0.8 * streak, wallk);
	// Stream bank (wallk = 0, no puddle): b < 0.2 under the water, a pale sediment line at the waterline (0.2-0.34),
	// then dark glossy wet mud, then damp dirt out at b = 1.
	float wetk = 1.0 - smoothstep(0.38, 0.85, vc.b);
	vec3 mud = mix(vec3(0.045, 0.033, 0.024), vec3(0.1, 0.08, 0.057), smoothstep(0.45, 1.0, vc.b)) * (0.8 + 0.5 * n);
	float sed = smoothstep(0.17, 0.23, vc.b) * (1.0 - smoothstep(0.27, 0.36, vc.b)) * (1.0 - wallk) * (1.0 - vc.r);
	mud = mix(mud, vec3(0.34, 0.28, 0.2) * (0.75 + 0.5 * n), sed * 0.9);
	vec3 rock = vec3(0.036, 0.044, 0.052) * (0.8 + 0.5 * n);
	vec3 water = vec3(0.016, 0.03, 0.04);
	ALBEDO = mix(mix(mud, rock, wallk), water, vc.r);
	ROUGHNESS = mix(mix(mix(0.8, 0.1, wetk * (1.0 - sed)), 0.12, wallk), 0.05, vc.r);
	SPECULAR = mix(0.55, 0.95, max(max(vc.r, wallk), wetk * 0.8));
	ALPHA = clamp(a, 0.0, mix(0.94, 0.86, vc.r));
}
"""

var g: Gullet

var _space: PhysicsDirectSpaceState3D
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
# The merged wet surfaces.
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
# The merged stones.
var _stones := SurfaceTool.new()
var _stone_meshes: Array[ArrayMesh] = []
var _stone_count := 0
# The stream, sampled like WaterStream's ribbon: [pos, side, half width, taper, dist]
var _rows: Array = []
var _stream_total := 0.0


# Kept clear (round 3 QA guardrails, tests/qa_water_guard.gd): the walked routes (gullet_walk_check) and the powder barrels.
const WALK_ROUTES := [
	[[-58, 25], [-44, 25], [-27, 25], [-27, 13], [-39, 13], [-39, -5], [-20, -5], [0, -5], [20, -5]],
	[[20, -5], [27, -2], [40, 0], [60, 0]],
	[[-27, 13], [-18, 13], [-18, 7]],
	[[0, -5], [14, 2], [17, 14], [20, 16]],
]
const WALK_CLEAR := 0.6
const BARREL_CLEAR := 4.6
const WATER_Y := 0.06
var _barrels: Array[Vector2] = []
var _spawns: Array[Vector2] = []
const FORD_XS := [18.0, 52.5, 63.0]


func _find_barrels() -> void:
	var spawn_holder := g.get_node_or_null(^"Spawns")
	if spawn_holder != null:
		for m in spawn_holder.get_children():
			if m is Node3D:
				var sp := g.to_local((m as Node3D).global_position)
				_spawns.append(Vector2(sp.x, sp.z))
	var holder := g.get_node_or_null(^"Barrels")
	if holder == null:
		return
	for b in holder.get_children():
		if b is Node3D:
			var p := g.to_local((b as Node3D).global_position)
			_barrels.append(Vector2(p.x, p.z))


## True when a piece reaching `reach` metres round (x, z) stays off the walk lines and away from the barrels
## (BARREL_CLEAR for anything that may stand above knee height; flat floor-level stones pass a smaller one).
func _clear_of(x: float, z: float, reach: float, check_walk := true, barrel_clear := BARREL_CLEAR) -> bool:
	var p := Vector2(x, z)
	for b in _barrels:
		if p.distance_to(b) < barrel_clear + reach:
			return false
	if check_walk:
		# Bank stones and pebbles also keep off the fords (only the flat stepping stones go there) and the spawns.
		for fx: float in FORD_XS:
			if absf(x - fx) < 2.0 + reach:
				return false
		for s in _spawns:
			if p.distance_to(s) < 1.2 + reach:
				return false
		for r in WALK_ROUTES:
			for k in (r as Array).size() - 1:
				var a := Vector2(r[k][0], r[k][1])
				var c := Vector2(r[k + 1][0], r[k + 1][1])
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, c)) < WALK_CLEAR + reach:
					return false
	return true


func _init(gullet: Gullet) -> void:
	g = gullet


## Called once at the end of Gullet._ready.
func start() -> void:
	g.set_meta(&"gullet_damp", self)  # keeps this object alive while it waits for the rock collision
	_build()


func _build() -> void:
	for i in 150:
		await g.get_tree().physics_frame
		if i >= 6 and g._rough_collision_ready():
			break
	for i in 4:
		await g.get_tree().physics_frame
	if not g.is_inside_tree():
		return
	_space = g.get_world_3d().direct_space_state
	_rng.seed = 8808
	_noise.seed = 88
	_noise.frequency = 0.9
	_stones.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		_stone_meshes.append(g._angular_mesh(911 + k * 23, 0.42, g._chunk()))
	_find_barrels()
	_sample_stream()
	_mud_banks()
	_wall_bands()
	_spring_seep()
	_fall_streaks()
	_puddles()
	_stone_pass()
	_drips()
	_commit()


# ---- Probes ---------------------------------------------------------------------------------------------------

## Floor height at (x, z) near `hint`, by a ray down; NAN if there is none.
func _floor(x: float, z: float, hint := 0.0) -> float:
	var from := g.to_global(Vector3(x, hint + 1.0, z))
	var q := PhysicsRayQueryParameters3D.create(from, from - g.global_transform.basis.y * 2.0)
	var h := _space.intersect_ray(q)
	if h.is_empty():
		return NAN
	var p := g.to_local(h["position"] as Vector3)
	var nrm := g.global_transform.basis.inverse() * (h["normal"] as Vector3)
	if nrm.y < 0.55 or absf(p.y - hint) > 0.8:
		return NAN
	return p.y


## Wall probe: {"p": local hit, "n": local normal}, or {} for no hit.
func _wall(origin: Vector3, dir: Vector3, length: float) -> Dictionary:
	var from := g.to_global(origin)
	var q := PhysicsRayQueryParameters3D.create(from, from + g.global_transform.basis * dir * length)
	var h := _space.intersect_ray(q)
	if h.is_empty():
		return {}
	return {"p": g.to_local(h["position"] as Vector3), "n": g.global_transform.basis.inverse() * (h["normal"] as Vector3)}


# ---- The stream, sampled the way its ribbon is -------------------------------------------------------------------

func _spline(pts: PackedVector3Array, i: int, t: float) -> Vector3:
	var n := pts.size()
	var p0 := pts[maxi(i - 1, 0)]
	var p1 := pts[i]
	var p2 := pts[mini(i + 1, n - 1)]
	var p3 := pts[mini(i + 2, n - 1)]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
			+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)


func _sample_stream() -> void:
	for path in Gullet.RIVER:
		var pts := PackedVector3Array()
		for p in path:
			pts.append(Vector3(p[0], 0.0, p[1]))
		var samples: Array[Vector3] = []
		for i in pts.size() - 1:
			for k in 8:
				samples.append(_spline(pts, i, k / 8.0))
		samples.append(pts[pts.size() - 1])
		var total := 0.0
		for i in range(1, samples.size()):
			total += samples[i].distance_to(samples[i - 1])
		_stream_total = total
		var dist := 0.0
		for i in samples.size():
			if i > 0:
				dist += samples[i].distance_to(samples[i - 1])
			var tan_v := (samples[mini(i + 1, samples.size() - 1)] - samples[maxi(i - 1, 0)]).normalized()
			var side := tan_v.cross(Vector3.UP).normalized()
			var taper := clampf(minf(dist, total - dist) / 3.0, 0.0, 1.0)
			var hw := Gullet.RIVER_WIDTH * (0.9 + 0.2 * sin(dist * 0.35 + 1.3)) * (0.35 + 0.65 * taper) * 1.35 * 0.5
			_rows.append([samples[i], side, hw, taper, dist])


# ---- Mesh accumulation --------------------------------------------------------------------------------------------

func _vert(p: Vector3, nrm: Vector3, col: Color) -> int:
	_v.append(p)
	_n.append(nrm)
	_c.append(col)
	return _v.size() - 1


func _tri(a: int, b: int, c: int) -> void:
	_i.append(a)
	_i.append(b)
	_i.append(c)


func _grid(first: int, cols: int, rows: int) -> void:
	for r in rows:
		for c in cols:
			var a := first + r * (cols + 1) + c
			var b := a + 1
			var d := a + cols + 1
			_tri(a, d, b)
			_tri(b, d, d + 1)


func _commit() -> void:
	if _v.size() > 0:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_NORMAL] = _n
		arr[Mesh.ARRAY_COLOR] = _c
		arr[Mesh.ARRAY_INDEX] = _i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var sh := Shader.new()
		sh.code = SHADER_CODE
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.render_priority = -3  # under the water ribbon and the falls
		m.surface_set_material(0, sm)
		var mi := MeshInstance3D.new()
		mi.name = "GulletDamp"
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
	if _stone_count > 0:
		_stones.set_material(g._chunk())
		var smi := MeshInstance3D.new()
		smi.name = "GulletBankStones"
		smi.mesh = _stones.commit()
		g.add_child(smi)


# ---- 1. Mud and sediment banks -------------------------------------------------------------------------------------

## A strip draped over the floor along the whole stream: dark wet mud at the waterline, fading out to damp dirt.
func _mud_banks() -> void:
	const COLS := [-1.0, -0.78, -0.56, -0.34, -0.12, 0.12, 0.34, 0.56, 0.78, 1.0]
	var first := _v.size()
	for ri in _rows.size():
		var row: Array = _rows[ri]
		var p: Vector3 = row[0]
		var side: Vector3 = row[1]
		var hw: float = row[2]
		var dist: float = row[4]
		var out_l := 0.85 + 0.3 * _noise.get_noise_2d(dist * 0.8, 3.0)
		var out_r := 0.85 + 0.3 * _noise.get_noise_2d(dist * 0.8, 17.0)
		var last_y := 0.03
		for t: float in COLS:
			var out: float = out_l if t < 0.0 else out_r
			var s: float = t * (hw + out)
			var x := p.x + side.x * s
			var z := p.z + side.z * s
			var fy := _floor(x, z)
			if is_nan(fy):
				fy = last_y - 0.02
			last_y = fy + 0.02
			var aw := absf(s)
			var a := 1.0 - smoothstep(hw + out * 0.45, hw + out, aw)
			var b := clampf((aw - hw * 0.55) / (out + hw * 0.45), 0.0, 1.0)
			# A wet sheen on the margin just outside the sediment line (where the stream overflows the floor).
			var sheen := 0.4 * smoothstep(0.34, 0.42, b) * (1.0 - smoothstep(0.5, 0.8, b))
			_vert(Vector3(x, fy + 0.02, z), Vector3.UP, Color(sheen, 0.0, b, a))
	_grid(first, COLS.size() - 1, _rows.size() - 1)


# ---- 2. Wet rock where the stream touches a wall ----------------------------------------------------------------------

## Wall decal: a grid hung on the real wall. `base` is a point in the air in front of the wall, `dir` points at the
## wall, `tang` runs along it. mode 0 = low wet band, 1 = spring seep stain, 2 = streak beside a fall.
func _wall_patch(base: Vector3, dir: Vector3, tang: Vector3, half_w: float, h1: float, cols: int, rows: int,
		mode: int, param: float, rlen: float) -> void:
	if not _clear_of(base.x, base.z, half_w + 1.0, false):
		return
	var first := _v.size()
	for r in rows + 1:
		var y := h1 * float(r) / rows
		for c in cols + 1:
			var u := lerpf(-half_w, half_w, float(c) / cols)
			var origin := base + tang * u + Vector3.UP * y
			var hit := _wall(origin, dir, rlen)
			var pos := origin + dir * rlen * 0.5
			var nrm := -dir
			var alpha := 0.0
			if not hit.is_empty() and absf((hit["n"] as Vector3).y) < 0.6:
				nrm = hit["n"]
				pos = (hit["p"] as Vector3) + nrm * 0.02
				alpha = _wall_alpha(mode, u, y, half_w, h1, param)
			_vert(pos, nrm, Color(0.0, 1.0, 1.0 if mode != 0 else 0.5, alpha))
	_grid(first, cols, rows)


func _wall_alpha(mode: int, u: float, y: float, half_w: float, h1: float, param: float) -> float:
	var au := absf(u)
	match mode:
		0:  # wet band: ragged top edge
			var lat := 1.0 - smoothstep(half_w * 0.55, half_w, au)
			var top := param * (0.7 + 0.5 * _noise.get_noise_2d(u * 2.0 + param * 30.0, 5.0))
			return lat * (1.0 - smoothstep(top * 0.45, top, y)) * 0.95
		1:  # seep: narrow at the crack, spreading toward the floor
			var wdt := lerpf(half_w * 0.62, 0.22, clampf(y / h1, 0.0, 1.0))
			var lat1 := 1.0 - smoothstep(wdt * 0.4, wdt, au)
			var wob := 1.0 + 0.3 * _noise.get_noise_2d(y * 1.5, param)
			return lat1 * wob * (1.0 - smoothstep(h1 - 0.5, h1, y)) * 0.95
		_:  # fall streak: darkest beside the sheet, wider toward the foot
			var wdt2 := param * lerpf(1.7, 1.0, clampf(y / h1, 0.0, 1.0)) + 0.35
			var lat2 := 1.0 - smoothstep(wdt2 * 0.3, wdt2, au)
			return lat2 * (1.0 - smoothstep(h1 - 1.0, h1, y)) * 0.9
	return 0.0


## Where the stream runs close to a wall: a band of wet rock, a little way up.
func _wall_bands() -> void:
	var placed := 0
	var ri := 8
	while ri < _rows.size() - 4 and placed < 14:
		var row: Array = _rows[ri]
		var p: Vector3 = row[0]
		var side: Vector3 = row[1]
		var hw: float = row[2]
		for sgn: float in [-1.0, 1.0]:
			var dir: Vector3 = side * sgn
			var hit := _wall(p + Vector3.UP * 0.5, dir, hw + 1.3)
			if hit.is_empty() or absf((hit["n"] as Vector3).y) > 0.5:
				continue
			var hp: Vector3 = hit["p"]
			var wn: Vector3 = hit["n"]
			var tang := wn.cross(Vector3.UP).normalized()
			var base := hp + wn * 0.9
			_wall_patch(base, -wn, tang, 1.15, 1.5, 6, 6, 0, 0.55 + 0.5 * _rng.randf(), 1.8)
			placed += 1
		ri += 3


# ---- 3. The spring's seep ---------------------------------------------------------------------------------------------

## The source under the camp walkway: a wet stain down the north wall into the water, and a damp band at its foot.
## Underground rock: no moss.
func _spring_seep() -> void:
	var p: Vector3 = (_rows[0] as Array)[0]
	var base := Vector3(p.x, 0.0, p.z + 1.6)
	var dir := Vector3(0, 0, -1)
	_wall_patch(base, dir, Vector3.RIGHT, 1.5, 3.55, 10, 14, 1, 3.0, 3.4)
	_wall_patch(base, dir, Vector3.RIGHT, 2.0, 1.4, 8, 5, 0, 0.9, 3.4)


# ---- 4. Wet streaks beside the falls --------------------------------------------------------------------------------

func _fall_streaks() -> void:
	for x: float in [38.0, 48.0, 57.0]:
		var width := 1.5 if x != 48.0 else 2.4
		_wall_patch(Vector3(x, 0.0, 1.9), Vector3(0, 0, 1), Vector3.RIGHT, width * 0.5 + 1.9, 10.2, 12, 20, 2,
				width * 0.5 + 0.1, 4.6)


# ---- 5. Puddles ---------------------------------------------------------------------------------------------------------

## A ragged-edged puddle: flat water in the middle, a dark wet halo that follows the floor.
func _puddle(cx: float, cz: float, radius: float) -> void:
	var fy0 := _floor(cx, cz)
	if is_nan(fy0):
		return
	var level_sum := fy0
	var level_n := 1
	var seg := 12
	var phase := _rng.randf() * TAU
	var sx := _rng.randf_range(0.8, 1.2)
	var sz := _rng.randf_range(0.6, 0.95)
	var inner: Array = []
	var halo: Array = []
	for k in seg:
		var a := TAU * k / seg
		var wob := 0.78 + 0.34 * _noise.get_noise_2d(cx * 3.1 + k * 1.7, cz * 3.1)
		var ri := radius * wob
		var dx := cos(a + phase) * sx
		var dz := sin(a + phase) * sz
		var ix := cx + dx * ri * 0.75
		var iz := cz + dz * ri * 0.75
		var fi := _floor(ix, iz)
		if not is_nan(fi):
			level_sum += fi
			level_n += 1
		inner.append(Vector2(ix, iz))
		halo.append(Vector2(cx + dx * ri * 1.35, cz + dz * ri * 1.35))
	var level := level_sum / level_n + 0.03
	var center := _vert(Vector3(cx, level, cz), Vector3.UP, Color(1.0, 0.0, 0.0, 0.95))
	var inner_i: Array = []
	var halo_i: Array = []
	for k in seg:
		var q: Vector2 = inner[k]
		inner_i.append(_vert(Vector3(q.x, level, q.y), Vector3.UP, Color(1.0, 0.0, 0.1, 0.9)))
	for k in seg:
		var q2: Vector2 = halo[k]
		var fy := _floor(q2.x, q2.y)
		if is_nan(fy):
			fy = level - 0.02
		halo_i.append(_vert(Vector3(q2.x, maxf(fy, level - 0.05) + 0.02, q2.y), Vector3.UP, Color(0.25, 0.0, 0.5, 0.0)))
	for k in seg:
		var k2 := (k + 1) % seg
		_tri(center, inner_i[k], inner_i[k2])
		_tri(inner_i[k], halo_i[k], inner_i[k2])
		_tri(inner_i[k2], halo_i[k], halo_i[k2])


func _puddles() -> void:
	# Low spots beside the stream's route: the lowest of a few tries.
	for xs: float in [21.5, 24.5, 33.0, 36.0, 44.5, 52.5, 60.0]:
		var rp := _stream_at_x(xs)
		var best := Vector2(NAN, NAN)
		var best_y := 99.0
		for t in 7:
			var lateral := _rng.randf_range(1.5, 2.6) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var x := rp.x + _rng.randf_range(-1.5, 1.5)
			var z := rp.z + lateral
			var fy := _floor(x, z)
			if not is_nan(fy) and fy < best_y:
				best_y = fy
				best = Vector2(x, z)
		if not is_nan(best.x):
			_puddle(best.x, best.y, _rng.randf_range(0.55, 0.95))
	# The way down to the deep chamber: damp low spots in the corridor.
	for zs: float in [7.0, 11.5, 16.5, 20.0]:
		var best2 := Vector2(NAN, NAN)
		var best2_y := 99.0
		for t in 7:
			var x2 := 49.0 + _rng.randf_range(-1.3, 1.3)
			var z2 := zs + _rng.randf_range(-1.8, 1.8)
			var fy2 := _floor(x2, z2)
			if not is_nan(fy2) and fy2 < best2_y:
				best2_y = fy2
				best2 = Vector2(x2, z2)
		if not is_nan(best2.x):
			_puddle(best2.x, best2.y, _rng.randf_range(0.5, 0.85))


func _stream_at_x(x: float) -> Vector3:
	var best: Vector3 = (_rows[0] as Array)[0]
	var bd := 1e9
	for row in _rows:
		var p: Vector3 = (row as Array)[0]
		if absf(p.x - x) < bd:
			bd = absf(p.x - x)
			best = p
	return best


# ---- 6. Stones: on the banks, and flat ones to cross by ---------------------------------------------------------------

func _add_stone(pos: Vector3, scale_v: Vector3, yaw: float, tilt: float) -> void:
	var m: ArrayMesh = _stone_meshes[_rng.randi() % _stone_meshes.size()]
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(scale_v)
	_stones.append_from(m, 0, Transform3D(basis, pos))
	_stone_count += 1


## A flat stone (no tilt) whose highest point is at `top.y`.
func _add_stone_top(top: Vector3, scale_v: Vector3, yaw: float) -> void:
	var m: ArrayMesh = _stone_meshes[_rng.randi() % _stone_meshes.size()]
	var aabb := m.get_aabb()
	var y := top.y - (aabb.position.y + aabb.size.y) * scale_v.y
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(scale_v)
	_stones.append_from(m, 0, Transform3D(basis, Vector3(top.x, y, top.z)))
	_stone_count += 1


func _stone_pass() -> void:
	var last_cluster := -10.0
	for ri in range(10, _rows.size() - 6):
		var row: Array = _rows[ri]
		var p: Vector3 = row[0]
		var side: Vector3 = row[1]
		var hw: float = row[2]
		var dist: float = row[4]
		if dist - last_cluster < 2.2 or _rng.randf() < 0.15:
			continue
		# Not in the timbered stretch (the stakes are there) and not in the falls' splash pools.
		if (p.x > 34.0 and p.x < 44.0) or absf(p.x - 48.0) < 3.4 or absf(p.x - 57.0) < 3.4:
			continue
		last_cluster = dist
		var sgn := 1.0 if _rng.randf() < 0.5 else -1.0
		# A few wet pebbles in the shallows beside the cluster.
		for k in 3:
			var sp := (hw * _rng.randf_range(0.35, 0.92)) * -sgn
			var ppos := p + side * sp + side.rotated(Vector3.UP, PI * 0.5) * _rng.randf_range(-0.5, 0.5)
			var pfy := _floor(ppos.x, ppos.z)
			if not is_nan(pfy) and _clear_of(ppos.x, ppos.z, 0.15):
				var ps := _rng.randf_range(0.07, 0.15)
				_add_stone(Vector3(ppos.x, pfy + ps * 0.3, ppos.z), Vector3(ps * 1.3, ps, ps), _rng.randf() * TAU, 0.0)
		for k in _rng.randi_range(3, 5):
			var s := (hw + _rng.randf_range(0.05, 0.75)) * sgn
			var pos := p + side * s + Vector3(0.0, 0.0, 0.0) + (side.rotated(Vector3.UP, PI * 0.5)) * _rng.randf_range(-0.5, 0.5)
			var fy := _floor(pos.x, pos.z)
			if is_nan(fy) or not _clear_of(pos.x, pos.z, 0.6):
				continue
			var sc := Vector3(_rng.randf_range(0.25, 0.55), _rng.randf_range(0.18, 0.4), _rng.randf_range(0.22, 0.5))
			_add_stone(Vector3(pos.x, fy + sc.y * 0.3, pos.z), sc, _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2))
			# A dark wet ring where it sits.
			var first := _v.size()
			for a in 8:
				var ang := TAU * a / 8.0
				var rr := sc.x * 1.3
				_vert(Vector3(pos.x + cos(ang) * rr, fy + 0.02, pos.z + sin(ang) * rr), Vector3.UP, Color(0.2, 0.0, 0.55, 0.0))
			var ctr := _vert(Vector3(pos.x, fy + 0.02, pos.z), Vector3.UP, Color(0.2, 0.0, 0.0, 0.85))
			for a in 8:
				_tri(ctr, first + a, first + (a + 1) % 8)
	# Flat stones across the water where people ford it: three crossings, each a staggered row.
	for xs: float in [18.0, 52.5, 63.0]:
		var best_i := 0
		var bd := 1e9
		for ri in _rows.size():
			var d := absf(((_rows[ri] as Array)[0] as Vector3).x - xs)
			if d < bd:
				bd = d
				best_i = ri
		var row2: Array = _rows[best_i]
		var p2: Vector3 = row2[0]
		var side2: Vector3 = row2[1]
		var hw2: float = row2[2]
		var along := side2.rotated(Vector3.UP, PI * 0.5)
		for k in 5:
			var s2 := lerpf(-hw2 * 0.95, hw2 * 0.95, k / 4.0)
			var pos2 := p2 + side2 * s2 + along * (0.18 if k % 2 == 0 else -0.18) + along * _rng.randf_range(-0.05, 0.05)
			var fy2 := _floor(pos2.x, pos2.z)
			if is_nan(fy2):
				fy2 = 0.0
			if not _clear_of(pos2.x, pos2.z, 0.4, false, 2.1):
				continue
			var sc2 := Vector3(_rng.randf_range(0.5, 0.68), 0.1, _rng.randf_range(0.42, 0.56))
			# Flat tops just out of the water (at most 6 cm above it, and under 14 cm above the bed) so they read as
			# stepping stones without sticking up on the walked crossing.
			var top := minf(WATER_Y + 0.06, fy2 + 0.14)
			_add_stone_top(Vector3(pos2.x, top, pos2.z), sc2, _rng.randf() * TAU)


# ---- 7. Drips -------------------------------------------------------------------------------------------------------------

func _drip(at: Vector3, floor_y: float) -> void:
	var fall := maxf(at.y - floor_y, 0.5)
	var t_fall := sqrt(2.0 * fall / 9.8)
	var gp := GPUParticles3D.new()
	gp.amount = 1
	gp.lifetime = t_fall * 2.2 + _rng.randf_range(0.0, 0.8)
	gp.position = at
	gp.visibility_aabb = AABB(Vector3(-0.6, -fall - 0.6, -0.6), Vector3(1.2, fall + 1.2, 1.2))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 0.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.0
	pm.gravity = Vector3(0, -9.8, 0)
	# The drop is only there for the fall, then gone until the next one forms.
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(t_fall / gp.lifetime, 1.0))
	curve.add_point(Vector2(minf(t_fall / gp.lifetime + 0.02, 0.99), 0.0))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.09)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.72, 0.84, 0.9, 0.8)
	mat.albedo_texture = g._soft_dot()
	q.material = mat
	gp.draw_pass_1 = q
	g.add_child(gp)
	# Where it lands: a small dark wet spot.
	_blob(at.x, at.z, floor_y, 0.28)


func _blob(cx: float, cz: float, fy: float, radius: float) -> void:
	var first := _v.size()
	for a in 8:
		var ang := TAU * a / 8.0
		_vert(Vector3(cx + cos(ang) * radius, fy + 0.02, cz + sin(ang) * radius), Vector3.UP, Color(0.5, 0.0, 0.4, 0.0))
	var ctr := _vert(Vector3(cx, fy + 0.025, cz), Vector3.UP, Color(0.9, 0.0, 0.0, 0.8))
	for a in 8:
		_tri(ctr, first + a, first + (a + 1) % 8)


func _drips() -> void:
	# Under the spring's seep (from the crack in the north wall).
	var p: Vector3 = (_rows[0] as Array)[0]
	for dx: float in [-0.45, 0.35]:
		var fy := _floor(p.x + dx, p.z + 0.5)
		if not is_nan(fy):
			_drip(Vector3(p.x + dx, 3.3, p.z - 0.05), fy)
	# From the ceiling over the east corridor and over the way down to the deep chamber.
	for spot: Vector2 in [Vector2(30.4, -1.6), Vector2(49.6, 11.0)]:
		var fy2 := _floor(spot.x, spot.y)
		if is_nan(fy2):
			continue
		var top := g._lray(_space, Vector3(spot.x, fy2 + 0.6, spot.y), Vector3.UP, 6.0)
		if top.is_finite():
			_drip(Vector3(spot.x, top.y - 0.06, spot.y), fy2)
