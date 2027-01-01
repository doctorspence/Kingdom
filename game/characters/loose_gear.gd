class_name LooseGear
extends SkeletonModifier3D
## What hangs loose on a character comes after him, and swings on a moment when he stops: belt ends, pouches,
## the satchel, the ends of a rope belt, a hood lying on the back, and weapons and shields that are put away.
##
## Each of them gets one or two small bones of its own ("loose_...") on the body skeleton. The clothes are the
## same meshes as before; only the vertices of the hanging part are handed over to those bones (_hand_over(),
## once for each mesh). Every bone's end is a small weight on a spring that pulls it to the place where it was
## made to hang, moved along with the body. The body's pushes, the wind of his own speed and his legs swing it.
## Each weight has its own goal: nothing is driven by the weight before it, or it would whip.
##
## The last layer that moves bones. Cloaks are cape_sim.gd; this tells them where things are stowed on the back.
## Check: tests/loose_gear_check.gd.

## piece (Outfit_<piece>) of a look -> parts: [name, body bone, where it hangs from, its free end, box of its
## vertices (from, to; rest pose), swings a second at the root and at the end, how far it may swing (degrees), bones]
const PARTS := {
	"martial/belt": [
		["belt_end", "pelvis", Vector3(0.11, 1.01, 0.155), Vector3(0.12, 0.62, 0.165), Vector3(0.035, 0.55, 0.10), Vector3(0.20, 1.0, 0.30), 4.0, 2.0, 70.0, 2],
		["pouch", "pelvis", Vector3(-0.115, 1.045, 0.17), Vector3(-0.115, 0.92, 0.18), Vector3(-0.185, 0.90, 0.125), Vector3(-0.045, 1.02, 0.24), 5.0, 5.0, 16.0, 1],
		["pouch_side", "pelvis", Vector3(-0.21, 1.035, 0.11), Vector3(-0.21, 0.94, 0.11), Vector3(-0.27, 0.92, 0.05), Vector3(-0.165, 1.01, 0.125), 5.5, 5.5, 14.0, 1],
		["tools", "pelvis", Vector3(-0.20, 1.03, -0.10), Vector3(-0.20, 0.86, -0.11), Vector3(-0.27, 0.78, -0.18), Vector3(-0.14, 0.99, 0.03), 4.5, 4.5, 18.0, 1],
	],
	"martial/satchel": [["satchel", "pelvis", Vector3(0.25, 1.06, -0.04), Vector3(0.27, 0.80, -0.04), Vector3(0.195, 0.75, -0.20), Vector3(0.40, 1.03, 0.12), 3.2, 3.2, 20.0, 1]],
	"vanguard/rope": [["rope_end", "pelvis", Vector3(0.10, 1.03, 0.155), Vector3(0.085, 0.60, 0.18), Vector3(0.04, 0.55, 0.11), Vector3(0.15, 1.015, 0.26), 4.0, 2.0, 70.0, 2]],
	"mystic/rope": [["rope_end", "pelvis", Vector3(0.10, 1.02, 0.145), Vector3(0.085, 0.61, 0.18), Vector3(0.04, 0.55, 0.11), Vector3(0.15, 1.005, 0.26), 4.0, 2.0, 70.0, 2]],
	"mystic/hood_down": [["hood_tip", "spine_03", Vector3(0.0, 1.53, -0.13), Vector3(0.0, 1.42, -0.33), Vector3(-0.20, 1.30, -0.40), Vector3(0.20, 1.64, -0.15), 4.0, 3.0, 14.0, 1]],
}
## The robe and coat meshes that carry the same rope inside (worn without armor).
const SAME_AS := {"vanguard/skirt": "vanguard/rope", "mystic/skirt": "mystic/rope"}
const CAPE := preload("res://game/characters/cape_sim.gd")
const BRAKE := 0.2            # 1 = does not swing at all
const PUSH := 120.0           # the most a jolt may push (m/s2)
const WIND := 2.6             # how hard his own speed blows at a free end (1/s)
const GUST := 0.35            # and how unevenly
const LEG := [0.088, 0.062]   # how thick a clothed thigh is at the hip and the knee (m)
const FAR := 28.0
## Things put away: swings a second, and how far (degrees) at the hip and on the back.
const STOWED := 3.6
const STOWED_HIP := 7.0
const STOWED_BACK := 2.5

