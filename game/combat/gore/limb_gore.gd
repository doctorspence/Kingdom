extends Node
## Takes limbs off characters (CombatFx.limbs). sever() starts it, restore() puts the body back
## whole when an enemy comes back to life at a rest.

const BodyParts := preload("res://game/combat/gore/body_parts.gd")
const Cutter := preload("res://game/combat/gore/limb_cutter.gd")
const SeveredPart := preload("res://game/combat/gore/severed_part.gd")
const Stump := preload("res://game/combat/gore/stump.gd")
const FLESH := preload("res://game/combat/gore/flesh_cut.gdshader")
const SOAKED := preload("res://game/combat/gore/soaked.gdshader")

const MAX_PIECES := 24
## A cut may lean this far from square across the limb (degrees).
const MAX_SLANT := 38.0

var fx: Node3D
var _flesh: ShaderMaterial
var _bone: ShaderMaterial
var _soaked: ShaderMaterial
var _pieces: Array[Node] = []


func _ready() -> void:
	_flesh = ShaderMaterial.new()
	_flesh.shader = FLESH
	_flesh.set_shader_parameter("noise_tex", fx.noise)
	_bone = _flesh.duplicate()
	_bone.set_shader_parameter("dry_bone", 1.0)
	_soaked = ShaderMaterial.new()
	_soaked.shader = SOAKED
	_soaked.set_shader_parameter("noise_tex", fx.noise)


## Where a cut through `part` goes, turned with the blade, in the body's rest pose, so it is the
## same on every machine whatever pose it is seen in: [part id, share along the bone, plane normal].
static func plan(model: CharacterModel, part_id: StringName, along: float, blade: Vector3, dir: Vector3) -> Array:
	var sk := model._skeleton
	var part := BodyParts.find(sk, part_id)
	if part == null or not part.limb:
		return []
	var b := sk.find_bone(part.bone)
	var rest := sk.get_bone_global_rest(b)
	var axis := (sk.get_bone_global_rest(sk.find_bone(part.end)).origin - rest.origin).normalized()
	var n := axis
	var flat := blade.cross(dir)
	if flat.length() > 0.2:
		var now := (sk.global_transform * sk.get_bone_global_pose(b)).basis.orthonormalized()
		n = (rest.basis.orthonormalized() * now.inverse() * flat).normalized()
		if n.dot(axis) < 0.0:
			n = -n
		var most := deg_to_rad(MAX_SLANT * (0.5 if part.id == &"head" else 1.0))
		var lean := axis.angle_to(n)
		if lean > most:
			n = axis.slerp(n, most / lean).normalized()
	return [part.id, clampf(along, part.cut_from, part.cut_to), n]


