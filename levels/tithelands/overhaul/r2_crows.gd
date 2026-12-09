extends Node3D
## Tithelands overhaul round 2: item 4, crows that take off when a player comes near (local-only visuals)
## Owner this round: creature-enemy-artist (docs/tithelands_overhaul/ROUND2_PLAN.md, 3.4 and 6.3).
##
## 4 flocks (+ optional K5) of 3-7 birds. Each flock is ONE MultiMeshInstance3D (one chunky low-poly crow mesh, wings
## flapped by a vertex shader from per-instance custom data), so the whole node costs at most 5 draw calls and only
## the flocks in view are drawn. Pure local visuals: no collision, no RPCs, nothing synced, no sounds.
##   Idle: peck, hop (ground birds), turn, wing shuffle.
##   Scare: the local camera or any local-authority player within SCARE_RADIUS of a bird; the flock lifts with a
##          staggered start, climbs into a loose circle (K2 circles WEST, away from the Tithe Road corridor),
##          stays up 20-40 s, then glides back and lands at its spot (waits while someone still stands there).
##   Night (DayNight.night > 0.7): flocks stay perched. In the Gullet (DayNight.cave > 0.5) and in headless: off.
## All randomness is seeded (flock seed), so layouts and idle choices repeat.

@export var terrain: ZoneTerrain

## Filled by the owner: problems found by KeepOut.check for this node's solid/placed pieces (read by tests).
## Nothing here is solid, so it stays empty.
var violations := PackedStringArray()

const SCARE_RADIUS := 9.0
const FAR_OFF := 120.0
const NIGHT_STAY := 0.7
const CHECK_EVERY := 0.25

## name, centre, seed, bird count, kind ("ground", "gallows", "tree"), circle centre (world x, z), circle radius
const FLOCKS := [
	{"name": "K1", "at": Vector2(-9.0, 142.0), "seed": 1101, "n": 5, "kind": "gallows", "circ": Vector2(-24.0, 150.0), "r": 9.0},
	{"name": "K2", "at": Vector2(-9.6, 90.4), "seed": 1102, "n": 3, "kind": "tree", "circ": Vector2(-30.0, 92.0), "r": 8.0},
	{"name": "K3", "at": Vector2(-27.0, 141.0), "seed": 1103, "n": 7, "kind": "ground", "circ": Vector2(-40.0, 128.0), "r": 11.0},
	{"name": "K4", "at": Vector2(-69.0, 71.0), "seed": 1104, "n": 5, "kind": "hamlet", "circ": Vector2(-80.0, 88.0), "r": 10.0},
	{"name": "K5", "at": Vector2(-41.0, 46.0), "seed": 1105, "n": 4, "kind": "ground", "circ": Vector2(-56.0, 38.0), "r": 9.0},
]

enum { PERCHED, LIFT, AWAY, RETURN }
enum { IDLE, PECK, HOP, TURN, SHUFFLE }

class Bird:
	var home := Vector3.ZERO
	var home_yaw := 0.0
	var perch := false  # on a beam or branch: no hopping
	var pos := Vector3.ZERO
	var yaw := 0.0
	var state := PERCHED
	var act := IDLE
	var act_t := 0.0
	var act_len := 1.0
	var next_act := 1.0
	var t := 0.0  # seconds since this bird's own takeoff
	var delay := 0.0
	var away_len := 25.0
	var a0 := 0.0
	var wspeed := 1.0
	var radius_k := 1.0
	var phase := 0.0
	var turn_to := 0.0
	var hop_from := Vector3.ZERO
	var hop_to := Vector3.ZERO
	var flap := 0.0  # blended flap/glide amount in flight

class Flock:
	var info: Dictionary
	var mmi: MultiMeshInstance3D
	var mm: MultiMesh
	var birds: Array[Bird] = []
	var rng := RandomNumberGenerator.new()
	var state := PERCHED
	var center := Vector3.ZERO
	var circ := Vector3.ZERO
	var active := false
	var clock := 0.0
	var return_wait := 0.0

var _flocks: Array[Flock] = []
var _mesh: ArrayMesh
var _mat: ShaderMaterial
var _night_mat: ShaderMaterial
var _dark_look := false
var _check := 0.0
var _scene_root: Node


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_scene_root = get_parent()
	_mat = _build_material()
	_night_mat = _build_night_material()
	_mesh = _build_mesh()
	for f in FLOCKS:
		_flocks.append(_make_flock(f))
	set_process(true)


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z) if terrain else 0.0


