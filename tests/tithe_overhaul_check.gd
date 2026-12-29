extends Node
## Automated check of the Tithelands overhaul dressing and lights (docs/tithelands_overhaul/PLAN.md 1.5).
##   Godot --headless --path . --script res://tests/run.gd -- tithe_overhaul_check [nodress]
## "nodress" frees OverhaulDressing, OverhaulLights and the round-2 nodes before the zone is added (A/B baseline).
## Checks: both nodes exist (with item counts and a checksum), the keep-out rules, walk sweeps with a
## player-sized capsule, a raid march to the real Camp Hearth with and without the dressing, no forbidden scenes.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const ROUND2 := ["OverhaulFields", "OverhaulWalls", "OverhaulCottages", "OverhaulCrows", "OverhaulBushes", "OverhaulVerges", "OverhaulPerchCrows", "OverhaulLife", "OverhaulSounds"]  # round 2 nodes (ROUND2_PLAN.md)

var zone: Node3D
var terrain: ZoneTerrain
var player: Player
var failures := 0
var dress: Node
var lights: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var nodress := "nodress" in OS.get_cmdline_user_args()
	zone = load("res://levels/tithelands/tithelands.tscn").instantiate()
	if nodress:
		for n in ["OverhaulDressing", "OverhaulLights"] + ROUND2:
			var node := zone.get_node_or_null(n)
			if node:
				node.free()
	get_tree().root.add_child(zone)
	await _frames(40)
	terrain = zone.get_node("Terrain")
	player = get_tree().get_first_node_in_group(&"player") as Player
	dress = zone.get_node_or_null("OverhaulDressing")
	lights = zone.get_node_or_null("OverhaulLights")
	if nodress:
		print("nodress: baseline run")
	else:
		_check("OverhaulDressing and OverhaulLights exist", dress != null and lights != null)
		if dress == null or lights == null:
			_finish()
			return
		_items()
		await _determinism()
		_keep_out()
		await _sweeps()
	await _raids(nodress)
	_finish()


func _items() -> void:
	var l := 0
	for n in lights.find_children("*", "Light3D", true, false):
		l += 1
	var w := 0
	for g in dress.find_children("*", "GeometryInstance3D", true, false):
		if (g as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			w += 1
	for n in lights.find_children("*", "Light3D", true, false):
		if (n as Light3D).shadow_enabled:
			w += 1
	print("ITEMS dressing=%d solid=%d lights=%d shadow_wanted=%d" % [dress.instance_count, dress.solid_count, l, w])
	print("CHECKSUM %d" % dress.checksum)
	_check("every instance is a library scene, none of the enemy-post scenes", _no_forbidden())


func _no_forbidden() -> bool:
	for c in dress.get_children():
		if KeepOut.forbidden(String(c.get_meta("ov_file", ""))):
			print("  forbidden scene: ", c.name)
			return false
	return true


## The same build twice gives the same checksum (fixed seeds, no run-time randomness).
func _determinism() -> void:
	var second := (dress.get_script() as GDScript).new() as Node3D
	second.name = "OverhaulDressing2"
	second.set("terrain", terrain)
	zone.add_child(second)
	await _frames(3)
	var s2: int = second.checksum
	second.queue_free()
	await _frames(2)
	print("CHECKSUM again %d" % s2)
	_check("the same build gives the same checksum", s2 == dress.checksum and s2 != 0)


func _keep_out() -> void:
	var bad := 0
	for v in dress.violations:
		print("  KEEP-OUT ", v)
		bad += 1
	# The lights' lit props (lantern posts) against the same rules.
	for c in lights.get_children():
		var n3 := c as Node3D
		if n3 == null or n3 is Light3D:
			continue
		var box := KeepOut.world_box(n3)
		if box.size == Vector3.ZERO:
			continue
		var solid := not n3.find_children("*", "CollisionObject3D", true, false).is_empty()
		for v in KeepOut.check(zone, terrain, n3.global_position, box, solid, ""):
			print("  KEEP-OUT (lights) %s: %s" % [n3.name, v])
			bad += 1
	# Round-2 nodes report their own KeepOut findings in `violations`.
	for n in ROUND2:
		var r2 := zone.get_node_or_null(n)
		if r2 == null:
			print("  KEEP-OUT %s missing" % n)
			bad += 1
			continue
		for v in r2.get("violations"):
			print("  KEEP-OUT (%s) %s" % [n, v])
			bad += 1
	_check("keep-out rules: %d violations" % bad, bad == 0)


# ---- walk sweeps -------------------------------------------------------------

func _hits_at(p: Vector3) -> PackedStringArray:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0))
	q.collide_with_areas = false
	var out := PackedStringArray()
	for r in zone.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var col := r.collider as Node
		var cur := col
		while cur != null and cur != zone:
			if cur == dress or cur == lights:
				out.append(String(col.get_path()))
				break
			cur = cur.get_parent()
	return out


func _sweep(label: String, pts: Array) -> int:
	var hits := 0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / 0.5))
		for k in steps + 1:
			var p := a.lerp(b, float(k) / steps)
			var h := _hits_at(Vector3(p.x, terrain.height_at(p.x, p.y), p.y))
			if not h.is_empty():
				hits += 1
				if hits <= 3:
					print("  SWEEP %s hit %s at (%.1f, %.1f)" % [label, h[0], p.x, p.y])
	return hits


