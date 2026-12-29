extends Node
## Night raids: do the raiders really reach the camp, from every side? (Owner, 2026-12-28: about half of them got
## stuck on the way.) Sends a raid from each of twelve directions round the Camp Hearth in the real Tithelands and
## times every raider until it is close enough to drain the camp. One that doesn't make it is listed with what it is
## pressed against.
##   ... --script res://tests/run.gd -- raid_march_check               all twelve
##   ... --script res://tests/run.gd -- raid_march_check part=1/3      a third of them (run the parts side by side)
##   ... --script res://tests/run.gd -- raid_march_check only=6        one of them (0 to 11)
##   ... --script res://tests/run.gd -- raid_march_check palisade=3    with the full ring of stakes round the camp
##   ... --script res://tests/run.gd -- raid_march_check seed=1 count=4 clear=60    one raid by its seed, its size, and
##                                       how far round the camp the zone's own enemies are taken away (else 120 m)
## Add --fixed-fps 60 before --path, so a busy PC can't change the result.

const SECTORS := 12
const RAIDERS := 6
## How long a raider gets (seconds): a straight walk takes about 45, and a night leaves plenty more.
const LIMIT := 120.0


## The raid's shared way to the camp, with a stopwatch on it.
class TimedMarch extends "res://game/world/raid_march.gd":
	var frames_ms: Array[float] = []  # what each frame of the whole raid's walking took
	var _at := -1

	func walk(e: Enemy, delta: float) -> void:
		var t := Time.get_ticks_usec()
		super(e, delta)
		if Engine.get_physics_frames() != _at:
			_at = Engine.get_physics_frames()
			frames_ms.append(0.0)
		frames_ms[-1] += (Time.get_ticks_usec() - t) / 1000.0

	func said() -> String:
		var l := frames_ms.duplicate()
		l.sort()
		return "a frame takes %.2f ms, 1 in 100 over %.1f, the slowest %.1f" % [l[l.size() / 2], l[l.size() * 99 / 100], l[-1]] if l else ""


