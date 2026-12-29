extends Node
## The Gullet's mouth and the quarry round it (docs/gullet_mouth/BRIEF.md): the real player walks in, out, along the track, round
## the cart and the edges and up and down the ladder; every way he can be pushed there he can also leave; enemies stand free at
## their places, find their way to him at the door and by the cart; the shrine answers. Several minutes: name one part to run it alone.
##   Godot --headless --path . --script res://tests/run.gd -- gullet_mouth_check [walks|enemies|pits] [selftest]
## selftest: a wall across the doorway first, so the check must FAIL.

const DOOR := Vector3(-165.5, 12, -98)
## name -> world x, z of the way
const WALKS := {
	"Mill Lane's end to the door and inside": [[-134, -98.4], [-144, -98.6], [-156, -98], [-166, -98], [-171, -98], [-176, -98]],
	"out again to Mill Lane": [[-176, -98], [-168, -98], [-156, -98], [-144, -98.6], [-134, -98.4]],
	"the track's left side": [[-140, -96], [-150, -95.8], [-158, -96], [-165, -97]],
	"the track's right side": [[-140, -101.5], [-150, -102.2], [-158, -100.8], [-165, -99]],
	"ladder's foot to the door": [[-150, -87.6], [-153, -91], [-157, -96], [-165, -97.6]],
	"the floor's south-east": [[-150, -92], [-141, -92], [-138, -95], [-140, -99]],
	"the floor's north side": [[-141, -101.5], [-146, -103.6], [-150, -103.4], [-160, -101.5], [-162, -104]],
}
## Places in the yard, by the cart and along the edges he is pushed from, in eight directions, and must come back out of.
const PUSH := [[-157, -92], [-159.5, -95.4], [-164.5, -95.2], [-157, -89.5], [-164.5, -101], [-161, -104.5], [-154, -103.5], [-146, -104],
	[-140, -103], [-138, -94], [-142, -91.5], [-148, -91], [-153, -90], [-134, -98.4]]

var _bad := 0
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool) -> void:
	print(("ok   " if good else "FAIL ") + what)
	if not good:
		_bad += 1


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(240)
	_p = get_tree().get_first_node_in_group(&"player") as Player
	if "selftest" in args:
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.4, 3, 6)
		cs.shape = box
		b.add_child(cs)
		scene.add_child(b)
		b.global_position = Vector3(-167.5, 13.5, -98)
	Engine.physics_ticks_per_second = 180   # three times as fast, the same step
	Engine.max_physics_steps_per_frame = 24
	Engine.time_scale = 3.0
	var only := ""
	for a: String in ["walks", "pits", "enemies"]:
		if a in args:
			only = a
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	for d: Node in get_tree().get_nodes_in_group(&"spawn_directors"):
		d.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(5)
	if only in ["", "walks"]:
		await _walks()
		await _pushes()
		await _ladder(scene)
		await _shrine(scene)
	if only in ["", "pits"]:
		await _pits()
	if only in ["", "enemies"]:
		await _enemies(scene)
	print("PASS: 0 problem(s)" if _bad == 0 else "FAIL: %d problem(s)" % _bad)
	get_tree().quit(mini(_bad, 1))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ground(x: float, z: float) -> Vector3:
	var hit := _p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 15.4, z), Vector3(x, 5, z), 1))
	return hit.position if hit else Vector3(x, 12, z)


func _stand(at: Vector3) -> void:
	_p.global_position = at + Vector3(0, 0.05, 0)
	_p.velocity = Vector3.ZERO
	_p.reset_physics_interpolation()
	await _frames(6)


## Real input, real legs. Returns how close he came (metres over the ground).
func _go(to: Vector3, secs: float) -> float:
	var best := INF
	Input.action_press("move_forward")
	for i in int(secs * 60.0):
		var d := to - _p.global_position
		d.y = 0.0
		best = minf(best, d.length())
		if best < 0.5:
			break
		(_p.camera_rig as PlayerCamera).yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	return best


func _walks() -> void:
	for n: String in WALKS:
		var way: Array = WALKS[n]
		await _stand(_ground(way[0][0], way[0][1]))
		var stuck := ""
		for k in range(1, way.size()):
			var to := Vector3(way[k][0], 0, way[k][1])
			var need := Vector2(way[k][0] - way[k - 1][0], way[k][1] - way[k - 1][1]).length()
			if await _go(to, need / 6.0 + 1.5) >= 0.5:
				stuck = "stuck at %s on the way to %s" % [_p.global_position.snapped(Vector3.ONE * 0.1), way[k]]
				break
		_ok("walk: %s %s" % [n, stuck], stuck == "")


