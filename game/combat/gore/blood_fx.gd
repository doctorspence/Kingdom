extends Node3D
## All the blood in the world: what flies, what it leaves where it lands, pools, wounds on bodies.
## Made by CombatFx (CombatFx.gore_fx); game code calls CombatFx.blood() and friends.
##
## spray(): torn sheets of liquid and a fine haze for a blink at the wound, and a fan of drops
## thrown along the cut. A dozen of those drops are followed properly (a curved path checked
## against walls and floor), and each leaves its own mark where and when it lands: round from
## straight above, long and tailed at a slant. The flying ones are only for show.
##
## Emitters, marks and splats are a fixed set used in turn, so a long fight costs no more than
## a short one.

const PARTICLES := preload("res://game/combat/gore/blood_particles.gdshader")
const DROP := preload("res://game/combat/gore/blood_drop.gdshader")
const SHEET := preload("res://game/combat/gore/blood_sheet.gdshader")
const STAIN := preload("res://game/combat/gore/blood_stain.gdshader")
const ART := "res://assets/vfx/blood/"

const SETS := 10            # sprays in the air at once
const MAX_STAINS := 700     # small marks
const MAX_SPLATS := 44      # big splats (decals)
const MAX_POOLS := 14
const MAX_WOUNDS := 5       # marks on one body
const MARK_LIFE := 180.0    # seconds before marks fade
const FALL := 9.8

var noise: Texture2D
var _clock := 0.0
var _splat_tex: Array = []   # [colour, normal]
var _streak_tex: Array = []
var _pool_tex: Array = []
var _wet: Texture2D
var _mats := {}              # kind -> [process material, mesh]
var _sets: Array[Dictionary] = []
var _next_set := 0
var _stains: MultiMesh
var _stain_mat: ShaderMaterial
var _next_stain := 0
var _splats: Array[Decal] = []
var _pools: Array[Decal] = []
var _scene: Node
var _rids: Array[RID] = []   # invisible zone edges: blood flies through them
var _rids_at := -99.0


func _ready() -> void:
	noise = load(ART + "blood_noise.png")
	_wet = load(ART + "wet_orm.png")
	for i in 4:
		_splat_tex.append([load(ART + "splat_%d.png" % i), load(ART + "splat_%d_n.png" % i)])
	for i in 3:
		_streak_tex.append([load(ART + "streak_%d.png" % i), load(ART + "streak_%d_n.png" % i)])
	for i in 2:
		_pool_tex.append([load(ART + "pool_%d.png" % i), load(ART + "pool_%d_n.png" % i)])
	_kind(&"drops", DROP, {"speed_min": 0.8, "speed_max": 6.5, "fan_side": 0.62, "fan_up": 0.26,
			"size_min": 0.0022, "size_max": 0.0125, "size_bias": 3.2, "stretch": 0.5, "stretch_max": 4.5})
	_kind(&"sheets", SHEET, {"speed_min": 1.2, "speed_max": 4.2, "fan_side": 0.42, "fan_up": 0.16,
			"size_min": 0.035, "size_max": 0.10, "size_bias": 1.2, "stretch": 0.55, "stretch_max": 3.4,
			"drag": 2.0, "grow": 0.9, "emit_radius": 0.05})
	_kind(&"mist", SHEET, {"speed_min": 0.4, "speed_max": 2.4, "fan_side": 0.8, "fan_up": 0.5,
			"size_min": 0.06, "size_max": 0.15, "size_bias": 1.0, "stretch": 0.0, "drag": 4.0,
			"fall": 1.0, "grow": 1.8, "emit_radius": 0.05}, {"mist": 1.0, "opacity": 0.42})
	for i in SETS:
		_sets.append({&"drops": _emitter(&"drops", 240, 1.0), &"sheets": _emitter(&"sheets", 12, 0.34), &"mist": _emitter(&"mist", 9, 0.42)})
	_make_stains()


func _kind(kind: StringName, shader: Shader, flight: Dictionary, look := {}) -> void:
	var pm := ShaderMaterial.new()
	pm.shader = PARTICLES
	for k in flight:
		pm.set_shader_parameter(k, flight[k])
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	if shader == SHEET:
		mat.set_shader_parameter("noise_tex", noise)
	for k in look:
		mat.set_shader_parameter(k, look[k])
	quad.material = mat
	_mats[kind] = [pm, quad]


