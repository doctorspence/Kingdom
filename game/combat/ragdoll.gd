class_name Ragdoll
extends Node3D
## A killed man falls as the blow sends him: a body of 15 weights on joints that bend like a man's, pushed where he was
## hit, with muscles that fold him and then let go. Looks only: nothing in the game depends on where it lies, and
## every machine makes its own fall from the same blow.
##
## fall() is called by Enemy when it dies. Until the freeze of the blow is over he keeps the exact pose he was in.
## Then the weights take over from that pose. Muscles pull every joint toward the pose of the death clip that
## plays underneath: weakly at the blow, stronger after 0.3 s, gone after about a second. A muscle always pulls both of its
## ends equally, so together they can bend him but never move or turn him as a whole. Once he lies still the
## weights are taken away and only the pose stays. end() stands him up again (a rest at a shrine).
##
## It pushes nobody and blocks nothing: its weights only touch the world. Check: tests/ragdoll_check.gd.

## Falling at the same time at most; one more, and the one that fell longest lies still.
const MOST := 4
## Further from the camera than this the old death clip plays (m).
const FAR := 35.0
const LAYER := 1 << 23         # his own legs and arms touch each other on this one
const GRAVITY := 1.25          # of 9.8: falls a little brisker, as everything here does
const SETTLE_SPEED := 0.16     # all slower than this for SETTLE_TIME seconds: he lies still
const SETTLE_TIME := 0.35
const LONGEST := 3.6
## The knock-back of a blow (Enemy._shove_of, m/s) is for a man on his feet: this much of it throws a falling one.
const THROWN := 0.44
const LIFT := 0.16
const STRUCK := 0.9            # the struck part gets this much more
## name: [bone, next bone, thickness (m), weight (kg), share of the push, what it hangs on, kind of joint,
##   how far it swings and twists (degrees), its strongest muscle (Nm)]
const PARTS := {
	"hips": [&"pelvis", &"spine_01", 0.125, 13.0, 1.5, "", "", 0.0, 0.0, 0.0],
	"spine": [&"spine_01", &"spine_03", 0.125, 10.0, 1.75, "hips", "ball", 28.0, 18.0, 160.0],
	"chest": [&"spine_03", &"neck_01", 0.14, 16.0, 1.0, "spine", "ball", 24.0, 18.0, 160.0],
	"head": [&"Head", &"", 0.105, 5.0, 0.5, "chest", "ball", 42.0, 35.0, 22.0],
	"uarm_l": [&"upperarm_l", &"lowerarm_l", 0.05, 2.6, 0.8, "chest", "ball", 88.0, 40.0, 36.0],
	"farm_l": [&"lowerarm_l", &"hand_l", 0.042, 2.0, 0.4, "uarm_l", "hinge", 145.0, 0.0, 20.0],
	"uarm_r": [&"upperarm_r", &"lowerarm_r", 0.05, 2.6, 0.8, "chest", "ball", 88.0, 40.0, 36.0],
	"farm_r": [&"lowerarm_r", &"hand_r", 0.042, 2.0, 0.4, "uarm_r", "hinge", 145.0, 0.0, 20.0],
	"thigh_l": [&"thigh_l", &"calf_l", 0.075, 8.5, 0.95, "hips", "ball", 62.0, 28.0, 85.0],
	"shin_l": [&"calf_l", &"foot_l", 0.055, 5.5, 0.4, "thigh_l", "hinge", 145.0, 0.0, 45.0],
	"foot_l": [&"foot_l", &"ball_l", 0.04, 4.5, 0.05, "shin_l", "ball", 32.0, 14.0, 14.0],
	"thigh_r": [&"thigh_r", &"calf_r", 0.075, 8.5, 0.95, "hips", "ball", 62.0, 28.0, 85.0],
	"shin_r": [&"calf_r", &"foot_r", 0.055, 5.5, 0.4, "thigh_r", "hinge", 145.0, 0.0, 45.0],
	"foot_r": [&"foot_r", &"ball_r", 0.04, 4.5, 0.05, "shin_r", "ball", 32.0, 14.0, 14.0],
}
## Where the middle of a ball joint's reach is, as a turn from the rest pose: [around his left, ahead axis] (degrees).
const MIDDLE := {"thigh_l": 28.0, "thigh_r": 28.0}
## Which weights a blow on a part of the body (BodyParts) strikes.
const STRIKES := {&"head": "head", &"trunk": "chest", &"hips": "hips", &"arm_l": "uarm_l", &"arm_r": "uarm_r", &"forearm_l": "farm_l", &"forearm_r": "farm_r",
		&"thigh_l": "thigh_l", &"thigh_r": "thigh_r", &"shin_l": "shin_l", &"shin_r": "shin_r"}
