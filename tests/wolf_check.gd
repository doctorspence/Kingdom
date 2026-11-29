extends Node
## Automated check of the Forest Wolf body worn by the Gaunt Hound: its own quadruped
## skeleton, every clip, paws on the ground, a wolf's height, and that it still hunts,
## bites, takes hits and dies.
##   ... --headless --script res://tests/run.gd -- wolf_check

const BONES := ["Root", "Pelvis", "Spine1", "Spine2", "Chest", "Neck", "Head", "Jaw", "Tail1", "Tail4",
		"UpperArm_L", "Forearm_R", "FrontPaw_L", "Thigh_R", "Shin_L", "RearPaw_R"]
const CLIPS: Array[StringName] = [&"idle", &"walk", &"trot", &"run", &"sprint", &"bite", &"lunge",
		&"claw", &"hit", &"stagger", &"death", &"howl"]
const MAX_TRIANGLES := 20000

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(90, 0, 90)
	var home := player.global_position
	var e := (load("res://game/enemies/hound.tscn") as PackedScene).instantiate() as Enemy
	e.position = home + Vector3(0, 0, -3.0)
	e.rotation.y = PI
	scene.get_node("Enemies").add_child(e)
	await _frames(3)
	var model := e.model
	_check("wears the wolf body (WolfModel)", model is WolfModel)
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var missing_bones := BONES.filter(func(b: String) -> bool: return sk.find_bone(b) < 0)
	_check("own quadruped skeleton, %d bones %s" % [sk.get_bone_count(), str(missing_bones)],
			missing_bones.is_empty() and sk.find_bone("spine_01") < 0)
	var anim: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var missing := CLIPS.filter(func(c: StringName) -> bool: return not anim.has_animation(c))
	_check("has all clips %s" % str(missing), missing.is_empty())
	for c in [&"idle", &"walk", &"trot", &"run", &"sprint"]:
		_check("%s loops" % c, anim.get_animation(c).loop_mode == Animation.LOOP_LINEAR)
	for a in e.data.attacks:
		_check("plays its attack %s" % a.anim, model.has_anim(a.anim))
	_check("plays its call %s" % e.data.call_anim, model.has_anim(e.data.call_anim))
	var meshes: Array[MeshInstance3D] = []
	var tris := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(mi)
		tris += mi.mesh.surface_get_array_len(0) / 3
	_check("one skinned mesh, %d triangles" % tris, meshes.size() == 1 and meshes[0].skin != null and tris < MAX_TRIANGLES)
	var ext := _extent(e, sk, meshes)
	_check("paws on the floor (%.3f m)" % ext.x, absf(ext.x) < 0.04)
	_check("a wolf's height, ears %.2f m" % ext.y, ext.y > 0.75 and ext.y < 1.05)

	# Every clip keeps the paws out of the ground (death: lying, may touch).
	for c in CLIPS:
		model.play(c, 0.0, 1.0, true)
		var low := 9.0
		var length := anim.get_animation(c).length
		for i in 6:
			model.seek(length * i / 5.0)
			await get_tree().process_frame
			low = minf(low, _extent(e, sk, meshes).x)
		_check("%s keeps above the ground (lowest %.3f m)" % [c, low], low > -0.06)

	# It hunts and bites.
	e.target = player
	e._set_state(Enemy.State.CHASE)
	var attacked := false
	var gaits := {}
	for i in 600:
		await get_tree().physics_frame
		gaits[model.current_anim()] = true
		for a in e.data.attacks:
			attacked = attacked or model.current_anim() == a.anim
		if attacked and player.health < player.max_health():
			break
	_check("chases and attacks %s" % str(gaits.keys()), attacked)

	# Its claw swipe: plays the claw clip and rakes a player in front of it.
	var claw := e.data.attacks.find(e.data.attacks.filter(func(a: AttackData) -> bool: return a.anim == &"claw")[0])
	_check("has a claw swipe attack", claw >= 0)
	await _frames(90)
	player.health = player.max_health()
	player.global_position = e.global_position + model.forward() * 1.2
	e.target = player
	e.start_attack(claw)
	var clawed := false
	for i in 90:
		await get_tree().physics_frame
		clawed = clawed or model.current_anim() == &"claw"
	_check("claw swipe plays the claw clip and hurts (%.0f / %.0f)" % [player.health, player.max_health()],
			clawed and player.health < player.max_health())

	player.global_position = home
	var hp := e.health
	var hit := HitInfo.new()
	hit.attacker = player
	hit.damage = 20.0
	hit.origin = player.global_position
	e.receive_hit(hit)
	_check("takes damage (%.0f -> %.0f)" % [hp, e.health], e.health < hp)
	hit.damage = 100000.0
	for i in 40:
		if e.state == Enemy.State.DEAD:
			break
		e.receive_hit(hit)
		await _frames(10)
	_check("dies (plays death)", e.state == Enemy.State.DEAD and model.current_anim() == &"death")
	await _frames(120)
	ext = _extent(e, sk, meshes)
	_check("lies on the ground (lowest %.3f m, top %.2f m)" % [ext.x, ext.y], ext.x > -0.1 and ext.y < 0.7)
	print("PASS: 0 problem(s)" if failures == 0 else "FAIL: %d problem(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Heights of the posed model above the enemy's origin, skinned on the CPU.
func _extent(e: Enemy, sk: Skeleton3D, meshes: Array[MeshInstance3D]) -> Vector2:
	var lo := 1e9
	var hi := -1e9
	var to_world := sk.global_transform
	for mi in meshes:
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var mats: Array[Transform3D] = []
		for i in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(i)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(i))
			mats.append(to_world * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(i))
		for i in range(0, v.size(), 3):
			var p := Vector3.ZERO
			for k in 4:
				if w[i * 4 + k] > 0.0:
					p += (mats[b[i * 4 + k]] * v[i]) * w[i * 4 + k]
			lo = minf(lo, p.y - e.global_position.y)
			hi = maxf(hi, p.y - e.global_position.y)
	return Vector2(lo, hi)


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
