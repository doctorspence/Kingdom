extends Node
## Highcrown fortress walk check (HIGHCROWN_FORTRESS_PLAN.md). Loads the fortress scene with
## no networking and no enemies, takes the locked doors out (fog gates, shortcut gates, the
## secret wall: this check is about the building, not the locks), then:
##  1. floors: rays down on a grid over every hall, room, tunnel, stair, wall walk, ledge and
##     the drawbridge. A hole, a floor at the wrong height, or no head room in a tunnel or on
##     a stair is a problem;
##  2. routes: a person-sized body (capsule r 0.4, 1.8 m tall, the player's 45 degree floor
##     angle and snap) walks every route of the plan; falling, getting stuck or arriving at
##     the wrong level is a problem;
##  3. flood: from the inside of every interior, tunnel, stair, ledge and wall walk the body
##     tries every step it can take (half a meter at a time) over the castle's floors. A step
##     that drops it more than 2.5 m (an open edge, a hole) is a problem, and one that drops
##     it into the void under the ground is a missing wall.
## Problems close together are counted once. Every problem prints a picture view for
## tests/visual_new_zone.gd. Prints PASS or FAIL.
##   Godot_console --headless --path . --script res://tests/run.gd -- fortress_walk_check [noflood]

const L := preload("res://levels/highcrown/highcrown_layout.gd")
var RADIUS := 0.4   # "r035" on the command line: the player's own 0.35
const HEIGHT := 1.8
const SPEED := 5.0
const GRAVITY := 22.0
const DT := 1.0 / 60.0
const CELL := 0.5
const MAX_CELLS := 160000

var scene: Node
var terrain: ZoneTerrain
var castle: Node3D
var space: PhysicsDirectSpaceState3D
var body: CharacterBody3D
var problems: Array = []   # {kind, at: Vector3, what}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("fortress_walk_check")
	var args := OS.get_cmdline_user_args()
	if "r035" in args:
		RADIUS = 0.35
	Net.world_scene = "res://levels/highcrown/highcrown.tscn"
	scene = load("res://levels/highcrown/highcrown.tscn").instantiate()
	scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	for i in 10:
		await get_tree().physics_frame
	terrain = scene.get_node(^"Terrain")
	castle = scene.get_node(^"Castle")
	_open_border()
	var opened: Array = []
	for n in scene.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.get_file() in ["fog_gate.gd", "shortcut_gate.gd", "secret_wall.gd"]:
			opened.append(String(n.name))
			n.queue_free()
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position = Vector3(0, 400, 0)
	print("  doors taken out for the check: ", ", ".join(opened))
	for i in 5:
		await get_tree().physics_frame
	space = castle.get_world_3d().direct_space_state
	_make_body()
	# "line:x0,z0,x1,z1,y": print what is under a line (for finding a bad spot), then stop.
	for a in args:
		if String(a).begins_with("line:"):
			var v := String(a).substr(5).split(",")
			var p0 := Vector2(float(v[0]), float(v[1]))
			var p1 := Vector2(float(v[2]), float(v[3]))
			for k in 21:
				var p := p0.lerp(p1, k / 20.0)
				var hits := _hits_down(p.x, p.y, float(v[4]) + 3.0, float(v[4]) - 6.0)
				var ys := []
				for h: Array in hits:
					ys.append("%.2f %s n%s" % [h[0], (h[1] as Node).name, (h[2] as Vector3).snapped(Vector3.ONE * 0.01)])
				print("  %s: ground %.2f %s" % [p.snapped(Vector2.ONE * 0.01), _ground(p.x, p.y), ys])
			get_tree().quit(0)
			return
	var t0 := Time.get_ticks_msec()
	var n := _floors()
	print("  floors: %d spots probed (%.1f s)" % [n, (Time.get_ticks_msec() - t0) / 1000.0])
	t0 = Time.get_ticks_msec()
	var walked := _routes()
	print("  routes: %d walked (%.1f s)" % [walked, (Time.get_ticks_msec() - t0) / 1000.0])
	if not "noflood" in args:
		t0 = Time.get_ticks_msec()
		var cells := _flood()
		print("  flood: %d places stood on (%.1f s)" % [cells, (Time.get_ticks_msec() - t0) / 1000.0])
	_report()


# ---- helpers -------------------------------------------------------------------------------

## In the open world the north edge wall is open where the Sallow Mire meets the castle (levels/realm/realm.gd), and the Reliquary's back stair
## turns just beyond it. Highcrown on its own keeps the whole wall, so open the same stretch here (realm_check walks the stair in the open world).
func _open_border() -> void:
	var closed: Array = load("res://levels/realm/realm.gd").KEEP_CLOSED["highcrown|sallow_mire"]
	var wall := scene.get_node(^"EdgeN") as StaticBody3D
	var box := (wall.get_node(^"Shape") as CollisionShape3D).shape as BoxShape3D
	var half := box.size.x * 0.5
	for c: Vector2 in closed:
		var x0 := maxf(c.x, wall.position.x - half)
		var x1 := minf(c.y, wall.position.x + half)
		if x1 <= x0:
			continue
		var piece := StaticBody3D.new()
		piece.name = "EdgeNKeep%d" % int(x0)
		piece.position = Vector3((x0 + x1) * 0.5, wall.position.y, wall.position.z)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(x1 - x0, box.size.y, box.size.z)
		cs.shape = b
		piece.add_child(cs)
		scene.add_child(piece)
	scene.remove_child(wall)
	wall.free()


func _make_body() -> void:
	body = CharacterBody3D.new()
	body.name = "WalkCheckBody"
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
	scene.add_child(body)


func _problem(kind: String, at: Vector3, what: String) -> void:
	problems.append({"kind": kind, "at": at, "what": what})


func _ground(x: float, z: float) -> float:
	return terrain.height_at(x, z)


## A waypoint: y = NAN means "on the ground there".
func _at(p: Vector3) -> Vector3:
	return Vector3(p.x, _ground(p.x, p.z), p.z) if is_nan(p.y) else p


