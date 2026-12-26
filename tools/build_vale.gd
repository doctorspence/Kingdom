extends SceneTree
## Makes Blackthorn Vale's files for the open world (levels/witch_hunter/vale.gd), from the same sources as the test walk:
##   terrain3d_realm/ + vale_ground.tscn : the Terrain3D ground, at the zone's place in the realm (Net.ZONE_ORIGINS:
##       Terrain3D can't be moved, so its heights and paint are written there; the origin's x and z must be multiples of 5 m)
##   vale_env.tres : the valley's light, haze and sky
##   vale_scenery.scn : every building, tree, plant and prop, ready-made, as a flat list of small parts
## Run it again after changing the valley's origin, ground, buildings, plants or dressing (it needs a window for the plants):
##   Godot_console --path . -s tools/build_vale.gd        ("-- scenery" or "-- ground" for one half)

const DIR := "res://levels/witch_hunter"
const RES := 505
const STEP := 360.0 / (RES - 1)
const REGION := 256
const SHAPES := 60  # collision shapes per body, so no single part is slow to add

var origin: Vector3


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	origin = (load("res://game/net/net.gd") as Script).get_script_constant_map()["ZONE_ORIGINS"]["witch_hunter"]
	var args := OS.get_cmdline_user_args()
	if not "scenery" in args:
		await _ground()
	if not "ground" in args:
		await _scenery()
	quit()


func _ground() -> void:
	var zone: ZoneTerrain = load(DIR + "/witch_hunter_zone.gd").new()
	var old: Node3D = _terrain(256)
	old.set("data_directory", DIR + "/terrain3d")
	root.add_child(old)
	var new := _terrain(REGION)
	root.add_child(new)
	await process_frame
	var from: Object = old.get("data")
	var to: Object = new.get("data")
	var x0 := roundi((origin.x - 180.0) / STEP)
	var z0 := roundi((origin.z - 180.0) / STEP)
	assert(is_equal_approx(x0 * STEP, origin.x - 180.0) and is_equal_approx(z0 * STEP, origin.z - 180.0), "origin off the ground's grid")
	var a := Vector2i(floori(float(x0) / REGION), floori(float(z0) / REGION)) * REGION
	var b := Vector2i(floori(float(x0 + RES) / REGION) + 1, floori(float(z0 + RES) / REGION) + 1) * REGION
	var n := b - a
	var img := Image.create(n.x, n.y, false, Image.FORMAT_RF)
	for r in n.y:
		for c in n.x:
			var x := clampf((c + a.x - x0) * STEP, 0.0, 360.0) - 180.0
			var z := clampf((r + a.y - z0) * STEP, 0.0, 360.0) - 180.0
			img.set_pixel(c, r, Color(zone.height_at(x, z) + origin.y, 0, 0))
	to.import_images([img, null, null] as Array[Image], Vector3(a.x * STEP, 0, a.y * STEP), 0.0, 1.0)
	print("ground: ", to.get_region_count(), " regions")
	for r in n.y:
		for c in n.x:
			var gx := c + a.x - x0
			var gz := r + a.y - z0
			var at := Vector3((c + a.x + 0.25) * STEP, 0.0, (r + a.y + 0.25) * STEP)
			var src := Vector3(clampi(gx, 0, RES - 1) * STEP - 180.0 + 0.25 * STEP, 0.0, clampi(gz, 0, RES - 1) * STEP - 180.0 + 0.25 * STEP)
			to.set_control(at, from.get_control(src))
			if gx < 0 or gz < 0 or gx >= RES - 1 or gz >= RES - 1:
				to.set_control_hole(at, true)  # other zones' land
	to.update_maps(3, true, false)
	var out := DIR + "/terrain3d_realm"
	DirAccess.make_dir_recursive_absolute(out)
	for f in DirAccess.get_files_at(out):
		DirAccess.remove_absolute(out + "/" + f)
	to.save_directory(out)
	var worst := 0.0
	var usual := 0.0  # the same on the test walk's ground
	for k in 400:
		var p := Vector3(randf_range(-178, 178), 0, randf_range(-178, 178))
		worst = maxf(worst, absf(to.get_height(p + origin) - (zone.height_at(p.x, p.z) + origin.y)))
		usual = maxf(usual, absf(from.get_height(p) - zone.height_at(p.x, p.z)))
	print("ground: worst height difference %.3f m (test walk %.3f)" % [worst, usual])
	var keep := _terrain(REGION)
	keep.set("data_directory", out)
	keep.visible = false
	var ps := PackedScene.new()
	ps.pack(keep)
	print("ground scene: ", error_string(ResourceSaver.save(ps, DIR + "/vale_ground.tscn")))
	zone.free()
	keep.free()
	new.free()
	old.free()