## A spot on a gallows beam: x and z from the prop's transform, height from the terrain (the scene's Places sit at
## y 0 until the zone script lifts them), so the beam top is 3.73 m over the ground there.
func _on_beam(g: Node3D, lx: float) -> Vector3:
	var p := g.to_global(Vector3(lx, 0.0, 0.0))
	return Vector3(p.x, _ground(g.global_position.x, g.global_position.z) + 3.73, p.z)


func _make_flock(info: Dictionary) -> Flock:
	var fl := Flock.new()
	fl.info = info
	fl.rng.seed = int(info["seed"])
	var at: Vector2 = info["at"]
	var n: int = info["n"]
	var kind: String = info["kind"]
	var spots: Array = []  # [Vector3 position, bool perch]
	match kind:
		"gallows":
			var g := _scene_root.get_node_or_null("Places/Gallows") as Node3D
			if g:
				# beam top is 3.73 m above the origin, 3 m long along the gallows' local x
				var xs := [-1.15, -0.3, 0.55, 1.2]
				for i in mini(3, n):
					spots.append([_on_beam(g, xs[i]), true])
		"tree":
			var yaw := deg_to_rad(200.0)
			var b := Basis(Vector3.UP, yaw)
			for lp in [Vector3(1.30, 4.42, 0.58), Vector3(0.93, 4.17, 0.52)]:
				var p: Vector3 = Vector3(at.x, _ground(at.x, at.y) - 0.1, at.y) + b * (lp * 1.15)
				spots.append([p, true])
		"hamlet":
			var g2 := _scene_root.get_node_or_null("Places/HamletGallows") as Node3D
			if g2:
				for xx in [-0.9, 0.7]:
					spots.append([_on_beam(g2, xx), true])
	# the rest sit on the ground around the spot (hamlet: around the ash patch at (-62, 68))
	var gc := at
	if kind == "hamlet":
		gc = Vector2(-62.0, 68.0)
	elif kind == "gallows":
		gc = Vector2(at.x + 1.5, at.y - 1.0)
	elif kind == "tree":
		gc = Vector2(at.x - 1.0, at.y + 1.5)
	var tries := 0
	while spots.size() < n and tries < 200:
		tries += 1
		var a := fl.rng.randf() * TAU
		var d := sqrt(fl.rng.randf()) * (3.0 if kind in ["ground", "hamlet"] else 2.2)
		var x := gc.x + cos(a) * d
		var z := gc.y + sin(a) * d
		var ok := true
		for s in spots:
			if (s[0] as Vector3).distance_to(Vector3(x, s[0].y, z)) < 0.7 and (s[1] == false):
				ok = false
		if ok:
			spots.append([Vector3(x, _ground(x, z), z), false])
	var sum := Vector3.ZERO
	for s in spots:
		var b := Bird.new()
		b.home = s[0]
		b.perch = s[1]
		b.home_yaw = fl.rng.randf() * TAU
		b.pos = b.home
		b.yaw = b.home_yaw
		b.next_act = fl.rng.randf_range(0.3, 4.0)
		b.phase = fl.rng.randf() * TAU
		fl.birds.append(b)
		sum += b.home
	fl.center = sum / maxf(1.0, float(fl.birds.size()))
	var cc: Vector2 = info["circ"]
	fl.circ = Vector3(cc.x, fl.center.y, cc.y)
	fl.mm = MultiMesh.new()
	fl.mm.transform_format = MultiMesh.TRANSFORM_3D
	fl.mm.use_custom_data = true
	fl.mm.mesh = _mesh
	fl.mm.instance_count = fl.birds.size()
	fl.mm.custom_aabb = AABB(fl.center - Vector3(60, 5, 60), Vector3(120, 40, 120))
	fl.mmi = MultiMeshInstance3D.new()
	fl.mmi.name = String(info["name"])
	fl.mmi.multimesh = fl.mm
	fl.mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fl.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.mmi.visibility_range_end = FAR_OFF + 25.0
	add_child(fl.mmi)
	for i in fl.birds.size():
		_write(fl, i, fl.birds[i], 0.0, 0.0, 0.0)
	return fl