func _is_terrain(o: Object) -> bool:
	return o is Node and terrain.is_ancestor_of(o as Node)


## Every surface the ray from `top` straight down to `bottom` meets: [[y, collider], ...] top first.
func _hits_down(x: float, z: float, top: float, bottom: float) -> Array:
	var out: Array = []
	var from := top
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, bottom, z), 5)
		var r := space.intersect_ray(q)
		if r.is_empty():
			break
		out.append([r.position.y, r.collider, r.normal])
		from = r.position.y - 0.03
		if from <= bottom:
			break
	return out


func _ray_up(p: Vector3, length: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * length, 5)
	return not space.intersect_ray(q).is_empty()


func _step(dir: Vector3) -> void:
	body.velocity.x = dir.x * SPEED
	body.velocity.z = dir.z * SPEED
	if body.is_on_floor():
		body.velocity.y = minf(body.velocity.y, 0.0)
	else:
		body.velocity.y -= GRAVITY * DT
	body.move_and_slide()


func _place(p: Vector3) -> void:
	body.global_position = p + Vector3.UP * 0.05
	body.velocity = Vector3(0, -1.0, 0)
	body.move_and_slide()


func _gate(name_: String) -> Vector2:
	for g: Array in L.GATES:
		if g[0] == name_:
			return Vector2(g[1], g[2])
	return Vector2.ZERO


func _hall(name_: String) -> Array:
	for h: Array in L.HALLS:
		if h[0] == name_:
			return h
	return []


func _room(name_: String) -> Array:
	for r: Array in L.ROOMS:
		if r[0] == name_:
			return r
	return []


func _tunnel(name_: String) -> Array:
	for t: Array in L.TUNNELS:
		if t[0] == name_:
			return t[1]
	return []


## The floor height inside a hall (CastleWorks lays a slab on the ground at its center).
func _hall_floor(h: Array) -> float:
	return _ground(h[1], h[2])