var model: Node3D
var parts: Array[Part] = []
var stowed := {}              # side -> Part
static var _made := {}        # mesh -> [new mesh, new skin]; the same for every character that wears it

var _legs: Array = []
var _thighs: Array = []       # hip and knee of both, as last seen (world)
var _last := Vector3.INF
var _vel := Vector3.ZERO
var _time := 0.0
var _rng := RandomNumberGenerator.new()


class Part:
	var name := ""
	var body := -1                # the bone it hangs from
	var bones: Array[int] = []
	var root := Vector3.ZERO      # in the rest pose
	var points: Array[Vector3] = []
	var carry: Array = []         # for each point: [[bone, offset in it, weight] ...]: where the clothes would take it
	var swings: Array[float] = []
	var most := 1.0               # radians
	var off: Array[Vector3] = []  # from the goal (world)
	var going: Array[Vector3] = []
	var goal: Array[Vector3] = [] # a picture ago
	var goal_going: Array[Vector3] = []
	var legs := false
	var seed := 0.0


func setup(skeleton: Skeleton3D, owner_model: Node3D) -> bool:
	model = owner_model
	for s: String in ["l", "r"]:
		_legs.append([skeleton.find_bone("thigh_" + s), skeleton.find_bone("calf_" + s)])
	return skeleton.find_bone("pelvis") >= 0 and not _legs[0].has(-1) and not _legs[1].has(-1)


## The clothes changed: find what hangs loose on them. `outfit`: piece -> mesh nodes.
func dress(look: String, outfit: Dictionary) -> void:
	var skeleton := get_skeleton()
	parts.clear()
	if skeleton == null:
		return
	var found := {}
	for piece: String in outfit:
		var key := look + "/" + piece
		key = SAME_AS.get(key, key)
		if not PARTS.has(key):
			continue
		for n: Node in outfit[piece]:
			var m := n as MeshInstance3D
			if m == null or m.mesh == null or m.skin == null:
				continue
			for spec: Array in PARTS[key]:
				if not found.has(spec[0]):
					found[spec[0]] = _part(skeleton, spec)
					parts.append(found[spec[0]])
			var done: Array = _hand_over(skeleton, m.mesh as ArrayMesh, m.skin, PARTS[key])
			m.mesh = done[0]
			m.skin = done[1]
			for spec: Array in PARTS[key]:
				if (found[spec[0]] as Part).carry.is_empty():
					(found[spec[0]] as Part).carry = done[2][spec[0]]


func _bone(skeleton: Skeleton3D, n: String, parent: int, at: Vector3) -> int:
	var b := skeleton.find_bone(n)
	if b < 0:
		b = skeleton.add_bone(n)
		skeleton.set_bone_parent(b, parent)
	var rest := skeleton.get_bone_global_rest(parent).affine_inverse() * Transform3D(Basis.IDENTITY, at)
	skeleton.set_bone_rest(b, rest)
	skeleton.set_bone_pose(b, rest)
	return b


func _part(skeleton: Skeleton3D, spec: Array) -> Part:
	var p := Part.new()
	p.name = spec[0]
	p.body = skeleton.find_bone(spec[1])
	p.root = spec[2]
	var end: Vector3 = spec[3]
	var count: int = spec[9]
	for i in count:
		p.points.append(p.root.lerp(end, float(i + 1) / count))
		p.swings.append(lerpf(spec[6], spec[7], float(i) / maxi(count - 1, 1)))
		p.bones.append(_bone(skeleton, "loose_%s%d" % [p.name, i], p.body, p.root if i == 0 else p.points[i - 1]))
	p.most = deg_to_rad(spec[8])
	p.legs = spec[1] == "pelvis"
	p.seed = absf(p.root.x * 37.0 + p.root.z * 11.0)
	return p