func _process(delta: float) -> void:
	if DayNight.cave > 0.5:
		visible = false
		return
	visible = true
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cpos := cam.global_position
	_check += delta
	var do_check := false
	if _check >= CHECK_EVERY:
		_check = 0.0
		do_check = true
	var watchers: Array[Vector3] = []
	if do_check:
		watchers.append(cpos)
		for p in get_tree().get_nodes_in_group(&"player"):
			var pn := p as Node3D
			if pn and pn.is_multiplayer_authority():
				watchers.append(pn.global_position)
	var night := DayNight.night > NIGHT_STAY
	var dark := DayNight.night > 0.35
	if dark != _dark_look:
		_dark_look = dark
		for fl2 in _flocks:
			fl2.mmi.material_override = _night_mat if dark else null
	for fl in _flocks:
		var far := fl.center.distance_to(cpos) > FAR_OFF
		if do_check:
			fl.mmi.visible = not far
			# a flock that is in the air keeps its clock running even when out of sight (it just isn't drawn)
		if far and fl.state == PERCHED:
			fl.active = false
			continue
		fl.active = true
		if do_check and fl.state == PERCHED and not night:
			for b in fl.birds:
				for w in watchers:
					if Vector2(b.home.x - w.x, b.home.z - w.z).length() < SCARE_RADIUS and absf(b.home.y - w.y) < 8.0:
						_scare(fl, w)
						break
				if fl.state != PERCHED:
					break
		_step(fl, delta, watchers if do_check else [])


func _scare(fl: Flock, from: Vector3) -> void:
	fl.state = LIFT
	fl.clock = 0.0
	var total := fl.rng.randf_range(20.0, 40.0)
	var r: float = fl.info["r"]
	var ang_to_home := atan2(fl.birds[0].home.z - fl.circ.z, fl.birds[0].home.x - fl.circ.x)
	var dirn := 1.0 if fl.rng.randf() < 0.5 else -1.0
	for b in fl.birds:
		b.state = LIFT
		b.t = 0.0
		var d := Vector2(b.home.x - from.x, b.home.z - from.z).length()
		b.delay = clampf(d * 0.06, 0.0, 0.5) + fl.rng.randf_range(0.0, 0.7)
		b.away_len = total + fl.rng.randf_range(-3.0, 3.0)
		b.wspeed = dirn * fl.rng.randf_range(0.28, 0.40)
		b.radius_k = fl.rng.randf_range(0.7, 1.15)
		b.a0 = ang_to_home + fl.rng.randf_range(-0.6, 0.6)
		b.flap = 0.0
	fl.return_wait = 0.0


func _circle(fl: Flock, b: Bird, t: float) -> Vector3:
	var r: float = fl.info["r"] * b.radius_k
	var a := b.a0 + b.wspeed * t
	var y := fl.circ.y + 9.0 + b.radius_k * 4.0 + sin(t * 0.5 + b.phase) * 1.2
	return Vector3(fl.circ.x + cos(a) * r, y, fl.circ.z + sin(a) * r)


func _path(fl: Flock, b: Bird) -> Vector3:
	# position of a flying bird by time since its own takeoff
	var t := b.t
	var lift_len := 3.2
	if t < lift_len:
		var s := t / lift_len
		var e := s * s * (3.0 - 2.0 * s)
		var c := _circle(fl, b, t)
		var p := b.home.lerp(c, e)
		# rise first, travel second
		var rise := 1.0 - pow(1.0 - s, 2.0)
		p.y = lerpf(b.home.y, c.y, rise)
		return p
	if t < b.away_len:
		return _circle(fl, b, t)
	var u := clampf((t - b.away_len) / 6.0, 0.0, 1.0)
	var c0 := _circle(fl, b, b.away_len)
	var e2 := u * u * (3.0 - 2.0 * u)
	var q := c0.lerp(b.home, e2)
	# stay high until close, then drop onto the perch
	q.y = lerpf(c0.y, b.home.y, pow(u, 2.2))
	return q


