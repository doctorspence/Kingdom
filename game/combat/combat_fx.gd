extends Node
## Combat effects for everyone to use: blood spurts and splatters, sparks,
## floating damage numbers and attack warning glints.
## Runs at start-up (autoload named "CombatFx").

## HURT: damage a player takes (red, so it never reads as damage you dealt).
## New kinds go at the end (WORD keeps its number).
enum NumberKind { NORMAL, CRIT, HEAL, WORD, HURT }

## Settings (toggled in-game for now; a settings menu comes later).
var show_damage_numbers := true
var show_enemy_health_bars := true
## Gore level: 0 = off, 1 = low, 2 = high.
var gore := 2

var _spark_mesh: SphereMesh


func _ready() -> void:
	gore_fx = BloodFx.new()
	gore_fx.name = "Blood"
	add_child(gore_fx)
	limbs = LimbGore.new()
	limbs.name = "Limbs"
	limbs.fx = gore_fx
	add_child(limbs)
	_spark_mesh = SphereMesh.new()
	_spark_mesh.radius = 0.02
	_spark_mesh.height = 0.04
	_spark_mesh.radial_segments = 4
	_spark_mesh.rings = 2
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(1.0, 0.8, 0.4)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.7, 0.3)
	spark_mat.emission_energy_multiplier = 6.0
	_spark_mesh.material = spark_mat


# --- Numbers ------------------------------------------------------------------

func damage_number(where: Vector3, amount: float, kind := NumberKind.NORMAL) -> void:
	if not show_damage_numbers:
		return
	var text := str(roundi(amount))
	match kind:
		NumberKind.CRIT:
			_float_text(where, text, Color(1.0, 0.85, 0.2), 64)
		NumberKind.HEAL:
			_float_text(where, "+" + text, Color(0.4, 0.95, 0.4), 48)
		NumberKind.HURT:
			_float_text(where, "-" + text, Color(1.0, 0.35, 0.3), 44)
		_:
			_float_text(where, text, Color(0.95, 0.95, 0.92), 48)


## Gray words like "Blocked", "Deflect!", "Off balance!", "Steady".
func word(where: Vector3, text: String, color := Color(0.75, 0.75, 0.72)) -> void:
	if show_damage_numbers:
		# The same word again at the same spot ("Not ready" at every press) keeps the one that's there, instead of a stack.
		for t in _texts:
			if t.word == text and (t.at as Vector3).distance_to(where) < 1.0 and is_instance_valid(t.label):
				t.age = minf(t.age, TEXT_LIFE * 0.35)
				return
		_float_text(where, text, color, 44)
		_texts.back().word = text


## Floating texts keep to a size on the screen: smaller with distance as before, but never taller than this share of
## the picture's height for a 48-point number, however close the camera is. They never lie over each other either: a
## newer one pushes the older ones up. (Playtest, 2026-12-29: huge, overlapping texts.)
const TEXT_TALLEST := 0.03
const TEXTS_MOST := 8
const TEXT_PIXEL := 0.006
const TEXT_LIFE := 0.95

var _texts: Array[Dictionary] = []  # {label, at: Vector3, age, wide: points across, lift: metres}, oldest first


func _process(delta: float) -> void:
	if _texts.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var tall := 2.0 * tan(deg_to_rad(cam.fov) * 0.5) if cam else 1.0  # metres the picture is high, a metre away
	var screen := get_viewport().get_visible_rect().size.y
	var taken: Array[Rect2] = []
	for i in range(_texts.size() - 1, -1, -1):
		var t := _texts[i]
		t.age += delta
		var label: Label3D = t.label if is_instance_valid(t.label) else null
		if label == null or t.age >= TEXT_LIFE:
			if label:
				label.queue_free()
			_texts.remove_at(i)
			continue
		var fade := clampf((TEXT_LIFE - float(t.age)) / 0.35, 0.0, 1.0)
		label.modulate.a = fade
		label.outline_modulate.a = 0.85 * fade
		var rise := 0.9 * (1.0 - pow(1.0 - float(t.age) / TEXT_LIFE, 3.0))
		var at: Vector3 = t.at + Vector3.UP * rise
		if cam == null or cam.is_position_behind(at):
			label.global_position = at
			continue
		var metres := tall * maxf(-(cam.global_transform.affine_inverse() * at).z, 0.1)  # the picture's height out there
		label.pixel_size = minf(TEXT_PIXEL, TEXT_TALLEST * metres / 48.0)
		var px := label.pixel_size / metres * screen
		var size := Vector2(float(t.wide), label.font_size) * px
		var spot := Rect2(cam.unproject_position(at) - size * 0.5, size)
		var from := spot.position.y
		var again := true
		while again:
			again = false
			for other in taken:
				if spot.intersects(other):
					spot.position.y = other.position.y - size.y - 1.0
					again = true
		taken.append(spot)
		var lift := (from - spot.position.y) / screen * metres
		t.lift = lerpf(float(t.lift), lift, 1.0 - exp(-35.0 * delta)) if float(t.age) > delta else lift
		label.global_position = at + cam.global_basis.y * float(t.lift)