func _emitter(kind: StringName, count: int, seconds: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.process_material = _mats[kind][0]
	p.draw_pass_1 = _mats[kind][1]
	p.amount = count
	p.lifetime = seconds
	p.one_shot = true
	p.explosiveness = 0.96 if kind != &"drops" else 0.9
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12))
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(p)
	return p


## An emitter that keeps running (stumps, severed pieces); the caller puts it where it belongs.
func stream(count: int) -> GPUParticles3D:
	var p := _emitter(&"drops", count, 0.9)
	remove_child(p)
	p.one_shot = false
	p.explosiveness = 0.0
	return p


func _make_stains() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	_stain_mat = ShaderMaterial.new()
	_stain_mat.shader = STAIN
	_stain_mat.set_shader_parameter("drops_tex", load(ART + "drops.png"))
	_stain_mat.set_shader_parameter("drops_normal", load(ART + "drops_n.png"))
	_stain_mat.set_shader_parameter("life", MARK_LIFE)
	quad.material = _stain_mat
	_stains = MultiMesh.new()
	_stains.transform_format = MultiMesh.TRANSFORM_3D
	_stains.use_custom_data = true
	_stains.mesh = quad
	_stains.instance_count = MAX_STAINS
	var mi := MultiMeshInstance3D.new()
	mi.name = "Stains"
	mi.multimesh = _stains
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20000, -2000, -20000), Vector3(40000, 4000, 40000))
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	clear()


func _process(delta: float) -> void:
	_clock += delta
	_stain_mat.set_shader_parameter("now", _clock)
	var scene := get_tree().current_scene
	if scene != _scene:  # a new place: the old one's blood stays behind
		_scene = scene
		clear()


func clear() -> void:
	for i in MAX_STAINS:
		_stains.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
		_stains.set_instance_custom_data(i, Color(-9999.0, 0.0, 0.0, 0.0))
	for list in [_splats, _pools]:
		for d in list:
			if is_instance_valid(d):
				d.queue_free()
		list.clear()
	_rids_at = -99.0


# --- In the air -----------------------------------------------------------------

## A wound opens at `where`; blood is thrown along `dir`, in a fan as wide as the cut: `side` is
## the edge's own direction (the blade), zero if there was none. amount 1 = an ordinary hit.
func spray(where: Vector3, dir: Vector3, side := Vector3.ZERO, amount := 1.0, low := false) -> void:
	if not is_inside_tree():
		return
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	var frame := _frame(dir, side)
	var force := clampf(0.75 + amount * 0.3, 0.7, 1.5)
	var set_: Dictionary = _sets[_next_set]
	_next_set = (_next_set + 1) % _sets.size()
	for kind: StringName in set_:
		var p: GPUParticles3D = set_[kind]
		p.global_transform = Transform3D(frame.scaled(Vector3.ONE * force), where)
		p.amount_ratio = clampf((0.28 if low else 0.55) * amount, 0.1, 1.0)
		p.restart()
		p.emitting = true
	var n := int(clampf((5.0 if low else 13.0) * amount, 3.0, 26.0))
	var spots: Array[Dictionary] = []
	for i in n:
		var a := (randf() + randf() - 1.0) * 0.62
		var b := (randf() + randf() - 1.0) * 0.3
		var v := frame * Vector3(sin(a), sin(b), -cos(a) * cos(b)) * lerpf(0.8, 6.0, pow(randf(), 1.5)) * force
		var hit := land(where, v)
		if hit:
			mark(hit, lerpf(0.018, 0.065, pow(randf(), 2.2)) * clampf(amount, 0.8, 1.4))
			spots.append(hit)
	# The heavy part of it, close by and all together.
	var slow := land(where, dir * randf_range(0.9, 1.9) * force)
	if slow:
		splat(slow, randf_range(0.42, 0.7) * clampf(sqrt(amount), 0.7, 1.5))
	# A wall close behind takes the spray full on.
	var wall := _ray(where, where + dir * 2.2)
	if wall and absf(wall.normal.y) < 0.6:
		splat({"position": wall.position, "normal": wall.normal, "velocity": dir * 4.0 + Vector3.UP * 0.5, "time": 0.06}, randf_range(0.5, 0.8) * clampf(sqrt(amount), 0.7, 1.5))


