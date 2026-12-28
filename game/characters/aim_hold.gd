extends "res://game/characters/weapon_guard.gd"
## Shooting a bow and thrusting a spear, on top of clips that were made for a spell and a punch (owner 2026-12-28: "make sure
## everything looks good and real"):
## - Bow: the left hand holds it (CharacterModel.bow_in_left). In the shooting clip the left arm is held out with the bow
##   upright, the body turned side-on, and the right hand draws the string to the cheek and lets go when the arrow flies.
## - Spear: the punch clips drive it point first, with both hands on the shaft unless a shield or torch is in the left.
## Purely visual: it runs from the clip every machine already shares; hits and arrows keep their timing.

const SHOOT := &"Spell_Simple_Shoot"
## Thrust clips: when the point starts forward, is fully out, starts back and is home (seconds in the clip).
const THRUSTS := {&"Punch_Jab": [0.06, 0.20, 0.32, 0.62], &"Punch_Cross": [0.12, 0.29, 0.42, 0.78]}
## The shot: the string starts back, is at the cheek, is let go, the arms start down and are down (seconds in the clip).
const SHOT := [0.02, 0.18, 0.225, 0.40, 0.75]
## From the point between the shoulders (right, up, forward), as in weapon_guard.gd.
const BOW_AT := Vector3(-0.10, 0.03, 0.62)
const CHEEK := Vector3(0.10, 0.09, 0.10)
const BOW_LOW := Vector3(-0.15, -0.27, 0.44)
const HAND_LOW := Vector3(0.20, -0.42, 0.20)
const STRING := 0.19          # the string's rest, behind the bow hand
const SIDE_ON := 0.62         # radians the chest turns, left shoulder to the target
const SPINE := ["spine_01", "spine_02", "spine_03"]
const IN := 12.0              # per second
const OUT := 7.0

## The left hand is closed round the shaft, or the right round the string (CharacterModel.is_gripping).
var left_closed := false
var right_closed := false
var _in := 0.0
var _what := &""
var _spine: Array[int] = []
var _neck := -1
var _string: MeshInstance3D     # the drawn string and the arrow on it, under the bow
var _string_shown := false


func setup_aim(skeleton: Skeleton3D, anim: AnimationPlayer, model: Node3D) -> bool:
	_model = model
	_anim = anim
	for n: String in SPINE:
		_spine.append(skeleton.find_bone(n))
	_neck = skeleton.find_bone("neck_01")
	for side in ["l", "r"]:
		var arm: Array = []
		for n in ["upperarm_", "lowerarm_", "hand_"]:
			arm.append(skeleton.find_bone(n + side))
		if -1 in arm:
			return false
		_arms[side] = arm
	return _neck >= 0 and not -1 in _spine


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _model == null:
		return
	var clip: StringName = _model.call(&"current_anim")
	var kind: StringName = _model.call(&"aimed_weapon")
	_show_string(false)
	var t := _anim.current_animation_position if _anim.is_playing() and _anim.current_animation == clip else 99.0
	var now := &""
	if kind == &"bow" and clip == SHOOT:
		now = &"bow"
	elif kind == &"spear" and THRUSTS.has(clip) and t < THRUSTS[clip][3]:
		now = &"spear"
	if now != &"":
		_what = now
	_in = move_toward(_in, 1.0 if now != &"" else 0.0, delta * (IN if now != &"" else OUT))
	left_closed = false
	right_closed = false
	if _in <= 0.001 or kind != _what:
		_in = 0.0 if kind != _what else _in
		return
	var w := smoothstep(0.0, 1.0, _in)
	var to_skel := skeleton.global_basis.orthonormalized().inverse()
	var up := (to_skel * Vector3.UP).normalized()
	var forward := to_skel * _model.global_basis.z
	forward = (forward - up * forward.dot(up)).normalized()
	var right := forward.cross(up).normalized()
	var frame := Basis(right, up, forward)
	if _what == &"bow":
		_shoot(skeleton, frame, t, w)
	else:
		_thrust(skeleton, frame, clip, t, w)


func _shoot(skeleton: Skeleton3D, frame: Basis, t: float, w: float) -> void:
	var down := smoothstep(SHOT[3], SHOT[4], t)
	_turn_body(skeleton, frame.y, -SIDE_ON * w * (1.0 - 0.6 * down))
	var mid := _between(skeleton)
	var bow := mid + frame * BOW_AT.lerp(BOW_LOW, down)
	_hold(skeleton, "l", bow, (frame * Vector3(0.10, 1.0, 0.35 * down)).normalized(), (-frame.x * 0.7 - frame.y).normalized(), frame.z, w)
	var pull := smoothstep(SHOT[0], SHOT[1], t)
	var rest := bow - frame.z * STRING
	var cheek := mid + frame * CHEEK
	var hand := rest.lerp(cheek, pull)
	var gone := smoothstep(SHOT[2], SHOT[2] + 0.06, t)          # the hand springs back off the string
	hand += (frame * Vector3(0.05, 0.0, -0.05)) * gone
	hand = hand.lerp(mid + frame * HAND_LOW, down)
	_hold(skeleton, "r", hand, frame.y, (frame.x + frame.y * 0.25).normalized(), frame.z, w)
	right_closed = gone < 0.5 and w > 0.5
	if gone <= 0.0 and w > 0.9 and pull > 0.05:
		_draw_string(skeleton)