## The same mesh with the loose vertices on the loose bones. [mesh, skin, part name -> what its points followed before]
static func _hand_over(skeleton: Skeleton3D, mesh: ArrayMesh, skin: Skin, specs: Array) -> Array:
	if _made.has(mesh):
		return _made[mesh]
	var new_skin := skin.duplicate() as Skin
	var first := {}    # part name -> its first bind
	for spec: Array in specs:
		first[spec[0]] = new_skin.get_bind_count()
		for i in int(spec[9]):
			var n := "loose_%s%d" % [spec[0], i]
			new_skin.add_named_bind(n, skeleton.get_bone_global_rest(skeleton.find_bone(n)).affine_inverse())
	var follow := {}   # part -> for each point {bind: weight}
	for spec: Array in specs:
		follow[spec[0]] = []
		for i in int(spec[9]):
			(follow[spec[0]] as Array).append({})
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / v.size()
		for i in v.size():
			for spec: Array in specs:
				var from: Vector3 = spec[4]
				var to: Vector3 = spec[5]
				var p := v[i]
				if p.x < from.x or p.y < from.y or p.z < from.z or p.x > to.x or p.y > to.y or p.z > to.z:
					continue
				var root: Vector3 = spec[2]
				var line: Vector3 = (spec[3] as Vector3) - root
				var along := clampf((p - root).dot(line) / line.length_squared(), 0.0, 1.0)
				var two: bool = spec[9] == 2
				# hanging cloth leaves the belt softly, a pouch hangs by its loop as one piece
				var share := smoothstep(0.02, 0.2, along) if two else smoothstep(0.0, 0.12, maxf(along, (root.y - p.y) / 0.3))
				var lower := smoothstep(0.35, 0.75, along) if two else 0.0
				for k in (2 if two else 1):
					var near := maxf(0.0, 1.0 - absf(along - float(k + 1) / (2 if two else 1)) * 4.0)
					if near > 0.0:
						var list: Dictionary = follow[spec[0]][k]
						for j in per:
							var w := weights[i * per + j]
							if w > 0.0:
								list[bones[i * per + j]] = list.get(bones[i * per + j], 0.0) + w * near
				var mine: Array = [[first[spec[0]], share * (1.0 - lower)]]
				if two:
					mine.append([first[spec[0]] + 1, share * lower])
				_reweigh(bones, weights, i * per, per, 1.0 - share, mine)
				break
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		var format := mesh.surface_get_format(s)
		var flags := format & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		for c in 4:
			flags |= format & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), a, [], {}, flags)
		out.surface_set_material(s, mesh.surface_get_material(s))
		out.surface_set_name(s, mesh.surface_get_name(s))
	for key in mesh.get_meta_list():
		out.set_meta(key, mesh.get_meta(key))
	out.resource_name = mesh.resource_name
	out.custom_aabb = mesh.get_aabb().grow(0.3)
	var carried := {}
	for spec: Array in specs:
		var lists: Array = []
		for i in int(spec[9]):
			var all: Dictionary = follow[spec[0]][i]
			var total := 0.0
			for b: int in all:
				total += all[b]
			var one: Array = []
			for b: int in all:
				if all[b] / total > 0.04:
					var bone := skeleton.find_bone(skin.get_bind_name(b)) if skin.get_bind_name(b) != &"" else skin.get_bind_bone(b)
					one.append([bone, all[b] / total])
			lists.append(one)
		carried[spec[0]] = lists
	_made[mesh] = [out, new_skin, carried]
	_made[out] = _made[mesh]  # already done
	return _made[mesh]


## Scale the weights of one vertex and add new ones in place of its least.
static func _reweigh(bones: PackedInt32Array, weights: PackedFloat32Array, at: int, per: int, keep: float, mine: Array) -> void:
	for j in per:
		weights[at + j] *= keep
	for m: Array in mine:
		if m[1] <= 0.0:
			continue
		var least := at
		for j in per:
			if weights[at + j] < weights[least]:
				least = at + j
		bones[least] = m[0]
		weights[least] = m[1]
	var total := 0.0
	for j in per:
		total += weights[at + j]
	for j in per:
		weights[at + j] /= maxf(total, 0.0001)


