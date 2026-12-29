extends Node3D
## A circle on the ground made by an ability:
##   vigil  - Vigil Lantern: heals friends inside every second
##   snuff  - Snuff smoke: cures bleed/poison/frost buildup of friends inside
##   beacon - Beacon: after a delay, one big heal for everyone inside
##   fire_patch   - Pitch Arrow: enemies inside burn
##   poison_cloud - Venom Arrow: enemies inside build up poison
##   pyre   - Pyre: friends inside regenerate and take less damage; enemies burn
## Only the caster's copy ("owned") heals and hurts; everyone else's copy is
## just for show.

const TICK := 1.0

var kind := &"vigil"
var radius := 4.0
var duration := 8.0
var power := 0.0
var extra := 0.0
var owned := false
var caster: AbilityCaster

var _age := 0.0
var _tick := 0.0
var _disc: MeshInstance3D
var _light: OmniLight3D
var _glow: AbilityGlow


func _ready() -> void:
	if kind == &"pyre":
		# Only its edge is on fire: who stands inside stays plain to see.
		_glow = AbilityGlow.make(Color(0.95, 0.24, 0.03), radius, 0.7, 0.05, 90, 0.9, true)
		add_child(_glow)
		return
	var color := Color(1.0, 0.75, 0.35)
	match kind:
		&"snuff":
			color = Color(0.7, 0.72, 0.75)
		&"beacon":
			color = Color(1.0, 0.95, 0.75)
		&"fire_patch":
			color = Color(1.0, 0.4, 0.1)
			_flames()
		&"poison_cloud":
			color = Color(0.42, 0.6, 0.2)
		&"roots":
			color = Color(0.24, 0.2, 0.12)
			_roots()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	var cloud := kind == &"snuff" or kind == &"poison_cloud"
	mesh.height = 1.6 if cloud else 0.04
	mesh.radial_segments = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.35 if cloud else 0.22)
	mat.emission_enabled = not cloud
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	_disc = MeshInstance3D.new()
	_disc.mesh = mesh
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.position.y = mesh.height * 0.5 + 0.02
	add_child(_disc)
	if not cloud:
		_light = OmniLight3D.new()
		_light.light_color = color
		_light.light_energy = 1.5
		_light.omni_range = radius + 2.0
		_light.position.y = 1.0
		add_child(_light)


## Thorny roots curling up round whoever stands here (Entangle).
func _roots() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.2, 0.15, 0.09)
	bark.roughness = 0.95
	for i in 7:
		var base := Node3D.new()
		base.rotation.y = TAU * i / 7.0 + 0.3 * (i % 3)
		add_child(base)
		var at := Vector3(0, 0, radius * 0.75)
		for j in 6:  # each one leans in a little further
			var piece := MeshInstance3D.new()
			var stem := CylinderMesh.new()
			stem.top_radius = 0.045 - 0.006 * (j + 1)
			stem.bottom_radius = 0.045 - 0.006 * j
			stem.height = 0.24
			stem.radial_segments = 7
			piece.mesh = stem
			piece.material_override = bark
			var lean := deg_to_rad(-8.0 - 13.0 * j)
			piece.rotation.x = lean
			piece.position = at + Vector3(0, cos(lean), sin(lean)) * 0.11
			at += Vector3(0, cos(lean), sin(lean)) * 0.2
			base.add_child(piece)
		base.scale = Vector3(1, 0.05, 1)
		base.create_tween().tween_property(base, "scale", Vector3(1, 0.85 + 0.12 * (i % 3), 1), 0.25).set_ease(Tween.EASE_OUT)


## A few tongues of fire scattered over the patch.
func _flames() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.55, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.45, 0.1)
	mat.emission_energy_multiplier = 3.0
	for i in 14:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.09
		cone.height = 0.45
		cone.radial_segments = 6
		cone.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector2.from_angle(i * 2.4) * radius * sqrt((i + 0.5) / 14.0) * 0.9
		mi.position = Vector3(out.x, 0.2, out.y)
		add_child(mi)
		var t := mi.create_tween().set_loops()
		t.tween_property(mi, "scale", Vector3(0.8, 1.5, 0.8), 0.14 + 0.02 * (i % 5))
		t.tween_property(mi, "scale", Vector3(1.1, 0.7, 1.1), 0.17 + 0.015 * (i % 4))


func _physics_process(delta: float) -> void:
	_age += delta
	_tick -= delta
	if kind == &"beacon":
		# Grows brighter until it fires.
		if _light:
			_light.light_energy = 1.0 + 6.0 * (_age / duration)
		if _age >= duration:
			CombatFx.burst_visual(&"beacon_column", global_position, radius, 0.8)
			if owned and is_instance_valid(caster):
				for ally in caster.allies_in(global_position, radius):
					caster.heal_player(ally, power)
			queue_free()
		return
	if _tick <= 0.0:
		_tick = TICK
		if owned and is_instance_valid(caster):
			_apply()
	if _age >= duration:
		queue_free()
	elif _age > duration - 0.5 and _glow:
		if _glow.sparks.emitting:
			_glow.finish(0.45)
	elif _age > duration - 0.5:
		_disc.transparency = (_age - (duration - 0.5)) / 0.5


func _apply() -> void:
	match kind:
		&"vigil":
			for ally in caster.allies_in(global_position, radius):
				caster.heal_player(ally, power * TICK)
		&"snuff":
			for ally in caster.allies_in(global_position, radius):
				ally.cleanse_from(caster.player.player_name)
				if power > 0.0:
					caster.heal_player(ally, power * TICK)
		&"fire_patch":
			for e in caster.enemies_in(global_position, radius):
				caster.strike_enemy(e, power * TICK)
		&"poison_cloud":
			for e in caster.enemies_in(global_position, radius):
				caster.poison_enemy(e, extra * TICK)
		&"pyre":
			for ally in caster.allies_in(global_position, radius):
				caster.heal_player(ally, power * TICK)
				ally.apply_effect(&"pyre", TICK + 0.2, {"damage_taken": 1.0 - extra, "label": "Sanctuary"})
			for e in caster.enemies_in(global_position, radius):
				caster.strike_enemy(e, power * 0.8 * TICK)