## Where a door of a hall or room is: [outside point, inside point] (xz; the caller sets y).
func _door(h: Array, side: String, offset: float, out := 2.5, inside := 2.5) -> Array:
	var c := Vector2(h[1], h[2])
	var w: float = h[4] if h.size() > 8 else h[4]
	var d: float = h[5]
	match side:
		"n": return [Vector2(c.x + offset, c.y - d * 0.5 - out), Vector2(c.x + offset, c.y - d * 0.5 + inside)]
		"s": return [Vector2(c.x + offset, c.y + d * 0.5 + out), Vector2(c.x + offset, c.y + d * 0.5 - inside)]
		"e": return [Vector2(c.x + w * 0.5 + out, c.y + offset), Vector2(c.x + w * 0.5 - inside, c.y + offset)]
		_: return [Vector2(c.x - w * 0.5 - out, c.y + offset), Vector2(c.x - w * 0.5 + inside, c.y + offset)]


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## The wall walk beside a stair's top: the closest point on a wall run at about that height.
func _walk_beside(top: Vector3, width: float) -> Variant:
	var best: Variant = null
	var best_d := INF
	for w: Array in L.WALLS:
		if absf(float(w[2]) - top.y) > 1.0:
			continue
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var p := Vector2(top.x, top.z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var foot := a.lerp(b, t)
		var d := foot.distance_to(p)
		if d < float(w[3]) * 0.5 + width * 0.5 + 0.8 and d < best_d:
			best_d = d
			best = Vector3(foot.x, w[2], foot.y)
	return best


# ---- 1. floors ------------------------------------------------------------------------------

func _probe(x: float, z: float, y: float, tol: float, what: String, headroom := false) -> void:
	var hits := _hits_down(x, z, y + 1.6, y - 4.0)
	var ok := false
	var above := false
	var lower := NAN
	for h: Array in hits:
		var hy: float = h[0]
		if absf(hy - y) <= tol:
			ok = true
			if headroom and _ray_up(Vector3(x, hy + 0.05, z), HEIGHT):
				_problem("low head room", Vector3(x, hy, z), "%s: less than %.1f m of head room" % [what, HEIGHT])
			break
		if hy > y + tol:
			above = true
		elif is_nan(lower):
			lower = hy
	if ok:
		return
	if not is_nan(lower):
		_problem("floor too low", Vector3(x, y, z), "%s: the floor is %.1f m lower than it should be" % [what, y - lower])
	elif not above:
		_problem("hole", Vector3(x, y, z), "%s: no floor (a hole)" % what)
	# Only things above the floor (a table, a bunk): fine.


func _floors() -> int:
	var n := 0
	for h: Array in L.HALLS:
		var extras: Array = h[8]
		if extras.has("open"):
			continue
		var fy := _hall_floor(h)
		var w: float = h[4]
		var d: float = h[5]
		for x in range(int(-(w * 0.5 - 0.8)), int(w * 0.5 - 0.8) + 1):
			for z in range(int(-(d * 0.5 - 0.8)), int(d * 0.5 - 0.8) + 1):
				if _over_stairwell(h[1] + x, h[2] + z, fy):
					continue  # the floor is open there: a stair goes down
				_probe(h[1] + x, h[2] + z, fy, 0.35, "%s floor" % h[0])
				n += 1
		if extras.has("upper"):
			for x in range(int(-(w * 0.5 - 1.5)), int(w * 0.5 - 1.5) + 1):
				for z in range(int(-(d * 0.5 - 1.2)), -1):
					_probe(h[1] + x, h[2] + z, fy + 6.0, 0.35, "%s upper floor" % h[0])
					n += 1
	for r: Array in L.ROOMS:
		var w: float = r[4]
		var d: float = r[5]
		for x in range(int(-(w * 0.5 - 0.6)), int(w * 0.5 - 0.6) + 1):
			for z in range(int(-(d * 0.5 - 0.6)), int(d * 0.5 - 0.6) + 1):
				_probe(r[1] + x, r[2] + z, r[3], 0.3, "%s floor" % r[0])
				n += 1
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		var hw: float = t[2] * 0.5
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var flat := Vector2(b.x - a.x, b.z - a.z)
			var len_ := flat.length()
			if len_ < 0.01:
				continue
			var dir := flat / len_
			var side := Vector2(-dir.y, dir.x)
			var s0 := hw if i > 0 else 0.0
			var s1 := len_ - (hw if i < pts.size() - 2 else 0.0)
			var k := 0.0
			while k <= len_:
				var y := a.y
				if k >= s1:
					y = b.y
				elif k > s0:
					y = lerpf(a.y, b.y, (k - s0) / maxf(s1 - s0, 0.01))
				var tol := 0.35 if absf(b.y - a.y) < 0.05 else 0.55
				for o: float in [-(hw - 0.45), 0.0, hw - 0.45]:
					var p := Vector2(a.x, a.z) + dir * k + side * o
					_probe(p.x, p.y, y, tol, "tunnel %s" % t[0], true)
					n += 1
				k += 0.5
	for s: Array in L.STAIRS:
		n += _probe_stair(s[0], s[1], s[2], "stair %s -> %s" % [Vector3(s[0]).snapped(Vector3.ONE), Vector3(s[1]).snapped(Vector3.ONE)], _landing(s))
	for w: Array in L.WALLS:
		n += _probe_wall(w)
	for l: Array in L.LEDGES:
		for i in l.size() - 1:
			var a: Vector3 = l[i]
			var b: Vector3 = l[i + 1]
			var len_ := Vector2(b.x - a.x, b.z - a.z).length()
			var k := 0.0
			while k <= len_:
				var p := a.lerp(b, k / len_)
				_probe(p.x, p.z, p.y, 0.3, "cliff ledge")
				n += 1
				k += 0.5
	var db0: Vector3 = L.DRAWBRIDGE[0]
	var db1: Vector3 = L.DRAWBRIDGE[1]
	var dw: float = L.DRAWBRIDGE[2]
	var z := minf(db0.z, db1.z)
	while z <= maxf(db0.z, db1.z):
		for x: float in [-(dw * 0.5 - 0.5), 0.0, dw * 0.5 - 0.5]:
			_probe(x, z, db0.y, 0.3, "drawbridge")
			n += 1
		z += 0.5
	return n


func _probe_stair(a: Vector3, b: Vector3, width: float, what: String, landing := 0.0) -> int:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var run := flat.length()
	var dir := flat / run
	var side := Vector2(-dir.y, dir.x)
	var n := 0
	var k := 0.3
	while k <= run - 0.3:
		# The walking line runs along the step noses (one tread ahead), then the top landing.
		var flight := run - landing
		var tread := flight / maxf(int(absf(b.y - a.y) / 0.28), 2)
		var y := lerpf(a.y, b.y, clampf((k + tread) / flight, 0.0, 1.0))
		for o: float in [-(width * 0.5 - 0.4), 0.0, width * 0.5 - 0.4]:
			var p := Vector2(a.x, a.z) + dir * k + side * o
			_probe(p.x, p.y, y, 0.5, what, true)
			n += 1
		k += 0.5
	return n


## A stair you step off sideways at the top (onto a wall walk or a roof) has a 1.8 m landing.
func _landing(s: Array) -> float:
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var o: Dictionary = s[3] if s.size() > 3 else {}
	if o.has("exit"):
		var ex: Vector3 = o.exit
		var d := Vector2(b.x - a.x, b.z - a.z).normalized()
		return 1.8 if absf((Vector2(ex.x, ex.z) - Vector2(b.x, b.z)).cross(d)) > float(s[2]) * 0.5 else 0.0
	var off: Variant = _walk_beside(b, s[2])
	if off != null and Vector2(Vector3(off).x - b.x, Vector3(off).z - b.z).length() > 0.6:
		return 1.8
	return 0.0


func _probe_wall(w: Array) -> int:
	var a: Vector2 = w[0]
	var b: Vector2 = w[1]
	var top: float = w[2]
	var thick: float = w[3]
	var dir := (b - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	var total := a.distance_to(b)
	var skip: Array = []
	for g: Array in L.GATES:
		if g[5] == "great":
			var t := (Vector2(g[1], g[2]) - a).dot(dir)
			if absf((Vector2(g[1], g[2]) - a).cross(dir)) < 1.0:
				skip.append(Vector2(t - g[4] * 0.5 - 7.2, t + g[4] * 0.5 + 7.2))
	for br: Array in L.BREACHES:
		var t := (Vector2(br[0], br[1]) - a).dot(dir)
		if absf((Vector2(br[0], br[1]) - a).cross(dir)) < 1.0:
			skip.append(Vector2(t - br[2] * 0.5 - 0.6, t + br[2] * 0.5 + 0.6))
	skip.append_array(_other_cuts(a, dir, top, 0.5, total))
	var n := 0
	var k := 0.5
	while k < total - 0.5:
		var skipped := false
		for s: Vector2 in skip:
			if k > s.x and k < s.y:
				skipped = true
		if not skipped:
			var offs: Array = [0.0]
			if thick * 0.5 - 0.9 > 0.2:
				offs = [-(thick * 0.5 - 0.9), 0.0, thick * 0.5 - 0.9]
			for o: float in offs:
				var p := a + dir * k + side * o
				_probe(p.x, p.y, top, 0.3, "wall walk at %d m" % int(top))
				n += 1
		k += 1.0
	return n


# ---- 2. routes ------------------------------------------------------------------------------

func _walk(name_: String, pts: Array) -> void:
	var start := _at(pts[0])
	_place(start)
	for i in 10:
		_step(Vector3.ZERO)
	for i in range(1, pts.size()):
		var goal := _at(pts[i])
		var prev := _at(pts[i - 1])
		var seg := Vector2(goal.x - prev.x, goal.z - prev.z).length()
		var limit := int((seg / SPEED * 2.0 + 4.0) * 60.0)  # slopes slow the body down
		var best := INF
		var since := 0
		var fail := ""
		var f := 0
		while f < limit:
			var to := goal - body.global_position
			to.y = 0.0
			if to.length() < 0.45:
				break
			_step(to.normalized())
			var k := clampf(1.0 - to.length() / maxf(seg, 0.01), 0.0, 1.0)
			var ey := lerpf(prev.y, goal.y, k)
			if body.global_position.y < ey - 2.5:
				fail = "fell"
				break
			if to.length() < best - 0.25:
				best = to.length()
				since = 0
			else:
				since += 1
			if since > 90:
				fail = "stuck"
				break
			f += 1
		if fail == "" and f >= limit:
			fail = "stuck"
		var at := body.global_position
		if fail == "fell":
			_problem("fell", at, "%s: fell %.1f m between %s and %s" % [name_, _at(pts[i - 1]).y - at.y, _pt(prev), _pt(goal)])
		elif fail == "stuck":
			_problem("stuck", at, "%s: stuck on the way from %s to %s%s" % [name_, _pt(prev), _pt(goal), _what_blocks()])
		elif absf(at.y - goal.y) > 1.2:
			_problem("wrong level", at, "%s: arrived at %s %.1f m %s the floor there" % [name_, _pt(goal), absf(at.y - goal.y), "above" if at.y > goal.y else "below"])
			fail = "level"
		if fail != "":
			# Carry on from the next point, so later problems on the route show too.
			_place(goal)
			for j in 10:
				_step(Vector3.ZERO)


## What the body last ran into (for the report): where, which way it faces, what it is.
func _what_blocks() -> String:
	var s := ""
	for i in body.get_slide_collision_count():
		var c := body.get_slide_collision(i)
		if c.get_normal().y > 0.7:
			continue
		var shape_info := ""
		var col := c.get_collider() as CollisionObject3D
		if col:
			var owner_id := col.shape_find_owner(c.get_collider_shape_index())
			var sh := col.shape_owner_get_owner(owner_id) as CollisionShape3D
			if sh and sh.shape is BoxShape3D:
				shape_info = " box %s at %s" % [(sh.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.1), sh.global_position.snapped(Vector3.ONE * 0.1)]
			elif sh:
				shape_info = " %s at %s" % [sh.shape.get_class(), sh.global_position.snapped(Vector3.ONE * 0.1)]
			shape_info = " [%s%s]" % [col.name, shape_info]
		s = " (blocked at %s, facing %s%s)" % [c.get_position().snapped(Vector3.ONE * 0.1), c.get_normal().snapped(Vector3.ONE * 0.1), shape_info]
	return s


func _pt(p: Vector3) -> String:
	return "(%.0f, %.0f, %.0f)" % [p.x, p.y, p.z]


const BAILEY_Y_ := 12.0


## The first layout stair from `low` up to `high`.
func _find_stair(low: float, high: float) -> Array:
	for s: Array in L.STAIRS:
		if absf(Vector3(s[0]).y - low) < 0.3 and absf(Vector3(s[1]).y - high) < 0.3:
			return s
	return []


## A stair standing on a wall's top (it climbs along the wall itself).
func _find_stair_on_wall(low: float, high: float) -> Array:
	for s: Array in L.STAIRS:
		if absf(Vector3(s[0]).y - low) < 0.3 and absf(Vector3(s[1]).y - high) < 0.3 and _on_wall_line(s[0]) >= 0:
			return s
	return []


## The index of the wall whose center line `p` is on, at its walk height, or -1.
func _on_wall_line(p: Vector3) -> int:
	for i in L.WALLS.size():
		var w: Array = L.WALLS[i]
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var d := (b - a).normalized()
		var q := Vector2(p.x, p.z)
		var t := (q - a).dot(d)
		if absf(float(w[2]) - p.y) < 0.6 and absf((q - a).cross(d)) < 0.5 and t > -1.0 and t < a.distance_to(b) + 1.0:
			return i
	return -1


## Does a stair's bottom stand on the ground (not a roof, a wall, a tower)?
func _on_ground(p: Vector3) -> bool:
	return absf(_ground(p.x, p.z) - p.y) < 0.4


## Up a stair to its top (and onto the wall walk beside it, or to its exit), and back down.
func _stair_route(a: Vector3, b: Vector3, width: float, name_: String, bottom_y := NAN, exit: Variant = null) -> void:
	var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var foot := a - dir * 2.5
	foot.y = bottom_y
	var low := Vector3(a.x, a.y if not is_nan(bottom_y) else NAN, a.z) + dir * 0.3
	var high := b - dir * 0.8
	var off: Variant = exit if exit != null else _walk_beside(b, width)
	var pts: Array = [foot, low, high]
	if off != null and Vector2(Vector3(off).x - b.x, Vector3(off).z - b.z).length() > 0.6:
		pts.append(off)
		pts.append(high)
	else:
		pts.append(b + dir * 1.5)
	pts.append(low)
	pts.append(foot)
	_walk(name_, pts)


func _routes() -> int:
	var n := 0
	var db0: Vector3 = L.DRAWBRIDGE[0]
	var db1: Vector3 = L.DRAWBRIDGE[1]
	var great := _gate("GreatGate")
	var yard := _gate("YardGate")
	var rule := _gate("RuleGate")
	var ramp0: Array = L.RAMPS[0]
	var ramp1: Array = L.RAMPS[1]
	_walk("King's Way -> Great Gate -> Gate Yard -> ramp -> bailey", [
		Vector3(db0.x, NAN, db0.z + 8.0), Vector3(db0.x, NAN, db0.z + 1.0), db0 + Vector3(0, 0, -1.0), db1,
		Vector3(great.x, NAN, great.y - 9.0), Vector3(yard.x, NAN, (great.y + yard.y) * 0.5), Vector3(yard.x, NAN, yard.y + 2.0),
		Vector3(yard.x, NAN, yard.y - 3.0), Vector3(0, NAN, float(ramp0[1]) - 3.0), Vector3(0, NAN, float(ramp0[1]) - 14.0)])
	n += 1
	var gh := _hall("GreatHall")
	var ghf := _hall_floor(gh)
	var route: Array = [Vector3(rule.x, NAN, rule.y + 14.0), Vector3(rule.x, NAN, rule.y + 3.0), Vector3(rule.x, NAN, rule.y - 3.0),
		Vector3(0, NAN, float(ramp1[1]) - 2.0)]
	var doors: Array = gh[7]
	for dr: Array in doors:
		if dr[0] == "s":
			var d := _door(gh, "s", dr[1])
			route.append_array([_v(d[0], NAN), _v(d[1], ghf), Vector3(gh[1] + dr[1], ghf, gh[2])])
	for dr: Array in doors:
		if dr[0] == "n":
			var d := _door(gh, "n", dr[1])
			route.append_array([_v(d[1], ghf), _v(d[0], NAN)])
	_walk("bailey -> Rule Gate -> inner castle -> Great Hall -> back door", route)
	n += 1
	# Every stair.
	for s: Array in L.STAIRS:
		var o: Dictionary = s[3] if s.size() > 3 else {}
		var bottom_y := NAN
		if not _on_ground(s[0]):
			bottom_y = Vector3(s[0]).y
		_stair_route(s[0], s[1], s[2], "stair %s up to %d m" % [_pt(s[0]), int(Vector3(s[1]).y)], bottom_y, o.get("exit", null))
		n += 1
	# The rooftop route: up the barracks' side, over the roof, the scaffold to the west walk,
	# along it and up the wall top to the Rule Wall walk. And the plank bridges.
	var roof := _find_stair(BAILEY_Y_, 20.4)
	var scaffold := _find_stair(20.4, 34.0)
	var walltop := _find_stair_on_wall(34.0, 44.0)
	if not roof.is_empty() and not scaffold.is_empty() and not walltop.is_empty():
		var ra: Vector3 = roof[0]
		var rd := (Vector3(roof[1]) - ra) * Vector3(1, 0, 1)
		rd = rd.normalized()
		var sa: Vector3 = scaffold[0]
		var sb: Vector3 = scaffold[1]
		var sd := ((sb - sa) * Vector3(1, 0, 1)).normalized()
		var wa: Vector3 = walltop[0]
		var wb: Vector3 = walltop[1]
		var wd := ((wb - wa) * Vector3(1, 0, 1)).normalized()
		var ex: Vector3 = (roof[3] as Dictionary).get("exit", roof[1])
		var beside: Variant = _walk_beside(sb, scaffold[2])
		_walk("rooftop route: barracks stair -> roof -> scaffold -> west walk -> Rule Wall walk", [
			Vector3(ra.x, NAN, ra.z) - rd * 2.5, ra + rd * 0.3, Vector3(roof[1]) - rd * 0.8, ex,
			sa - sd * 1.5, sa + sd * 0.3, sb - sd * 0.8, beside if beside != null else sb,
			wa - wd * 2.0, wa + wd * 0.3, wb - wd * 0.6, wb + wd * 2.0])
	else:
		_problem("stuck", Vector3.ZERO, "the rooftop route's stairs are missing from the layout")
	n += 1
	var bridges: Variant = L.BRIDGES
	if bridges is Array:
		for b: Array in bridges:
			var ba: Vector3 = b[0]
			var bb: Vector3 = b[1]
			var bd := (bb - ba).normalized()
			_walk("plank bridge %s -> %s" % [_pt(ba), _pt(bb)], [ba - bd * 2.0, bb + bd * 2.0, ba - bd * 2.0])
			n += 1
	for h: Array in L.HALLS:
		if (h[8] as Array).has("upper"):
			var fy := _hall_floor(h)
			var a := Vector3(h[1] - h[4] * 0.5 + 2.0, fy, h[2] + 10.0)
			var b := Vector3(h[1] - h[4] * 0.5 + 2.0, fy + 6.0, h[2] - 0.4)
			_stair_route(a, b, 2.4, "%s stair to the upper floor" % h[0], fy)
			n += 1
	# Bailey -> Rule Wall walk -> down into the inner castle.
	var up: Array = _find_stair(L.BAILEY_Y, 44.0)
	var down: Array = _find_stair(L.INNER_Y, 44.0)
	var ua: Vector3 = up[0]
	var ub: Vector3 = up[1]
	var da: Vector3 = down[0]
	var dbt: Vector3 = down[1]
	var ud := Vector3(ub.x - ua.x, 0, ub.z - ua.z).normalized()
	var dd := Vector3(dbt.x - da.x, 0, dbt.z - da.z).normalized()
	var w1: Variant = _walk_beside(ub, up[2])
	var w2: Variant = _walk_beside(dbt, down[2])
	if w1 != null and w2 != null:
		_walk("bailey -> Rule Wall walk -> inner castle", [Vector3(ua.x, NAN, ua.z) - ud * 2.5, ua + ud * 0.3, ub - ud * 0.8, w1, w2,
			dbt - dd * 0.8, da + dd * 0.3, Vector3(da.x, NAN, da.z) - dd * 2.5])
	else:
		_problem("stuck", ub, "the Rule Wall stairs don't reach a wall walk")
	n += 1
	# The chapel's crypt stair down to the depths, every corridor and room, the Reliquary, its back stair.
	var ch := _hall("Chapel")
	var chf := _hall_floor(ch)
	var cs := _tunnel("CryptStair")
	var route2: Array = []
	for dr: Array in ch[7]:
		var d := _door(ch, dr[0], dr[1])
		route2.append_array([_v(d[0], NAN), _v(d[1], chf), Vector3(ch[1], chf, d[1].y)])
		break
	var cs0: Vector3 = cs[0]
	var cs1: Vector3 = cs[1]
	route2.append(cs0 - (cs1 - cs0).normalized() * 1.5)
	route2.append_array(cs)
	var crypt := _room("CryptHall")
	route2.append(Vector3(crypt[1], crypt[3], crypt[2]))
	var dw := _tunnel("DepthsWest")
	route2.append_array(dw)
	var vault := _room("Vault")
	route2.append(Vector3(vault[1], vault[3], vault[2]))
	route2.append_array(_tunnel("DepthsMid"))
	var ex := _room("ExperimentHall")
	var dm: Array = _tunnel("DepthsMid")
	var dm_end: Vector3 = dm[dm.size() - 1]
	route2.append(Vector3(dm_end.x + 3.0, ex[3], dm_end.z))
	var dsouth := _tunnel("DepthsSouth")
	var ds0: Vector3 = dsouth[0]
	route2.append(Vector3(ds0.x, ex[3], ds0.z + 3.0))
	route2.append_array(dsouth)
	var rel := _room("Reliquary")
	route2.append(Vector3(rel[1], rel[3], rel[2]))
	var rs := _tunnel("ReliquaryStair")
	route2.append_array(rs)
	var rs_end: Vector3 = rs[rs.size() - 1]
	var rs_prev: Vector3 = rs[rs.size() - 2]
	route2.append(Vector3(rs_end.x, NAN, rs_end.z) + (rs_end - rs_prev).normalized() * 3.0)
	_walk("chapel -> crypt stair -> depths -> Reliquary -> back stair", route2)
	n += 1
	# The culverts: from the gorge mouth through the flooded chamber to the stables shaft.
	var ca := _tunnel("CulvertsA")
	var ca0: Vector3 = ca[0]
	var ca1: Vector3 = ca[1]
	var route3: Array = [Vector3(ca0.x, NAN, ca0.z) + (ca0 - ca1).normalized() * Vector3(1, 0, 1) * 3.0]
	route3.append_array(ca)
	var cc := _room("CulvertChamber")
	route3.append(Vector3(cc[1], cc[3], cc[2]))
	route3.append_array(_tunnel("CulvertsB"))
	var shaft := _room("StablesShaft")
	route3.append(Vector3(shaft[1], shaft[3], shaft[2]))
	_walk("gorge mouth -> culverts -> chamber -> stables shaft", route3)
	n += 1
	_check_ladder(shaft)
	# The cliff ledges to the breach.
	for l: Array in L.LEDGES:
		var last_pt: Vector3 = l[l.size() - 1]
		if Vector2(last_pt.x - float(L.BREACHES[0][0]), last_pt.z - float(L.BREACHES[0][1])).length() > 20.0:
			continue  # a ledge that does not end at the breach (the Scarp Ledges): walked by highcrown_routes
		var l0: Vector3 = l[0]
		var route4: Array = [Vector3(l0.x, NAN, l0.z + 4.0)]
		route4.append_array(l)
		var br: Array = L.BREACHES[0]
		route4.append(Vector3(float(br[0]) - 8.0, NAN, br[1]))
		_walk("cliff ledges -> breach -> bailey", route4)
		n += 1
	# The hidden passage from the noble wing down to the bailey door.
	var nw := _hall("NobleWing")
	var nwf := _hall_floor(nw)
	var hp := _tunnel("HiddenPassage")
	var route5: Array = []
	for dr: Array in nw[7]:
		if dr[0] == "w":
			var d := _door(nw, "w", dr[1])
			route5.append_array([_v(d[0], NAN), _v(d[1], nwf)])
	var hp0: Vector3 = hp[0]
	route5.append(Vector3(hp0.x, nwf, hp0.z - 2.0))
	route5.append_array(hp)
	var hp_end: Vector3 = hp[hp.size() - 1]
	route5.append(Vector3(hp_end.x, NAN, hp_end.z + 4.0))
	_walk("noble wing -> hidden passage -> bailey", route5)
	n += 1
	# Along every wall walk, end to end (the gatehouse and breaches cut some in two).
	for w: Array in L.WALLS:
		n += _walk_wall(w)
	return n


func _walk_wall(w: Array) -> int:
	var a: Vector2 = w[0]
	var b: Vector2 = w[1]
	var top: float = w[2]
	var dir := (b - a).normalized()
	var total := a.distance_to(b)
	var cuts: Array = []
	for g: Array in L.GATES:
		var p := Vector2(g[1], g[2])
		if g[5] == "great" and absf((p - a).cross(dir)) < 1.0:
			var t := (p - a).dot(dir)
			cuts.append(Vector2(t - g[4] * 0.5 - 7.5, t + g[4] * 0.5 + 7.5))
	for br: Array in L.BREACHES:
		var p := Vector2(br[0], br[1])
		if absf((p - a).cross(dir)) < 1.0:
			var t := (p - a).dot(dir)
			cuts.append(Vector2(t - br[2] * 0.5 - 1.5, t + br[2] * 0.5 + 1.5))
	cuts.append_array(_other_cuts(a, dir, top, 1.5, total))
	var spans := [Vector2(1.5, total - 1.5)]
	for c: Vector2 in cuts:
		var next := []
		for s: Vector2 in spans:
			if c.y <= s.x or c.x >= s.y:
				next.append(s)
				continue
			if c.x > s.x:
				next.append(Vector2(s.x, c.x))
			if c.y < s.y:
				next.append(Vector2(c.y, s.y))
		spans = next
	var n := 0
	for s: Vector2 in spans:
		if s.y - s.x < 3.0:
			continue
		var p0 := a + dir * s.x
		var p1 := a + dir * s.y
		# Round any turret standing on a tower along the way.
		var pts: Array = [_v(p0, top)]
		var side := Vector2(-dir.y, dir.x)
		var turrets: Array = []
		for tw: Array in L.TOWERS:
			var tp := Vector2(tw[0], tw[1])
			var t := (tp - a).dot(dir)
			if float(tw[4]) > float(tw[3]) and absf(float(tw[3]) - top) < 0.6 and absf((tp - a).cross(dir)) < 1.0 and t > s.x + 1.0 and t < s.y - 1.0:
				turrets.append([t, float(tw[2]) * 0.45 + 1.0, tw[5] == "round", float(tw[2])])
		turrets.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		for tr: Array in turrets:
			var t: float = tr[0]
			var off: float = minf(tr[1] + 0.5, tr[3] - 1.2)
			pts.append(_v(a + dir * maxf(t - tr[3] - 0.8, s.x), top))
			pts.append(_v(a + dir * (t - tr[3] + 1.0), top))
			for k: float in [-tr[1] - 0.6, 0.0, tr[1] + 0.6]:
				var q := a + dir * (t + k) + side * (off if k == 0.0 else off * 0.7)
				pts.append(_v(q, top))
			pts.append(_v(a + dir * (t + tr[3] - 1.0), top))
			pts.append(_v(a + dir * minf(t + tr[3] + 0.8, s.y), top))
		pts.append(_v(p1, top))
		_walk("wall walk at %d m from %s to %s" % [int(top), _pt(_v(p0, top)), _pt(_v(p1, top))], pts)
		n += 1
	return n


## Is (x, z) over a stairwell going down from a floor at `y` (a tunnel open to the sky)?
func _over_stairwell(x: float, z: float, y: float) -> bool:
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		var hw: float = t[2] * 0.5 + 1.3
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			var k := clampf((Vector2(x, z) - a2).dot(b2 - a2) / maxf((b2 - a2).length_squared(), 0.01), 0.0, 1.0)
			if (a2 + (b2 - a2) * k).distance_to(Vector2(x, z)) < hw and lerpf(a.y, b.y, k) < y - 0.3:
				return true
	return false


## Parts of a wall walk that are not the walk: towers of another height on it, and stairs
## climbing its top (they are walked as stairs).
func _other_cuts(a: Vector2, dir: Vector2, top: float, margin: float, total: float) -> Array:
	var cuts: Array = []
	for tw: Array in L.TOWERS:
		var p := Vector2(tw[0], tw[1])
		if absf(float(tw[3]) - top) > 0.6 and absf((p - a).cross(dir)) < 1.0:
			var t := (p - a).dot(dir)
			cuts.append(Vector2(t - tw[2] - margin, t + tw[2] + margin))
		elif float(tw[4]) > float(tw[3]) and absf((p - a).cross(dir)) < 1.0:
			# A turret on a tower at the run's end: the walk ends in front of it.
			var t := (p - a).dot(dir)
			if t < 1.0 or t > total - 1.0:
				cuts.append(Vector2(t - float(tw[2]) * 0.45 - 1.2, t + float(tw[2]) * 0.45 + 1.2))
	for s: Array in L.STAIRS:
		var sa: Vector3 = s[0]
		var sb: Vector3 = s[1]
		for e: Vector3 in [sa, sb]:
			if absf(e.y - top) < 0.6 and absf((Vector2(e.x, e.z) - a).cross(dir)) < 0.5:
				var t0 := (Vector2(sa.x, sa.z) - a).dot(dir)
				var t1 := (Vector2(sb.x, sb.z) - a).dot(dir)
				cuts.append(Vector2(minf(t0, t1) - margin, maxf(t0, t1) + margin))
				break
	return cuts


func _check_ladder(shaft: Array) -> void:
	for n in castle.find_children("*", "Ladder", true, false):
		var lad := n as Ladder
		var top := lad.top_exit_point()
		var g := _ground(top.x, top.z)
		var hits := _hits_down(top.x, top.z, top.y + 1.0, top.y - 3.0)
		if hits.is_empty() or absf(float(hits[0][0]) - top.y) > 0.6:
			_problem("ladder", top, "the shaft ladder's top lets you off at %s, but the floor there is %s" % [_pt(top), "missing" if hits.is_empty() else "%.1f m away" % (top.y - float(hits[0][0]))])
		elif absf(top.y - g) > 1.0:
			_problem("ladder", top, "the shaft ladder's top lets you off %.1f m from the ground (%s)" % [top.y - g, _pt(top)])
		else:
			_place(top)
			var hit := _capsule_blocked(top)
			if hit:
				_problem("ladder", top, "the shaft ladder's top lets you off inside something (%s)" % _pt(top))
	if castle.find_children("*", "Ladder", true, false).is_empty():
		_problem("ladder", Vector3(shaft[1], shaft[3], shaft[2]), "no ladder in the stables shaft")


func _capsule_blocked(p: Vector3) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS - 0.05
	cap.height = HEIGHT - 0.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis(), p + Vector3.UP * (HEIGHT * 0.5 + 0.08))
	q.collision_mask = 5
	return not space.intersect_shape(q, 1).is_empty()


# ---- 3. flood -------------------------------------------------------------------------------

func _seeds() -> Array:
	var s: Array = []
	for h: Array in L.HALLS:
		if not (h[8] as Array).has("open"):
			s.append(Vector3(h[1] + h[4] * 0.3, _hall_floor(h), h[2] + h[5] * 0.3))
			s.append(Vector3(h[1] - h[4] * 0.3, _hall_floor(h), h[2] - h[5] * 0.3))
			if (h[8] as Array).has("upper"):
				s.append(Vector3(h[1], _hall_floor(h) + 6.0, h[2] - h[5] * 0.25))
	for r: Array in L.ROOMS:
		s.append(Vector3(r[1], r[3], r[2]))
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		for i in pts.size() - 1:
			s.append((pts[i] as Vector3).lerp(pts[i + 1], 0.5))
		for p: Vector3 in pts:
			s.append(p)
	for st: Array in L.STAIRS:
		s.append((st[0] as Vector3).lerp(st[1], 0.5))
		s.append((st[1] as Vector3) - (Vector3(st[1]) - Vector3(st[0])).normalized() * 0.6)
	for w: Array in L.WALLS:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var k := 3.0
		while k < a.distance_to(b) - 3.0:
			var p := a.lerp(b, k / a.distance_to(b))
			s.append(Vector3(p.x, w[2], p.y))
			k += 12.0
	for l: Array in L.LEDGES:
		for p: Vector3 in l:
			s.append(p)
	s.append((L.DRAWBRIDGE[0] as Vector3).lerp(L.DRAWBRIDGE[1], 0.5))
	return s


func _key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / CELL), roundi(p.z / CELL), roundi(p.y / 1.5))