func _float_text(where: Vector3, text: String, color: Color, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = size
	label.outline_size = 10
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.pixel_size = TEXT_PIXEL
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	_world().add_child(label)
	label.global_position = where + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25))
	var wide := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + label.outline_size
	_texts.append({"label": label, "at": label.global_position, "age": 0.0, "wide": wide, "lift": 0.0, "word": ""})
	if _texts.size() > TEXTS_MOST:
		var oldest: Variant = _texts.pop_front().label
		if is_instance_valid(oldest):
			(oldest as Node).queue_free()


# --- Blood --------------------------------------------------------------------

const BloodFx := preload("res://game/combat/gore/blood_fx.gd")
const LimbGore := preload("res://game/combat/gore/limb_gore.gd")
const BodyParts := preload("res://game/combat/gore/body_parts.gd")
const Edge := HitInfo.BladeTrace.Edge

## Everything that bleeds: sprays, marks, pools (game/combat/gore/blood_fx.gd).
var gore_fx: BloodFx
## Limbs cut off and put back (game/combat/gore/limb_gore.gd).
var limbs: LimbGore


## Blood thrown from `where`, roughly along `direction`. `side` = the way the edge lay, so a cut
## throws a fan and not a cone. `wait` = seconds until the blade is there (the sound doesn't wait).
func blood(where: Vector3, direction: Vector3, amount := 1.0, side := Vector3.ZERO, wait := 0.0) -> void:
	Audio.sfx(&"hit_crit" if amount > 1.2 else &"hit_flesh", where)
	if gore == 0:
		return
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
	gore_fx.spray(where, direction, side, amount, gore == 1)


## A blow landed on a body: blood from the spot it really met, thrown the way the blade was going,
## and a gash left on the body there. `chest` and `away` are used when the spot isn't known.
func wound(model: CharacterModel, hit: HitInfo, chest: Vector3, away: Vector3, bleeds := true) -> void:
	var where := chest
	var way := away.normalized()
	if hit.point.is_finite():
		where = hit.point
		way = (hit.dir + way * 0.45 + Vector3.UP * 0.12).normalized()
	if not bleeds:
		Audio.sfx(&"hit_crit" if hit.is_crit else &"hit_flesh", where)
		if gore > 0:
			gore_fx.dust(where, way, 1.5 if hit.is_crit else 1.0)
		return
	var amount := 1.6 if hit.is_crit else 1.0
	if hit.edge == Edge.BLUNT or hit.edge == Edge.NONE:
		amount *= 0.65  # bruises more than it opens
	var wait := hit.wait + hit.hit_stop if hit.point.is_finite() and hit.edge != Edge.PIERCE else 0.0
	blood(where, way, amount, hit.blade, wait)
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
		if not is_instance_valid(model) or not model.is_inside_tree():
			return
	if gore == 2 and hit.point.is_finite():
		var part := BodyParts.find(model._skeleton, hit.part)
		if part:
			var seg := BodyParts.segment(model._skeleton, part)
			var inner := Geometry3D.get_closest_point_to_segment(where, seg[0], seg[1])
			var edged := hit.edge in [Edge.KNIFE, Edge.BLADE, Edge.GREAT]
			gore_fx.wound(model._skeleton, model._skeleton.find_bone(part.bone), where, where - inner,
					hit.dir if edged else Vector3.ZERO, randf_range(0.2, 0.3) * (1.25 if hit.is_crit else 1.0))


