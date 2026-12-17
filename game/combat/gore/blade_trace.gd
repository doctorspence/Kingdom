extends RefCounted
## Where a swing really lands on a body. The combat rules only ask "is the target in front and in
## reach?"; this replays the attacker's own clip through its blow, follows the weapon from hilt
## to tip, and finds the first part of the target's body it meets: which limb, how far along it,
## which way the edge was moving and how it was turned. Blood flies that way, and a killing blow
## cuts there.

const BodyParts := preload("res://game/combat/gore/body_parts.gd")

enum Edge { NONE, BLUNT, PIERCE, KNIFE, BLADE, GREAT }

const SAMPLES := 36
## Looking this far before and after the hit window (clip seconds): the blade is already moving.
const BEFORE := 0.07
const AFTER := 0.12

static var _tracks := {}   # Animation -> {bone name: [position track, rotation track]}


## What a held item does to a body, from its scene's name (as Enemy._guard_style does).
static func edge_of(path: String) -> Edge:
	var f := path.get_file().to_lower()
	if f == "":
		return Edge.NONE
	for w in ["bow", "lantern", "torch", "book"]:
		if w in f and not "elbow" in f:
			return Edge.NONE
	for w in ["mace", "staff", "flail", "club", "hammer", "gatebar", "bell", "maul"]:
		if w in f:
			return Edge.BLUNT
	for w in ["pick", "spear"]:
		if w in f:
			return Edge.PIERCE
	if "dagger" in f or "knife" in f:
		return Edge.KNIFE
	if "2h" in f or "great" in f or "executioner" in f:
		return Edge.GREAT
	if "sword" in f or "axe" in f or "blade" in f or "cleaver" in f:
		return Edge.BLADE
	return Edge.BLUNT


## Follow `attack` (now at clip time `t`) into `victim`. Returns {} if either body can't be
## read, else:
##   part      StringName, the part it met (body_parts.gd)
##   along     0-1 along that part's bone
##   point     where on its surface (world)
##   dir       the way the blade was moving there (world, unit)
##   blade     the way the blade points, hilt to tip (world, unit)
##   edge      Edge
##   wait      seconds until the blade gets there (the rules count a hit as the blow begins)
##   more      other limbs the same cut went on through, as [part, along] (two-handers)
static func trace(attacker: CharacterModel, attack: AttackData, t: float, victim: CharacterModel) -> Dictionary:
	if attacker == null or victim == null or attack == null:
		return {}
	var sk := attacker._skeleton
	var body := victim._skeleton
	if sk == null or body == null or attacker._anim == null or not attacker._anim.has_animation(attack.anim):
		return {}
	var parts := BodyParts.of(body)
	var hand := sk.find_bone("hand_r")
	if parts.is_empty() or hand < 0:
		return {}
	var item := attacker._hand_items.get("r") as Node3D
	var edge := edge_of(item.scene_file_path) if is_instance_valid(item) else Edge.NONE
	var grip := _grip(item)
	var reach := _blade_length(item) if is_instance_valid(item) else 0.12
	var heel := reach * (0.7 if edge == Edge.BLUNT or "axe" in item.scene_file_path.to_lower() else 0.12) if is_instance_valid(item) else 0.0

	# The blow in progress: the main one, or the extra one `t` is in.
	var from := attack.hit_start
	var to := attack.hit_end
	for w in attack.extra_hits:
		if t >= w.x - 0.02 and t <= w.y + 0.02:
			from = w.x
			to = w.y
	var anim := attacker._anim.get_animation(attack.anim)
	var hilts := PackedVector3Array()
	var tips := PackedVector3Array()
	var far := 0.0
	var base := sk.global_transform
	var here := attacker.global_position
	for i in SAMPLES:
		var at := clampf(lerpf(from - BEFORE, to + AFTER, float(i) / (SAMPLES - 1)), 0.0, anim.length)
		var x := base * _pose_at(sk, hand, anim, at) * grip
		hilts.append(x * Vector3(0, heel, 0))
		tips.append(x * Vector3(0, reach, 0))
		far = maxf(far, Vector2(tips[i].x - here.x, tips[i].z - here.z).length())
	# The rules give every weapon more reach than its steel (and the lunge is still carrying the
	# attacker in): bring the swing up to the target, so it meets the body it struck.
	var gap := victim.global_position - here
	var rise := gap.y
	gap.y = 0.0
	var shift := Vector3.ZERO
	if gap.length() > far * 0.78:
		shift = gap.normalized() * (gap.length() - far * 0.78)
	if absf(rise) > 0.6:
		shift.y = rise * 0.8
	for i in SAMPLES:
		hilts[i] += shift
		tips[i] += shift

	var segs: Array[PackedVector3Array] = []
	var size := body.global_transform.basis.get_scale().x
	for p in parts:
		segs.append(BodyParts.segment(body, p))
	var best := {}
	var best_d := INF
	var first := -1
	for i in SAMPLES:
		for k in parts.size():
			var c := Geometry3D.get_closest_points_between_segments(hilts[i], tips[i], segs[k][0], segs[k][1])
			var d := c[0].distance_to(c[1]) - parts[k].radius * size
			# A blade in the trunk that is still shallow may be on its way through an arm or the neck.
			if not parts[k].limb:
				d += 0.045
			if d < best_d and (first < 0 or i <= first + 1):
				best_d = d
				best = {"i": i, "k": k, "on_blade": c[0], "on_bone": c[1]}
		if first < 0 and best_d < 0.0:
			first = i
	var k: int = best.k
	var i: int = best.i
	# Arc-based damage can register even when the steel misses all body segments.
	# Keep the closest point for feedback, but require contact to sever anything.
	if first < 0:
		edge = Edge.NONE
	var part := parts[k]
	var blade := (tips[i] - hilts[i]).normalized()
	var share := clampf(hilts[i].distance_to(best.on_blade) / maxf(hilts[i].distance_to(tips[i]), 0.01), 0.0, 1.0)
	var a := maxi(i - 1, 0)
	var b := mini(i + 1, SAMPLES - 1)
	var dir := hilts[b].lerp(tips[b], share) - hilts[a].lerp(tips[a], share)
	if dir.length() < 0.02:
		dir = gap
	dir = dir.normalized()
	var out: Vector3 = best.on_blade - best.on_bone
	if out.length() < 0.02:
		out = -dir
	var result := {"part": part.id, "along": _along(segs[k], best.on_bone, part, size),
			"point": best.on_bone + out.normalized() * part.radius * size, "dir": dir, "blade": blade, "edge": edge, "more": [],
			"wait": clampf((lerpf(from - BEFORE, to + AFTER, float(i) / (SAMPLES - 1)) - t) / maxf(attack.anim_speed, 0.1), 0.0, 0.16)}
	if edge == Edge.GREAT and part.limb:
		var seen := [_limb_root(part.id)]
		for j in range(i, mini(i + 5, SAMPLES)):
			for m in parts.size():
				if not parts[m].limb or _limb_root(parts[m].id) in seen:
					continue
				var c := Geometry3D.get_closest_points_between_segments(hilts[j], tips[j], segs[m][0], segs[m][1])
				if c[0].distance_to(c[1]) < parts[m].radius * size * 0.6:
					seen.append(_limb_root(parts[m].id))
					(result.more as Array).append([parts[m].id, _along(segs[m], c[1], parts[m], size)])
	return result