func _floor_under(p: Vector3) -> Array:
	var hits := _hits_down(p.x, p.z, p.y + 0.9, p.y - 2.5)
	return hits[0] if not hits.is_empty() else []


func _flood() -> int:
	var seen := {}
	var queue: Array = []
	for s: Vector3 in _seeds():
		var f := _floor_under(s)
		if f.is_empty() or _is_terrain(f[1]):
			continue
		var p := Vector3(snappedf(s.x, CELL), f[0], snappedf(s.z, CELL))
		var f2 := _floor_under(p)
		if f2.is_empty() or _is_terrain(f2[1]):
			continue
		p.y = f2[0]
		if _capsule_blocked(p):
			continue
		var k := _key(p)
		if not seen.has(k):
			seen[k] = true
			queue.append(p)
	var dirs := [Vector3(CELL, 0, 0), Vector3(-CELL, 0, 0), Vector3(0, 0, CELL), Vector3(0, 0, -CELL)]
	var count := 0
	while not queue.is_empty() and count < MAX_CELLS:
		var p: Vector3 = queue.pop_back()
		count += 1
		for d: Vector3 in dirs:
			var r := _try_step(p, d)
			match r[0]:
				"ok":
					var k := _key(r[1])
					if not seen.has(k):
						seen[k] = true
						queue.append(r[1])
				"drop":
					if _open_sided(p):
						continue
					var at: Vector3 = r[1]
					var g := _ground(at.x, at.z)
					if p.y < g - 1.0:
						_problem("missing wall", p, "you can walk out of the inside into the void under the ground here (%s)" % _pt(p))
					else:
						_problem("drop", p, "an open edge: a %s drop next to %s (stepping %s it went off at %s)" % ["%.0f m" % r[2] if r[2] < 50.0 else "bottomless", _pt(p), _pt(d), (r[1] as Vector3).snapped(Vector3.ONE * 0.1)])
	if count >= MAX_CELLS:
		print("  (flood stopped at %d places)" % count)
	return count