## Cut these limbs off (each from plan()). `push` = the way the blow was going (world).
## `wait`: seconds until the blade gets there; the cutting is worked out meanwhile.
## bleeds = false for old bones. crush = a mace: what it hit is gone, not cut off whole.
func sever(model: CharacterModel, planned: Array, push: Vector3, bleeds := true, crush := false, wait := 0.0) -> void:
	var sk := model._skeleton
	if sk == null or sk.has_meta(&"severed"):
		return
	var job := Cutter.new()
	var parts: Array[BodyParts.Part] = []
	for p in planned:
		var part := BodyParts.find(sk, p[0])
		if part == null or not part.limb:
			continue
		var a := sk.get_bone_global_rest(sk.find_bone(part.bone)).origin
		var b := sk.get_bone_global_rest(sk.find_bone(part.end)).origin
		job.cuts.append({"bone": sk.find_bone(part.bone), "origin": a.lerp(b, p[1]), "normal": (p[2] as Vector3).normalized(), "limit": part.radius * 1.4})
		parts.append(part)
	if job.cuts.is_empty():
		return
	job.gather(sk)
	if job.surfaces.is_empty():
		return
	var state := {"meshes": {}, "added": [], "hidden": []}
	sk.set_meta(&"severed", state)
	var task := WorkerThreadPool.add_task(job.work, true, "cut limb")
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	# Gone, or whole again (a rest), while we were cutting?
	if not is_instance_valid(sk) or not sk.is_inside_tree() or not is_same(sk.get_meta(&"severed", {}), state):
		return
	Audio.sfx(&"sever" if bleeds else &"sever_bone", model.global_position + Vector3.UP * 1.2)
	for mi: MeshInstance3D in job.bodies:
		if not is_instance_valid(mi):
			continue
		state.meshes[mi] = [mi.mesh, mi.material_overlay]
		mi.mesh = job.bodies[mi]
		if bleeds:
			mi.material_overlay = _soaked
	for i in job.cuts.size():
		if (job.pieces[i] as Dictionary).is_empty():
			continue
		# The body has moved a little since the limb's pose was taken: move the piece with it.
		var b: int = job.cuts[i].bone
		var moved := (sk.global_transform * sk.get_bone_global_pose(b)) * job.pose[b].affine_inverse()
		job.pieces[i].at = moved * (job.pieces[i].at as Transform3D)
		_stump(sk, job, i, state, bleeds, push)
		if crush:
			_burst(job.pieces[i], push, bleeds)
		else:
			_throw(model, parts[i], job.pieces[i], push, state, bleeds)
		_let_go(model, sk, job, i, push, state)


func _stump(sk: Skeleton3D, job: Cutter, i: int, state: Dictionary, bleeds: bool, push: Vector3) -> void:
	var cut: Dictionary = job.cuts[i]
	var to_bone := job.rest[cut.bone].affine_inverse()
	var holder := BoneAttachment3D.new()
	holder.bone_name = sk.get_bone_name(cut.bone)
	sk.add_child(holder)
	state.added.append(holder)
	var face := MeshInstance3D.new()
	face.mesh = Cutter.face_mesh(job.stumps[i], to_bone)
	face.material_override = _flesh if bleeds else _bone
	holder.add_child(face)
	if not bleeds:
		return
	var s := Stump.new()
	s.fx = fx
	s.width = job.stumps[i].radius
	var out: Vector3 = (to_bone.basis * (cut.normal as Vector3)).normalized()
	s.transform = Transform3D(Basis.looking_at(out, Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT), to_bone * (cut.origin as Vector3) + out * 0.015)
	holder.add_child(s)
	fx.spray(s.global_position, (-s.global_basis.z.normalized() + push.normalized() * 1.1).normalized(), Vector3.ZERO, 1.9)


func _throw(model: CharacterModel, part: BodyParts.Part, piece: Dictionary, push: Vector3, state: Dictionary, bleeds: bool) -> void:
	var body := SeveredPart.new()
	body.name = "Severed"
	body.fx = fx
	body.bleeds = bleeds
	body.cut_at = piece.cut_at
	body.cut_out = piece.cut_out
	body.mass = 5.0 if part.id == &"head" else 4.0
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = piece.hull
	shape.shape = hull
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	mi.mesh = piece.mesh
	if bleeds:
		mi.material_overlay = _soaked
	body.add_child(mi)
	var face := MeshInstance3D.new()
	face.mesh = piece.face
	face.material_override = _flesh if bleeds else _bone
	body.add_child(face)
	var flat := Vector3(push.x, 0.0, push.z)
	var out := ((piece.at as Transform3D).origin - model.global_position) * Vector3(1, 0, 1)
	var v := flat * randf_range(1.5, 2.6) + out.normalized() * randf_range(0.3, 0.9) + Vector3.UP * randf_range(1.2, 2.4)
	if part.id == &"head":
		v = flat * randf_range(1.2, 2.0) + Vector3.UP * randf_range(2.4, 3.3)
	elif String(part.id).begins_with("thigh") or String(part.id).begins_with("shin"):
		v *= 0.55
	_drop_in(body, piece.at, v, state)
	var turn := push.cross(Vector3.UP)
	body.angular_velocity = turn.normalized() * -randf_range(3.0, 7.0) + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 5.0


