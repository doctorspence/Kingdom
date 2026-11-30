extends Node
## Highcrown locks check (docs/highcrown/MASTER_PLAN.md section 10, stage 0 and later).
## Every lock in the layout (GATE_DOORS shortcut gates, FOG_GATES, SECRET_WALLS: the list is read
## from levels/highcrown/highcrown_layout.gd, so new locks are picked up on their own) is tested
## with a real body (capsule r 0.35, 1.8 m, the player's size) in three phases:
##  1. SHUT: the body cannot walk through it in either direction, at the centre or at any
##     sideways offset up to 0.6 m past the slab's edge (a gap beside the slab is a leak). A hand
##     lock refuses a use from its wrong side (and stays shut), a flag lock refuses every hand
##     use. A fog gate is mist until its boss fights (the check spawns the boss and engages it),
##     then solid. The layout's own yaw is checked against the plan's "opens from" side.
##  2. OPEN: used from the stated side (or its flag turned on) it opens, and the body walks
##     through it both ways.
##  3. RELOAD: the world is saved with the real SaveSystem, the scene is thrown away and loaded
##     again, the save is applied (GameSession.apply_world), and every lock that was opened
##     is still open, while the one kept shut is still shut.
## Meta check: a lock built to be broken (a gate in an open field, a gate with its collision off)
## must be caught by the same test, or the check proves nothing.
##   Godot_console --headless --path . --script res://tests/run.gd -- highcrown_locks_check

const L := preload("res://levels/highcrown/highcrown_layout.gd")
const SCENE := "res://levels/highcrown/highcrown.tscn"
const RADIUS := 0.35
const HEIGHT := 1.8
const SPEED := 5.0
const GRAVITY := 22.0
const DT := 1.0 / 60.0
const FRAMES := 150
const THROUGH := 3.5   # travelled this far (of 4.8 m) along the way = it got through
const TEST_WORLD := "qa_locks_check"

## Where the plan says each lock is opened from (world direction, xz). Matched by name
## substring; locks the plan has not got yet are simply not matched.
const PLAN_SIDES := {
	"RuleGate": Vector2(0, -1),        # C9: from the north (inner ward)
	"SecretDoorExit": Vector2(0, -1),  # C46: from the north
	"EastWalkGate": Vector2(0, -1),    # C16: from the north
	"NorthWalkGate": Vector2(1, 0),    # C17: from the east
	"GorgeTower": Vector2(1, 0),       # C20: from inside the tower (east)
	"ArmouryTower": Vector2(-1, 0),    # C23: from the west (inner ward)
	"KeepGate": Vector2(0, -1),        # C29: from the north (inside)
	"KeepEastPostern": Vector2(-1, 0), # C35: from inside (west)
	"Commandery": Vector2(1, 0),       # C40: from inside (east)
	"ScarpTower": Vector2(1, 0),       # C55: from the east (inner ward)
	"MiddenGrate": Vector2(1, 0),      # C57: from the east (crypt side)
	"StablesGrate": Vector2(-1, 0),    # C59: from the west (shaft side)
	"CellBlock": Vector2(-1, 0),       # C65: from the west (experiment side)
}

var scene: Node
var space: PhysicsDirectSpaceState3D
var body: CharacterBody3D
var problems: Array[String] = []
var locks: Array = []   # {name, kind, node, pos, width, yaw, flag, hand}
var untested: Array[String] = []
var _boss: Node


func _ready() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	problems.append(msg)
	print("  PROBLEM: ", msg)


func _run() -> void:
	print("highcrown_locks_check")
	Net.world_scene = SCENE
	WorldState.reset()
	await _spawn_scene()
	_make_body()
	_collect_locks()
	print("  %d locks: %s" % [locks.size(), ", ".join(locks.map(func(l: Dictionary) -> String: return "%s[%s]" % [l.name, l.kind]))])
	await _meta_check()
	await _phase_shut()
	await _phase_open()
	await _phase_reload()
	SaveSystem.delete_world(TEST_WORLD)
	_report()


# ---- scene and body --------------------------------------------------------------------------

func _spawn_scene() -> void:
	scene = load(SCENE).instantiate()
	var sd := scene.get_node_or_null(^"SpawnDirector")
	if sd:
		sd.free()
	get_tree().root.add_child(scene)
	for i in 10:
		await get_tree().physics_frame
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position = Vector3(0, 400, 0)
	for i in 5:
		await get_tree().physics_frame
	space = (scene.get_node(^"Castle") as Node3D).get_world_3d().direct_space_state


