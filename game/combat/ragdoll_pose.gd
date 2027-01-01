class_name RagdollPose
extends SkeletonModifier3D
## Draws a falling man (Ragdoll) the way his weights lie: first the pose the blow met him in, then the weights, then
## the pose he came to rest in. Runs last on the skeleton, over the death clip, which it only reads.

const TRUNK_GIVE := 0.02

var owner_body: Ragdoll
var _first: Array[Transform3D] = []    # the whole body when he was hit (each bone in its parent)
var _clip := {}                        # bone name -> turn in the clip now (skeleton space)
var _kept: Array[Transform3D] = []
var _ribs := Vector3.ZERO
var _order: Array = []                 # [part, bone, size]


func has_pose() -> bool:
	return not _first.is_empty()


## Where a bone is in the pose he is held or lies in (skeleton space).
func place(bone: StringName) -> Transform3D:
	var sk := get_skeleton()
	var b := sk.find_bone(bone)
	var list := _kept if not _kept.is_empty() else _first
	var t := Transform3D.IDENTITY
	while b >= 0:
		t = list[b] * t
		b = sk.get_bone_parent(b)
	return t


func clip_turn(bone: StringName) -> Quaternion:
	return _clip.get(bone, Quaternion.IDENTITY)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(owner_body):
		return
	if _first.is_empty():
		for b in sk.get_bone_count():
			_first.append(sk.get_bone_pose(b))
		_ribs = sk.get_bone_global_pose(sk.find_bone(&"spine_01")).affine_inverse() * sk.get_bone_global_pose(sk.find_bone(&"spine_03")).origin
	if not _kept.is_empty():
		for b in mini(_kept.size(), sk.get_bone_count()):
			sk.set_bone_pose(b, _kept[b])
		return
	for n: String in Ragdoll.PARTS:
		var bone: StringName = Ragdoll.PARTS[n][0]
		_clip[bone] = sk.get_bone_global_pose(sk.find_bone(bone)).basis.orthonormalized().get_rotation_quaternion()
	for b in mini(_first.size(), sk.get_bone_count()):
		sk.set_bone_pose(b, _first[b])
	if owner_body.stage == Ragdoll.Stage.FALL:
		_put(sk, true)


## The bones go where the weights are.
func _put(sk: Skeleton3D, drawn: bool) -> void:
	var to := (sk.get_global_transform_interpolated() if drawn else sk.global_transform).affine_inverse()
	for n: String in Ragdoll.PARTS:
		if not owner_body.parts.has(n):
			continue
		var body: RigidBody3D = owner_body.parts[n].body
		var b := sk.find_bone(Ragdoll.PARTS[n][0])
		if n == "chest":  # the bone between belly and chest takes half of the turn
			var mid := sk.get_bone_parent(b)
			if mid >= 0 and sk.get_bone_name(mid) == "spine_02":
				_between(sk, mid, b, to * (body.get_global_transform_interpolated() if drawn else body.global_transform))
		var at := to * (body.get_global_transform_interpolated() if drawn else body.global_transform)
		var size := sk.get_bone_global_pose(b).basis.get_scale()
		at.basis = at.basis.orthonormalized().scaled_local(size)
		if n != "hips":  # the joints hold: what they give for a moment when he hits the ground is not shown
			var joint := sk.get_bone_global_pose(b).origin
			if n == "chest":  # it turns where its weight hangs on the belly's, whatever the bone between them does
				joint = sk.get_bone_global_pose(sk.find_bone(&"spine_01")) * _ribs
			at.origin = joint + ((at.origin - joint).limit_length(TRUNK_GIVE) if n in ["spine", "chest"] else Vector3.ZERO)
		sk.set_bone_global_pose(b, at)


func _between(sk: Skeleton3D, mid: int, top: int, chest: Transform3D) -> void:
	var was := sk.get_bone_global_pose(top).basis.orthonormalized().get_rotation_quaternion()
	var turn := chest.basis.orthonormalized().get_rotation_quaternion() * was.inverse()
	var pose := sk.get_bone_global_pose(mid)
	pose.basis = Basis(Quaternion.IDENTITY.slerp(turn.normalized(), 0.5)) * pose.basis
	sk.set_bone_global_pose(mid, pose)


## Keep the pose he has now.
func keep() -> void:
	var sk := get_skeleton()
	if sk == null or _first.is_empty():
		return
	for b in mini(_first.size(), sk.get_bone_count()):
		sk.set_bone_pose(b, _first[b])
	_put(sk, false)
	var list: Array[Transform3D] = []
	for b in sk.get_bone_count():
		list.append(sk.get_bone_pose(b))
	_kept = list