func _step(fl: Flock, delta: float, watchers: Array) -> void:
	var all_down := true
	for i in fl.birds.size():
		var b: Bird = fl.birds[i]
		if b.state == PERCHED:
			_idle(fl, b, delta)
			var shuffling := b.act == SHUFFLE
			if shuffling:
				b.phase += delta * 32.0
			_write(fl, i, b, _pitch(b), _open(b), 0.25 if shuffling else 0.0)
			continue
		all_down = false
		b.t += delta
		b.phase += delta * 24.0
		var t := b.t - b.delay
		if t < 0.0:
			# still waiting its turn: stand alert, wings loosening
			var k := clampf(1.0 + t / maxf(b.delay, 0.01), 0.0, 1.0)
			_write(fl, i, b, -0.2 * k, 0.5 * k, 0.0)
			continue
		var prev := b.pos
		var saved_t := b.t
		b.t = t
		var p := _path(fl, b)
		b.t = saved_t
		# land check
		var landing := t >= b.away_len
		var u := clampf((t - b.away_len) / 6.0, 0.0, 1.0)
		if landing and u >= 1.0:
			# hold off while someone still stands at the spot
			var near := false
			for w in watchers:
				if Vector2(b.home.x - w.x, b.home.z - w.z).length() < SCARE_RADIUS * 0.7:
					near = true
			if near:
				b.away_len += 2.0
			else:
				b.state = PERCHED
				b.pos = b.home
				b.yaw = b.home_yaw
				b.act = IDLE
				b.next_act = fl.rng.randf_range(0.5, 3.0)
				_write(fl, i, b, 0.0, 0.0, 0.0)
				continue
		var mv := p - prev
		if mv.length() > 0.001 and delta > 0.0:
			var tgt := atan2(mv.x, mv.z)
			b.yaw = lerp_angle(b.yaw, tgt, minf(1.0, delta * 6.0))
		b.pos = p
		var glide := 0.5 + 0.5 * sin(t * 0.7 + float(i) * 1.7)
		var want := 1.0 if (t < 4.0 or landing) else (0.55 if glide > 0.6 else 1.0)
		b.flap = move_toward(b.flap, want, delta * 3.0)
		var bank := 0.0
		if mv.length() > 0.001 and delta > 0.0:
			bank = clampf(-b.wspeed * 0.9, -0.5, 0.5) if not landing else 0.0
		_write(fl, i, b, -0.25 if t < 3.2 else (0.25 if landing and u > 0.7 else 0.0), 1.0, b.flap, bank)
	if all_down and fl.state != PERCHED:
		fl.state = PERCHED


func _pitch(b: Bird) -> float:
	if b.act == PECK:
		var s := b.act_t / b.act_len
		return 0.9 * pow(sin(s * PI * 2.0 * 1.5), 2.0) * (1.0 if s < 0.9 else 0.0)
	return 0.0


func _open(b: Bird) -> float:
	if b.act == SHUFFLE:
		var s := b.act_t / b.act_len
		return 0.35 * sin(s * PI)
	return 0.0


func _idle(fl: Flock, b: Bird, delta: float) -> void:
	b.act_t += delta
	b.pos = b.home
	if b.act == IDLE:
		if b.act_t >= b.next_act:
			var r := fl.rng.randf()
			b.act_t = 0.0
			if r < 0.4 and not b.perch:
				b.act = PECK
				b.act_len = fl.rng.randf_range(1.0, 1.8)
			elif r < 0.55 and not b.perch:
				b.act = HOP
				b.act_len = 0.4
				b.hop_from = b.pos
				var a := fl.rng.randf() * TAU
				var step := fl.rng.randf_range(0.25, 0.5)
				var to := b.home + Vector3(cos(a) * step, 0.0, sin(a) * step)
				to.y = _ground(to.x, to.z)
				b.hop_to = to
				b.turn_to = atan2(to.x - b.home.x, to.z - b.home.z)
				b.yaw = b.turn_to
			elif r < 0.85:
				b.act = TURN
				b.act_len = 0.45
				b.turn_to = b.yaw + fl.rng.randf_range(-2.2, 2.2)
			else:
				b.act = SHUFFLE
				b.act_len = 0.7
	elif b.act_t >= b.act_len:
		if b.act == HOP:
			# the hop moved the bird: its new spot becomes its home for idling (stays within 0.6 m of the start)
			b.home = b.hop_to
		b.act = IDLE
		b.act_t = 0.0
		b.next_act = fl.rng.randf_range(0.8, 4.5)
	match b.act:
		IDLE, PECK, SHUFFLE:
			pass
		TURN:
			b.yaw = lerp_angle(b.yaw, b.turn_to, minf(1.0, delta * 9.0))
		HOP:
			var s := b.act_t / b.act_len
			b.pos = b.hop_from.lerp(b.hop_to, s)
			b.pos.y += sin(s * PI) * 0.16


func _write(fl: Flock, i: int, b: Bird, pitch: float, open: float, flap: float, bank := 0.0) -> void:
	var basis := Basis(Vector3.UP, b.yaw) * Basis(Vector3.BACK, bank) * Basis(Vector3.RIGHT, pitch)
	fl.mm.set_instance_transform(i, Transform3D(basis, b.pos))
	fl.mm.set_instance_custom_data(i, Color(b.phase, open, flap, 0.0))


# ------------------------------------------------------------------ mesh and material

