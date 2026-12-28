extends Node
## Highcrown "outside loop" check (docs/highcrown/MASTER_PLAN.md section 10, stage 1; AUDIT risk 1,
## decided in section 11 item 4). The fortress must not be walkable round: from the Siege Lines
## at the west end (-150, 6, 110) there must be NO way over the open ground, outside the walls,
## to the ground outside the North Postern (36, -112). The only way there is through the fortress and the North
## Postern.
##  - The ground is the scene's real terrain (height_at on a 1 m grid). A step between two
##    neighbouring cells is walkable when it is no steeper than the player's 45 degree floor
##    angle. Wall runs, towers and gates are solid (the breach and the gates are NOT ways in:
##    this is about the outside).
##  - Search: breadth first over the walkable cells. PASS = no path. FAIL = a path exists; it is
##    printed, and walked with a real body (capsule r 0.35) to prove it is real.
##  - It must be able to pass AND to fail, so three controls run first: the start reaches the
##    Westfoot (-150, 50) and the Siege Lines (0, 140); the goal reaches the open ground to
##    its west (-60, -114); and with a wall of rock laid across the whole map at z -107 the
##    same search must say "no way".
## Expected to FAIL until the North Ravine (stage 1) is cut.
##   Godot_console --headless --path . --script res://tests/run.gd -- highcrown_outside_loop_check

const L := preload("res://levels/highcrown/highcrown_layout.gd")
const SCENE := "res://levels/highcrown/highcrown.tscn"
const START := Vector2(-150.0, 110.0)
const GOAL := Vector2(36.0, -112.0)
const HALF := 229.0
const CELL := 1.0
const SLOPE_45 := 1.0      # tan 45 degrees: the player's floor angle
var MAX_SLOPE := SLOPE_45   # "slope:1.4" on the command line tries a more generous player (margin check)
const RADIUS := 0.35
const HEIGHT := 1.8
const SPEED := 5.0
const GRAVITY := 22.0
const DT := 1.0 / 60.0

var scene: Node
var terrain: ZoneTerrain
var space: PhysicsDirectSpaceState3D
var body: CharacterBody3D
var n := 0
var heights := PackedFloat32Array()
var solid := PackedByteArray()
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _idx(c: Vector2i) -> int:
	return c.y * n + c.x


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(roundi((p.x + HALF) / CELL), roundi((p.y + HALF) / CELL))


func _pos(c: Vector2i) -> Vector2:
	return Vector2(c.x * CELL - HALF, c.y * CELL - HALF)


func _run() -> void:
	print("highcrown_outside_loop_check")
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("slope:"):
			MAX_SLOPE = float(String(a).substr(6))
			print("  (slope limit %.2f instead of 1.00)" % MAX_SLOPE)
	Net.world_scene = SCENE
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
	terrain = scene.get_node(^"Terrain")
	space = (scene.get_node(^"Castle") as Node3D).get_world_3d().direct_space_state
	var t0 := Time.get_ticks_msec()
	_build_grid()
	print("  grid %d x %d cells, %d solid (walls, towers), built in %.1f s" % [n, n, _count_solid(), (Time.get_ticks_msec() - t0) / 1000.0])

	# --- controls: the search must be able to say yes AND no ---
	var ok := true
	ok = _control("the start reaches the Westfoot (-150, 50)", START, Vector2(-150, 50), true) and ok
	ok = _control("the start reaches the Siege Lines (0, 140)", START, Vector2(0, 140), true) and ok
	ok = _control("the exit reaches the open ground west of it (-60, -114)", GOAL, Vector2(-60, -114), true) and ok
	var saved := solid.duplicate()
	for x in n:
		for dz in range(-1, 2):
			var c := _cell(Vector2(-HALF + x * CELL, -107.0 + dz))
			if c.y >= 0 and c.y < n:
				solid[_idx(Vector2i(x, c.y))] = 1
	ok = _control("with rock laid across the whole map at z -107 the search says no way", START, GOAL, false) and ok
	solid = saved
	if not ok:
		print("BROKEN: a control failed, the result below cannot be trusted")
		get_tree().quit(2)
		return

	# --- the real question ---
	var path := _search(START, GOAL)
	if path.is_empty():
		print("  no way over the open ground from %s to %s" % [START, GOAL])
		print("PASS: the fortress cannot be walked round")
		get_tree().quit(0)
		return
	var steepest := 0.0
	for i in path.size() - 1:
		var a: Vector2i = path[i]
		var b: Vector2i = path[i + 1]
		steepest = maxf(steepest, absf(heights[_idx(b)] - heights[_idx(a)]) / (Vector2(a - b).length() * CELL))
	var len_ := (path.size() - 1) * CELL
	print("  A WAY ROUND EXISTS: %d cells (about %.0f m), steepest step %.2f (limit %.2f)" % [path.size(), len_, steepest, MAX_SLOPE])
	var line := ""
	for i in range(0, path.size(), 20):
		var p := _pos(path[i])
		line += "(%.0f, %.1f, %.0f) " % [p.x, heights[_idx(path[i])], p.y]
	print("  the way (every 20 m): ", line)
	var p_end := _pos(path[path.size() - 1])
	print("  ends at (%.0f, %.1f, %.0f)" % [p_end.x, heights[_idx(path[path.size() - 1])], p_end.y])
	await _walk_path(path)
	print("FAIL: the fortress can be walked round on open ground (cut the North Ravine, stage 1)")
	get_tree().quit(1)