var zone: Node3D
var camp: Camp
var failures := 0
var _seed := -1
var _count := RAIDERS


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := 0
	var parts := 1
	var palisade := 0
	var only := -1
	var clear := 120.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.trim_prefix("part=").get_slice("/", 0)) - 1
			parts = int(a.get_slice("/", 1))
		elif a.begins_with("palisade="):
			palisade = int(a.trim_prefix("palisade="))
		elif a.begins_with("only="):
			only = int(a.trim_prefix("only="))
		elif a.begins_with("seed="):
			only = 0
			_seed = int(a.trim_prefix("seed="))
		elif a.begins_with("count="):
			_count = int(a.trim_prefix("count="))
		elif a.begins_with("clear="):
			clear = float(a.trim_prefix("clear="))
	zone = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(zone)
	await _frames(40)
	# The woods are put up a little at a time: wait until nothing solid has been added for two seconds.
	var solid := -1
	while true:
		var now := zone.find_children("*", "CollisionShape3D", true, false).size()
		if now == solid:
			break
		solid = now
		await _frames(120)
	camp = zone.get_node("Places/Camp") as Camp
	WorldState.set_flag(Camp.FLAG_CLAIMED, true)
	WorldState.set_flag(Camp.FLAG_COLD, false)
	if palisade > 0:
		WorldState.set_flag(&"camp_palisade", palisade)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	# You are at the camp in a real raid, and only then do enemies of rival sides fight each other. Held up in the
	# air over it: near enough for that, and out of everyone's sight.
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = camp.global_position + Vector3.UP * 45.0
	for n in get_tree().get_nodes_in_group(&"enemies"):
		if (n as Node3D).global_position.distance_to(camp.global_position) < clear:
			n.queue_free()  # only the march is tested here, not the fights on the way
	await _frames(5)
	print("palisade level %d" % camp.level(&"palisade"))
	var all := 0
	var came := 0
	for sector in ([only] if only >= 0 else range(part, SECTORS, parts)):
		var times := await _raid(sector)
		all += times.size()
		came += times.filter(func(t: float) -> bool: return t >= 0.0).size()
	_check("every raider reaches the camp (%d of %d)" % [came, all], came == all and all > 0)
	print("%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## A seed whose raid comes from that twelfth of the circle.
func _seed_for(sector: int) -> int:
	for s in range(1, 2000):
		var r := RandomNumberGenerator.new()
		r.seed = s
		if int(r.randf() * SECTORS) == sector:
			return s
	return 0


func _raid(sector: int) -> Array:
	var raids := camp.raids
	raids._rng.seed = _seed if _seed >= 0 else _seed_for(sector)
	raids.start_raid(_count)
	var list: Array = raids.raiders.duplicate()
	var march := TimedMarch.new(camp, camp._terrain)
	for e: Enemy in list:
		e.march = march
	var from: Array = list.map(func(e: Enemy) -> Vector3: return e.global_position)
	var names: Array = list.map(func(e: Enemy) -> String: return e.scene_file_path.get_file().get_basename())
	var times: Array = []
	times.resize(list.size())
	times.fill(-1.0)
	var frames := 0
	var fell := {}
	while frames < LIMIT * 60 and times.has(-1.0):
		await get_tree().physics_frame
		frames += 1
		raids.strength = 100.0
		if OS.has_environment("RAID_TRACE") and frames % 60 == 0:
			for i in list.size():
				if times[i] < 0.0 and is_instance_valid(list[i]) and frames >= int(OS.get_environment("RAID_TRACE")) * 60:
					_trace(i, list[i], frames)
		for i in list.size():
			if is_instance_valid(list[i]) and list[i].state == Enemy.State.DEAD and not fell.has(i):
				fell[i] = "%.0f s, its rival %s, the player %.0f m away" % [frames / 60.0, list[i].rival,
						list[i].global_position.distance_to(get_tree().get_first_node_in_group(&"player").global_position)]
				print("  %s fell after %s" % [names[i], fell[i]])
			if times[i] < 0.0 and is_instance_valid(list[i]) and _off(list[i].global_position) <= CampRaids.DRAIN_RADIUS:
				times[i] = snappedf(frames / 60.0, 0.1)
	print("RAID from %.0f degrees: %d of %d, seconds %s; map of %d places (made again %d times); %s" % [raids.bearing,
			times.filter(func(t: float) -> bool: return t >= 0.0).size(), times.size(), times, march._ground.size(), march._made, march.said()])
	for i in list.size():
		if times[i] >= 0.0:
			continue
		if not is_instance_valid(list[i]):
			print("  %s gone" % names[i])
			continue
		var e := list[i] as Enemy
		var against := PackedStringArray()
		for c in e.get_slide_collision_count():
			var k := e.get_slide_collision(c)
			if k.get_normal().y < 0.7 and k.get_collider():
				against.append("%s (slope %.0f)" % [zone.get_path_to(k.get_collider()), rad_to_deg(k.get_normal().angle_to(Vector3.UP))])
		print("  %s from (%.0f, %.0f) stopped at (%.1f, %.1f, %.1f), %.0f m short, %s, against: %s" % [names[i], from[i].x, from[i].z,
				e.global_position.x, e.global_position.y, e.global_position.z, _off(e.global_position) - CampRaids.DRAIN_RADIUS,
				Enemy.State.keys()[e.state], ", ".join(against) if against.size() else "nothing"])
	raids.end_raid(&"fled")
	await _frames(3)
	return times


## RAID_TRACE=60: from the 60th second on, where each raider still on its way is and what it is doing.
func _trace(i: int, e: Enemy, frames: int) -> void:
	var under := e.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			e.global_position + Vector3.UP * 0.5, e.global_position + Vector3.DOWN * 3.0, 1))
	var next: Vector3 = e.route._path[e.route._i] if e.route.active() else Vector3.ZERO
	print("    %d s #%d %s speed %.1f on %s, next %s, map %d looking %s edge %d, rival %s, march %s, calm %s" % [frames / 60, i,
			e.global_position.snappedf(0.1), Vector2(e.velocity.x, e.velocity.z).length(),
			zone.get_path_to(under.collider) if under else "nothing", next.snappedf(0.1), e.march._ground.size(), e.march._for,
			e.march._edge.size(), e.rival, e.march._walkers.get(e.get_instance_id()), e.mind.get(&"_calm")])


func _off(p: Vector3) -> float:
	return Vector2(p.x - camp.global_position.x, p.z - camp.global_position.z).length()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