func _burst(piece: Dictionary, push: Vector3, bleeds: bool) -> void:
	var at := (piece.at as Transform3D).origin
	if not bleeds:
		fx.dust(at, push, 2.0)
		return
	fx.spray(at, push + Vector3.UP * 0.5, Vector3.ZERO, 2.2)
	fx.spray(at, Vector3.UP + push * 0.4, push, 1.4)


func _drop_in(body: RigidBody3D, at: Transform3D, v: Vector3, state: Dictionary) -> void:
	CombatFx.world().add_child(body)
	body.global_transform = at
	body.reset_physics_interpolation()
	body.linear_velocity = v
	state.added.append(body)
	_pieces = _pieces.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	_pieces.append(body)
	while _pieces.size() > MAX_PIECES:
		(_pieces.pop_front() as Node).queue_free()


## A hand that comes off lets go of what it held: the sword or shield falls by itself.
func _let_go(model: CharacterModel, sk: Skeleton3D, job: Cutter, i: int, push: Vector3, state: Dictionary) -> void:
	for side in ["l", "r"]:
		var hand := sk.find_bone("hand_" + side)
		if hand < 0 or job.below[i][hand] == 0:
			continue
		var body := drop_held(model, side, push * randf_range(0.6, 1.4) + Vector3.UP * randf_range(0.8, 1.6), state.hidden)
		if body:
			state.added.append(body)


## What a hand holds falls by itself (the item in the hand is hidden and added to `hidden`). Null: nothing in it.
func drop_held(model: CharacterModel, side: String, v: Vector3, hidden: Array) -> RigidBody3D:
	var torch: Variant = model._carried.get(side)
	if torch != null and is_instance_valid(torch) and (torch as Node3D).visible:
		(torch as Node3D).visible = false
		hidden.append(torch)
	var item: Variant = model._hand_items.get(side)
	if item == null or not is_instance_valid(item) or not (item as Node3D).visible or (item as Node3D).get_parent() != model._hand_holders.get(side):
		return null
	var held := item as Node3D
	var body := SeveredPart.new()
	body.name = "DroppedWeapon"
	body.bleeds = false
	body.land_cue = &"clang_block"
	body.mass = 3.0
	var box := _bounds(held)
	var size := held.global_basis.get_scale()
	var place := Transform3D(held.global_basis.orthonormalized(), held.global_transform * box.get_center())
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = (box.size * size).max(Vector3.ONE * 0.03)
	shape.shape = b
	body.add_child(shape)
	var copy := held.duplicate(0) as Node3D
	body.add_child(copy)
	copy.transform = place.affine_inverse() * held.global_transform
	held.visible = false
	hidden.append(held)
	_drop_in(body, place, v, {"added": []})
	body.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 8.0
	return body


static func _bounds(item: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in item.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := (item.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box if not first else AABB(Vector3.ONE * -0.05, Vector3.ONE * 0.1)


## Whole again: limbs back on, wounds gone, pieces taken off the ground.
func restore(model: CharacterModel) -> void:
	var sk := model._skeleton
	if sk == null:
		return
	fx.clean(sk)
	if not sk.has_meta(&"severed"):
		return
	var state: Dictionary = sk.get_meta(&"severed")
	sk.remove_meta(&"severed")
	for mi in state.meshes:
		if is_instance_valid(mi):
			mi.mesh = state.meshes[mi][0]
			mi.material_overlay = state.meshes[mi][1]
	for n in state.added:
		if is_instance_valid(n):
			(n as Node).queue_free()
	for n in state.hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = true


static func is_severed(model: CharacterModel) -> bool:
	return model._skeleton != null and model._skeleton.has_meta(&"severed")