# ---- the grid -----------------------------------------------------------------------------------

func _build_grid() -> void:
	n = int(HALF * 2.0 / CELL) + 1
	heights.resize(n * n)
	solid.resize(n * n)
	solid.fill(0)
	for z in n:
		for x in n:
			heights[z * n + x] = terrain.height_at(x * CELL - HALF, z * CELL - HALF)
	# The zone ends at its own edge, and the open world keeps the edge wall standing where the ravine and the gorge
	# meet the Mire (realm.gd, KEEP_CLOSED).
	var area := terrain.rect()
	var wall := (scene.get_node(^"EdgeN") as Node3D).position.z
	var shut: Array = preload("res://levels/realm/realm.gd").KEEP_CLOSED["highcrown|sallow_mire"]
	for z in n:
		for x in n:
			var p := _pos(Vector2i(x, z))
			var closed := p.y < wall and shut.any(func(s: Vector2) -> bool: return p.x > s.x and p.x < s.y)
			if closed or not area.has_point(p):
				solid[z * n + x] = 1
	for w: Array in L.WALLS:
		_block_segment(w[0], w[1], float(w[3]) * 0.5 + RADIUS)
	for t: Array in L.TOWERS:
		var c := Vector2(t[0], t[1])
		var r: float = float(t[2]) + RADIUS
		if t[5] == "square":
			_block_box(c - Vector2(r, r), c + Vector2(r, r))
		else:
			_block_circle(c, r)
	# "fillravine": lay the North Ravine's ground back (a straight slope across it from its south rim to
	# its north rim), the way the land was before stage 1. The check must then FAIL: this is how it is
	# shown that the check can fail on the real tree.
	if "fillravine" in OS.get_cmdline_user_args():
		var rv: Array = L.RAVINE
		var z_in := _cell(Vector2(0, float(rv[3]) + float(rv[8]) + 1.0)).y
		var z_out := _cell(Vector2(0, float(rv[1]) - float(rv[7]) - 1.0)).y
		var xe := _cell(Vector2(float(rv[2]) + float(rv[6]) + 1.0, 0)).x
		for x in range(0, xe + 1):
			var h_in := heights[z_in * n + x]
			var h_out := heights[z_out * n + x]
			for z in range(z_out, z_in + 1):
				heights[z * n + x] = lerpf(h_out, h_in, float(z - z_out) / float(z_in - z_out))
		print("  (fillravine: the North Ravine's ground laid back, to show the check can fail)")
	# The gates and the breach are cut out of the walls but are not ways in from outside: close them.
	for g: Array in L.GATES:
		_block_circle(Vector2(g[1], g[2]), float(g[4]) * 0.5 + 1.0)
	for b: Array in L.BREACHES:
		_block_circle(Vector2(b[0], b[1]), float(b[2]) * 0.5 + 1.0)
	# The keep stands in the inner ward, behind the walls.
	_block_box(Vector2(L.KEEP.x - L.KEEP_SIZE.x * 0.5, L.KEEP.y - L.KEEP_SIZE.z * 0.5), Vector2(L.KEEP.x + L.KEEP_SIZE.x * 0.5, L.KEEP.y + L.KEEP_SIZE.z * 0.5))


func _count_solid() -> int:
	var k := 0
	for v in solid:
		k += v
	return k


func _block_box(a: Vector2, b: Vector2) -> void:
	var c0 := _cell(a)
	var c1 := _cell(b)
	for z in range(maxi(c0.y, 0), mini(c1.y, n - 1) + 1):
		for x in range(maxi(c0.x, 0), mini(c1.x, n - 1) + 1):
			solid[z * n + x] = 1