func _build_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

varying float v_shade;
varying float v_beak;

void vertex() {
	float span = COLOR.r;
	v_shade = COLOR.g;
	v_beak = COLOR.b;
	if (span > 0.0) {
		float s = VERTEX.x >= 0.0 ? 1.0 : -1.0;
		float ax = abs(VERTEX.x) - 0.06;
		float phase = INSTANCE_CUSTOM.x;
		float open = INSTANCE_CUSTOM.y;
		float amp = INSTANCE_CUSTOM.z;
		// folded: the wing lies back along the body
		vec3 f = vec3(s * (0.085 + ax * 0.10), VERTEX.y * 0.4 + 0.05, VERTEX.z - ax * 0.62);
		// spread: swing about the shoulder, the tip lags behind the root
		float th = 0.12 + sin(phase - span * 1.1) * 0.75 * amp;
		vec3 w = vec3(s * (0.06 + ax * cos(th)), VERTEX.y + ax * sin(th), VERTEX.z);
		VERTEX = mix(f, w, smoothstep(0.0, 1.0, open));
	}
}

void fragment() {
	vec3 dark = vec3(0.025, 0.022, 0.022);
	vec3 warm = vec3(0.07, 0.058, 0.055);
	vec3 beak = vec3(0.30, 0.27, 0.22);
	vec3 c = mix(dark, warm, v_shade);
	c = mix(c, beak, v_beak);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.85, v_beak);
	SPECULAR = 0.04;
	METALLIC = 0.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Round 3 (T8): the night look. Same wing shader, but unshaded and fog-free, so ambient light and fog cannot lift the
## near-black feathers to grey; a faint rim keeps the outline readable and the body is 30 % larger so a bird is still
## a speck at 30 m. No emission.
func _build_night_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;

varying float v_beak;

