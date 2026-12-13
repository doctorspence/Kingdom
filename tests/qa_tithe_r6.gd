extends Node
## QA (round 6 of the Tithelands overhaul). Headless or windowed:
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r6 [<path to the old weir_0.scn> <old mill_0.scn>]
## 1. Buildings at 1.3x: every resized building's effective scale (node x bake root x mill House), its pad = the
##    round-5 pad x 1.3, the mill node at (-104, 4.64) with pad_y 8.16, and the walls inside the pad.
## 2. Nothing inside a footprint: every prop scene, loose mesh and MultiMesh instance of the dressing, story props,
##    lights, trees, rocks, Places and enemy spawn markers is tested against the walls of every building
##    (cottages: the floor collider + the wall; others: the mesh box shrunk 1 m; the mill: its House only).
##    Plants are listed (not failed) for burned cottages; failed for houses that stand.
## 3. Ladders: the watchtower's and the lookout's top exit stand on a floor with head room; the foot is on the ground.
## 4. Weir crest: collision under the whole plank walk and both ramps (ray probes), shapes vs the old bake.
## 5. Lantern: LANTERN_POWER 1.5, range 11, no shadow.
## 6. Barrow glade: the new stones sit on the ground; no tree trunk inside 18 m of the mound.
## 7. Lights that should follow the resize: the mill door light vs the mill door, the alehouse lantern's wall
##    pool, the smithy coal pool, the cooking fire pool; the north bridge lamp exists.
## Exit code = number of failures.

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const LightsData := preload("res://levels/tithelands/overhaul/lights_data.gd")
const BL := preload("res://game/world/building_landmarks.gd")

const K := 1.3
const LIVED := ["Farm1", "Farm2", "HamletCottage", "VillageW", "VillageE", "VillageS"]
const BURNED := ["Burned1", "Burned2", "Burned3", "RaiderBurned"]
const OTHER := ["Chapel", "TitheBarn", "Mill", "Watchtower"]
## Round-5 pads (41b303f) of the resized buildings.
const OLD_PAD := {"Farm1": Vector2(7.5, 6.5), "Farm2": Vector2(7.5, 6.5), "HamletCottage": Vector2(7.5, 6.5),
	"VillageW": Vector2(7.5, 6.5), "VillageE": Vector2(7.5, 6.5), "VillageS": Vector2(7.5, 6.5),
	"Burned1": Vector2(6.6, 6.0), "Burned2": Vector2(6.6, 6.0), "Burned3": Vector2(6.6, 6.0),
	"TitheBarn": Vector2(11.5, 17.0), "Mill": Vector2(9.0, 10.5)}
const PROP_ROOTS := ["Dressing", "StoryProps", "OverhaulDressing", "OverhaulLights", "Places", "EnemySpawns",
	"Woods", "Oaks", "Boulders", "Rocks", "Deadwood", "OverhaulBushes", "Shrubs", "QuarryWorks", "LoggingCamp", "ForestFelling"]
const PLANT_ROOTS := ["Ferns", "Weeds", "Bracken", "Brambles", "Holly", "Bluebells", "Foxgloves", "WildGarlic",
	"Sorrel", "Ivy", "Fungi", "OverhaulVerges", "Clutter"]
const TREE_ROOTS := ["Woods", "Oaks"]

var failures := 0
var scene: Node3D
var terrain: ZoneTerrain
var space: PhysicsDirectSpaceState3D
var foot: Array = []   # [name, centre Vector2, yaw, half Vector2, kind]


func _ready() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	failures += 1
	print("FAIL " + msg)