func _make_body() -> void:
	if is_instance_valid(body):
		body.queue_free()
	body = CharacterBody3D.new()
	body.name = "LockCheckBody"
	body.collision_layer = 0
	body.collision_mask = 5
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	cs.shape = cap
	cs.position = Vector3(0, HEIGHT * 0.5, 0)
	body.add_child(cs)
	body.floor_snap_length = 0.5
	body.floor_max_angle = deg_to_rad(45.0)
	add_child(body)


func _step(dir: Vector3) -> void:
	body.velocity.x = dir.x * SPEED
	body.velocity.z = dir.z * SPEED
	if body.is_on_floor():
		body.velocity.y = minf(body.velocity.y, 0.0)
	else:
		body.velocity.y -= GRAVITY * DT
	body.move_and_slide()


## The first floor under (x, z), looking down from `top` to `bottom`; NAN if none.
func _floor_y(x: float, z: float, top: float, bottom: float) -> float:
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, bottom, z), 5))
	return NAN if r.is_empty() else r.position.y


## A floor to stand on near height `y` at (x, z): looks down from a little above `y`, then from
## higher (a ramp can put the ground above the lock's own height), and only takes a floor
## with room for the body above it (not the top of a ceiling).
func _stand_y(x: float, z: float, y: float) -> float:
	for up: float in [1.2, 3.0, 5.0, 8.0]:
		var fy := _floor_y(x, z, y + up, y - 2.5)
		if is_nan(fy):
			continue
		var head := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, fy + 0.05, z), Vector3(x, fy + HEIGHT, z), 5))
		if head.is_empty():
			return fy
	return NAN


# ---- the locks ---------------------------------------------------------------------------------

func _collect_locks() -> void:
	locks.clear()
	for f: Array in L.FOG_GATES:
		_add_lock(String(f[0]), "fog", f[2], float(f[3]), float(f[5]) if f.size() > 5 else 0.0, &"", {"boss": f[1]})
	for g: Array in L.GATE_DOORS:
		_add_lock(String(g[0]), "gate", g[1], float(g[2]), float(g[6]) if g.size() > 6 else 0.0, g[5], {"id": g[4]})
	for s: Array in L.SECRET_WALLS:
		_add_lock(String(s[0]), "secret", s[2], float(s[3]), float(s[5]), &"", {"id": s[1]})
	# Locks the scene has that the layout does not list: the scene is stale, or something was hand-made.
	for n in scene.find_children("*", "StaticBody3D", true, false):
		var sc: Script = n.get_script()
		if sc and sc.resource_path.get_file() in ["fog_gate.gd", "shortcut_gate.gd", "secret_wall.gd"]:
			var known := false
			for l: Dictionary in locks:
				if l.name == String(n.name):
					known = true
			if not known:
				_fail("lock '%s' is in the scene but not in the layout (hand-made, or the layout was changed: rerun make_zone_scenes)" % n.name)


func _add_lock(name_: String, kind: String, pos: Vector3, width: float, yaw: float, flag: StringName, extra: Dictionary) -> void:
	var n := scene.get_node_or_null(NodePath(name_))
	if n == null:
		_fail("lock '%s' is in the layout but not in the scene (the scene is stale: rerun make_zone_scenes)" % name_)
		return
	var l := {"name": name_, "kind": kind, "node": n, "pos": pos, "width": width, "yaw": yaw, "flag": flag,
		"hand": kind == "gate" and flag == &"", "extra": extra}
	var np := (n as Node3D).global_position
	if np.distance_to(pos) > 0.05:
		_fail("%s: the scene has it at %s, the layout says %s" % [name_, np.snapped(Vector3.ONE * 0.01), pos])
	locks.append(l)


## The way through: the slab is thin along its local z (gates, fog) or local x (secret walls).
func _axes(l: Dictionary) -> Array:
	var b := (l.node as Node3D).global_transform.basis
	var through: Vector3 = b.x if l.kind == "secret" else b.z
	var side: Vector3 = b.z if l.kind == "secret" else b.x
	through.y = 0.0
	side.y = 0.0
	return [through.normalized(), side.normalized()]