## Forearm and upper arm of one side are the same limb.
static func _limb_root(id: StringName) -> String:
	return String(id).replace("forearm", "arm").replace("shin", "thigh")


static func _along(seg: PackedVector3Array, at: Vector3, part: BodyParts.Part, size: float) -> float:
	var length := maxf(seg[0].distance_to(seg[1]) - part.beyond * size, 0.01)
	return clampf(seg[0].distance_to(at) / length, 0.0, 1.0)


## How an item sits in the right hand (CharacterModel._place_in_hand).
static func _grip(item: Node3D) -> Transform3D:
	if is_instance_valid(item) and item.get_parent() is BoneAttachment3D and String((item.get_parent() as BoneAttachment3D).bone_name) == "hand_r":
		return item.transform
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-GripPose.GRIP.x, GripPose.GRIP.y, GripPose.GRIP.z))


static func _blade_length(item: Node3D) -> float:
	if item.has_meta(&"blade_length"):
		return item.get_meta(&"blade_length")
	var top := 0.3
	for m in item.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var x := Transform3D.IDENTITY
		var n: Node = mi
		while n != item and n is Node3D:
			x = (n as Node3D).transform * x
			n = n.get_parent()
		top = maxf(top, (x * mi.get_aabb()).end.y)
	item.set_meta(&"blade_length", top)
	return top


## A bone's place (skeleton space) at a moment of a clip.
static func _pose_at(sk: Skeleton3D, bone: int, anim: Animation, t: float) -> Transform3D:
	var map: Dictionary = _tracks.get(anim, {})
	if map.is_empty():
		for i in anim.get_track_count():
			var type := anim.track_get_type(i)
			if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D:
				continue
			var n := anim.track_get_path(i).get_concatenated_subnames()
			if not map.has(n):
				map[n] = [-1, -1]
			map[n][0 if type == Animation.TYPE_POSITION_3D else 1] = i
		_tracks[anim] = map
	var x := Transform3D.IDENTITY
	while bone >= 0:
		var rest := sk.get_bone_rest(bone)
		var tr: Array = map.get(StringName(sk.get_bone_name(bone)), [-1, -1])
		var pos := anim.position_track_interpolate(tr[0], t) if tr[0] >= 0 else rest.origin
		var rot := anim.rotation_track_interpolate(tr[1], t) if tr[1] >= 0 else rest.basis.get_rotation_quaternion()
		x = Transform3D(Basis(rot), pos) * x
		bone = sk.get_bone_parent(bone)
	return x


## An arrow or bolt that reached `at`, flying along `way`: the nearest part of the body.
static func shot(at: Vector3, way: Vector3, victim: CharacterModel) -> Dictionary:
	if victim == null or victim._skeleton == null:
		return {}
	var body := victim._skeleton
	var size := body.global_transform.basis.get_scale().x
	var line := way.normalized()
	var best := {}
	var best_d := INF
	for p in BodyParts.of(body):
		var seg := BodyParts.segment(body, p)
		var c := Geometry3D.get_closest_points_between_segments(at - line * 0.6, at + line * 1.2, seg[0], seg[1])
		var d := c[0].distance_to(c[1]) - p.radius * size
		if d < best_d:
			best_d = d
			best = {"part": p.id, "along": _along(seg, c[1], p, size), "point": c[1] - line * p.radius * size,
					"dir": line, "blade": Vector3.ZERO, "edge": Edge.PIERCE, "more": [], "wait": 0.0}
	return best