## Cut here, these weights are gone.
const GONE := {"head": ["head"], "arm_l": ["farm_l"], "arm_r": ["farm_r"], "thigh_l": ["shin_l", "foot_l"], "thigh_r": ["shin_r", "foot_r"], "shin_l": ["foot_l"], "shin_r": ["foot_r"]}
const PULL := 11.0             # how briskly a muscle closes the gap (1/s)
const BRAKE := 1.1

enum Stage { HOLD, FALL, LIE }

static var _falling: Array[Ragdoll] = []

var stage := Stage.HOLD
var model: CharacterModel
var parts := {}                # name -> Part
var _pose: RagdollPose
var _skel: Skeleton3D
var _wait := 0.0
var _time := 0.0
var _still := 0.0
var _push := Vector3.ZERO
var _going := Vector3.ZERO
var _struck := ""
var _cut: Array = []           # limbs taken off before the weights were there
var _all: Array[Part] = []
var _dropped: Array[Node] = []
var _hidden: Array[Node3D] = []
var _shake := 1.0


class Part:
	var name := ""
	var bone := -1
	var body: RigidBody3D
	var parent: Part
	var goal := Quaternion.IDENTITY   # the clip's turn from the parent to this
	var joint := RID()                # what holds it to the parent
	var heavy := 0.0                  # how hard it is to turn, with all that hangs on it (kg m2)
	var most := 0.0
	var arm := false
	var straight := Quaternion.IDENTITY   # the same turn in a man lying stretched out


## Lets him fall, or returns null: then the death clip has to do (animals, far away).
## push: the knock-back (m/s); going: how he was moving; struck: the part that was hit; wait: the blow's freeze (s).
static func fall(who: CharacterModel, push: Vector3, going: Vector3, struck: StringName, wait: float) -> Ragdoll:
	var sk := who._skeleton
	if sk == null or not sk.is_inside_tree():
		return null
	for n: String in PARTS:
		if sk.find_bone(PARTS[n][0]) < 0:
			return null
	var cam := sk.get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(sk.global_position) > FAR:
		return null
	var r := Ragdoll.new()
	r.name = "Ragdoll"
	r.top_level = true
	r.model = who
	r._skel = sk
	r._push = push
	r._going = going
	r._struck = STRIKES.get(struck, "")
	r._wait = wait
	r._shake = randf_range(0.88, 1.12)
	r._pose = RagdollPose.new()
	r._pose.name = "RagdollPose"
	r._pose.owner_body = r
	sk.add_child(r._pose)
	who.add_child(r)
	return r


## Whole and on his feet again.
func end() -> void:
	_stop_weights()
	for n in _dropped:
		if is_instance_valid(n):
			n.queue_free()
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	if is_instance_valid(_pose):
		_pose.active = false
		_pose.queue_free()
	queue_free()


func _exit_tree() -> void:
	_stop_weights()


## The middle of his chest now (world): blood gathers there.
func chest() -> Vector3:
	if stage == Stage.FALL and parts.has("chest"):
		return (parts["chest"].body as RigidBody3D).global_position
	return _skel.global_transform * _pose.place(&"spine_03").origin if stage == Stage.LIE else _skel.global_transform * _skel.get_bone_global_pose(_skel.find_bone("spine_02")).origin


## A limb came off: its weights go with it.
func lose(cuts: Array) -> void:
	for c: Array in cuts:
		for n: String in GONE.get(String(c[0]), []):
			if stage == Stage.HOLD:
				_cut.append(n)
			elif parts.has(n):
				var p: Part = parts[n]
				parts.erase(n)
				p.body.queue_free()