## Walks the body `sign` (+1 / -1) along the way through, `lat` metres to the side of the centre.
## Returns {ok: bool (a start floor was found), passed: bool, progress: float}.
func _try_pass(l: Dictionary, sign_: float, lat: float) -> Dictionary:
	var ax: Array = _axes(l)
	var through: Vector3 = ax[0]
	var side: Vector3 = ax[1]
	var c: Vector3 = (l.node as Node3D).global_position
	# Narrow walks (wall walks, tower doors) may have no floor 2.4 m out at a sideways offset:
	# start nearer the lock (never inside the slab) before calling the walk unjudgeable. Only within the
	# slab's own width: beside it, a nearer start could be outside the structure, not at the gate.
	var start := Vector3.ZERO
	var gy := NAN
	for d: float in ([2.4, 1.8, 1.3, 0.9] if absf(lat) <= float(l.width) * 0.5 else [2.4]):
		start = c - through * sign_ * d + side * lat
		gy = _stand_y(start.x, start.z, c.y)
		if not is_nan(gy):
			break
	if is_nan(gy):
		return {"ok": false, "passed": false, "progress": 0.0}
	var goal := c + through * sign_ * 2.4 + side * lat
	body.global_position = Vector3(start.x, gy + 0.05, start.z)
	body.velocity = Vector3(0, -1.0, 0)
	for i in 8:
		_step(Vector3.ZERO)
	var begin := body.global_position
	var dir := (goal - start)
	dir.y = 0.0
	dir = dir.normalized()
	for i in FRAMES:
		_step(dir)
		var prog := (body.global_position - begin).dot(through * sign_)
		if (body.global_position - c).dot(through * sign_) >= 2.2:
			break   # well past the lock: stop (what lies beyond may be a drop)
		if body.global_position.y < begin.y - 3.0 and (body.global_position - c).dot(through * sign_) < 1.1:
			return {"ok": false, "passed": false, "progress": 0.0}   # fell: the start was not on a floor
	var progress := (body.global_position - begin).dot(through * sign_)
	return {"ok": true, "passed": (body.global_position - c).dot(through * sign_) > 1.1, "progress": progress}


## Offsets to try across a lock: the centre, then to 0.6 m past each edge of the slab.
func _offsets(l: Dictionary) -> Array:
	var out: Array = [0.0]
	var half: float = l.width * 0.5 + 0.6
	var o := 0.3
	while o <= half + 0.001:
		out.append(o)
		out.append(-o)
		o += 0.3
	return out


## Everything the body can get through: [[sign, offset], ...], and how many tries had no floor.
func _leaks(l: Dictionary) -> Dictionary:
	var leaks: Array = []
	var nofloor := 0
	var centre_blind := 0
	for sg: float in [1.0, -1.0]:
		for off: float in _offsets(l):
			var r := _try_pass(l, sg, off)
			if not r.ok:
				nofloor += 1
				if absf(off) < 0.01:
					centre_blind += 1
			elif r.passed:
				leaks.append([sg, off])
	return {"leaks": leaks, "nofloor": nofloor, "centre_blind": centre_blind}


## A lock whose centre walk (either side) had no floor to start on cannot be judged: that is a
## FAILURE, not a skip. Off-centre offsets with no floor (past the walk's edge) are only noted.
func _judge_blind(tag: String, res: Dictionary) -> void:
	if res.centre_blind > 0:
		_fail("%s: %d centre walks had no floor to start on, so the lock could not be judged" % [tag, res.centre_blind])
	elif res.nofloor > 0:
		print("    %s: %d off-centre walks had no floor (past the walk's edge, nobody can stand there)" % [tag, res.nofloor])


func _fmt_leaks(leaks: Array) -> String:
	var parts: Array[String] = []
	for k in mini(leaks.size(), 6):
		parts.append("%s side, %.1f m across" % ["+" if leaks[k][0] > 0 else "-", leaks[k][1]])
	return "; ".join(parts) + (" (and %d more)" % (leaks.size() - 6) if leaks.size() > 6 else "")


func _shape_of(l: Dictionary) -> CollisionShape3D:
	var n: Node = l.node
	return n.get(&"_shape") as CollisionShape3D


func _flag_of(l: Dictionary) -> StringName:
	var n: Node = l.node
	if l.kind == "gate":
		return n.call(&"_flag")
	if l.kind == "secret":
		return n.call(&"_flag")
	return &""


