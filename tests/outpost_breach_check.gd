extends Node
## Check of the break in the outpost's east palisade (outpost_layout.gd BREACH, outpost.gd _breach):
## a player-sized capsule passes through the gap from the village out past the fence line, the fence
## still blocks just either side of it, and the bandits there spawn, all crouched and standing on the
## ground: a sneaking pair that creeps out through the gap north toward the keep (to the bank about
## 35 m out) and back inside the fence, one prying at the stakes, two lookouts.
##   ... --headless --path . --script res://tests/run.gd -- outpost_breach_check

const SCENE := "res://levels/tithelands/tithelands.tscn"
const Layout := preload("res://levels/tithelands/outpost_layout.gd")
## Player capsule (game/player/player.tscn).
const RADIUS := 0.35
const HEIGHT := 1.8

var bad := 0
var terrain: Node
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	_run.call_deferred()


func _ck(label: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + label)
	if not ok:
		bad += 1


func _run() -> void:
	# The open world (the Tithelands and Highcrown side by side, no edge wall between them).
	Net.world_scene = Net.REALM_SCENE
	if Net.host_game() != OK:
		_ck("host started", false)
		get_tree().quit(1)
		return
	var player: Node3D = null
	for i in 600:
		await get_tree().physics_frame
		player = get_tree().get_first_node_in_group(&"player") as Node3D
		if player:
			break
	for i in 60:
		await get_tree().physics_frame
	var scene := get_tree().current_scene.get_node(^"Tithelands")
	terrain = scene.get_node(^"Terrain")
	space = (scene.get_node(^"Outpost") as Node3D).get_world_3d().direct_space_state
	# The player waits about 40 m off to the side, out of the bandits' sight (but near enough that they stay awake), frozen.
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector3(104, terrain.ground_y(Vector3(104, 0, -150)) + 0.1, -150)
	# Zones stream in (realm.gd): wait until Highcrown has loaded next door and the edge wall between opened.
	var hc_in := false
	for i in 1800:
		await get_tree().physics_frame
		if get_tree().current_scene.get_node_or_null(^"Highcrown") != null and scene.get_node_or_null(^"EdgeN") == null:
			hc_in = true
			break
	for i in 30:
		await get_tree().physics_frame
	_ck("Highcrown streams in next door and the edge wall opens", hc_in)
	var z: float = Layout.NORTH_GATE.z
	var bx: float = Layout.BREACH.x
	var bh: float = Layout.BREACH.half
	# 1. Through the gap, at its middle and 0.6 m either side, from 6 m inside to 2 m outside.
	for off in [-0.6, 0.0, 0.6]:
		var hits := _walk(Vector2(bx + off, z + 6.0), Vector2(bx + off, z - 2.2))
		_ck("a player walks out through the breach at x %.1f (blocked at %s)" % [bx + off, hits.slice(0, 3)], hits.is_empty())
	# 2. The fence either side still stops you.
	for x in [bx - bh - 0.6, bx - bh - 3.0, bx + bh + 0.6, bx + bh + 3.0, 40.0, 120.0]:
		_ck("the palisade still blocks at x %.1f" % x, _hits(Vector3(x, _foot(x, z), z)))
	# 3. The bandits.
	await get_tree().create_timer(2.0).timeout
	var by_point := {}
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n := e as Node3D
		if Vector2(n.global_position.x, n.global_position.z).distance_to(Vector2(bx, z)) < 14.0:
			var id: String = String((e as Enemy).data.id) if (e as Enemy).data else String(n.name)
			by_point[n] = id
	_ck("five bandits at the breach (%s)" % [by_point.values()], by_point.size() == 5)
	var sneaks := 0
	var lookouts := 0
	var floating := []
	for e: Enemy in by_point.keys():
		if e.post and e.post.sneaking:
			sneaks += 1
			if String(e.get_meta(&"post_kind", "")) == "sneak_watch":
				lookouts += 1
		var g: float = terrain.ground_y(e.global_position)
		if absf(e.global_position.y - g) > 0.5:
			floating.append("%s %.1f vs ground %.1f" % [e.name, e.global_position.y, g])
	_ck("all five crouched and sneaking (%d), two of them lookouts (%d)" % [sneaks, lookouts], sneaks == 5 and lookouts == 2)
	_ck("all standing on the ground %s" % [floating], floating.is_empty())
	var pair: Array = []
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if not (e as Enemy).patrol_points.is_empty() and (e as Node3D).global_position.distance_to(Vector3(bx, 0, z)) < 40.0 \
				and (e as Enemy).post and (e as Enemy).post.sneaking:
			pair.append(e)
	_ck("a sneaking patrol pair (%d)" % pair.size(), pair.size() == 2)
	# Their route keeps clear of every Knight's post, whatever is moved around it (Highcrown came
	# 36 m closer on 2026-12-26 and its road picket ended up beside the old route).
	var near := []
	if not pair.is_empty():
		var route: PackedVector3Array = (pair[0] as Enemy).patrol_points
		for n in get_tree().get_nodes_in_group(&"enemies"):
			var k := n as Enemy
			if EnemyRivals.faction_of(k.data) != &"white_knights":
				continue
			var at := Vector3(k.global_position.x, 0, k.global_position.z)
			for i in route.size():
				var a := Vector3(route[i].x, 0, route[i].z)
				var b := Vector3(route[(i + 1) % route.size()].x, 0, route[(i + 1) % route.size()].z)
				var d := Geometry3D.get_closest_point_to_segment(at, a, b).distance_to(at)
				if d < EnemyRivals.SPOT_RANGE + 4.0:
					near.append("%s %.1f m" % [k.name, d])
					break
	_ck("their route stays well out of the Knights' sight %s" % [near], near.is_empty())
	# They creep out through the gap toward the keep, to the bank 35 m out, and back inside the fence.
	var went_out := false
	var went_in := false
	var fought := []   # the Knights' picket 30 m on must not see them (no rival fight starts)
	for i in 150 * 4:   # up to 2.5 minutes, checked every quarter second
		await get_tree().create_timer(0.25).timeout
		for e: Node3D in pair:
			if not is_instance_valid(e):
				continue
			if e.global_position.z < z - 30.0:
				went_out = true
			if went_out and e.global_position.z > z + 2.5:
				went_in = true
			if (e as Enemy).state != Enemy.State.IDLE or (e as Enemy).rival != null:
				fought.append("%s at %s" % [e.name, e.global_position.round()])
		if went_out and went_in:
			break
	_ck("the pair creeps out through the gap toward the keep, 30 m past the fence", went_out)
	_ck("...and back inside the fence", went_in)
	_ck("...staying calm all the way, no fight with the Knights %s" % [fought.slice(0, 2)], fought.is_empty())
	print(("PASS" if bad == 0 else "FAIL") + ": %d problem(s)" % bad)
	get_tree().quit(1 if bad else 0)


## A standing player's centre at (x, z): on the highest ground within its radius.
func _foot(x: float, z: float) -> float:
	var h := -1000.0
	for d in [Vector2.ZERO, Vector2(RADIUS, 0), Vector2(-RADIUS, 0), Vector2(0, RADIUS), Vector2(0, -RADIUS)]:
		h = maxf(h, terrain.ground_y(Vector3(x + d.x, 0, z + d.y)))
	return h + HEIGHT * 0.5 + 0.25


func _hits(pos: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), pos)
	q.collision_mask = 1
	return not space.intersect_shape(q, 1).is_empty()


## Points every 10 cm from a to b where a standing player would hit something.
func _walk(a: Vector2, b: Vector2) -> Array:
	var out := []
	var steps := int(a.distance_to(b) / 0.1) + 1
	for j in steps + 1:
		var p := a.lerp(b, float(j) / steps)
		if _hits(Vector3(p.x, _foot(p.x, p.y), p.y)):
			out.append(p)
	return out