func _physics_process(delta: float) -> void:
	_time += delta
	match stage:
		Stage.HOLD:
			if _time >= _wait and _pose.has_pose():
				_begin()
		Stage.FALL:
			_muscles()
			_keep_out()
			var fastest := 0.0
			for n: String in parts:
				var b: RigidBody3D = parts[n].body
				fastest = maxf(fastest, maxf(b.linear_velocity.length(), b.angular_velocity.length() * 0.5))
				if b.global_position.y < global_position.y - 30.0:
					fastest = 0.0
					_still = 9.0
			_still = _still + delta if fastest < SETTLE_SPEED else 0.0
			# the last little slide and roll dies away instead of going on for seconds
			if _time > 1.4:
				for n: String in parts:
					var b: RigidBody3D = parts[n].body
					var damp := clampf((_time - 1.4) * 1.6, 0.0, 6.0)
					b.angular_damp = 1.2 + damp * (0.25 if parts[n].arm else 0.7)  # an arm in the air still comes down
					b.linear_damp = 0.05 + (damp * 0.6 if absf(b.linear_velocity.y) < 0.6 else 0.0)
			if _still > SETTLE_TIME or _time > LONGEST:
				_lie()


## The freeze is over: the weights take over from the pose he is in.
func _begin() -> void:
	_falling = _falling.filter(func(r: Variant) -> bool: return is_instance_valid(r) and r.stage == Stage.FALL)
	while _falling.size() >= MOST:
		(_falling.pop_front() as Ragdoll)._lie()
	_falling.append(self)
	stage = Stage.FALL
	_time = 0.0
	global_transform = _skel.global_transform.orthonormalized()
	var world := _skel.global_transform
	var size := world.basis.get_scale().y
	var left := (world.basis * (_skel.get_bone_global_rest(_skel.find_bone("upperarm_l")).origin - _skel.get_bone_global_rest(_skel.find_bone("upperarm_r")).origin)).normalized()
	for n: String in PARTS:
		if n in _cut:
			continue
		var spec: Array = PARTS[n]
		if spec[5] != "" and not parts.has(spec[5]):
			continue
		var p := Part.new()
		p.name = n
		p.bone = _skel.find_bone(spec[0])
		p.most = spec[9]
		p.arm = n.contains("arm")
		p.parent = parts.get(spec[5])
		if p.parent:
			var up := _skel.get_bone_global_rest(p.parent.bone).basis.orthonormalized().get_rotation_quaternion()
			var bend := 0.0  # legs lie a little bent, and not both the same
			if n.begins_with("thigh"):
				bend = -randf_range(0.0, 0.5)
			elif n.begins_with("shin"):
				bend = randf_range(0.1, 0.8)
			elif n.begins_with("farm"):
				bend = randf_range(0.1, 0.5)
			p.straight = (up.inverse() * Quaternion(_bends(n) if n.begins_with("farm") else Vector3.RIGHT, bend) * _skel.get_bone_global_rest(p.bone).basis.orthonormalized().get_rotation_quaternion()).normalized()
		var at := world * _pose.place(spec[0])
		at.basis = at.basis.orthonormalized()
		p.body = _weight(n, spec, at, size)
		p.body.tree_exiting.connect(_unhook.bind(p))
		_all.append(p)
		parts[n] = p
	for n: String in parts:
		if parts[n].parent:
			_joint(parts[n], PARTS[n], left)
	_touching()
	# how hard each joint's load is to turn
	for n: String in parts:
		var p: Part = parts[n]
		for m: String in parts:
			var q: Part = parts[m]
			var up := q
			while up and up != p:
				up = up.parent
			if up == p:
				var b := q.body
				p.heavy += b.mass * (0.012 + (b.global_transform * b.center_of_mass).distance_squared_to(p.body.global_position))
	# his own movement, and the blow
	var flat := _push * THROWN * _shake
	var turn := Vector3.UP * randf_range(-0.5, 0.5) * flat.length()
	for n: String in parts:
		var b: RigidBody3D = parts[n].body
		var share: float = PARTS[n][4] + (STRUCK if n == _struck else 0.0)
		var middle := b.global_transform * b.center_of_mass
		b.linear_velocity = _going + (flat + Vector3.UP * flat.length() * LIFT) * share + turn.cross(middle - (parts["hips"].body as RigidBody3D).global_position)
	_drop_held(flat)
	_sync_goals()