## The drawbridge over the ditch has open sides on purpose (owner, 2026-12-26: "remove the fence thing").
func _open_sided(p: Vector3) -> bool:
	var a: Vector3 = L.DRAWBRIDGE[0]
	var b: Vector3 = L.DRAWBRIDGE[1]
	return absf(p.x - a.x) < float(L.DRAWBRIDGE[2]) * 0.5 + 0.8 and p.z > minf(a.z, b.z) - 0.5 and p.z < maxf(a.z, b.z) + 0.5 and absf(p.y - a.y) < 1.0   # and the stone it rests on


## One step of the flood from `p` along `d`: ["ok", new floor point], ["blocked"], ["terrain"],
## or ["drop", where it went off, how far it falls].
func _try_step(p: Vector3, d: Vector3) -> Array:
	var target := p + d
	_place(p)
	for i in 9:
		var to := target - body.global_position
		to.y = 0.0
		if to.length() < 0.04:
			break
		var v := to.normalized() * minf(SPEED, to.length() / DT)
		body.velocity.x = v.x
		body.velocity.z = v.z
		if body.is_on_floor():
			body.velocity.y = minf(body.velocity.y, 0.0)
		else:
			body.velocity.y -= GRAVITY * DT
		body.move_and_slide()
	var at := body.global_position
	var flat := Vector2(target.x - at.x, target.z - at.z).length()
	if flat > 0.15 and body.is_on_floor():
		return ["blocked"]
	# Off the edge? Look down from where it is (under its middle and a little round it: a
	# body standing across the seam of two floors is held up by both).
	var hits := _hits_down(at.x, at.z, at.y + 0.6, at.y - 60.0)
	if body.is_on_floor():
		for o: Vector2 in [Vector2(0.2, 0), Vector2(-0.2, 0), Vector2(0, 0.2), Vector2(0, -0.2)]:
			var h2 := _hits_down(at.x + o.x, at.z + o.y, at.y + 0.6, at.y - 60.0)
			if not h2.is_empty() and (hits.is_empty() or float(h2[0][0]) > float(hits[0][0])):
				hits = h2
	if hits.is_empty():
		return ["drop", at, 999.0]
	var fy: float = hits[0][0]
	if p.y - fy > 2.5:
		return ["drop", at, p.y - fy]
	if flat > 0.15:
		return ["blocked"]
	if _is_terrain(hits[0][1]):
		return ["terrain"]
	return ["ok", Vector3(target.x, fy, target.z)]


# ---- report ------------------------------------------------------------------------------

func _report() -> void:
	# Problems of one kind within 4 m of each other are one problem.
	var clusters: Array = []
	for pr: Dictionary in problems:
		var joined := false
		for c: Dictionary in clusters:
			if c.kind == pr.kind and (c.at as Vector3).distance_to(pr.at) < 4.0 + float(c.count) * 0.25:
				c.count += 1
				joined = true
				break
		if not joined:
			clusters.append({"kind": pr.kind, "at": pr.at, "what": pr.what, "count": 1})
	var by_kind := {}
	for c: Dictionary in clusters:
		by_kind[c.kind] = by_kind.get(c.kind, 0) + 1
		var at: Vector3 = c.at
		print("  PROBLEM [%s] %s%s" % [c.kind, c.what, "" if c.count == 1 else " (%d spots)" % c.count])
		print("     view: p%d,%.1f,%.1f,0,-35,1.6,%.1f" % [clusters.find(c), at.x, at.z + 4.0, at.y + 3.5])
	print("  by kind: ", by_kind)
	print("PASS: 0 problem(s)" if clusters.is_empty() else "FAIL: %d problem(s)" % clusters.size())
	get_tree().quit(0 if clusters.is_empty() else 1)
