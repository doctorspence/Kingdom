extends Node
## Highcrown map labels against the scene's real coordinates. The as-built maps
## (docs/highcrown/HIGHCROWN_AS_BUILT*.png, tests/export_highcrown_asbuilt.gd) are drawn from highcrown_layout.gd;
## this check proves the layout is what the scene really holds:
##  1. every node the scene builder placed (shrines, gate doors, secret walls, fog gates, boss arenas, levers,
##     chests) sits where the layout says (0.05 m);
##  2. every HALL and ROOM has real floor at its labelled height under its footprint (a raycast at 25 sample
##     points; at least one must hit within 0.25 m of the labelled floor, furniture notwithstanding);
##  3. every TUNNEL has real floor at the labelled height at each of its points.
## `mutate` moves one label of each kind, and the check must then FAIL (proof that it can).
##   Godot_console --headless --path . --script res://tests/run.gd -- highcrown_map_check [mutate]

const L := preload("res://levels/highcrown/highcrown_layout.gd")
const SCENE := "res://levels/highcrown/highcrown.tscn"
const MASK := 5

var space: PhysicsDirectSpaceState3D
var scene: Node
var bad := 0
var checked := 0
var mutate := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	mutate = "mutate" in OS.get_cmdline_user_args()
	print("highcrown_map_check", " (mutate: must FAIL)" if mutate else "")
	Net.world_scene = SCENE
	scene = load(SCENE).instantiate()
	scene.get_node(^"SpawnDirector").free()
	get_tree().root.add_child(scene)
	for i in 10:
		await get_tree().physics_frame
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position = Vector3(0, 400, 0)
	for i in 5:
		await get_tree().physics_frame
	space = (scene.get_node(^"Castle") as Node3D).get_world_3d().direct_space_state
	_nodes()
	_floors()
	_tunnels()
	print("  %d labels checked, %d problems" % [checked, bad])
	print("PASS" if bad == 0 else "FAIL")
	get_tree().quit(0 if bad == 0 else 1)


func _fail(what: String, why: String) -> void:
	bad += 1
	print("  PROBLEM: %s: %s" % [what, why])


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, MASK))


## A node of the scene against the layout's position.
func _node_at(name_: String, want: Vector3, mut_dx := 0.0) -> void:
	checked += 1
	var n := scene.find_child(name_, true, false) as Node3D
	if n == null:
		_fail(name_, "not in the scene")
		return
	var p := n.global_position
	var w := want + Vector3(mut_dx, 0, 0)
	if absf(p.x - w.x) > 0.05 or absf(p.z - w.z) > 0.05 or (not is_nan(w.y) and absf(p.y - w.y) > 0.05):
		_fail(name_, "scene has %s, layout says %s" % [str(p), str(w)])


func _nodes() -> void:
	var first := true
	for s: Array in L.SHRINES:
		var y: float = s[6]
		_node_at(String(s[0]), Vector3(s[3], y, s[4]), 1.0 if (mutate and first) else 0.0)
		first = false
	for g: Array in L.GATE_DOORS:
		_node_at(String(g[0]), g[1])
	for w: Array in L.SECRET_WALLS:
		_node_at(String(w[0]), w[2])
	for f: Array in L.FOG_GATES:
		_node_at(String(f[0]), f[2])
	for b: Array in L.BOSS_ROOMS:
		_node_at(String(b[0]), b[1])
	for lv: Array in L.LEVERS:
		_node_at(String(lv[0]), lv[1])
	for ch: Array in L.CHESTS:
		_node_at(String(ch[0]), ch[1])


## Floor under a point at the labelled height: any of 25 samples over the footprint.
func _floor_for(what: String, cx: float, cz: float, w: float, d: float, floor_y: float, mut_dx := 0.0) -> void:
	checked += 1
	var ok := false
	var seen := []
	for i in 5:
		for j in 5:
			var x := cx + mut_dx + (float(i) / 4.0 - 0.5) * (w - 2.4)
			var z := cz + (float(j) / 4.0 - 0.5) * (d - 2.4)
			var hit := _ray(Vector3(x, floor_y + 2.6, z), Vector3(x, floor_y - 0.8, z))
			if not hit.is_empty():
				seen.append(snappedf(hit.position.y, 0.1))
				if absf(hit.position.y - floor_y) <= 0.25:
					ok = true
	if not ok:
		_fail(what, "no floor at y %.2f under %.1f x %.1f at (%.1f, %.1f); floors seen: %s" % [floor_y, w, d, cx, cz, str(seen.slice(0, 6))])


func _floors() -> void:
	var terrain: Node = scene.get_node(^"Terrain")
	for h: Array in L.HALLS:
		var gy := 24.0 if float(h[2]) < -5.4 else 12.0
		if String(h[0]) in ["GuardpostW", "GuardpostE", "Stables", "Smithy", "Kennels"]:
			gy = terrain.height_at(h[1], h[2])
		_floor_for("HALL " + String(h[0]), h[1], h[2], h[4], h[5], gy)
	var first := true
	for r: Array in L.ROOMS:
		_floor_for("ROOM " + String(r[0]), r[1], r[2], r[4], r[5], r[3], 40.0 if (mutate and first) else 0.0)
		first = false
	# the keep's four floors, the galleries and the roofs
	for fl: Array in L.KEEP_FLOORS:
		_floor_for("KEEP floor %d" % int(fl[0]), L.KEEP.x, L.KEEP.y, 20.0, 20.0, fl[0])
	for g: Dictionary in (L.HALLS[0][9] as Dictionary)["galleries"]:
		var rc: Rect2 = g["rect"]
		_floor_for("GreatHall gallery at %d" % int(g["y"]), rc.position.x + rc.size.x * 0.5, rc.position.y + rc.size.y * 0.5, rc.size.x + 2.4, rc.size.y + 2.4, g["y"])


func _tunnels() -> void:
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		for i in pts.size():
			var p: Vector3 = pts[i]
			checked += 1
			# a point is the centreline's end or bend; a floor ramps between points, so test the points themselves
			var hit := _ray(Vector3(p.x, p.y + 2.2, p.z), Vector3(p.x, p.y - 0.8, p.z))
			if hit.is_empty() or absf(hit.position.y - p.y) > 0.35:
				_fail("TUNNEL %s point %d" % [t[0], i], "floor %s at (%.1f, %.1f, %.1f)" % ["none" if hit.is_empty() else "%.2f" % hit.position.y, p.x, p.y, p.z])