func _weight(n: String, spec: Array, at: Transform3D, size: float) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.name = n
	b.mass = spec[3]
	b.collision_layer = LAYER
	b.collision_mask = 1 | LAYER
	b.gravity_scale = GRAVITY
	b.continuous_cd = true
	b.angular_damp = 1.2
	b.linear_damp = 0.05
	b.can_sleep = false
	var mat := PhysicsMaterial.new()
	mat.friction = 0.85
	mat.bounce = 0.0
	b.physics_material_override = mat
	# the limb runs from its bone to the next, as in the rest pose
	var rest := _skel.get_bone_global_rest(_skel.find_bone(spec[0]))
	var along := Vector3.UP * 0.16
	var local := rest.basis.orthonormalized().inverse()
	if spec[1] != &"":
		along = _skel.get_bone_global_rest(_skel.find_bone(spec[1])).origin - rest.origin
	along *= size
	var thick: float = spec[2] * size
	var shape := CollisionShape3D.new()
	var middle := along * 0.5
	if n == "hips" or n == "chest" or n == "spine":
		var box := CapsuleShape3D.new()  # lies across him: as wide as his hips and shoulders
		box.radius = thick
		box.height = (0.36 if n != "spine" else 0.32) * size
		shape.shape = box
		shape.transform = Transform3D(local * Basis(Vector3.BACK, PI / 2.0), local * middle)
	elif n.begins_with("foot"):
		var box := BoxShape3D.new()
		box.size = Vector3(0.085, 0.075, 0.24) * size
		shape.shape = box
		middle = Vector3(0.0, 0.04 * size - rest.origin.y * size, along.z * 0.5)
		shape.transform = Transform3D(local, local * middle)
	else:
		if n == "head":
			middle = Vector3(0, 0.09, 0.015) * size
			along = Vector3.UP * 0.2 * size
		elif n.begins_with("farm"):
			along *= 1.35  # with the hand
			middle = along * 0.5
		var cap := CapsuleShape3D.new()
		cap.radius = thick
		cap.height = maxf(along.length() + thick * 0.6, thick * 2.05)
		shape.shape = cap
		shape.transform = Transform3D(local * Basis(Quaternion(Vector3.UP, along.normalized())), local * middle)
	b.add_child(shape)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = local * middle
	add_child(b)
	b.global_transform = at
	b.reset_physics_interpolation()
	return b


func _joint(p: Part, spec: Array, left: Vector3) -> void:
	var a := p.parent.body
	var b := p.body
	var at := b.global_position
	var joint := PhysicsServer3D.joint_create()
	p.joint = joint
	var frame := Transform3D(Basis.IDENTITY, at)
	if spec[6] == "hinge":
		# bends one way only, from straight to folded, around the way it is bent now
		var upper := (at - a.global_position).normalized()
		var lower := ((b.global_transform * b.center_of_mass) - at).normalized()
		var bent := upper.angle_to(lower)
		var rest_up := _skel.get_bone_global_rest(p.parent.bone)
		# straight: the knee bends around his left, the elbow so that the forearm comes forward
		var axis := (a.global_basis * rest_up.basis.orthonormalized().inverse() * _bends(p.name)).normalized()
		if bent > 0.2:
			var now := upper.cross(lower).normalized()
			if now.dot(axis) > 0.0:
				axis = now
		axis = (axis - upper * axis.dot(upper)).normalized()
		frame.basis = Basis(upper, axis.cross(upper), axis)
		PhysicsServer3D.joint_make_hinge(joint, a.get_rid(), a.global_transform.affine_inverse() * frame, b.get_rid(), b.global_transform.affine_inverse() * frame)
		PhysicsServer3D.hinge_joint_set_flag(joint, PhysicsServer3D.HINGE_JOINT_FLAG_USE_LIMIT, true)
		# (the engine counts a hinge's turn the other way round: upper is toward straight, lower toward folded)
		PhysicsServer3D.hinge_joint_set_param(joint, PhysicsServer3D.HINGE_JOINT_LIMIT_UPPER, maxf(bent - 0.03, 0.0) if upper.cross(lower).dot(axis) >= 0.0 else 0.0)
		PhysicsServer3D.hinge_joint_set_param(joint, PhysicsServer3D.HINGE_JOINT_LIMIT_LOWER, -maxf(deg_to_rad(spec[7]) - bent, 0.1))
	else:
		# a cone round the middle of its reach, wide enough for the pose he is in
		var rest_turn := _skel.get_bone_global_rest(p.parent.bone).basis.orthonormalized().inverse() * _skel.get_bone_global_rest(p.bone).basis.orthonormalized()
		var lean := Basis(a.global_basis * _skel.get_bone_global_rest(p.parent.bone).basis.orthonormalized().inverse() * Vector3.RIGHT, -deg_to_rad(MIDDLE.get(p.name, 0.0)))
		var along := b.center_of_mass.normalized()
		var middle := (lean * (a.global_basis * rest_turn * along)).normalized()
		if p.name.begins_with("uarm"):  # an arm hangs out and a little ahead and down, not straight out
			var out := a.global_basis * _skel.get_bone_global_rest(p.parent.bone).basis.orthonormalized().inverse() * Vector3(1.0 if p.name.ends_with("_l") else -1.0, -0.55, 0.45)
			middle = out.normalized()
		var now := (b.global_basis * along).normalized()
		var swing := now.angle_to(middle)
		var side := now.cross(Vector3.UP if absf(now.y) < 0.9 else Vector3.RIGHT).normalized()
		var here := Basis(now, side, now.cross(side))
		var there := Basis(Quaternion(now, middle)) * here if now.dot(middle) > -0.99 else here
		PhysicsServer3D.joint_make_cone_twist(joint, a.get_rid(), a.global_transform.affine_inverse() * Transform3D(there, at), b.get_rid(), b.global_transform.affine_inverse() * Transform3D(here, at))
		PhysicsServer3D.cone_twist_joint_set_param(joint, PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN, maxf(deg_to_rad(spec[7]), swing + 0.05))
		PhysicsServer3D.cone_twist_joint_set_param(joint, PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN, deg_to_rad(spec[8]))
	PhysicsServer3D.joint_disable_collisions_between_bodies(joint, true)