func _fake_player(at: Vector3) -> Node3D:
	var p := Node3D.new()
	add_child(p)
	p.global_position = at
	return p


func _set_flag(key: StringName, value: bool) -> void:
	WorldState.set_flag(key, value)
	if WorldState.get_flag(key, false) != value:
		WorldState._apply(key, value)   # no network peer: apply it directly


# ---- meta check: the test must be able to fail -------------------------------------------------

func _meta_check() -> void:
	print("  meta: a broken lock must be caught")
	# A patch of bare ground (no tree, rock or wall within 4 m) in the north exterior.
	var terrain: ZoneTerrain = scene.get_node(^"Terrain")
	var spot := Vector2.INF
	for cand: Vector2 in [Vector2(60, -150), Vector2(80, -160), Vector2(20, -170), Vector2(100, -150), Vector2(-20, -160), Vector2(60, -180)]:
		var clean := true
		for dx in range(-4, 5, 2):
			for dz in range(-4, 5, 2):
				var gy := _floor_y(cand.x + dx, cand.y + dz, 80.0, -20.0)
				if is_nan(gy) or absf(gy - terrain.height_at(cand.x + dx, cand.y + dz)) > 0.1:
					clean = false
		if clean:
			spot = cand
			break
	if spot == Vector2.INF:
		untested.append("meta check: found no bare ground for the broken test lock")
		return
	var ground := terrain.height_at(spot.x, spot.y)
	var made: Array = []
	for variant in ["no walls beside it", "collision off"]:
		var g := StaticBody3D.new()
		g.name = "MetaGate"
		g.set_script(load("res://game/world/shortcut_gate.gd"))
		g.set(&"gate_id", &"qa_meta_%s" % variant.replace(" ", "_"))
		g.set(&"width", 4.0)
		g.set(&"gate_height", 3.4)
		g.position = Vector3(spot.x, ground, spot.y)
		scene.add_child(g)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if variant == "collision off":
			(g.get(&"_shape") as CollisionShape3D).disabled = true
			await get_tree().physics_frame
		var l := {"name": "MetaGate", "kind": "gate", "node": g, "width": 4.0}
		var res := _leaks(l)
		var leaks: Array = res.leaks
		var centre_leak := false
		for k: Array in leaks:
			if absf(k[1]) < 0.01:
				centre_leak = true
		var caught := not leaks.is_empty() if variant == "no walls beside it" else centre_leak
		print("    '%s': %d leaks found -> %s" % [variant, leaks.size(), "caught" if caught else "MISSED"])
		if not caught:
			_fail("meta check: the test did not catch a lock with %s (so it cannot be trusted)" % variant)
		# A sound lock in a sealed slot must come out clean: the centre of the intact gate is blocked.
		if variant == "no walls beside it":
			var centre_blocked := true
			for sg: float in [1.0, -1.0]:
				var r := _try_pass(l, sg, 0.0)
				if r.ok and r.passed:
					centre_blocked = false
			if not centre_blocked:
				_fail("meta check: an intact gate was walked through at its centre")
		made.append(g)
		g.free()
		await get_tree().physics_frame


# ---- phase 1: shut -----------------------------------------------------------------------------