## What this killing blow takes off: a list for sever(), empty if nothing comes off.
## Swords and axes take the limb or head they landed on, two-handers also whatever the same cut
## went on through, knives only a head or a forearm, and a mace breaks a skull. Torso hits leave the limbs intact.
func limbs_taken(model: CharacterModel, hit: HitInfo) -> Array:
	if not hit.point.is_finite() or model == null or model._skeleton == null:
		return []
	var sk := model._skeleton
	var part := BodyParts.find(sk, hit.part)
	if part == null:
		return []
	var id := part.id
	var along := hit.along
	match hit.edge:
		Edge.BLADE, Edge.GREAT:
			if not part.limb:
				return []
		Edge.KNIFE:
			if id != &"head" and not String(id).begins_with("forearm"):
				return []
		Edge.BLUNT:
			if id != &"head":
				return []
		_:
			return []
	var cuts := []
	for c in [[id, along]] + hit.more:
		var cut := LimbGore.plan(model, c[0], c[1], hit.blade, hit.dir)
		if not cut.is_empty():
			cuts.append(cut)
	return cuts


## Cut these limbs (limbs_taken) off a body, on this machine.
func sever(model: CharacterModel, cuts: Array, push: Vector3, bleeds := true, crush := false, wait := 0.0) -> void:
	if gore < 2 or model == null:
		return
	await limbs.sever(model, cuts, push, bleeds, crush, wait)


## A body is down: in a moment blood spreads from under it.
func bleed_out(who: Node3D, model: CharacterModel) -> void:
	if gore == 0 or model == null or model._skeleton == null:
		return
	await get_tree().create_timer(2.6, false).timeout
	if not is_instance_valid(who) or not is_instance_valid(model) or not who.is_inside_tree() or who.call(&"can_be_locked"):
		return
	if LimbGore.is_severed(model):
		return  # the stump makes its own
	var sk := model._skeleton
	var chest := sk.find_bone("spine_02")
	var at := (sk.global_transform * sk.get_bone_global_pose(maxi(chest, 0))).origin
	if is_instance_valid(model.ragdoll):
		at = model.ragdoll.chest()
	gore_fx.pool(at, randf_range(0.8, 1.15) if gore == 2 else 0.5, 14.0)


## An enemy stands up again at a rest: limbs and skin as they were.
func make_whole(model: CharacterModel) -> void:
	if model:
		model.end_fall()
	if model and limbs:
		limbs.restore(model)


# --- Sparks and glints --------------------------------------------------------

var _dust: SphereMesh


func dust(where: Vector3, force: float) -> void:
	if _dust == null:
		_dust = SphereMesh.new()
		_dust.radius = 0.065
		_dust.height = 0.09
		_dust.radial_segments = 5
		_dust.rings = 2
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.44, 0.36, 0.26, 0.22)
		_dust.material = mat
	_burst(where + Vector3.UP * 0.04, Vector3.UP, 9, _dust, 0.5, force, 0.32, Vector3.DOWN * 6.0)


## Metal sparks for blocks and parries.
func sparks(where: Vector3, direction: Vector3, big := false, pitch := 1.0) -> void:
	Audio.sfx(&"clang_parry" if big else &"clang_block", where, 0.0, pitch)
	_burst(where, direction, 26 if big else 12, _spark_mesh, 3.0, 7.0, 0.35, Vector3(0, -6, 0))
	# (No point light: attacks and blocks must not flash the scene.)


## Disabled: no flashing star of light during attacks, for anyone. Kept so callers still work.
const GLINT_ENABLED := false


