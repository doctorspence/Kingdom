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

const CrowKit := preload("res://levels/tithelands/overhaul/r4_crows/crow_kit.gd")

@export var terrain: ZoneTerrain

## Round 4 sound hook (ROUND4_PLAN section 2): emitted once when a flock lifts; `where` is the flock's centre.
signal took_off(where: Vector3, birds: int)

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
	add_to_group(&"ambient_crows")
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
	took_off.emit(fl.center, fl.birds.size())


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


# ------------------------------------------------------------------ mesh and material (shared with r4_crows.gd)

func _build_material() -> ShaderMaterial:
	return CrowKit.material()


## Round 3 (T8): the night look (see CrowKit.night_material).
func _build_night_material() -> ShaderMaterial:
	return CrowKit.night_material()


func _build_mesh() -> ArrayMesh:
	return CrowKit.build_mesh(_mat)