func _sweeps() -> void:
	await _frames(5)
	var shrine := Vector2(-9.0, 116.0)
	var spawn := Vector2(-2.8, 120.4)
	var stop := shrine + (spawn - shrine).normalized() * 1.5
	var total := 0
	total += _sweep("spawn->shrine", [spawn, stop])
	total += _sweep("spawn->road north", [spawn, Vector2(0, 96), Vector2(5, 40)])
	total += _sweep("mill lane", [Vector2(-2, 112), Vector2(-16, 108), Vector2(-30, 104), Vector2(-44, 100), Vector2(-41, 90)])
	total += _sweep("east lane to the hearth", [Vector2(2, 114), Vector2(14, 114), Vector2(28, 118), Vector2(40, 118), Vector2(31, 128), Vector2(37.5, 128)])
	var ring: Array = []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(Vector2(40, 128) + Vector2(cos(a), sin(a)) * 7.0)
	total += _sweep("camp ring r 7", ring)
	_check("walk sweeps: %d blocked steps" % total, total == 0)


# ---- the raid march ----------------------------------------------------------

## One raid on the real Camp Hearth: [bearing, seconds-to-arrive per raider (-1 = never within 90 s)].
func _raid(seed_value: int) -> Array:
	var camp := zone.get_node("Places/Camp") as Camp
	var raids := camp.raids
	raids._rng.seed = seed_value
	raids.start_raid(4)
	var bearing: float = raids.bearing
	var list: Array = raids.raiders.duplicate()
	var times: Array = []
	times.resize(list.size())
	times.fill(-1.0)
	var frames := 0
	var left := list.size()
	while frames < 90 * 60 and left > 0:
		await get_tree().physics_frame
		frames += 1
		raids.strength = 100.0
		for i in list.size():
			var e = list[i]
			if times[i] < 0.0 and is_instance_valid(e):
				var d: Vector3 = e.global_position - camp.global_position
				d.y = 0.0
				if d.length() <= CampRaids.DRAIN_RADIUS:
					times[i] = frames / 60.0
					left -= 1
	for i in list.size():
		if times[i] < 0.0 and is_instance_valid(list[i]):
			var e = list[i]
			print("  raider %d did not arrive: at (%.1f, %.1f), %.1f m from the hearth, spawned %.0f m out" % [i, e.global_position.x, e.global_position.z, Vector2(e.global_position.x - camp.global_position.x, e.global_position.z - camp.global_position.z).length(), 0.0])
	raids.end_raid(&"fled")
	await _frames(3)
	return [bearing, times]


func _raids(nodress: bool) -> void:
	var camp := zone.get_node("Places/Camp") as Camp
	WorldState.set_flag(Camp.FLAG_CLAIMED, true)
	WorldState.set_flag(Camp.FLAG_COLD, false)
	# Held in the air over a far corner: on the ground it was killed there, came back at the Crossroads, and the
	# raiders went for it instead of the camp.
	player.velocity = Vector3.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector3(-120, terrain.height_at(-120, -60) + 60.0, -60)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if (e as Node3D).global_position.distance_to(camp.global_position) < 60.0:
			e.queue_free()  # keep the march clear of the zone's own enemies
	await _frames(3)
	# Four seeds whose bearings fall in each quadrant.
	var seeds := {}
	for s in range(1, 200):
		var r := RandomNumberGenerator.new()
		r.seed = s
		var q := int(r.randf() * 360.0 / 90.0)
		if not seeds.has(q):
			seeds[q] = s
		if seeds.size() == 4:
			break
	var with_dress: Array = []
	for q in seeds:
		with_dress.append(await _raid(seeds[q]))
	for r in with_dress:
		var arrived := (r[1] as Array).filter(func(t: float) -> bool: return t >= 0.0).size()
		print("RAID bearing=%.0f arrived=%d/%d seconds=%s%s" % [r[0], arrived, (r[1] as Array).size(), str(r[1]), " (no dressing)" if nodress else ""])
	if nodress:
		return
	# The same four raids with the dressing removed: every raider that arrives without it must arrive with
	# it, no more than 15% (+1.5 s of noise) slower. (They all should: tests/raid_march_check.gd.)
	dress.free()
	lights.free()
	for n in ROUND2:
		var r2 := zone.get_node_or_null(n)
		if r2:
			r2.free()
	dress = null
	lights = null
	await _frames(5)
	var worse := 0
	var i := 0
	for q in seeds:
		var base: Array = await _raid(seeds[q])
		var mine: Array = with_dress[i]
		i += 1
		print("RAID bearing=%.0f baseline seconds=%s" % [base[0], str(base[1])])
		for k in (base[1] as Array).size():
			var tb: float = base[1][k]
			var tm: float = mine[1][k]
			if tb >= 0.0 and (tm < 0.0 or tm > tb * 1.15 + 1.5):
				worse += 1
				print("  raider %d: %.1f s without the dressing, %.1f s with it" % [k, tb, tm])
	_check("every raider that reaches the hearth without the dressing still does, within 15%% (%d worse)" % worse, worse == 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1


func _finish() -> void:
	print("%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)