func _block_circle(c: Vector2, r: float) -> void:
	var c0 := _cell(c - Vector2(r, r))
	var c1 := _cell(c + Vector2(r, r))
	for z in range(maxi(c0.y, 0), mini(c1.y, n - 1) + 1):
		for x in range(maxi(c0.x, 0), mini(c1.x, n - 1) + 1):
			if _pos(Vector2i(x, z)).distance_to(c) <= r:
				solid[z * n + x] = 1


func _block_segment(a: Vector2, b: Vector2, half: float) -> void:
	var c0 := _cell(Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(half, half))
	var c1 := _cell(Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(half, half))
	var ab := b - a
	for z in range(maxi(c0.y, 0), mini(c1.y, n - 1) + 1):
		for x in range(maxi(c0.x, 0), mini(c1.x, n - 1) + 1):
			var p := _pos(Vector2i(x, z))
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if p.distance_to(a + ab * t) <= half:
				solid[z * n + x] = 1


# ---- the search ---------------------------------------------------------------------------------

## Breadth first from `from` to `to` over walkable cells. Returns the cells, start first; [] if none.
func _search(from: Vector2, to: Vector2) -> Array:
	var s := _cell(from)
	var g := _cell(to)
	var parent := PackedInt32Array()
	parent.resize(n * n)
	parent.fill(-2)
	var queue := PackedInt32Array()
	queue.append(_idx(s))
	parent[_idx(s)] = -1
	var head := 0
	var goal_i := _idx(g)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	var found := false
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == goal_i:
			found = true
			break
		var cx := cur % n
		var cz := cur / n
		var ch := heights[cur]
		for d: Vector2i in dirs:
			var nx := cx + d.x
			var nz := cz + d.y
			if nx < 0 or nz < 0 or nx >= n or nz >= n:
				continue
			var ni := nz * n + nx
			if parent[ni] != -2 or solid[ni] == 1:
				continue
			var dist := 1.4142 if d.x != 0 and d.y != 0 else 1.0
			if absf(heights[ni] - ch) / (dist * CELL) > MAX_SLOPE:
				continue
			parent[ni] = cur
			queue.append(ni)
	if not found:
		return []
	var out: Array = []
	var i := goal_i
	while i != -1:
		out.append(Vector2i(i % n, i / n))
		i = parent[i]
	out.reverse()
	return out


func _control(what: String, from: Vector2, to: Vector2, want_path: bool) -> bool:
	var got := not _search(from, to).is_empty()
	var good := got == want_path
	print("  control: %s -> %s %s" % [what, "a way" if got else "no way", "(ok)" if good else "(WRONG)"])
	return good


# ---- walking the way found, with a real body ----------------------------------------------------

func _walk_path(path: Array) -> void:
	body = CharacterBody3D.new()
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
	var p0 := _pos(path[0])
	body.global_position = Vector3(p0.x, heights[_idx(path[0])] + 0.1, p0.y)
	body.velocity = Vector3(0, -1.0, 0)
	for i in 10:
		body.move_and_slide()
	var hops := 0
	var walked := 0.0
	var fell := false
	var k := 3
	while k < path.size():
		var wp := _pos(path[k])
		var goal := Vector3(wp.x, heights[_idx(path[k])], wp.y)
		var best := INF
		var since := 0
		var arrived := false
		for f in 400:
			var to := goal - body.global_position
			to.y = 0.0
			if to.length() < 0.6:
				arrived = true
				break
			var dir := to.normalized()
			body.velocity.x = dir.x * SPEED
			body.velocity.z = dir.z * SPEED
			if body.is_on_floor():
				body.velocity.y = minf(body.velocity.y, 0.0)
			else:
				body.velocity.y -= GRAVITY * DT
			body.move_and_slide()
			if body.global_position.y < goal.y - 3.0:
				fell = true
				break
			if to.length() < best - 0.2:
				best = to.length()
				since = 0
			else:
				since += 1
				if since > 40:
					break
		if fell:
			break
		if not arrived:
			hops += 1   # a tree, rock or prop on the way: step round it by hand (3 m)
			body.global_position = goal + Vector3.UP * 0.1
			body.velocity = Vector3(0, -1.0, 0)
			for i in 4:
				body.move_and_slide()
		walked += 3.0
		k += 3
	var end := body.global_position
	print("  walked it with a real body: %.0f of %.0f m, %d hops over trees/rocks, %s, ended at (%.0f, %.1f, %.0f)" % [
		walked, (path.size() - 1) * CELL, hops, "FELL (with fillravine this is expected: the physics ground still has the real ravine)" if fell else "never fell", end.x, end.y, end.z])