## The axis a straight knee or elbow bends around (rest pose).
static func _bends(n: String) -> Vector3:
	if n.begins_with("shin"):
		return Vector3.RIGHT
	return Vector3.DOWN if n.ends_with("_l") else Vector3.UP


## His limbs touch each other where that makes sense, and are not already touching.
func _touching() -> void:
	var list: Array = parts.keys()
	for i in list.size():
		for k in range(i + 1, list.size()):
			var a: Part = parts[list[i]]
			var b: Part = parts[list[k]]
			var legs: bool = (a.name.contains("shin") or a.name.contains("thigh")) and (b.name.contains("shin") or b.name.contains("thigh")) and a.name.right(1) != b.name.right(1)
			var arm: bool = (a.name.begins_with("farm") or b.name.begins_with("farm")) and (a.name in ["hips", "spine", "chest"] or b.name in ["hips", "spine", "chest"])
			var room: float = (a.body.global_transform * a.body.center_of_mass).distance_to(b.body.global_transform * b.body.center_of_mass)
			if not (legs and room > 0.2 or arm and room > 0.36):
				a.body.add_collision_exception_with(b.body)
	for other in _falling:
		if other != self and is_instance_valid(other):
			for n: String in other.parts:
				for m: String in parts:
					(parts[m].body as RigidBody3D).add_collision_exception_with(other.parts[n].body)


## What he held falls by itself.
func _drop_held(flat: Vector3) -> void:
	if CombatFx.limbs == null:
		return
	for side: String in ["l", "r"]:
		var got: Node = CombatFx.limbs.drop_held(model, side, flat * 0.9 + _going * 0.7 + Vector3.UP * randf_range(0.2, 0.8), _hidden)
		if got:
			_dropped.append(got)


## How each joint would be turned: like the death clip at first (his knees give way), then, while the clip still
## kneels, back and legs straighten out so he lies stretched and not in a ball. Each man a little differently.
func _sync_goals() -> void:
	var flat := smoothstep(0.2, 0.5, _time)
	var legs := smoothstep(0.35, 0.65, _time)  # later: pushed straight while he still stands, a leg goes into the ground
	for n: String in parts:
		var p: Part = parts[n]
		if p.parent == null:
			continue
		p.goal = (_pose.clip_turn(PARTS[p.parent.name][0]).inverse() * _pose.clip_turn(PARTS[n][0])).normalized()
		if not p.arm:
			p.goal = p.goal.slerp(p.straight, flat if p.name in ["spine", "chest", "head"] else legs)