static func _frame(dir: Vector3, side: Vector3) -> Basis:
	var z := -dir
	side -= dir * side.dot(dir)
	if side.length() < 0.05:
		side = Vector3.UP.cross(z)
		if side.length() < 0.05:
			side = Vector3.RIGHT
	var x := side.normalized()
	return Basis(x, z.cross(x), z)


## Old bone: dust and splinters instead of blood.
func dust(where: Vector3, dir: Vector3, amount := 1.0) -> void:
	var p := GPUParticles3D.new()
	var pm: ShaderMaterial = (_mats[&"mist"][0] as ShaderMaterial).duplicate()
	var quad: QuadMesh = (_mats[&"mist"][1] as QuadMesh).duplicate()
	var mat: ShaderMaterial = (quad.material as ShaderMaterial).duplicate()
	mat.set_shader_parameter("tint", Color(0.46, 0.41, 0.33))
	quad.material = mat
	p.process_material = pm
	p.draw_pass_1 = quad
	p.amount = int(clampf(14.0 * amount, 6.0, 30.0))
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	add_child(p)
	p.global_transform = Transform3D(_frame(dir.normalized() if dir.length() > 0.01 else Vector3.UP, Vector3.ZERO), where)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


# --- Where it lands ---------------------------------------------------------------

## Follow one drop from `from` at `v` until it meets the world. {} if it never does.
func land(from: Vector3, v: Vector3, max_time := 1.6) -> Dictionary:
	var t := 0.0
	var p := from
	var step := 0.07
	while t < max_time:
		var nt := t + step
		var q := from + v * nt + Vector3.DOWN * 0.5 * FALL * nt * nt
		var hit := _ray(p, q)
		if hit:
			var share := p.distance_to(hit.position) / maxf(p.distance_to(q), 0.001)
			var at := t + step * share
			return {"position": hit.position, "normal": hit.normal, "velocity": v + Vector3.DOWN * FALL * at, "time": at}
		p = q
		t = nt
		step *= 1.35
	return {}


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	if _clock - _rids_at > 5.0:
		_rids_at = _clock
		_rids = Enemy.see_through(get_tree())
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = _rids
	return get_world_3d().direct_space_state.intersect_ray(q)


## Basis lying on a surface: Y = its normal, -Z = the way the blood was going.
static func _on_surface(normal: Vector3, velocity: Vector3) -> Basis:
	var flow := velocity - normal * velocity.dot(normal)
	if flow.length() < 0.15:
		flow = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		flow -= normal * flow.dot(normal)
		if flow.length() < 0.05:
			flow = normal.cross(Vector3.RIGHT)
	var z := -flow.normalized()
	return Basis(normal.cross(z).normalized(), normal, z)


## A drop's own mark, `width` metres across.
func mark(hit: Dictionary, width: float) -> void:
	var v: Vector3 = hit.velocity
	var n: Vector3 = hit.normal
	var square_on := clampf(absf(v.normalized().dot(n)), 0.2, 1.0)
	var round_ := square_on > 0.8
	var b := _on_surface(n, v)
	# The round pictures fill half their square, the long ones a quarter of the width.
	var wide := width * (2.0 if round_ else 3.4)
	var long_ := width * (2.0 if round_ else clampf(1.0 / square_on, 1.2, 4.0) * 2.1)
	b = Basis(b.x * wide, b.y * maxf(wide, 0.01), b.z * long_)
	var cell := randi() % 16 + (0 if round_ else 16)
	_stains.set_instance_transform(_next_stain, Transform3D(b, hit.position + n * randf_range(0.004, 0.009)))
	_stains.set_instance_custom_data(_next_stain, Color(_clock + hit.time, cell, randf(), 0.0))
	_next_stain = (_next_stain + 1) % MAX_STAINS