func _pushes() -> void:
	var caught: Array[String] = []
	for at: Array in PUSH:
		for k in 8:
			var home := _ground(at[0], at[1])
			await _stand(home)
			var way := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 4.0)
			await _go(home + way * 30.0, 1.3)
			var there := _p.global_position
			if there.y < 11.0 and there.x > -169.0:
				caught.append("fell at %s" % there.snapped(Vector3.ONE * 0.1))
				continue
			if await _go(home, 4.0) < 1.0:
				continue
			# Not the way he came: any other way out will do.
			var free := false
			for j in 8:
				var from := _p.global_position
				await _go(from + Vector3.RIGHT.rotated(Vector3.UP, j * PI / 4.0) * 30.0, 1.0)
				if _p.global_position.distance_to(from) > 2.0:
					free = true
					break
			if not free:
				caught.append("%s pushed from %s" % [there.snapped(Vector3.ONE * 0.1), at])
	_ok("pushed about in %d places, he always gets out again %s" % [PUSH.size() * 8, caught], caught.is_empty())


## Hollows between the rocks and their faces that held him for good when he jumped about there (found 2026-12-29):
## [where he starts, which way he goes jumping].
const PITS := [
	[Vector3(-141.53, 12.96, -85.1), Vector3(-0.93, 0, -0.38)], [Vector3(-142.47, 13.87, -86.18), Vector3(-1, 0, 0.1)],
	[Vector3(-142.62, 12.6, -85.32), Vector3(-0.88, 0, -0.47)], [Vector3(-130.71, 12.02, -102.13), Vector3(-0.33, 0, -0.95)],
	[Vector3(-131.39, 13.48, -101.98), Vector3(0.17, 0, -0.99)], [Vector3(-129.66, 15.53, -99.37), Vector3(-0.89, 0, -0.47)],
	[Vector3(-130.63, 15.77, -99.18), Vector3(-0.14, 0, -0.99)], [Vector3(-130.4, 14.33, -111.0), Vector3(-0.81, 0, 0.58)],
	[Vector3(-163.24, 15.78, -110.27), Vector3(0.45, 0, 0.89)], [Vector3(-164.37, 15.3, -107.17), Vector3(0.53, 0, -0.85)],
	[Vector3(-160.34, 17.73, -86.01), Vector3(0.32, 0, -0.95)], [Vector3(-162.08, 17.8, -87.19), Vector3(-0.36, 0, 0.93)],
]


func _hop(way: Vector3, hops: int) -> void:
	(_p.camera_rig as PlayerCamera).yaw = atan2(-way.x, -way.z)
	Input.action_press("move_forward")
	for i in hops:
		_p._buffer(&"jump")
		await _frames(35)
	Input.action_release("move_forward")


## The nearest free place straight up, where `at` lies inside solid rock.
func _out_of_rock(at: Vector3) -> Vector3:
	var sp := _p.get_world_3d().direct_space_state
	var over := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 8.0, at + Vector3.UP * 0.2, _p.collision_mask, [_p.get_rid()])
	var top := sp.intersect_ray(over)
	return at if top.is_empty() else (top.position as Vector3) + Vector3.UP * 0.05


func _pits() -> void:
	var held: Array[String] = []
	for pit: Array in PITS:
		for turn: float in [-0.3, 0.0, 0.3]:
			_p.health = _p.max_health()
			await _stand(_out_of_rock(pit[0]))
			await _hop((pit[1] as Vector3).rotated(Vector3.UP, turn), 3)
			await _frames(15)
			var there := _p.global_position
			var free := false
			for k in 16:
				await _hop(Vector3.RIGHT.rotated(Vector3.UP, k * TAU * 5.0 / 16.0), 2)
				if _p.global_position.distance_to(there) > 1.5:
					free = true
					break
			if not free:
				held.append("%s" % there.snapped(Vector3.ONE * 0.1))
	_ok("jumping about among the rocks never leaves him wedged %s" % [held], held.is_empty())


func _ladder(scene: Node) -> void:
	var l := scene.get_node("Places/QuarryLadder") as Ladder
	await _stand(l.climb_point(0.0) + Vector3(0, 0, 0) - l.facing() * 0.5)
	_ok("the ladder is what you take hold of at its foot (%s)" % _p.nearest_interactable(), _p.nearest_interactable() == l)
	l.interact(_p)
	Input.action_press("move_forward")
	for i in 60 * 20:
		await get_tree().physics_frame
		if i > 30 and _p.state != Player.State.CLIMB:
			break
	Input.action_release("move_forward")
	await _frames(30)
	var top := l.top_exit_point()
	_ok("climbs to the rim (%s, %.1f m up)" % [_p.global_position.snapped(Vector3.ONE * 0.1), l.height], _p.state == Player.State.MOVE and _p.global_position.distance_to(top) < 1.5 and _p.is_on_floor())
	var free := 0
	for k in 8:
		await _stand(top)
		await _go(top + Vector3.RIGHT.rotated(Vector3.UP, k * PI / 4.0) * 30.0, 0.7)
		if _p.global_position.distance_to(top) > 2.0:
			free += 1
	_ok("on the rim he can walk off in most directions (%d of 8)" % free, free >= 5)
	await _stand(top)
	_ok("the ladder is in reach from the rim", _p.nearest_interactable() == l)
	l.interact(_p)
	Input.action_press("move_back")
	for i in 60 * 24:
		await get_tree().physics_frame
		if i > 200 and _p.state != Player.State.CLIMB:
			break
	Input.action_release("move_back")
	await _frames(30)
	_ok("climbs down again (%s)" % _p.global_position.snapped(Vector3.ONE * 0.1), _p.state == Player.State.MOVE and absf(_p.global_position.y - l.global_position.y) < 0.6)