void vertex() {
	float span = COLOR.r;
	v_beak = COLOR.b;
	if (span > 0.0) {
		float s = VERTEX.x >= 0.0 ? 1.0 : -1.0;
		float ax = abs(VERTEX.x) - 0.06;
		float phase = INSTANCE_CUSTOM.x;
		float open = INSTANCE_CUSTOM.y;
		float amp = INSTANCE_CUSTOM.z;
		vec3 f = vec3(s * (0.085 + ax * 0.10), VERTEX.y * 0.4 + 0.05, VERTEX.z - ax * 0.62);
		float th = 0.12 + sin(phase - span * 1.1) * 0.75 * amp;
		vec3 w = vec3(s * (0.06 + ax * cos(th)), VERTEX.y + ax * sin(th), VERTEX.z);
		VERTEX = mix(f, w, smoothstep(0.0, 1.0, open));
	}
	VERTEX *= 1.3;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	vec3 c = vec3(0.003, 0.003, 0.004) + vec3(0.010, 0.011, 0.014) * rim;
	ALBEDO = mix(c, vec3(0.012, 0.011, 0.010), v_beak * 0.6);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _ring_pts(z: float, hw: float, hh: float, cy: float, sides: int) -> Array:
	var out := []
	for i in sides:
		var a := TAU * float(i) / float(sides) + PI / float(sides)
		out.append(Vector3(cos(a) * hw, cy + sin(a) * hh, z))
	return out


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


func _build_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lift := 0.11  # body centre above the feet
	var body := Color(0, 0.0, 0)
	var belly := Color(0, 0.6, 0)
	# body rings: z, half width, half height, centre y, shade
	var rings := [
		[-0.20, 0.025, 0.02, 0.0, 0.0],
		[-0.12, 0.065, 0.055, 0.0, 0.0],
		[-0.02, 0.105, 0.095, 0.01, 0.2],
		[0.08, 0.095, 0.09, 0.025, 0.4],
		[0.15, 0.06, 0.06, 0.075, 0.1],
		[0.21, 0.07, 0.07, 0.105, 0.0],
		[0.265, 0.045, 0.045, 0.10, 0.0],
	]
	var sides := 6
	var prev := _ring_pts(rings[0][0], rings[0][1], rings[0][2], rings[0][3] + lift, sides)
	for r in range(1, rings.size()):
		var q: Array = rings[r]
		var cur := _ring_pts(q[0], q[1], q[2], q[3] + lift, sides)
		for i in sides:
			var j := (i + 1) % sides
			# lower half is lighter (belly): shade by ring and side
			var sa := Color(0, float(rings[r - 1][4]) + (0.25 if prev[i].y < lift else 0.0), 0)
			var sb := Color(0, float(q[4]) + (0.25 if cur[i].y < lift else 0.0), 0)
			var sa2 := Color(0, float(rings[r - 1][4]) + (0.25 if prev[j].y < lift else 0.0), 0)
			var sb2 := Color(0, float(q[4]) + (0.25 if cur[j].y < lift else 0.0), 0)
			_tri(st, prev[i], cur[i], cur[j], sa, sb, sb2)
			_tri(st, prev[i], cur[j], prev[j], sa, sb2, sa2)
		prev = cur
	# close the tail end
	var first := _ring_pts(rings[0][0], rings[0][1], rings[0][2], rings[0][3] + lift, sides)
	for i in range(1, sides - 1):
		_tri(st, first[0], first[i + 1], first[i], body, body, body)
	# head cap
	for i in range(1, sides - 1):
		_tri(st, prev[0], prev[i], prev[i + 1], body, body, body)
	# beak: a short four-sided cone, lighter, slightly down-curved
	var bk := Color(0, 0.2, 1.0)
	var bz := 0.262
	var by := 0.098 + lift
	var bb := [Vector3(-0.026, by + 0.022, bz), Vector3(0.026, by + 0.022, bz), Vector3(0.022, by - 0.026, bz), Vector3(-0.022, by - 0.026, bz)]
	var tip := Vector3(0.0, by - 0.012, bz + 0.14)
	for i in 4:
		_tri(st, bb[i], bb[(i + 1) % 4], tip, bk, bk, bk)
	# tail: a flat fan, slightly drooping
	var tc := Color(0, 0.0, 0)
	var t0 := Vector3(-0.045, 0.01 + lift, -0.13)
	var t1 := Vector3(0.045, 0.01 + lift, -0.13)
	var t2 := Vector3(0.075, -0.02 + lift, -0.40)
	var t3 := Vector3(0.0, -0.025 + lift, -0.43)
	var t4 := Vector3(-0.075, -0.02 + lift, -0.40)
	_tri(st, t0, t1, t3, tc, tc, tc)
	_tri(st, t0, t3, t4, tc, tc, tc)
	_tri(st, t1, t2, t3, tc, tc, tc)
	# legs: two thin prisms down to the ground
	var leg := Color(0, 0.0, 0.7)
	for s in [-1.0, 1.0]:
		var lx: float = s * 0.045
		var top := lift - 0.03
		var l0 := Vector3(lx - 0.012, top, 0.02)
		var l1 := Vector3(lx + 0.012, top, 0.02)
		var l2 := Vector3(lx, top, 0.045)
		var f0 := Vector3(lx - 0.012, 0.0, 0.0)
		var f1 := Vector3(lx + 0.012, 0.0, 0.0)
		var f2 := Vector3(lx, 0.0, 0.07)
		_tri(st, l0, f0, f1, leg, leg, leg)
		_tri(st, l0, f1, l1, leg, leg, leg)
		_tri(st, l1, f1, f2, leg, leg, leg)
		_tri(st, l1, f2, l2, leg, leg, leg)
		_tri(st, l2, f2, f0, leg, leg, leg)
		_tri(st, l2, f0, l0, leg, leg, leg)
	# wings: five spans out to 0.52 m each side, a leading edge and a ragged trailing edge
	for s in [-1.0, 1.0]:
		var xs := [0.06, 0.19, 0.32, 0.43, 0.54]
		var lead := [0.07, 0.06, 0.03, -0.01, -0.06]
		var trail := [-0.13, -0.17, -0.20, -0.23, -0.17]
		for k in range(4):
			var sp0 := float(k) / 4.0 + 0.001
			var sp1 := float(k + 1) / 4.0
			var cw0 := Color(sp0, 0.0, 0)
			var cw1 := Color(sp1, 0.0, 0)
			var a0 := Vector3(s * xs[k], 0.03 + lift, lead[k])
			var a1 := Vector3(s * xs[k + 1], 0.03 + lift, lead[k + 1])
			var d0 := Vector3(s * xs[k], 0.03 + lift, trail[k])
			var d1 := Vector3(s * xs[k + 1], 0.03 + lift, trail[k + 1])
			if s > 0.0:
				_tri(st, a0, a1, d1, cw0, cw1, cw1)
				_tri(st, a0, d1, d0, cw0, cw1, cw0)
			else:
				_tri(st, a0, d1, a1, cw0, cw1, cw1)
				_tri(st, a0, d0, d1, cw0, cw0, cw1)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat if _mat else _build_material())
	return mesh