## A big splat, `size` metres: thrown one way if it came in at a slant.
func splat(hit: Dictionary, size: float) -> void:
	var v: Vector3 = hit.velocity
	var n: Vector3 = hit.normal
	var slant := v.length() > 1.0 and absf(v.normalized().dot(n)) < 0.93
	var tex: Array = (_streak_tex if slant else _splat_tex).pick_random()
	var d := _decal(tex, hit.position, _on_surface(n, v), Vector3(size, 0.28, size * (1.35 if slant else 1.0)))
	var full := d.modulate
	d.modulate.a = 0.0
	var dry := Color(0.5, 0.42, 0.42, 0.95)
	var tween := d.create_tween()
	tween.tween_interval(hit.time)
	tween.tween_property(d, "modulate:a", full.a, 0.05)
	tween.tween_interval(6.0)
	tween.tween_property(d, "modulate", dry, 70.0)
	_retire(d, tween, MARK_LIFE - 76.0, _splats)
	_splats.append(d)
	_trim(_splats, MAX_SPLATS)


## Blood gathering under a body: spreads to `size` metres over `seconds`.
func pool(where: Vector3, size: float, seconds := 12.0) -> void:
	var hit := _ray(where + Vector3.UP * 0.4, where + Vector3.DOWN * 2.5)
	if hit.is_empty() or hit.normal.y < 0.6:
		return
	var start := Vector3(size * 0.12, 0.22, size * 0.12)
	var d := _decal(_pool_tex.pick_random(), hit.position, _on_surface(hit.normal, Vector3.ZERO), start)
	d.modulate = Color(1.0, 0.95, 0.95, 1.0)
	var tween := d.create_tween()
	tween.tween_property(d, "size", Vector3(size, 0.22, size), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_interval(20.0)
	tween.tween_property(d, "modulate", Color(0.55, 0.45, 0.45, 1.0), 80.0)
	_retire(d, tween, MARK_LIFE - 60.0, _pools)
	_pools.append(d)
	_trim(_pools, MAX_POOLS)


func _decal(tex: Array, at: Vector3, basis_: Basis, size: Vector3) -> Decal:
	var d := Decal.new()
	d.texture_albedo = tex[0]
	d.texture_normal = tex[1]
	d.texture_orm = _wet
	d.size = size
	d.cull_mask = 1
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.normal_fade = 0.3
	d.distance_fade_enabled = true
	d.distance_fade_begin = 32.0
	d.distance_fade_length = 10.0
	d.modulate = Color(1.15, 1.1, 1.1, 1.0)
	d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(d)
	d.global_transform = Transform3D(basis_, at)
	return d


func _retire(d: Decal, tween: Tween, wait: float, list: Array[Decal]) -> void:
	tween.tween_interval(wait)
	tween.tween_property(d, "modulate:a", 0.0, 12.0)
	tween.tween_callback(func() -> void:
		list.erase(d)
		d.queue_free())


func _trim(list: Array[Decal], most: int) -> void:
	while list.size() > most:
		var old: Decal = list.pop_front()
		if is_instance_valid(old):
			old.queue_free()


# --- On bodies ----------------------------------------------------------------------

## A bloody gash on a character where a blow landed; it moves with the nearest bone.
func wound(skeleton: Skeleton3D, bone: int, where: Vector3, outward: Vector3, along: Vector3, size: float) -> void:
	if skeleton == null or bone < 0:
		return
	var marks: Array = skeleton.get_meta(&"wounds", [])
	marks = marks.filter(func(m: Variant) -> bool: return is_instance_valid(m))
	if marks.size() >= MAX_WOUNDS:
		(marks.pop_front() as Node).queue_free()
	var holder := BoneAttachment3D.new()
	holder.bone_name = skeleton.get_bone_name(bone)
	skeleton.add_child(holder)
	var d := Decal.new()
	var tex: Array = _streak_tex.pick_random() if along.length() > 0.1 else _splat_tex.pick_random()
	d.texture_albedo = tex[0]
	d.texture_normal = tex[1]
	d.texture_orm = _wet
	d.cull_mask = 1
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	d.normal_fade = 0.2
	d.distance_fade_enabled = true
	d.distance_fade_begin = 18.0
	d.distance_fade_length = 6.0
	d.size = Vector3(size, 0.22, size * 1.3)
	holder.add_child(d)
	var out := outward.normalized() if outward.length() > 0.01 else Vector3.BACK
	d.global_transform = Transform3D(_on_surface(out, along), where)
	marks.append(holder)
	skeleton.set_meta(&"wounds", marks)


func clean(skeleton: Skeleton3D) -> void:
	if skeleton == null:
		return
	for m in skeleton.get_meta(&"wounds", []):
		if is_instance_valid(m):
			(m as Node).queue_free()
	skeleton.remove_meta(&"wounds")