func glint(where: Vector3, color: Color, parent: Node3D = null, strength := 1.0) -> void:
	if not GLINT_ENABLED:
		return
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 12.0
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent:
		parent.add_child(mi)
	else:
		_world().add_child(mi)
		mi.global_position = where
	mi.scale = Vector3.ONE * 0.1
	# (No real light here: the point light made the whole scene flash when enemies attacked.)
	var tween := mi.create_tween()
	tween.tween_property(mi, "scale", Vector3.ONE * 1.6 * strength, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_callback(mi.queue_free)


# --- Helpers ------------------------------------------------------------------

func _burst(where: Vector3, direction: Vector3, count: int, mesh: Mesh, v_min: float, v_max: float,
		lifetime: float, gravity: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(count, 1)
	p.lifetime = lifetime
	p.explosiveness = 0.95
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	var dir := direction.normalized() if direction.length() > 0.01 else Vector3.UP
	pm.direction = (dir + Vector3.UP * 0.4).normalized()
	pm.spread = 35.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = gravity
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	p.process_material = pm
	_world().add_child(p)
	p.global_position = where
	p.emitting = true
	get_tree().create_timer(lifetime + 0.5).timeout.connect(p.queue_free)


## Short flashy visuals for abilities (everyone sees these):
##   bellow (shockwave ring), flare (blinding flash), ember_burst, beacon_column
##   mend, hex: a ring on the ground and a few sparks, so the body in the middle stays plain to see
func burst_visual(kind: StringName, where: Vector3, radius: float, duration: float) -> void:
	if kind == &"mend" or kind == &"hex":
		var glow := AbilityGlow.make(Color(0.16, 0.5, 0.14) if kind == &"mend" else Color(0.32, 0.08, 0.62),
				radius, 0.42, 0.04, 18, 1.5 if kind == &"mend" else 0.7, false)
		world().add_child(glow)
		glow.global_position = where
		await get_tree().create_timer(duration).timeout
		if is_instance_valid(glow):
			glow.finish(0.5)
		return
	var color := Color(1.0, 0.85, 0.6)
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var start_scale := Vector3.ONE * 0.2
	var end_scale := Vector3.ONE
	match kind:
		&"bellow":
			var torus := TorusMesh.new()
			torus.inner_radius = radius * 0.92
			torus.outer_radius = radius
			mi.mesh = torus
			color = Color(0.85, 0.82, 0.75)
			where += Vector3.UP * 0.8
		&"smoke":
			var puff := SphereMesh.new()
			puff.radius = radius
			puff.height = radius * 1.6
			mi.mesh = puff
			color = Color(0.16, 0.16, 0.17)
			where += Vector3.UP * 0.9
		&"fumes":
			var haze := CylinderMesh.new()
			haze.top_radius = radius * 0.8
			haze.bottom_radius = radius
			haze.height = 1.2
			mi.mesh = haze
			color = Color(0.42, 0.55, 0.2)
			where += Vector3.UP * 0.6
			start_scale = Vector3(0.7, 0.6, 0.7)
		&"hammer":
			var head := BoxMesh.new()
			head.size = Vector3(1.5, 0.8, 0.8)
			mi.mesh = head
			var haft := MeshInstance3D.new()
			var pole := CylinderMesh.new()
			pole.top_radius = 0.09
			pole.bottom_radius = 0.09
			pole.height = 2.4
			haft.mesh = pole
			haft.material_override = mat
			haft.position.y = 1.6
			mi.add_child(haft)
			color = Color(1.0, 0.88, 0.55)
			where += Vector3.UP * 0.5
			start_scale = Vector3.ONE * 0.7
		&"beacon_column":
			var cyl := CylinderMesh.new()
			cyl.top_radius = radius
			cyl.bottom_radius = radius
			cyl.height = 14.0
			mi.mesh = cyl
			color = Color(1.0, 0.95, 0.75)
			where += Vector3.UP * 7.0
			start_scale = Vector3(1, 1, 1)
		_:
			var sphere := SphereMesh.new()
			sphere.radius = radius if kind in [&"ember_burst", &"frost_burst"] else 1.2
			sphere.height = sphere.radius * 2.0
			mi.mesh = sphere
			color = Color(1.0, 0.65, 0.3) if kind == &"ember_burst" else (Color(0.6, 0.85, 1.0) if kind == &"frost_burst" else Color(1.0, 1.0, 0.95))
	mat.albedo_color = Color(color.r, color.g, color.b, 0.5)
	mat.emission_enabled = not kind in [&"smoke", &"fumes"]
	mat.emission = color
	mat.emission_energy_multiplier = 4.0
	mi.material_override = mat
	world().add_child(mi)
	mi.global_position = where
	mi.scale = start_scale
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 8.0 if kind == &"flare" else (0.0 if kind in [&"smoke", &"fumes"] else 3.0)
	light.omni_range = radius + 4.0
	mi.add_child(light)
	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mi, "scale", end_scale, duration * 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration).set_delay(duration * 0.2)
	tween.tween_property(light, "light_energy", 0.0, duration)
	tween.chain().tween_callback(mi.queue_free)


func world() -> Node3D:
	return _world()


func _world() -> Node3D:
	var scene := get_tree().current_scene
	return scene as Node3D if scene is Node3D else get_tree().root.get_child(get_tree().root.get_child_count() - 1) as Node3D