func _terrain(region: int) -> Node3D:
	var t: Node3D = ClassDB.instantiate("Terrain3D")
	t.name = "ValeGround"
	t.set("region_size", region)
	t.set("vertex_spacing", STEP)
	t.set("material", load(DIR + "/terrain_material.tres"))
	t.set("assets", load(DIR + "/terrain_assets.tres"))
	t.set("collision_mode", 3)  # full: enemies far from the camera need ground too
	return t


func _scenery() -> void:
	var land: Node3D = (load(DIR + "/witch_hunter.tscn") as PackedScene).instantiate()
	var env: Environment = (land.get_node("WorldEnvironment") as WorldEnvironment).environment
	print("env: ", error_string(ResourceSaver.save(env.duplicate(true), DIR + "/vale_env.tres")))
	root.add_child(land)
	for i in 12:
		await physics_frame  # the door ramps are measured on the finished walls
	await process_frame
	var nature: Node3D = land.get_node("Nature")
	nature.set_process(false)
	var whole := Node3D.new()
	whole.name = "ValeScenery"
	whole.set_meta(&"no_grass", load(DIR + "/witch_hunter_zone.gd").no_grass.duplicate(true))
	nature.call("label_parts", whole)
	var from: Array[Node] = []
	for c in land.get_children():
		if not c.name in ["Terrain", "WorldEnvironment", "Sun", "Nature"] and not c is Marker3D:
			from.append(c)
	for c in nature.get_children():
		if c.name == &"Buildings":
			from.append_array(c.get_children())
		else:
			from.append(c)
	for n in from:
		if n is StaticBody3D and n.get_child_count() > SHAPES and n.get_children().all(func(k: Node) -> bool: return k is CollisionShape3D):
			var shapes := n.get_children()
			for i in range(0, shapes.size(), SHAPES):
				var body := StaticBody3D.new()
				body.name = "%s%d" % [n.name, i / SHAPES]
				body.transform = (n as Node3D).transform
				body.collision_layer = n.collision_layer
				body.collision_mask = n.collision_mask
				for g in n.get_groups():
					body.add_to_group(g, true)
				for s in shapes.slice(i, i + SHAPES):
					n.remove_child(s)
					body.add_child(s)
				whole.add_child(body)
			continue
		n.get_parent().remove_child(n)
		if n.is_in_group(&"far_hills"):
			_open_west(n as MeshInstance3D)
			n.remove_from_group(&"far_hills")
			n.add_to_group(&"far_hills", true)
		whole.add_child(n)
	var nodes := whole.find_children("*", "", true, false)
	var scripts := {}
	for n in nodes:
		n.scene_file_path = ""  # saved whole, not as a link to its own scene
		n.owner = whole
		if n.get_script() and String(n.get_script().resource_path).ends_with("/campfire.gd"):
			(n._light as Node).name = "FireLight"
			n.set_meta(&"built", String(n.get_path_to(n._light)))
		if n.get_script():
			scripts[n.get_script().resource_path] = scripts.get(n.get_script().resource_path, 0) + 1
	print("scenery: %d parts, %d nodes, scripts %s" % [whole.get_child_count(), nodes.size(), scripts])
	var ps := PackedScene.new()
	print("pack: ", error_string(ps.pack(whole)))
	print("scenery scene: ", error_string(ResourceSaver.save(ps, DIR + "/vale_scenery.scn", ResourceSaver.FLAG_COMPRESS)))


## The painted mountains stood all round the valley: leave out the western ones, the Sallow Mire is there now.
func _open_west(hill: MeshInstance3D) -> void:
	var old: PackedVector3Array = hill.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, old.size(), 3):
		if (old[i].x + old[i + 1].x + old[i + 2].x) / 3.0 > -175.0:
			for k in 3:
				st.add_vertex(old[i + k])
	hill.mesh = st.commit()
