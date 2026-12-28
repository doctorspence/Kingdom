extends Node3D
## Arrow Storm: arrows rain on a circle for a few seconds. Only the owner's copy
## deals damage (one volley every TICK); friends' copies are just for show.

const TICK := 0.5
const FALL := 9.0  # metres the arrows are seen falling
const SPEED := 34.0

var caster: AbilityCaster
var owned := false
var radius := 4.0
var duration := 4.0
var damage := 0.0
var poise := 0.0

var _age := 0.0
var _tick := 0.35
var _shafts: Array[MeshInstance3D] = []
var _lands: Array[float] = []


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.23, 0.14)
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.025, 0.8, 0.025)
	shaft.material = mat
	var count := int(duration * 14.0)
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = shaft
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := randf() * TAU
		var r := sqrt(randf()) * radius
		mi.position = Vector3(cos(a) * r, FALL, sin(a) * r)
		mi.rotation = Vector3(randf_range(-0.16, 0.16), 0, randf_range(-0.16, 0.16))
		mi.visible = false
		add_child(mi)
		_shafts.append(mi)
		_lands.append(0.3 + duration * float(i) / count)


func _physics_process(delta: float) -> void:
	_age += delta
	for i in _shafts.size():
		var up := (_lands[i] - _age) * SPEED
		_shafts[i].visible = up < FALL
		_shafts[i].position.y = maxf(up, 0.0) + 0.3  # 0 = standing in the ground
	if _age < duration + 0.3:
		_tick -= delta
		if _tick <= 0.0:
			_tick = TICK
			Audio.sfx(&"swing_light", global_position, -6.0, 1.5)
			if owned and is_instance_valid(caster):
				for e in caster.enemies_in(global_position, radius):
					caster.storm_hit(e, damage, poise)
	elif _age > duration + 3.0:
		queue_free()