func _phase_shut() -> void:
	print("  phase 1: every lock shut")
	for l: Dictionary in locks:
		var n: Node = l.node
		var tag: String = "%s [%s]" % [l.name, l.kind]
		# --- the plan's side ---
		var wsides := Vector2(-(n as Node3D).global_transform.basis.z.x, -(n as Node3D).global_transform.basis.z.z).normalized()
		l["opens_from"] = wsides
		if l.kind == "gate" and l.hand:
			for key: String in PLAN_SIDES:
				if String(l.name).contains(key):
					var want: Vector2 = PLAN_SIDES[key]
					if wsides.dot(want) < 0.9:
						_fail("%s opens from %s (its -Z side) but the plan says %s" % [tag, wsides.snapped(Vector2.ONE * 0.1), want])
					break
		if l.kind == "fog":
			await _fog_shut(l)
			continue
		# --- starts shut ---
		if n.call(&"is_open"):
			_fail("%s is already open in a fresh world" % tag)
		var shape := _shape_of(l)
		if shape == null or shape.disabled:
			_fail("%s has no live collision shape while shut" % tag)
			continue
		# --- the body cannot get through ---
		var res := _leaks(l)
		if not (res.leaks as Array).is_empty():
			_fail("%s lets a 0.35 m body through while shut (%s) at %s" % [tag, _fmt_leaks(res.leaks), (n as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
		_judge_blind(tag, res)
		# --- the wrong side, and flag locks ---
		if l.kind == "gate":
			var back := (n as Node3D).global_transform.basis.z
			var wrong := _fake_player((n as Node3D).global_position + back * 2.0)
			n.call(&"interact", wrong)
			wrong.free()
			await get_tree().physics_frame
			if n.call(&"is_open"):
				_fail("%s opened when used from its wrong (+Z) side" % tag)
			if not l.hand:
				var front := _fake_player((n as Node3D).global_position - back * 2.0)
				n.call(&"interact", front)
				front.free()
				await get_tree().physics_frame
				if n.call(&"is_open"):
					_fail("%s is a boss-flag gate but it opened by hand" % tag)
		print("    %s: %s, opens from %s, %d walks blocked" % [tag, "hand" if l.get("hand", false) else ("flag " + String(l.flag) if l.kind == "gate" else "push"),
			"the " + _compass(wsides) if l.kind == "gate" else "any side", _offsets(l).size() * 2])


func _compass(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "east" if v.x > 0 else "west"
	return "south" if v.y > 0 else "north"


## Fog gate: mist until its boss fights, then solid.
func _fog_shut(l: Dictionary) -> void:
	var n: Node = l.node
	var tag: String = "%s [fog]" % l.name
	for sg: float in [1.0, -1.0]:
		var r := _try_pass(l, sg, 0.0)
		if r.ok and not r.passed:
			_fail("%s: the mist blocks a body before any fight (it should be walk-through)" % tag)
	var boss := _make_boss(l.extra.boss)
	if boss == null:
		untested.append("%s: could not spawn %s, so the sealed state was not tested" % [tag, l.extra.boss])
		return
	for i in 4:
		await get_tree().physics_frame
	boss.set(&"net_engaged", true)
	for i in 4:
		await get_tree().physics_frame
	if not n.call(&"is_sealed"):
		_fail("%s did not seal while %s was engaged" % [tag, l.extra.boss])
	else:
		var res := _leaks(l)
		if not (res.leaks as Array).is_empty():
			_fail("%s lets a body through while sealed (%s)" % [tag, _fmt_leaks(res.leaks)])
		_judge_blind(tag, res)
		print("    %s: mist, then solid while the fight lasts, %d walks blocked" % [tag, _offsets(l).size() * 2])
	boss.free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if n.call(&"is_sealed"):
		_fail("%s stayed sealed after its boss was gone" % tag)


func _make_boss(boss_id: StringName) -> Node:
	var path := "res://game/enemies/%s.tscn" % String(boss_id).trim_prefix("enemy_")
	if not ResourceLoader.exists(path):
		return null
	var e: Node = load(path).instantiate()
	var l: Dictionary = {}
	for k: Dictionary in locks:
		if k.kind == "fog" and k.extra.boss == boss_id:
			l = k
	e.position = (l.node as Node3D).global_position + Vector3(0, 0, -8.0) if not l.is_empty() else Vector3(0, 300, 0)
	scene.add_child(e)
	return e


# ---- phase 2: open -----------------------------------------------------------------------------

var _held: String = ""   # the lock kept shut through the reload (the control)


func _phase_open() -> void:
	print("  phase 2: opened from the stated side, or by their flag")
	# Keep the last hand-openable lock shut: it is the reload's control.
	for i in range(locks.size() - 1, -1, -1):
		if locks[i].hand:
			_held = locks[i].name
			break
	for l: Dictionary in locks:
		if l.kind == "fog":
			continue
		var n: Node = l.node
		var tag: String = "%s [%s]" % [l.name, l.kind]
		if l.name == _held:
			print("    %s: kept shut (reload control)" % tag)
			continue
		await _open(l)
		if not n.call(&"is_open"):
			_fail("%s did not open (%s)" % [tag, "by hand from its -Z side" if l.hand else ("by flag " + String(l.flag) if l.kind == "gate" else "pushed")])
			continue
		await _expect_walkable(l, tag + " after opening")


func _open(l: Dictionary) -> void:
	var n: Node = l.node
	if l.kind == "gate" and l.flag != &"":
		_set_flag(l.flag, true)
	elif l.kind == "gate":
		var back := (n as Node3D).global_transform.basis.z
		var p := _fake_player((n as Node3D).global_position - back * 2.0)
		n.call(&"interact", p)
		p.free()
	else:
		var p2 := _fake_player((n as Node3D).global_position + Vector3(0, 0, 2.0))
		n.call(&"interact", p2)
		p2.free()
	for i in 3:
		await get_tree().physics_frame


## An open lock: the body walks through both ways at the centre, and at 0.5 m inside each edge.
func _expect_walkable(l: Dictionary, tag: String) -> void:
	var shape := _shape_of(l)
	if shape and not shape.disabled:
		_fail("%s: its collision shape is still on" % tag)
	var blind := 0
	var centre_blind := 0
	var stuck: Array[String] = []
	for sg: float in [1.0, -1.0]:
		for off: float in [0.0, l.width * 0.5 - 0.7, -(l.width * 0.5 - 0.7)]:
			if l.width < 1.6 and absf(off) > 0.0:
				continue
			var r := _try_pass(l, sg, off)
			if not r.ok:
				blind += 1
				if absf(off) < 0.01:
					centre_blind += 1
			elif not r.passed:
				stuck.append("%s side, %.1f m across (got %.1f m)" % ["+" if sg > 0 else "-", off, r.progress])
	if not stuck.is_empty():
		_fail("%s: a 0.35 m body cannot walk through (%s) at %s" % [tag, "; ".join(stuck), ((l.node as Node3D).global_position).snapped(Vector3.ONE * 0.1)])
	if centre_blind > 0:
		_fail("%s: %d centre walks had no floor to start on, so the gate could not be judged" % [tag, centre_blind])
	elif blind > 0:
		print("    %s: %d off-centre walks had no floor (beyond the walk's width, nobody can stand there)" % [tag, blind])


# ---- phase 3: reload -----------------------------------------------------------------------------

func _phase_reload() -> void:
	print("  phase 3: save, throw the world away, load it again")
	var gs := scene.get_node(^"GameSession")
	var data: Dictionary = gs.call(&"world_data")
	data["name"] = TEST_WORLD
	var flags: Dictionary = data.get("flags", {})
	print("    saved %d world flags: %s" % [flags.size(), ", ".join(flags.keys().map(func(k: Variant) -> String: return String(k)))])
	if not SaveSystem.save_world(data):
		_fail("could not write the test world save")
		return
	var loaded := SaveSystem.load_world(TEST_WORLD)
	scene.queue_free()
	body.queue_free()
	for i in 4:
		await get_tree().physics_frame
	WorldState.reset()
	await _spawn_scene()
	_make_body()
	_collect_locks()
	# A fresh world first: all shut again (the test is not fooled by stale state).
	for l: Dictionary in locks:
		if l.kind != "fog" and (l.node as Node).call(&"is_open"):
			_fail("%s [%s] is open in a freshly loaded world before the save is applied" % [l.name, l.kind])
	(scene.get_node(^"GameSession")).call(&"apply_world", loaded)
	for i in 4:
		await get_tree().physics_frame
	for l: Dictionary in locks:
		if l.kind == "fog":
			continue
		var n: Node = l.node
		var tag: String = "%s [%s]" % [l.name, l.kind]
		if l.name == _held:
			if n.call(&"is_open"):
				_fail("%s was never opened, but it is open after the reload" % tag)
			var res := _leaks(l)
			if not (res.leaks as Array).is_empty():
				_fail("%s was never opened, and after the reload it lets a body through (%s)" % [tag, _fmt_leaks(res.leaks)])
			_judge_blind(tag, res)
			print("    %s: still shut (control)" % tag)
			continue
		if not n.call(&"is_open"):
			_fail("%s was open before the save, but is shut after the reload" % tag)
			continue
		await _expect_walkable(l, tag + " after the reload")
		print("    %s: still open, body walks through" % tag)
	SaveSystem.delete_world(TEST_WORLD)


# ---- report --------------------------------------------------------------------------------------

func _report() -> void:
	for u in untested:
		print("  NOT TESTED: ", u)
	if problems.is_empty():
		print("PASS: %d locks, 0 problem(s)%s" % [locks.size(), "" if untested.is_empty() else " (%d things not tested)" % untested.size()])
	else:
		print("FAIL: %d problem(s)" % problems.size())
	get_tree().quit(0 if problems.is_empty() else 1)
