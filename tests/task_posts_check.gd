extends Node
## Round 6 (Tithelands): raiders at work. The Mill and Hamlet marauders use the small task_* props
## (levels/tithelands/props/task_*.tscn) through the ordinary post system (enemy_post.gd PROPS).
## Until the TD inserts the nodes into tithelands.tscn, this check adds them at runtime at the
## planned positions. Checks: they claim the job spots, play a job animation, and still fight a
## player who walks up.
##   ... --headless --script res://tests/run.gd -- task_posts_check

const P := "res://levels/tithelands/props/"
## [file, x, z, yaw degrees]. Yaw turns the worker's side (+Z) toward the open ground.
const MILL := [
	["task_sack_pile.tscn", -95.0, 7.5, 90.0],
	["task_grindstone.tscn", -95.3, 3.2, 90.0],
	["task_hand_barrow.tscn", -94.5, 9.0, 0.0],
]
const HAMLET := [
	["task_rubble.tscn", -66.5, 63.5, -90.0],
	["task_dropped_tools.tscn", -67.5, 58.0, -90.0],
	["task_rubble.tscn", -73.5, 40.5, 90.0],
]
const JOB_ANIMS := [&"PickUp_Table", &"Interact", &"ual2/Consume", &"Fixing_Kneeling", &"Crouch_Idle", &"Idle"]

var zone: Node3D
var player: Player
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	zone = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(zone)
	var terrain := zone.get_node("Terrain")
	var places := zone.get_node("Places")
	var props: Array[Node3D] = []
	for list: Array in [MILL, HAMLET]:
		for it: Array in list:
			# The scene has them since round 6: add one only if no task prop of this kind is already there.
			var have := false
			for c in places.get_children():
				if String(c.scene_file_path).get_file() == String(it[0]) \
						and Vector2(c.position.x - it[1], c.position.z - it[2]).length() < 1.0:
					have = true
					props.append(c as Node3D)
			if have:
				continue
			var n := (load(P + String(it[0])) as PackedScene).instantiate() as Node3D
			n.position = Vector3(it[1], terrain.height_at(it[1], it[2]), it[2])
			n.rotation_degrees.y = it[3]
			places.add_child(n)
			props.append(n)
	_check("task props are named so they never look like camp props",
			props.all(func(n: Node3D) -> bool: return not ["cart", "crate", "barrel", "campfire", "log_seat"].any(func(w: String) -> bool: return String(n.scene_file_path).get_file().contains(w))))
	await _frames(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	# Near enough that the enemies are awake (EnemySleep, 70 m) but out of their sight.
	var stand := Vector3(-60, terrain.height_at(-60, 33) + 0.5, 33)
	player.global_position = stand
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await _frames(10)
	# The tables can roll "nobody" or one marauder: re-roll until the Mill has two and the Hamlet too.
	var dir := get_tree().get_first_node_in_group(&"spawn_directors") as SpawnDirector
	for i in 25:
		var ok := true
		for nm in ["Mill", "Hamlet"]:
			var sp := zone.get_node("EnemySpawns/%s" % nm) as SpawnPoint
			sp.spawned = sp.spawned.filter(func(e: Node) -> bool: return is_instance_valid(e))
			if sp.spawned.size() < 2:
				ok = false
		if ok:
			break
		dir.populate(true)
		await _frames(3)
	await _seconds(9.0)
	for i in 600:  # let everyone finish walking in to the job
		var all_in := true
		for e: Enemy in _near(Vector3(-92, 0, 6), 8.0) + _near(Vector3(-72, 0, 60), 8.0):
			if e.post and e.post.spot_kind == EnemyPost.Spot.WORK and e.post._phase < 2:
				all_in = false
		if all_in:
			break
		await get_tree().physics_frame

	var mill := _near(Vector3(-92, 0, 6), 8.0)
	var hamlet := _near(Vector3(-72, 0, 60), 8.0)
	print("mill raiders %d, hamlet raiders %d" % [mill.size(), hamlet.size()])
	_check("the mill has marauders", mill.size() >= 1)
	_check("the hamlet has marauders", hamlet.size() >= 1)
	for group: Array in [mill, hamlet]:
		for e: Enemy in group:
			var key := String(e.post._spot_node.scene_file_path).get_file() if e.post._spot_node else ""
			print("  %s: %s spot %s anim %s at %s" % [e.name, e.data.id, key, e.model.current_anim(), e.global_position])
	var mill_task := mill.filter(func(e: Enemy) -> bool: return _on_task(e))
	var ham_task := hamlet.filter(func(e: Enemy) -> bool: return _on_task(e))
	_check("a mill marauder takes a mill job (%d of %d)" % [mill_task.size(), mill.size()], not mill_task.is_empty())
	_check("a hamlet marauder takes a hamlet job (%d of %d)" % [ham_task.size(), hamlet.size()], not ham_task.is_empty())
	for e: Enemy in mill_task + ham_task:
		var node: Node3D = e.post._spot_node
		var d := Vector2(e.global_position.x - node.global_position.x, e.global_position.z - node.global_position.z).length()
		_check("...%s stands at its prop (%.2f m) and plays a job (%s)" % [e.name, d, e.model.current_anim()], d < 1.6 and e.model.current_anim() in JOB_ANIMS)
	# All job animations exist on the marauder body (play() silently ignores missing ones).
	var sample: Enemy = (mill + hamlet)[0] if not (mill + hamlet).is_empty() else null
	if sample:
		for a: StringName in [&"PickUp_Table", &"Interact", &"ual2/Consume", &"Fixing_Kneeling", &"Crouch_Idle"]:
			_check("marauder body has %s" % a, sample.model.has_anim(a))

	# Aggro: walk up to a worker; it must get up and fight, as with any post.
	var victim: Enemy = (ham_task + mill_task)[0] if not (mill_task + ham_task).is_empty() else null
	if victim:
		_check("a worker sees a little less (sight %.2f)" % victim.sight_scale, victim.sight_scale < 1.0)
		# In front of it, 7 m out (the hamlet workers face open ground).
		var at := victim.global_position + victim.model.forward() * 7.0
		player.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) + 0.5, at.z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		var fighting := false
		for i in 480:
			await get_tree().physics_frame
			if victim.is_fighting():
				fighting = true
				break
		_check("a working marauder notices the player and fights", fighting)
		_check("...its body is free again", victim.collision_mask != 0 and not victim.axis_lock_linear_y)

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _on_task(e: Enemy) -> bool:
	return e.post != null and e.post.spot_kind == EnemyPost.Spot.WORK and e.post._spot_node != null \
			and String(e.post._spot_node.scene_file_path).get_file().begins_with("task_")


func _near(at: Vector3, r: float) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and not e.data.boss and Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() <= r:
			out.append(e)
	return out


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _check(label: String, ok: bool) -> void:
	print("%s %s" % ["ok   " if ok else "FAIL ", label])
	if not ok:
		failures += 1
