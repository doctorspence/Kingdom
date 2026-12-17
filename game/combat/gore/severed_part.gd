extends RigidBody3D
## A limb, head or dropped weapon on its way down: tumbles, trails blood, and lies still. Once at
## rest it stops costing anything.

const REST_AFTER := 9.0

var fx: Node3D           # blood_fx.gd
var bleeds := true
var cut_at := Vector3.ZERO    # where it bleeds from, and which way (local)
var cut_out := Vector3.UP
var land_cue := &"limb_land"

var _t := 0.0
var _drip := 0.0
var _landed := 0
var _stream: GPUParticles3D


func _init() -> void:
	collision_layer = 0
	collision_mask = 1
	contact_monitor = true
	max_contacts_reported = 1
	continuous_cd = true
	angular_damp = 0.9
	linear_damp = 0.05
	var mat := PhysicsMaterial.new()
	mat.friction = 0.95
	mat.bounce = 0.08
	physics_material_override = mat


func _ready() -> void:
	body_entered.connect(_on_landed)
	if bleeds and fx:
		_stream = fx.stream(46)
		add_child(_stream)
		_stream.transform = Transform3D(Basis.looking_at(cut_out, Vector3.UP if absf(cut_out.y) < 0.9 else Vector3.RIGHT).scaled(Vector3.ONE * 0.45), cut_at)
		_stream.emitting = true


func _physics_process(delta: float) -> void:
	_t += delta
	if _stream:
		_stream.amount_ratio = clampf(1.0 - _t / 1.6, 0.0, 1.0)
		if _t > 1.6:
			_stream.emitting = false
		if _t > 2.8:
			_stream.queue_free()
			_stream = null
	if bleeds and fx and _t < 1.5:
		_drip -= delta
		if _drip <= 0.0:
			_drip = 0.07
			var hit: Dictionary = fx.land(to_global(cut_at), linear_velocity * 0.6 + global_basis * cut_out * randf_range(0.2, 1.4))
			if hit:
				fx.mark(hit, randf_range(0.02, 0.05))
	if _t > REST_AFTER or (_t > 1.5 and sleeping):
		freeze = true
		contact_monitor = false
		set_physics_process(false)
		if bleeds and fx:
			fx.pool(to_global(cut_at), randf_range(0.28, 0.42), 9.0)


func _on_landed(_body: Node) -> void:
	_landed += 1
	if _landed > 3:
		return
	var hard := linear_velocity.length()
	if _landed == 1 or hard > 1.5:
		Audio.sfx(land_cue, global_position, -3.0 * (_landed - 1))
	if bleeds and fx and _landed <= 2:
		var hit: Dictionary = fx.land(to_global(cut_at), linear_velocity * 0.5 + Vector3.DOWN)
		if hit:
			fx.splat(hit, randf_range(0.28, 0.42))