func _muscles() -> void:
	_sync_goals()
	# weak at the blow, up by 0.3 s, the arms gone after a second; back and legs let go a little later, so that a man
	# who landed folded up still sinks flat
	var tight := lerpf(0.12, 1.0, smoothstep(0.08, 0.32, _time)) * (1.0 - smoothstep(0.75, 1.1, _time))
	var trunk := lerpf(0.12, 1.0, smoothstep(0.08, 0.32, _time)) * lerpf(1.0, 0.25, smoothstep(0.6, 0.9, _time)) * (1.0 - smoothstep(1.0, 1.5, _time))
	if _time > 0.9:
		_lower_arms()
	if trunk <= 0.0:
		return
	for n: String in parts:
		var p: Part = parts[n]
		if p.parent == null:
			continue
		var a := p.parent.body
		var b := p.body
		var want := (a.global_basis.get_rotation_quaternion() * p.goal).normalized()
		var gap := want * b.global_basis.get_rotation_quaternion().inverse()
		if gap.w < 0.0:
			gap = -gap
		var turn := gap.get_axis() * gap.get_angle() if gap.get_angle() > 0.001 else Vector3.ZERO
		var load := minf(p.heavy, 2.5)
		var pull := (turn * PULL * PULL - (b.angular_velocity - a.angular_velocity) * 2.0 * BRAKE * PULL) * load
		pull = pull.limit_length(p.most) * (tight * 0.67 if p.arm else trunk)
		# both ends the same: a muscle bends him, it cannot move or spin him
		b.apply_torque(pull)
		a.apply_torque(-pull)


## The ground is often a surface without thickness, and the weight of a falling man can press a foot through it:
## what has gone through between two of his joints is set back on top.
func _keep_out() -> void:
	var space := get_world_3d().direct_space_state
	for n: String in ["foot_l", "foot_r", "farm_l", "farm_r", "shin_l", "shin_r"]:
		if not parts.has(n):
			continue
		var p: Part = parts[n]
		var up := p.parent.body
		var at := p.body.global_transform * p.body.center_of_mass
		var ray := PhysicsRayQueryParameters3D.create(up.global_transform * up.center_of_mass, at, 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var back := (hit.normal as Vector3) * (((hit.position as Vector3) - at).dot(hit.normal) + 0.035)
		p.body.global_position += back
		var into := p.body.linear_velocity.dot(hit.normal)
		if into < 0.0:
			p.body.linear_velocity -= (hit.normal as Vector3) * into


## A forearm left standing on its elbow tips over and comes down.
func _lower_arms() -> void:
	for n: String in ["farm_l", "farm_r"]:
		if not parts.has(n):
			continue
		var p: Part = parts[n]
		var b := p.body
		if (b.global_basis * b.center_of_mass).normalized().y < 0.4:
			continue
		var gap := (p.parent.body.global_basis.get_rotation_quaternion() * p.straight).normalized() * b.global_basis.get_rotation_quaternion().inverse()
		if gap.w < 0.0:
			gap = -gap
		var pull := (gap.get_axis() * 4.0 if gap.get_angle() > 0.01 else Vector3.ZERO) - b.angular_velocity * 0.4
		b.apply_torque(pull)
		p.parent.body.apply_torque(-pull)


## He lies still: only the pose stays.
func _lie() -> void:
	if stage != Stage.FALL:
		return
	_pose.keep()
	stage = Stage.LIE
	_stop_weights()
	set_physics_process(false)


## Lets go of the joints at a weight. Always before the weight itself leaves: a joint to a weight that is gone
## crashes the engine when it is freed.
func _unhook(p: Part) -> void:
	for q in _all:
		if (q == p or q.parent == p) and q.joint.is_valid():
			PhysicsServer3D.free_rid(q.joint)
			q.joint = RID()


func _stop_weights() -> void:
	_falling.erase(self)
	for p in _all:
		_unhook(p)
	_all.clear()
	for n: String in parts:
		var b: RigidBody3D = parts[n].body
		if is_instance_valid(b):
			b.queue_free()
	parts.clear()
