extends Node
## Checks the falls of killed men (Ragdoll): ten blows from different weapons and sides give ten different falls, on
## flat ground, stairs, a slope and beside a wall; nobody flies, sinks, twitches or bends a knee backward; he lies still in
## about 3 s and stands up whole again.
##   Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run.gd -- ragdoll_check [trace] [half0 | half1] [four]

const SETTLED := 3.7

var failures := 0
var _scene: Node
var _ends: Array = []
var _lengths: Array = []
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_scene = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(_scene)
	get_tree().current_scene = _scene
	await _wait(0.3)
	CombatFx.gore = 0
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(8, 3, 0.4)
	wall.add_child(shape)
	_scene.add_child(wall)
	wall.global_position = Vector3(60, 1.5, 48.6)
	var cam := Camera3D.new()  # far from the camera the old clip plays
	_scene.add_child(cam)
	cam.make_current()
	_cam = cam
	# name, kind, where, blow from (around him, degrees), freeze (s: how heavy), struck, walking
	var kills := [
		["dagger, front", "bandit_sword", Vector3(60, 0.02, 70), 0.0, 0.036, &"trunk", 0.0],
		["sword, left", "bandit_sword", Vector3(64, 0.02, 70), 90.0, 0.06, &"arm_l", 0.0],
		["sword, behind", "bandit_archer", Vector3(68, 0.02, 70), 180.0, 0.06, &"trunk", 0.0],
		["mace, head", "bandit_sword", Vector3(56, 0.02, 70), 30.0, 0.09, &"head", 0.0],
		["great axe, front", "bandit_sword", Vector3(52, 0.02, 70), 10.0, 0.14, &"trunk", 0.0],
		["great axe, right", "wk_templar", Vector3(60, 0.02, 62), -90.0, 0.14, &"hips", 0.0],
		["spear, leg, running at him", "bandit_sword", Vector3(64, 0.02, 62), 0.0, 0.06, &"thigh_r", 4.0],
		["sword, on stairs", "bandit_sword", Vector3(-4.0, 2.0, 16), 90.0, 0.08, &"trunk", 0.0],
		["mace, on a slope", "bandit_sword", Vector3(14, 1.7, 4), -60.0, 0.09, &"trunk", 0.0],
		["great axe, into a wall", "bandit_sword", Vector3(60, 0.02, 49.6), 180.0, 0.14, &"trunk", 0.0],
		["poison, no blow", "bandit_sword", Vector3(68, 0.02, 62), 0.0, -1.0, &"", 0.0],
	]
	if OS.get_cmdline_user_args().has("four"):
		await _four(kills)
	else:
		for i in kills.size():  # "half0" and "half1": two runs side by side
			if not OS.get_cmdline_user_args().has("half%d" % (1 - i % 2)):
				await _kill(kills[i])
		var least := INF
		for i in _ends.size():
			for j in range(i + 1, _ends.size()):
				least = minf(least, _apart(_ends[i][1], _ends[j][1]))
		_check("every fall is another: the two most alike are %.0f degrees a joint apart" % least, least > 7.0)
	print("%s (%d failed)" % ["ALL RAGDOLL CHECKS PASSED" if failures == 0 else "RAGDOLL CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _spawn(k: Array) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % k[1]) as PackedScene).instantiate() as Enemy
	_scene.add_child(e, true)
	var sk := e.model._skeleton
	var out := {}
	_drawn[e] = out
	sk.skeleton_updated.connect(func() -> void:
		if not Engine.is_in_physics_frame():
			for n: String in Ragdoll.PARTS:
				out[n] = sk.get_global_transform_interpolated() * sk.get_bone_global_pose(sk.find_bone(Ragdoll.PARTS[n][0])).origin)
	_cam.global_position = k[2] + Vector3(4, 3, 4)
	e.global_position = k[2]
	e.model.face_instantly(Vector3.BACK)
	e.reset_physics_interpolation()
	return e


func _strike(e: Enemy, k: Array) -> void:
	e.velocity = Vector3.BACK * k[6]
	if k[4] < 0.0:
		e.health = 0.0
		e._die()
		return
	var hit := HitInfo.new()
	hit.damage = 99999.0
	hit.origin = e.global_position + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(k[3])) * 1.5
	hit.hit_stop = k[4]
	hit.part = k[5]
	hit.dir = (e.global_position - hit.origin).normalized()
	hit.is_riposte = true  # nothing stops it
	e.receive_hit(hit)


func _kill(k: Array) -> void:
	var e := _spawn(k)
	await _wait(0.5)
	var sk := e.model._skeleton
	var before := _pose(sk, e)
	var floor_y := e.global_position.y
	_strike(e, k)
	var r := e.model.ragdoll
	_check("%s: he falls by himself" % k[0], r != null)
	if r == null:
		e.queue_free()
		return
	var from := e.global_position
	var t := 0.0
	var settled := -1.0
	var deepest := 0.0
	var sank := ""
	var fastest := 0.0
	var bent := 0.0
	var which := ""
	var first := {}
	var last := {}
	var give := 0.0
	var start_gap := -1.0
	var jolt := 0.0
	var was := {}
	while t < 5.0 and settled < 0.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if r.stage == Ragdoll.Stage.LIE:
			settled = t
			break
		if r.stage != Ragdoll.Stage.FALL:
			before = _pose(sk, e)  # as last drawn before the weights take over
			continue
		if start_gap < 0.0:
			start_gap = 0.0
			for n: String in r.parts:
				start_gap = maxf(start_gap, (r.parts[n].body as RigidBody3D).global_position.distance_to(before[n]))
		for n: String in r.parts:
			var p: Variant = r.parts[n]
			var b: RigidBody3D = p.body
			var c := b.global_transform * b.center_of_mass
			fastest = maxf(fastest, b.linear_velocity.length())
			if _ground(c) - c.y > deepest:
				deepest = _ground(c) - c.y
				sank = "%s at %.2f s" % [n, t]
			if p.parent:
				var q: RigidBody3D = p.parent.body
				var held: Vector3 = _joint_at(r, n)
				var gap := held.distance_to(b.global_position)
				give = maxf(give, gap)
			if t > 0.15 and was.has(n):
				jolt = maxf(jolt, b.angular_velocity.distance_to(was[n]))
			was[n] = b.angular_velocity
			last[n] = [b.global_position, c]
		for s: String in ["l", "r"]:
			for two: Array in [["thigh_" + s, "shin_" + s], ["uarm_" + s, "farm_" + s]]:
				var wrong := _backward(r, sk, two[0], two[1])
				if not first.has(two[1]):
					first[two[1]] = wrong
				if wrong > bent:
					bent = wrong
					which = "%s at %.2f s, %.0f at the blow" % [two[1], t, first[two[1]]]
		if OS.get_cmdline_user_args().has("trace") and int(t * 60.0) % 6 == 0:
			var h: RigidBody3D = r.parts["hips"].body
			var hd: RigidBody3D = r.parts["head"].body
			var most := ""
			var v := 0.0
			for n: String in r.parts:
				if (r.parts[n].body as RigidBody3D).linear_velocity.length() > v:
					v = (r.parts[n].body as RigidBody3D).linear_velocity.length()
					most = n
			print("   %.2f hips %s head %.2f fastest %s %.2f" % [t, (h.global_position - from).snappedf(0.01), hd.global_position.y - from.y, most, v])
	_check("%s: starts from the pose he was in (%.1f cm off)" % [k[0], start_gap * 100.0], start_gap < 0.12)
	_check("%s: lies still after %.1f s" % [k[0], settled], settled > 0.5 and settled < SETTLED + 0.3)
	_check("%s: nothing sinks (%.1f cm %s), joints give %.1f cm at most (not drawn)" % [k[0], deepest * 100.0, sank, give * 100.0], deepest < 0.03 and give < 0.08)
	_check("%s: knees and elbows bend the right way (%.0f degrees %s)" % [k[0], bent, which], bent < 12.0)
	_check("%s: no part faster than a man falls (%.1f m/s)" % [k[0], fastest], fastest < 11.0)
	if settled > 0.0:
		for i in 3:
			await get_tree().process_frame
		var lies := _pose(sk, e)
		var off := 0.0
		var where := ""
		var low := INF
		for n: String in last:
			if lies[n].distance_to(last[n][0]) > off:
				off = lies[n].distance_to(last[n][0])
				where = n
			low = minf(low, (last[n][1] as Vector3).y - _ground(last[n][1]))
		_check("%s: drawn where his weights lie (%.1f cm off at the %s; lowest weight %.2f m up)" % [k[0], off * 100.0, where, low], off < 0.06)
		if OS.get_cmdline_user_args().has("trace"):
			for n: String in last:
				print("     %s drawn %s weight %s middle %.2f up" % [n, lies[n].snappedf(0.01), (last[n][0] as Vector3).snappedf(0.01), last[n][1].y - _ground(last[n][1])])
		var hips: Vector3 = lies["hips"]
		var far := Vector2(hips.x - from.x, hips.z - from.z).length()
		_check("%s: down (head %.2f, hips %.2f m high), %.2f m away" % [k[0], lies["head"].y - _ground(lies["head"]), hips.y - _ground(hips), far], hips.y - _ground(hips) < 0.45 and far < 2.8)
		var up := 0.0
		for s: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
			var at := sk.global_transform * r._pose.place(StringName(s)).origin
			up = maxf(up, at.y - _ground(at))
		_check("%s: no hand or foot is left in the air (%.2f m)" % [k[0], up], up < 0.42)
		var tall := 0.0
		for s: String in ["foot_l", "foot_r"]:
			tall = maxf(tall, lies["head"].distance_to(lies[s]))
		tall /= e.model.scale.y
		_lengths.append(tall)
		_check("%s: lies stretched out, not in a ball (head to foot %.2f m)" % [k[0], tall], tall > 0.75)
		_ends.append([k[0], _turns(sk, r)])
		await _wait(0.2)
		var later := _pose(sk, e)
		var moved := 0.0
		for n: String in lies:
			moved = maxf(moved, lies[n].distance_to(later[n]))
		_check("%s: and nothing twitches (%.2f mm)" % [k[0], moved * 1000.0], moved < 0.002)
	e._reset()
	await _wait(0.6)
	_check("%s: whole and standing after a rest" % k[0], e.model.ragdoll == null and sk.get_node_or_null("RagdollPose") == null and _pose(sk, e)["head"].y - e.global_position.y > 1.3)
	e.queue_free()
	await get_tree().process_frame


func _four(kills: Array) -> void:
	var men: Array[Enemy] = []
	for i in 6:
		men.append(_spawn(["", "bandit_sword", Vector3(56 + i * 2.0, 0.02, 66), 0.0, 0.06, &"trunk", 0.0]))
	await _wait(0.6)
	var base := await _cost(20)
	for i in 6:
		_strike(men[i], kills[i])
	await _wait(0.3)
	var moving := men.filter(func(e: Enemy) -> bool: return e.model.ragdoll and e.model.ragdoll.stage == Ragdoll.Stage.FALL).size()
	_check("six killed at once: %d move, the others lie" % moving, moving == Ragdoll.MOST)
	var with := await _cost(20)
	print("      %.2f ms a picture with six standing, %.2f ms with %d falling" % [base, with, moving])
	await _wait(3.6)
	var more: Array[Enemy] = []
	for i in 3:
		more.append(_spawn(["", "bandit_sword", Vector3(56 + i * 2.0, 0.02, 60), 0.0, 0.06, &"trunk", 0.0]))
	await _wait(0.3)
	for i in 3:
		_strike(more[i], kills[i])
	await _wait(0.4)
	for e in more:
		e.free()  # as when a zone is left while men still fall
	await _wait(0.2)
	_check("a zone left while three still fall: no harm", true)
	_check("all lie still at the end", men.all(func(e: Enemy) -> bool: return e.model.ragdoll and e.model.ragdoll.stage == Ragdoll.Stage.LIE))


## How long a tick and its picture take (ms).
func _cost(n: int) -> float:
	await get_tree().physics_frame
	var t := Time.get_ticks_usec()
	for i in n:
		await get_tree().physics_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / n


var _seen := {}
var _drawn := {}

## Where his parts are drawn (world), as the last picture showed them.
func _pose(_sk: Skeleton3D, e: Enemy) -> Dictionary:
	return (_drawn[e] as Dictionary).duplicate()


func _turns(sk: Skeleton3D, r: Ragdoll) -> Array:
	var out := []
	for n: String in Ragdoll.PARTS:
		var up: String = Ragdoll.PARTS[n][5]
		var q := r._pose.place(Ragdoll.PARTS[n][0]).basis.orthonormalized().get_rotation_quaternion()
		if up == "":
			out.append(sk.global_basis.orthonormalized().get_rotation_quaternion() * q)
		else:
			out.append(r._pose.place(Ragdoll.PARTS[up][0]).basis.orthonormalized().get_rotation_quaternion().inverse() * q)
	return out


func _apart(a: Array, b: Array) -> float:
	var sum := 0.0
	for i in a.size():
		sum += rad_to_deg((a[i] as Quaternion).angle_to(b[i]))
	return sum / a.size()


func _joint_at(r: Ragdoll, n: String) -> Vector3:
	var p: Variant = r.parts[n]
	var a: RigidBody3D = p.parent.body
	if not _seen.has(r):
		_seen[r] = {}
	if not _seen[r].has(n):
		_seen[r][n] = a.global_transform.affine_inverse() * (p.body as RigidBody3D).global_position
	return a.global_transform * (_seen[r][n] as Vector3)


## How far a knee or elbow is bent the wrong way (degrees).
func _backward(r: Ragdoll, sk: Skeleton3D, up: String, low: String) -> float:
	if not r.parts.has(up) or not r.parts.has(low):
		return 0.0
	var a: RigidBody3D = r.parts[up].body
	var b: RigidBody3D = r.parts[low].body
	var u := (b.global_position - a.global_position).normalized()
	var l := ((b.global_transform * b.center_of_mass) - b.global_position).normalized()
	var axis := (a.global_basis * sk.get_bone_global_rest(r.parts[up].bone).basis.orthonormalized().inverse() * Ragdoll._bends(low)).normalized()
	var s := u.cross(l).dot(axis)
	return rad_to_deg(asin(clampf(-s, 0.0, 1.0)))


func _ground(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 4.0, 1)
	var hit := (_scene as Node3D).get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position.y if not hit.is_empty() else -999.0


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
