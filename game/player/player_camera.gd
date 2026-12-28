class_name PlayerCamera
extends Node3D
## Over-the-shoulder camera. Mouse or right stick to look around.
##
## A "spring arm" pulls the camera in when a wall gets between it and you,
## so it never ends up inside walls. When you lock on, the camera turns
## itself to keep the target in view.

@export var mouse_sensitivity := 0.0025
## Right-stick turn speed (radians per second at full tilt).
@export var stick_sensitivity := 3.2
@export var invert_y := false
@export var pitch_min_deg := -65.0
@export var pitch_max_deg := 50.0
## Height of the point the camera orbits around (about shoulder height).
@export var pivot_height := 1.7
## How tightly the camera follows you sideways / up and down (higher = tighter).
@export var follow_sharpness := 14.0
@export var vertical_sharpness := 8.0
## How fast the camera swings toward a locked target.
@export var lock_turn_sharpness := 9.0
## Mouse wheel zoom (when not locked on; locked on, the wheel switches target).
## Closest and farthest camera distance (meters), and how far one wheel notch moves it.
@export var zoom_min := 1.6
@export var zoom_max := 6.0
@export var zoom_step := 0.4
## How smoothly the camera glides to the new distance (higher = quicker).
@export var zoom_sharpness := 10.0

var tuning: PlayerTuning
var _base_fov := 58.0
var _impulse := Vector2.ZERO
var yaw := 0.0
var pitch := deg_to_rad(-15.0)
var follow: Node3D
var targeting: Targeting

var _recenter_yaw := NAN
var _shake := 0.0
var _shake_time := 0.0
var _zoom := 3.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	top_level = true
	_base_fov = camera.fov
	_zoom = spring_arm.spring_length
	# The camera moves every rendered frame, not on the physics clock.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Make this the camera you see through (your own character only).
func activate() -> void:
	camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if Net.in_menu or Net.typing:
		return
	if event.is_action_pressed("menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not _is_locked():
			yaw -= event.relative.x * mouse_sensitivity * Prefs.look_sensitivity
			pitch -= event.relative.y * mouse_sensitivity * Prefs.look_sensitivity * (-1.0 if invert_y != Prefs.invert_y else 1.0)
			_recenter_yaw = NAN
	elif Net.in_menu or Net.typing:
		return  # the wheel turns items in the backpack, scrolls chat, etc.
	elif not _is_locked() and event.is_action_pressed("target_next"):
		_zoom = minf(_zoom + zoom_step, zoom_max)  # wheel down: pull back
	elif not _is_locked() and event.is_action_pressed("target_prev"):
		_zoom = maxf(_zoom - zoom_step, zoom_min)  # wheel up: move in


## Swing the camera behind the given direction (used when lock-on finds nothing).
func recenter(direction: Vector3) -> void:
	if direction.length_squared() > 0.001:
		_recenter_yaw = atan2(-direction.x, -direction.z)


## The way the camera is looking, flattened (for turning stick input into movement).
func flat_basis() -> Basis:
	return Basis(Vector3.UP, yaw)


func _process(delta: float) -> void:
	if follow == null:
		return
	var dynamic := tuning != null and tuning.dynamic_camera
	if not _is_locked() and not Net.in_menu and not Net.typing:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if look.length_squared() > 0.0:
			yaw -= look.x * stick_sensitivity * Prefs.look_sensitivity * delta
			pitch -= look.y * stick_sensitivity * Prefs.look_sensitivity * 0.7 * delta * (-1.0 if invert_y != Prefs.invert_y else 1.0)
			_recenter_yaw = NAN

	var pivot := follow.get_global_transform_interpolated().origin + Vector3.UP * pivot_height
	var response := tuning.lock_response if dynamic else lock_turn_sharpness
	var t := 1.0 - exp(-response * delta)
	if _is_locked():
		var to_target := targeting.target_point() - pivot
		var flat_len := Vector2(to_target.x, to_target.z).length()
		if flat_len > 0.5:
			var target_yaw := atan2(-to_target.x, -to_target.z)
			var change := wrapf(target_yaw - yaw, -PI, PI) * t
			yaw += clampf(change, -5.6 * delta, 5.6 * delta) if dynamic else change
			var target_pitch := clampf(atan2(to_target.y, flat_len) - 0.18, -0.7, 0.35)
			if dynamic:
				target_pitch = clampf(atan2(to_target.y, flat_len + 1.4) - 0.14, -0.52, 0.3)
			pitch = lerpf(pitch, target_pitch, t)
	elif not is_nan(_recenter_yaw):
		yaw = lerp_angle(yaw, _recenter_yaw, t)
		if absf(wrapf(_recenter_yaw - yaw, -PI, PI)) < 0.01:
			_recenter_yaw = NAN

	pitch = clampf(pitch, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))
	rotation = Vector3(pitch, yaw, 0.0)

	# Follow smoothly: quick sideways, a little softer up and down (stairs, landings).
	var flat_t := 1.0 - exp(-(tuning.follow_response if dynamic else follow_sharpness) * delta)
	var up_t := 1.0 - exp(-vertical_sharpness * delta)
	var p := global_position
	p.x = lerpf(p.x, pivot.x, flat_t)
	p.z = lerpf(p.z, pivot.z, flat_t)
	p.y = lerpf(p.y, pivot.y, up_t)
	var goal := _zoom
	var fov := _base_fov
	if dynamic:
		# Bound lag at corners so the arm origin never trails far behind.
		p = pivot + (p - pivot).limit_length(0.48)
		if follow is Player and (follow as Player).state == Player.State.ATTACK:
			goal += 0.38
		if _is_locked():
			goal += tuning.duel_zoom
		elif follow is Player and (follow as Player).is_sprinting:
			fov += tuning.sprint_fov
	global_position = p
	camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-6.5 * delta))
	spring_arm.spring_length = lerpf(spring_arm.spring_length, goal, 1.0 - exp(-zoom_sharpness * delta))
	_apply_shake(delta)


## Shake the camera (0.1 = light tap, 0.5 = big hit). Fades out quickly.
func kick(direction: Vector3, force: float) -> void:
	var local := global_basis.inverse() * direction.normalized()
	_impulse = (_impulse + Vector2(local.x, -0.4) * force * 0.038).limit_length(0.052)


func add_shake(amount: float) -> void:
	_shake = minf(1.0, _shake + amount)


func _apply_shake(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 2.5)
	var scale_factor := tuning.shake_scale if tuning and tuning.contact_feedback else 1.0
	_impulse *= exp(-16.0 * delta)
	var s := _shake * _shake * scale_factor
	_shake_time += delta * 40.0
	camera.h_offset = sin(_shake_time * 1.3) * 0.12 * s + _impulse.x * scale_factor
	camera.v_offset = cos(_shake_time * 1.7) * 0.12 * s + _impulse.y * scale_factor


func _is_locked() -> bool:
	return targeting != null and targeting.has_target()