## A holder on the hip or back gets a bone of its own to swing on. Returns that bone's name.
func hang_up(side: String, bone: StringName, spot: Vector3) -> StringName:
	var skeleton := get_skeleton()
	var back := String(bone).begins_with("spine")
	var p := Part.new()
	p.name = "stow_" + side
	p.body = skeleton.find_bone(bone)
	# a belt or baldric holds it at the top: it swings about there
	p.root = spot + (Vector3(0, 0.12, 0.06) if back else Vector3.ZERO)
	p.points = [p.root + Vector3(0, -0.4, 0)]
	p.swings = [STOWED]
	p.most = deg_to_rad(STOWED_BACK if back else STOWED_HIP)
	p.seed = 3.0 if side == "r" else 7.0
	p.carry = [[[p.body, 1.0]]]
	var n := "loose_stow_" + side
	var b := skeleton.find_bone(n)
	if b >= 0 and skeleton.get_bone_parent(b) != p.body:
		skeleton.set_bone_parent(b, p.body)
	# the bone sits exactly on the body bone's own place, so the holder's numbers stay as they are
	p.bones = [_bone(skeleton, n, p.body, Vector3.ZERO)]
	skeleton.set_bone_rest(p.bones[0], Transform3D.IDENTITY)
	skeleton.set_bone_pose(p.bones[0], Transform3D.IDENTITY)
	stowed[side] = p
	return n


func reset() -> void:
	_last = Vector3.INF


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or delta <= 0.0 or parts.is_empty() and stowed.is_empty():
		return
	var world := skeleton.get_global_transform_interpolated()
	var cam := get_viewport().get_camera_3d()
	var near := cam == null or cam.global_position.distance_squared_to(world.origin) < FAR * FAR
	var moved := world.origin - _last if _last != Vector3.INF else Vector3.INF
	var fresh := not near or moved == Vector3.INF or moved.length() > maxf(1.0, 25.0 * delta)
	_last = world.origin if near else Vector3.INF
	_time += delta
	_vel = Vector3.ZERO if fresh else _vel.lerp(moved / delta, 1.0 - exp(-14.0 * delta))
	var thighs: Array = []
	for l: Array in _legs:
		thighs.append([world * skeleton.get_bone_global_pose(l[0]).origin, world * skeleton.get_bone_global_pose(l[1]).origin])
	_thighs = thighs
	for p in parts:
		_swing(skeleton, world, p, thighs, delta, fresh)
	for side: String in stowed:
		_swing(skeleton, world, stowed[side], thighs, delta, fresh)
	_cover_capes(skeleton)


## A shield or a long weapon on the back lies over the cloak: the cloak cannot blow out through it.
func _cover_capes(skeleton: Skeleton3D) -> void:
	var lids: Array = []
	if model.is_sheathed():
		for side: String in stowed:
			var p: Part = stowed[side]
			var holder: Node3D = model._stow_holders.get(side)
			var item: Node3D = model._hand_items.get(side)
			if not String(skeleton.get_bone_name(p.body)).begins_with("spine") or not is_instance_valid(holder) or not is_instance_valid(item) or item.get_parent() != holder:
				continue
			if not item.has_meta(&"loose_box"):
				item.set_meta(&"loose_box", model.box_of(item))
			var box: AABB = item.get_meta(&"loose_box")
			var at := skeleton.get_bone_global_pose(p.bones[0]) * (holder.get_meta(&"stow") as Transform3D)
			var mid := box.get_center()
			lids.append([at * Vector3(mid.x, box.position.y, mid.z), at * Vector3(mid.x, box.end.y, mid.z), maxf(box.size.x, box.size.z) * 0.5, minf(box.size.x, box.size.z) * 0.5])
	for c in skeleton.get_children():
		if c is CAPE:
			(c as CAPE).lids = lids