## While the string is drawn, the bow's own straight string is hidden, and two lines run to the fingers, with the arrow.
func _draw_string(skeleton: Skeleton3D) -> void:
	var bow: Node3D = _model.call(&"bow_item")
	if bow == null:
		return
	if not is_instance_valid(_string) or _string.get_parent() != bow:
		_string = MeshInstance3D.new()
		_string.mesh = ImmediateMesh.new()
		_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bow.add_child(_string)
	var hand := skeleton.get_bone_global_pose(_arms["r"][2]) * Vector3(-GripPose.GRIP.x, GripPose.GRIP.y, GripPose.GRIP.z)
	var bow_pose := skeleton.get_bone_global_pose(_arms["l"][2]) * bow.transform
	var nock := bow_pose.affine_inverse() * hand
	var m := _string.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _line_look(Color(0.55, 0.48, 0.38)))
	for y: float in [-0.735, 0.735]:
		_rod(m, Vector3(STRING, y, 0.0), nock, 0.0022)
	m.surface_end()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _line_look(Color(0.36, 0.26, 0.17)))
	_rod(m, nock, nock + (Vector3(-0.03, 0.03, 0.0) - nock).normalized() * 0.80, 0.0045)
	m.surface_end()
	_show_string(true)


func _show_string(on: bool) -> void:
	if on == _string_shown or not is_instance_valid(_string):
		_string_shown = on and is_instance_valid(_string)
		return
	_string_shown = on
	_string.visible = on
	var body := _string.get_parent().get_node_or_null(^"Mesh") as MeshInstance3D
	if body and body.mesh.get_surface_count() > 3:
		body.set_surface_override_material(3, _hidden_look() if on else null)


static func _rod(m: ImmediateMesh, a: Vector3, b: Vector3, r: float) -> void:
	var x := (b - a).cross(Vector3.FORWARD).normalized() * r
	var z := (b - a).cross(x).normalized() * r
	var ring := [x, z, -x, -z]
	for i in 4:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 4]
		for v: Vector3 in [a + p, b + p, b + q, a + p, b + q, a + q]:
			m.surface_set_normal((p + q).normalized())
			m.surface_add_vertex(v)


static func _line_look(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _hidden_look() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0, 0, 0, 0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	return mat


func _thrust(skeleton: Skeleton3D, frame: Basis, clip: StringName, t: float, w: float) -> void:
	var k: Array = THRUSTS.get(clip, THRUSTS[&"Punch_Jab"])
	var out := smoothstep(k[0], k[1], t) * (1.0 - smoothstep(k[2], k[3], t))
	var both: bool = _model.call(&"left_hand_free")
	var mid := _between(skeleton)
	var axis := (frame * Vector3(-0.20 if both else -0.04, lerpf(0.10, 0.02, out), 1.0)).normalized()
	var grip := mid + frame * Vector3(0.17, lerpf(-0.34, -0.22, out), lerpf(-0.02, 0.30, out))
	_hold(skeleton, "r", grip, axis, (frame.x * 0.5 - frame.z - frame.y * 0.3).normalized(), -frame.y, w)
	if not both:
		return
	# the left hand as far up the shaft as the arm reaches
	var shoulder := skeleton.get_bone_global_pose(_arms["l"][0]).origin
	var arm := shoulder.distance_to(skeleton.get_bone_global_pose(_arms["l"][1]).origin) \
			+ skeleton.get_bone_global_pose(_arms["l"][1]).origin.distance_to(skeleton.get_bone_global_pose(_arms["l"][2]).origin)
	var apart := 0.46
	while apart > 0.16 and (grip + axis * apart).distance_to(shoulder) > arm:
		apart -= 0.02
	_hold(skeleton, "l", grip + axis * apart, axis, (-frame.x * 0.6 - frame.y).normalized(), frame.x, w)
	left_closed = w > 0.5


## Turns the chest round the upright axis; the head keeps looking where it looked.
func _turn_body(skeleton: Skeleton3D, up: Vector3, angle: float) -> void:
	var head := skeleton.get_bone_global_pose(_neck).basis
	for b in _spine:
		var pose := skeleton.get_bone_global_pose(b)
		pose.basis = Basis(up, angle / _spine.size()) * pose.basis
		skeleton.set_bone_global_pose(b, pose)
	var neck := skeleton.get_bone_global_pose(_neck)
	neck.basis = head
	skeleton.set_bone_global_pose(_neck, neck)


func _between(skeleton: Skeleton3D) -> Vector3:
	return (skeleton.get_bone_global_pose(_arms["l"][0]).origin + skeleton.get_bone_global_pose(_arms["r"][0]).origin) * 0.5
