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
const BOW_AT := Vector3(-0.08, 0.04, 0.72)     # the bow arm nearly straight
const CHEEK := Vector3(0.08, 0.09, 0.08)
const STRING_HAND := Vector3(-0.3, 1.0, -0.3)  # the way its thumb points, leaning in to the jaw
const DRAW_ELBOW := Vector3(1.0, 0.0, -0.6)    # about level, and back
const BOW_LOW := Vector3(-0.15, -0.27, 0.44)
const HAND_LOW := Vector3(0.20, -0.42, 0.20)
const STRING := [Vector2(0.19, 0.0), Vector2(0.19, 0.735)]   # from its middle to the upper nock, in the bow's own space
## Bows whose string runs elsewhere, as built in eq_spec_weapons.gd. Theirs is part of a larger piece, so it is cut out while drawn.
const STRINGS := {
	&"Weapon_hartshorn_longbow": [Vector2(0.1845, 0.0), Vector2(0.1845, 0.90), Vector2(0.172, 0.935)],
	&"Weapon_hartshorn_shortbow": [Vector2(0.1485, 0.0), Vector2(0.1485, 0.55), Vector2(0.080, 0.672)],
}
const SIDE_ON := 1.22         # radians the chest is turned while shooting, left shoulder to the target ...
const SIDE_ON_LOW := 0.61     # ... and with the bow down again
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
	on_haft = Vector2.ZERO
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
	# the clip turns the chest its own way: from there to side-on
	var across := skeleton.get_bone_global_pose(_arms["r"][0]).origin - skeleton.get_bone_global_pose(_arms["l"][0]).origin
	var now := atan2(-across.dot(frame.z), across.dot(frame.x))   # how far the left shoulder is forward (radians)
	_turn_body(skeleton, frame.y, -wrapf(lerpf(SIDE_ON, SIDE_ON_LOW, down) - now, -PI, PI) * w)
	var mid := _between(skeleton)
	var bow := mid + frame * BOW_AT.lerp(BOW_LOW, down)
	_hold(skeleton, "l", bow, (frame * Vector3(0.10, 1.0, 0.35 * down)).normalized(), (-frame.x * 0.7 - frame.y).normalized(), frame.z, w)
	var pull := smoothstep(SHOT[0], SHOT[1], t)
	var rest := bow - frame.z * (_string_of(_model.call(&"bow_item"))[0] as Vector2).x
	var cheek := mid + frame * CHEEK
	var hand := rest.lerp(cheek, pull)
	var gone := smoothstep(SHOT[2], SHOT[2] + 0.06, t)          # the hand springs back off the string
	hand += (frame * Vector3(0.05, 0.0, -0.05)) * gone
	hand = hand.lerp(mid + frame * HAND_LOW, down)
	_hold(skeleton, "r", hand, (frame * STRING_HAND).normalized(), (frame * DRAW_ELBOW).normalized(), frame.z, w)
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
	var bow_pose: Transform3D = skeleton.get_bone_global_pose(_arms["l"][2]) * _model.call(&"place_in_hand", bow)
	var nock := bow_pose.affine_inverse() * hand
	var m := _string.mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _line_look(Color(0.55, 0.48, 0.38)))
	var end: Vector2 = _string_of(bow).back()
	for y: float in [-end.y, end.y]:
		_rod(m, Vector3(end.x, y, 0.0), nock, 0.0022)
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
	if body and STRINGS.has(_string.get_parent().name):
		if not body.has_meta(&"strung"):
			body.set_meta(&"strung", body.mesh)
		var strung: Mesh = body.get_meta(&"strung")
		body.mesh = _without_string(strung, STRINGS[_string.get_parent().name]) if on else strung
	elif body and body.mesh.get_surface_count() > 3:
		body.set_surface_override_material(3, _hidden_look() if on else null)


static func _string_of(bow: Node3D) -> Array:
	return STRINGS.get(bow.name, STRING) if bow else STRING


static var _unstrung := {}


## The bow without the triangles that lie along its string.
static func _without_string(strung: Mesh, line: Array) -> Mesh:
	if _unstrung.has(strung):
		return _unstrung[strung]
	var out := ArrayMesh.new()
	for s in strung.get_surface_count():
		var a := strung.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array(range(v.size())) if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX] as PackedInt32Array
		var keep := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			if not (_on_line(v[ix[i]], line) and _on_line(v[ix[i + 1]], line) and _on_line(v[ix[i + 2]], line)):
				keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, strung.surface_get_material(s))
	_unstrung[strung] = out
	return out


static func _on_line(p: Vector3, line: Array) -> bool:
	if absf(p.z) > 0.006:
		return false
	var at := Vector2(p.x, absf(p.y))
	for i in line.size() - 1:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])) < 0.006:
			return true
	return false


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
	on_haft = Vector2(w, -apart)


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