func _swing(skeleton: Skeleton3D, world: Transform3D, p: Part, thighs: Array, delta: float, fresh: bool) -> void:
	var holder := p.name.begins_with("stow_")
	var body := skeleton.get_bone_global_pose(p.body)
	var body_rest := skeleton.get_bone_global_rest(p.body)
	var moved := world * body * body_rest.affine_inverse()  # rest pose -> where the hips have it now (world)
	var root := moved * p.root
	var n := p.points.size()
	if p.off.size() != n:
		p.off.resize(n)
		p.going.resize(n)
		p.goal.resize(n)
		p.goal_going.resize(n)
		fresh = true
	var top := root
	var turned := moved.basis.orthonormalized()
	for i in n:
		# where it hangs, as the body carries it
		var goal := Vector3.ZERO
		var total := 0.0
		for c: Array in (p.carry[i] if i < p.carry.size() else []):
			goal += (world * skeleton.get_bone_global_pose(c[0]) * skeleton.get_bone_global_rest(c[0]).affine_inverse() * p.points[i]) * c[1]
			total += c[1]
		goal = goal / total if total > 0.01 else moved * p.points[i]
		var long := p.points[i].distance_to(p.root if i == 0 else p.points[i - 1]) * world.basis.get_scale().y
		if fresh:
			p.off[i] = Vector3.ZERO
			p.going[i] = Vector3.ZERO
			p.goal_going[i] = _vel
		else:
			var v := (goal - p.goal[i]) / delta
			p.going[i] -= (v - p.goal_going[i]).limit_length(PUSH * delta)  # the body goes: it stays behind
			p.goal_going[i] = v
			var w := TAU * p.swings[i]
			var end := float(i + 1) / n
			var gust := 1.0 + GUST * (sin(_time * 7.3 + p.seed) * 0.6 + sin(_time * 11.9 + p.seed * 2.3 + i) * 0.4)
			var wind := -_vel * WIND * end * gust * (0.25 if holder else 1.0)
			var left := minf(delta, 0.1)
			while left > 0.0:
				var dt := minf(left, 1.0 / 120.0)
				left -= dt
				p.going[i] += (wind - p.off[i] * w * w - p.going[i] * 2.0 * BRAKE * w) * dt
				p.off[i] += p.going[i] * dt
		p.goal[i] = goal
		var at := goal + p.off[i]
		if p.legs and not holder:
			at = _out_of_legs(at, goal, thighs)
		# as long as it is, and not further round than it can go
		var hangs := (goal - top if (goal - top).length() > 0.01 else Vector3.DOWN).normalized()
		var way := (at - top).normalized() if at.distance_to(top) > 0.01 else hangs
		var angle := hangs.angle_to(way)
		if angle > p.most:
			way = hangs.slerp(way, p.most / angle)
		at = top + way * long
		if p.legs and not holder:
			at = _out_of_legs(at, goal, thighs)
			way = (at - top).normalized()
		# what held it back also took that part of its speed
		var held := at - goal - p.off[i]
		if held.length() > 0.0001:
			var against := p.going[i].dot(held.normalized())
			if against < 0.0:
				p.going[i] -= held.normalized() * against
		p.off[i] = at - goal
		var made := (moved.basis * (p.points[i] - (p.root if i == 0 else p.points[i - 1]))).normalized()
		var turn := Quaternion(made, way) if made.dot(way) > -0.99 else Quaternion.IDENTITY
		var pose: Transform3D
		if holder:  # swings about the belt, sits where the body bone sits
			var around := Transform3D(Basis(turn), top - Basis(turn) * top)
			pose = world.affine_inverse() * around * world * body
		else:
			pose = world.affine_inverse() * Transform3D(Basis(turn) * turned, top)
			pose.basis = pose.basis.orthonormalized()
		skeleton.set_bone_global_pose(p.bones[i], pose)
		top = at


## Not into a thigh: at least as far from it as where it was made to hang, or as the leg is thick.
func _out_of_legs(at: Vector3, goal: Vector3, thighs: Array) -> Vector3:
	for l: Array in thighs + thighs:  # twice: out of one may be into the other
		var a: Vector3 = l[0]
		var ab: Vector3 = (l[1] as Vector3) - a
		var t := clampf((at - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var tg := clampf((goal - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var room := minf(lerpf(LEG[0], LEG[1], t), goal.distance_to(a + ab * tg))
		var d := at - (a + ab * t)
		if d.length() < room and d.length() > 0.001:
			at += d.normalized() * (room - d.length())
	return at