func _run() -> void:
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 240:
		await get_tree().process_frame
	await get_tree().physics_frame
	terrain = scene.get_node("Terrain")
	space = scene.get_world_3d().direct_space_state
	_buildings()
	_inside()
	_ladders()
	_crest()
	_lantern()
	_barrow()
	_lights()
	print("QA_R6 %s: %d failure(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)


# ------------------------------------------------------------------ 1. buildings

func _model(n: Node3D) -> Node3D:
	var m := n.get_node_or_null("Model") as Node3D
	return m if m != null else n


func _floor_shape(model: Node3D) -> CollisionShape3D:
	# the cottage floor: a box 0.6 m tall centred 0.3 m under the floor (building_kit.gd cottage())
	for cs in model.find_children("*", "CollisionShape3D", true, false):
		var s := cs as CollisionShape3D
		if s.shape is BoxShape3D and absf((s.shape as BoxShape3D).size.y - 0.6) < 0.01 and absf(s.transform.origin.y + 0.2) < 0.02:
			return s
	return null


## The node-local box of every mesh under `root` (in `n`'s frame, scale of `n` removed).
func _local_box(n: Node3D, root: Node3D) -> AABB:
	var inv := n.global_transform.affine_inverse()
	var have := false
	var box := AABB()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var b: AABB = (inv * m.global_transform) * m.mesh.get_aabb()
		box = b if not have else box.merge(b)
		have = true
	if root is MeshInstance3D:
		pass
	return box


func _buildings() -> void:
	var places := scene.get_node("Places")
	for nm: String in LIVED + BURNED + OTHER:
		var n := places.get_node_or_null(nm) as Node3D
		if n == null:
			_fail("building %s missing" % nm)
			continue
		var model := _model(n)
		var house := model.find_child("House", true, false) as Node3D
		var sc_node := house if house != null else model
		var eff := sc_node.global_transform.basis.get_scale().x
		var line := "BUILDING %-13s at (%6.1f, %6.1f) scale node %.2f effective %.3f" % [nm, n.position.x, n.position.z, n.scale.x, eff]
		if absf(eff - K) > 0.01:
			_fail("%s effective scale %.3f (want 1.3)" % [nm, eff])
		var pad := Vector2.ZERO
		if n.has_meta("pad"):
			pad = n.get_meta("pad")
			line += " pad %s" % pad
			if OLD_PAD.has(nm):
				var want: Vector2 = OLD_PAD[nm] * K
				if pad.distance_to(want) > 0.02:
					_fail("%s pad %s, want round-5 pad x 1.3 = %s" % [nm, pad, want])
		elif OLD_PAD.has(nm):
			_fail("%s lost its pad" % nm)
		var yaw := n.rotation.y
		var c2 := Vector2(n.position.x, n.position.z)
		if nm in LIVED or nm in BURNED:
			var fs := _floor_shape(model)
			if fs == null:
				_fail("%s: no floor collider found" % nm)
				continue
			var bs := (fs.shape as BoxShape3D).size
			var ws := model.global_transform.basis.get_scale().x   # model's world scale (node x bake)
			var half := Vector2(bs.x * 0.5 + 0.21, bs.z * 0.5 + 0.21) * ws   # floor + half the 0.42 wall = the outer wall face
			var off := Vector2(fs.transform.origin.x, fs.transform.origin.z) * ws
			var cc := c2 + off.rotated(-yaw)
			foot.append([nm, cc, yaw, half, "house" if nm in LIVED else "burned"])
			line += " walls %.2f x %.2f m" % [half.x * 2.0, half.y * 2.0]
			if pad != Vector2.ZERO and (half.x > pad.x * 0.5 + 0.05 or half.y > pad.y * 0.5 + 0.05):
				_fail("%s walls %.2f x %.2f stick out of the pad %s" % [nm, half.x * 2.0, half.y * 2.0, pad])
		else:
			var root := house if house != null else model
			var box := _local_box(n, root)
			var half := Vector2(box.size.x, box.size.z) * 0.5
			var off := Vector2(box.get_center().x, box.get_center().z)
			var shrink := 0.3 if house != null else 1.0
			foot.append([nm, c2 + off.rotated(-yaw), yaw, half - Vector2(shrink, shrink), "house"])
			line += " mesh box %.2f x %.2f m" % [box.size.x, box.size.z]
		print(line)
	var mill := places.get_node("Mill") as Node3D
	if Vector2(mill.position.x, mill.position.z).distance_to(Vector2(-104.0, 4.64)) > 0.01:
		_fail("Mill node at %s, want (-104, 4.64)" % mill.position)
	if absf(float(mill.get_meta("pad_y", NAN)) - 8.16) > 0.01:
		_fail("Mill pad_y %s, want 8.16" % mill.get_meta("pad_y", NAN))
	var tb := scene.get_node("EnemySpawns/TitheBarn") as Node3D
	print("MARKER EnemySpawns/TitheBarn at (%.1f, %.1f)" % [tb.position.x, tb.position.z])


# ------------------------------------------------------------------ 2. inside a footprint

func _in_foot(f: Array, p: Vector2) -> bool:
	var q: Vector2 = (p - (f[1] as Vector2)).rotated(float(f[2]))
	var h: Vector2 = f[3]
	return absf(q.x) < h.x - 0.2 and absf(q.y) < h.y - 0.2


func _is_building_part(n: Node) -> bool:
	var places := scene.get_node("Places")
	var cur := n
	while cur != null and cur != scene:
		if cur.get_parent() == places and String(cur.name) in LIVED + BURNED + OTHER:
			return true
		cur = cur.get_parent()
	return false


func _points(root: Node, out: Array) -> void:
	# [label, Vector2] for every prop-like thing under root (instanced scenes stop the descent)
	for c in root.get_children():
		if _is_building_part(c) or c is Ladder:
			continue   # (a ladder stands against a wall by design)
		if c is MultiMeshInstance3D:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm == null:
				continue
			var gt := (c as Node3D).global_transform
			var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			for i in n:
				var o := gt * mm.get_instance_transform(i).origin
				out.append(["%s[%d]" % [c.get_path(), i], Vector2(o.x, o.z)])
			continue
		if c is Node3D and ((c as Node3D).scene_file_path != "" or c is MeshInstance3D or c is Marker3D):
			var o3 := (c as Node3D).global_position
			var lbl := String(c.name)
			if (c as Node3D).scene_file_path != "":
				lbl += " [" + (c as Node3D).scene_file_path.get_file().get_basename() + "]"
			elif c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
				lbl += " [mesh " + (c as MeshInstance3D).mesh.resource_path.get_file() + "]"
			out.append([String(c.get_parent().name) + "/" + lbl, Vector2(o3.x, o3.z)])
			if (c as Node3D).scene_file_path != "":
				continue
		_points(c, out)


## The building whose collision contains world point p, or "".
func _in_wall(p: Vector3) -> String:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collide_with_areas = false
	for h in space.intersect_point(q, 8):
		var col: Node = h.collider
		if _is_building_part(col):
			var cur := col
			while cur.get_parent() != scene.get_node("Places"):
				cur = cur.get_parent()
			return String(cur.name)
	return ""


func _inside() -> void:
	var bad := 0
	for rn: String in PROP_ROOTS:
		var r := scene.get_node_or_null(rn)
		if r == null:
			continue
		var pts: Array = []
		_points(r, pts)
		var hits := 0
		for e in pts:
			var lbl: String = e[0]
			var p2: Vector2 = e[1]
			var g := terrain.height_at(p2.x, p2.y)
			# (a) in a wall: the prop's foot, 0.3 m and 1.0 m up, inside a building's collision
			for dy: float in [0.3, 1.0]:
				var w := _in_wall(Vector3(p2.x, g + dy, p2.y))
				if w != "":
					hits += 1
					_fail("%s at (%.1f, %.1f) is inside the walls/collision of %s (%.1f m up)" % [lbl, p2.x, p2.y, w, dy])
					break
			# (b) inside a house's walls (cottages: floor + walls; barn, mill house: mesh box less 1 m / 0.3 m).
			#     The ruined chapel and the watchtower are open inside: noted only.
			for f in foot:
				if _in_foot(f, p2):
					if lbl.contains("Window"):
						continue
					if f[0] in ["Chapel", "Watchtower"] or f[4] == "burned":
						print("NOTE %s at (%.1f, %.1f) stands within %s (open ruin/yard; see the shots)" % [lbl, p2.x, p2.y, f[0]])
						continue
					hits += 1
					_fail("%s at (%.1f, %.1f) is inside %s" % [lbl, p2.x, p2.y, f[0]])
		print("INSIDE %-16s %5d points tested, %d inside a building" % [rn, pts.size(), hits])
		bad += hits
	for rn: String in PLANT_ROOTS:
		var r := scene.get_node_or_null(rn)
		if r == null:
			continue
		var pts: Array = []
		_points(r, pts)
		var per := {}
		for e in pts:
			for f in foot:
				if _in_foot(f, e[1]):
					per[f[0]] = int(per.get(f[0], 0)) + 1
		var s := ""
		for k in per:
			s += " %s:%d" % [k, per[k]]
			var kind := ""
			for f in foot:
				if f[0] == k:
					kind = f[4]
			if kind == "house" and rn != "Clutter":
				_fail("%s: %d plant(s) inside %s (a standing house)" % [rn, per[k], k])
		print("PLANTS %-14s %5d points, inside:%s" % [rn, pts.size(), s if s != "" else " none"])


# ------------------------------------------------------------------ 3. ladders

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	return space.intersect_ray(q)


func _ladders() -> void:
	for path: String in ["Places/Watchtower/Ladder", "Places/HobbLookout/Ladder"]:
		var l := scene.get_node_or_null(path) as Ladder
		if l == null:
			_fail("%s missing" % path)
			continue
		var base := l.global_position
		var g := terrain.height_at(base.x, base.z)
		var top := l.top_exit_point()
		var hit := _ray(top + Vector3(0, 1.0, 0), top + Vector3(0, -3.0, 0))
		var fy: float = hit.position.y if hit else NAN
		var head := _ray(top + Vector3(0, 0.1, 0), top + Vector3(0, 2.0, 0))
		print("LADDER %s foot y %.2f ground %.2f (%+.2f); top exit y %.2f, floor under it %.2f; head room %s" % [path, base.y, g, base.y - g, top.y, fy, "clear" if head.is_empty() else "hit at %.2f" % (head.position.y - top.y)])
		if absf(base.y - g) > 0.35:
			_fail("%s foot %.2f m off the ground" % [path, base.y - g])
		if not hit or top.y - fy > 0.3 or fy - top.y > 0.15:
			_fail("%s top exit (%.2f) has no floor right under it (floor %s)" % [path, top.y, fy])
		if not head.is_empty():
			_fail("%s no head room over the top exit (hit %.2f m up)" % [path, head.position.y - top.y])
		var climb := l.climb_point(l.height * 0.5) + l.facing() * -0.05
		var mid := _ray(climb, climb + l.facing() * 0.25)
		if not mid.is_empty():
			print("NOTE %s something solid 0.25 m in front of the climber at mid height: %s" % [path, mid.collider.get_path()])


# ------------------------------------------------------------------ 4. weir crest

func _crest() -> void:
	var weir := scene.get_node("Places/Weir") as Node3D
	var wt := weir.global_transform
	var miss := 0
	var worst := 0.0
	var lz := -6.8
	while lz <= 6.81:
		for lx: float in [-0.35, 0.05, 0.45]:
			var p := wt * Vector3(lx, BL.CREST_TOP, lz)
			var hit := _ray(p + Vector3(0, 1.5, 0), p + Vector3(0, -1.5, 0))
			if hit.is_empty() or absf(hit.position.y - p.y) > 0.08:
				miss += 1
				print("CREST no deck at weir-local (%.2f, %.1f): %s" % [lx, lz, "nothing" if hit.is_empty() else "hit %.2f off (%s)" % [hit.position.y - p.y, hit.collider.get_path()]])
			else:
				worst = maxf(worst, absf(hit.position.y - p.y))
		lz += 0.4
	print("CREST deck probes: %d misses, worst offset %.3f m" % [miss, worst])
	if miss > 0:
		_fail("the crest walk has %d gaps in its collision" % miss)
	# Ramps: the plank top (weir-local CREST_TOP at the deck end, the measured ground + 0.05 after) must be what a
	# foot stands on: the first solid thing down from above is within 0.12 m of it (ramp collision or the bank itself),
	# and the planks are not buried (ground more than 0.08 m over the plank top) nor floating (> 0.25 m over the ground).
	var worst_r := 0.0
	for ramp: Array in [BL.N_RAMP, BL.S_RAMP]:
		for i in ramp.size() - 1:
			var a: Vector2 = ramp[i]
			var b: Vector2 = ramp[i + 1]
			var ya := BL.CREST_TOP if i == 0 else BL._ground_end(a.x, a.y) + 0.05
			var yb := BL._ground_end(b.x, b.y) + 0.05
			for t: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
				var q := a.lerp(b, t)
				var top := wt * Vector3(q.x, lerpf(ya, yb, t), q.y)
				var hit := _ray(top + Vector3(0, 3.0, 0), top + Vector3(0, -2.0, 0))
				var g := terrain.height_at(top.x, top.z)
				var gy: float = hit.position.y if hit else NAN
				worst_r = maxf(worst_r, absf(gy - top.y))
				if not hit or absf(gy - top.y) > 0.12:
					_fail("ramp at weir-local (%.2f, %.2f): plank top %.2f, first solid surface %.2f (%s)" % [q.x, q.y, top.y, gy, hit.collider.get_path() if hit else "nothing"])
				if g - top.y > 0.08:
					print("NOTE ramp planks at weir-local (%.2f, %.2f) buried: ground %.2f m over the plank top" % [q.x, q.y, g - top.y])
				elif top.y - g > 0.25:
					print("NOTE ramp planks at weir-local (%.2f, %.2f) stand %.2f m over the ground" % [q.x, q.y, top.y - g])
	print("RAMPS worst gap between the plank top and the first solid surface: %.3f m" % worst_r)
	var now := load("res://assets/buildings/weir_0.scn") as PackedScene
	var a := now.instantiate()
	var na := a.find_children("*", "CollisionShape3D", true, false).size()
	var line := "MODEL weir now %d shapes" % na
	var args := OS.get_cmdline_user_args().slice(1)
	if args.size() >= 1:
		var old := ResourceLoader.load(String(args[0])) as PackedScene
		if old:
			var b := old.instantiate()
			line += ", round 5 %d" % b.find_children("*", "CollisionShape3D", true, false).size()
			b.free()
	if args.size() >= 2:
		var oldm := ResourceLoader.load(String(args[1])) as PackedScene
		var nowm := load("res://assets/buildings/mill_0.scn") as PackedScene
		if oldm and nowm:
			var om := oldm.instantiate()
			var nm := nowm.instantiate()
			line += "; mill now %d shapes, round 5 %d" % [nm.find_children("*", "CollisionShape3D", true, false).size(), om.find_children("*", "CollisionShape3D", true, false).size()]
			om.free()
			nm.free()
	print(line)
	a.free()


# ------------------------------------------------------------------ 5. lantern

func _lantern() -> void:
	var consts: Dictionary = (load("res://game/player/player.gd") as GDScript).get_script_constant_map()
	var power := float(consts.get("LANTERN_POWER", NAN))
	var player := get_tree().get_first_node_in_group(&"player")
	var lan: OmniLight3D = null
	if player:
		lan = player.get("_lantern") as OmniLight3D
		if lan == null and player.has_method("_make_lantern"):
			player.call("_make_lantern")
			lan = player.get("_lantern") as OmniLight3D
	if lan == null:
		_fail("no player lantern to check")
		return
	print("LANTERN power %.2f range %.1f colour %s shadow %s fog energy %.2f" % [power, lan.omni_range, lan.light_color, lan.shadow_enabled, lan.light_volumetric_fog_energy])
	if absf(power - 1.5) > 0.001:
		_fail("LANTERN_POWER %.2f, want 1.5" % power)
	if absf(lan.omni_range - 11.0) > 0.01:
		_fail("lantern range %.1f, want 11" % lan.omni_range)
	if lan.shadow_enabled:
		_fail("the lantern casts shadows")


# ------------------------------------------------------------------ 6. barrow

func _barrow() -> void:
	var bs := scene.get_node_or_null("Places/BarrowStones") as Node3D
	var br := scene.get_node("Places/Barrow") as Node3D
	if bs == null:
		_fail("Places/BarrowStones missing")
		return
	if bs.global_transform.origin.distance_to(br.global_transform.origin) > 0.05:
		_fail("BarrowStones (%s) not on the Barrow's transform (%s)" % [bs.global_position, br.global_position])
	for k in BL.BARROW_STONES.size():
		var lp := BL.barrow_stone_local(k)
		var w := bs.global_transform * lp
		var g := terrain.height_at(w.x, w.z)
		var d: Array = BL.BARROW_STONES[k]
		print("STONE %2d %-5s at (%6.1f, %6.1f) base y %.2f ground %.2f (%+.2f)" % [k, d[5], w.x, w.z, w.y, g, w.y - g])
		if absf(w.y - g) > 0.35:
			_fail("barrow stone %d (%s) base %.2f m %s the ground" % [k, d[5], absf(w.y - g), "over" if w.y > g else "under"])
	var c := Vector2(br.global_position.x, br.global_position.z)
	for rn: String in TREE_ROOTS:
		var r := scene.get_node_or_null(rn)
		if r == null:
			continue
		var pts: Array = []
		_points(r, pts)
		var near := 999.0
		var n18 := 0
		for e in pts:
			var dd := (e[1] as Vector2).distance_to(c)
			near = minf(near, dd)
			if dd < 18.0:
				n18 += 1
		print("GLADE %s: nearest tree %.1f m from the barrow, %d inside 18 m" % [rn, near, n18])
		if n18 > 0:
			_fail("%s: %d tree(s) inside 18 m of the barrow (glade keep_clear 22 m)" % [rn, n18])


# ------------------------------------------------------------------ 7. lights that follow the resize

func _lights() -> void:
	# The mill door: find the open doorway with rays at waist height from the yard (east) toward the house.
	var mill := scene.get_node("Places/Mill") as Node3D
	var y := mill.global_position.y + 1.2
	var face := NAN
	var open_z: Array = []
	var zz := mill.global_position.z - 3.0
	while zz <= mill.global_position.z + 3.01:
		var hit := _ray(Vector3(-97.6, y, zz), Vector3(-112.0, y, zz))   # from the yard just east of the house (the task props stand further out)
		var hx: float = hit.position.x if hit else -112.0
		if absf(zz - mill.global_position.z) > 1.4 and hit:
			face = hx if is_nan(face) else maxf(face, hx)
		if hx < -100.5:
			open_z.append(zz)
		zz += 0.25
	print("MILL east wall face x %.2f; rays pass into the house at z %s" % [face, open_z])
	var door := Vector3(face, mill.global_position.y + 1.0, mill.global_position.z)
	for o: Array in LightsData.OMNIS:
		if Vector2(o[1], o[3]).distance_to(Vector2(-97.0, 4.0)) < 4.0:
			var lp := Vector3(o[1], mill.global_position.y + float(o[2]), o[3])
			var dx := float(o[1]) - face
			print("MILL door light at (%.1f, %.1f, %.2f): %.2f m out from the wall face, %.2f m along it from the door" % [o[1], o[2], o[3], dx, absf(float(o[3]) - door.z)])
			if dx > 1.5 or dx < 0.0:
				_fail("the mill door light stands %.1f m from the door's wall (want within 1.5 m)" % dx)
	for p: Array in LightsData.POOLS:
		if p[0] == "ground" and Vector2(p[1], p[2]).distance_to(Vector2(-97.0, 4.0)) < 4.0:
			print("MILL door ground pool at (%.1f, %.2f): %.2f m out from the wall face" % [p[1], p[2], float(p[1]) - face])
	# Pools vs their lights (moved this round): the nearest pool of the right kind to each light, and the gap.
	var pairs := [["L4 wall lantern", Vector2(LightsData.LIGHTS[3][1], LightsData.LIGHTS[3][2]), "wall"],
		["L4 ground pool", Vector2(LightsData.LIGHTS[3][1], LightsData.LIGHTS[3][2]), "ground"],
		["L5 cooking fire", Vector2(LightsData.LIGHTS[4][1], LightsData.LIGHTS[4][2]), "ground"],
		["L6 coal glow", Vector2(LightsData.OMNIS[0][1], LightsData.OMNIS[0][3]), "ground"],
		["R6 north lamp", Vector2(-6.0, -10.0), "ground"]]
	for pr: Array in pairs:
		var best := INF
		var bp := Vector2.ZERO
		for p: Array in LightsData.POOLS:
			if p[0] != pr[2]:
				continue
			var pp := Vector2(p[1], p[3]) if p[0] == "wall" else Vector2(p[1], p[2])
			var d := (pr[1] as Vector2).distance_to(pp)
			if d < best:
				best = d
				bp = pp
		print("POOL %-16s light at %s, nearest %s pool at %s: %.2f m apart" % [pr[0], pr[1], pr[2], bp, best])
		# a wall lantern's ground pool lies out in front of the wall (round 5: 1.5 m); the rest sit under their light
		if best > (2.0 if pr[0] == "L4 ground pool" else 1.0):
			_fail("%s: its %s pool is %.2f m from the light" % [pr[0], pr[2], best])
	# The alehouse wall face, where the L4 wall pool must lie: ray from outside along the lantern's normal.
	var vw := scene.get_node("Places/VillageW") as Node3D
	var nrm := Vector3(cos(deg_to_rad(51.0)), 0, sin(deg_to_rad(51.0)))
	var gy := vw.global_position.y + 1.9
	var from := Vector3(-21.6, gy, 98.6) + nrm * 3.0
	var hit := _ray(from, from - nrm * 6.0)
	if hit:
		var wall_pt := Vector2(hit.position.x, hit.position.z)
		print("ALEHOUSE NE wall face along the L4 normal at (%.2f, %.2f): the wall pool centre (-21.6, 98.6) is %.2f m %s it; the lantern (%.1f, %.1f) %.2f m from it" % [wall_pt.x, wall_pt.y, wall_pt.distance_to(Vector2(-21.6, 98.6)), "inside" if (Vector2(-21.6, 98.6) - wall_pt).dot(Vector2(nrm.x, nrm.z)) < 0 else "outside", LightsData.LIGHTS[3][1], LightsData.LIGHTS[3][2], wall_pt.distance_to(Vector2(LightsData.LIGHTS[3][1], LightsData.LIGHTS[3][2]))])
	var north := false
	for row: Array in LightsData.LIGHTS:
		if Vector2(row[1], row[2]).distance_to(Vector2(-6.0, -10.0)) < 0.1:
			north = true
	if not north:
		_fail("the north bridge lamp at (-6, -10) is missing")