func _shrine(scene: Node) -> void:
	var s := scene.get_node("Places/QuarryShrine") as Shrine
	var from := _ground(-128, -96)
	await _stand(from)
	await _go(s.global_position, 3.0)
	var near := _p.nearest_interactable() == s
	_p.health = 5.0
	var why := s.rest(_p) if near else "not in reach"
	await _frames(10)
	_ok("the Quarry Shrine can be reached and rested at (%s)" % why, near and why == "" and _p.health > 50.0)


## Every kind that stands in the quarry, made at its place, comes to him at the door and by the cart.
func _enemies(scene: Node) -> void:
	var root := scene.get_node("Enemies") as Node3D
	for n: String in ["QuarryFloor", "QuarryDeep", "QuarryRim", "QuarryRoad"]:
		var sp := scene.get_node("EnemySpawns/" + n) as SpawnPoint
		var kind := "res://game/enemies/hound.tscn" if n == "QuarryDeep" else "res://game/enemies/marauder.tscn"
		# Put down all round the place, as SpawnDirector does, each one gets moving at once.
		var terrain := scene.get_node("Terrain") as ZoneTerrain
		var held: Array[String] = []
		await _stand(_ground(DOOR.x, DOOR.z))
		for k in 8:
			var at := sp.global_position + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * 1.7
			at.y = terrain.ground_y(at) + 0.05
			var e := (load(kind) as PackedScene).instantiate() as Enemy
			e.name = "Mouth%d" % Engine.get_physics_frames()
			e.position = root.to_local(at)
			root.add_child(e)
			await _frames(20)
			var set_down := e.global_position
			e._aggro(_p, false)
			var went := 0.0
			for i in 60 * 5:
				await get_tree().physics_frame
				_p.health = _p.max_health()
				went = maxf(went, e.global_position.distance_to(set_down))
				if went > 2.0:
					break
			if went <= 2.0:
				held.append("%s" % set_down.snapped(Vector3.ONE * 0.1))
			e.queue_free()
		_ok("%s: free to move wherever they are put down %s" % [n, held], held.is_empty())
		var spots := [["the door", DOOR], ["the cart", Vector3(-157.6, 12, -91.5)]]
		if n == "QuarryRoad":   # 60 m off and leashed to 30: they never come into the quarry (nor could they find a way before the art pass)
			spots = [["the shrine", Vector3(-121, 12, -88)]]
		for spot: Array in spots:
			var goal := _ground(spot[1].x, spot[1].z)
			await _stand(goal)
			var e := (load(kind) as PackedScene).instantiate() as Enemy
			e.name = "Mouth%d" % Engine.get_physics_frames()
			var at := sp.global_position
			at.y = terrain.ground_y(at) + 0.05
			e.position = root.to_local(at)
			root.add_child(e)
			e.data = e.data.duplicate()
			e.data.leash_range = 500.0
			await _frames(10)
			var best := INF
			var t := 0.0
			var away := Vector2(at.x - goal.x, at.z - goal.z).length()
			while t < away / 2.0 + 25.0:
				_p.health = _p.max_health()
				_p.global_position = goal + Vector3(0, 0.02, 0)
				_p.velocity = Vector3.ZERO
				if e.state in [Enemy.State.IDLE, Enemy.State.RETURN, Enemy.State.SEARCH, Enemy.State.SUSPICIOUS, Enemy.State.FLEE]:
					e._aggro(_p, false)
				e._unseen = 0.0
				await get_tree().physics_frame
				t += 1.0 / 60.0
				best = minf(best, e.global_position.distance_to(goal))
				if best < e.data.attack_range + 0.6:
					break
			_ok("%s: comes to him at %s (%.1f m left after %.0f s, from %.0f m; stands at %s)" % [n, spot[0], best, t, away,
					e.global_position.snapped(Vector3.ONE * 0.1)], best < e.data.attack_range + 0.6)
			e.queue_free()
			await _frames(3)
