extends SceneTree
## Makes Blackthorn Vale's files for the open world (levels/witch_hunter/vale.gd), from the same sources as the test walk:
##   terrain3d_realm/ + vale_ground.tscn : the Terrain3D ground, at the zone's place in the realm (Net.ZONE_ORIGINS:
##       Terrain3D can't be moved, so its heights and paint are written there; the origin's x and z must be multiples of 5 m)
##   vale_env.tres : the valley's light, haze and sky
##   vale_scenery.scn : every building, tree, plant and prop, ready-made, as a flat list of small parts
##   vale_turf.res : what is painted where on that ground, for the filler grass (made last, from the other two)
## Run it again after changing the valley's origin, ground, buildings, plants or dressing (it needs a window for the plants):
##   Godot_console --path . -s tools/build_vale.gd        ("-- scenery" or "-- ground" for one half, "-- turf" for just the last)

const DIR := "res://levels/witch_hunter"
const RES := 505
const STEP := 360.0 / (RES - 1)
const REGION := 256
const GREEN := [0, 2, 5]  # what grass grows on, in terrain_assets.tres: moor grass, forest litter, heather
const OTHERS_X := -100.0  # south of the valley, Highcrown and the Tithelands lie west of this (realm metres from its middle)
const SHAPES := 60  # collision shapes per body, so no single part is slow to add

var origin: Vector3
var place: Transform3D  # the valley's own metres -> realm metres (it stands turned: Net.ZONE_YAW)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var net := (load("res://game/net/net.gd") as Script).get_script_constant_map()
	origin = net["ZONE_ORIGINS"]["witch_hunter"]
	place = Transform3D(Basis(Vector3.UP, float((net["ZONE_YAW"] as Dictionary).get("witch_hunter", 0.0))), origin)
	var args := OS.get_cmdline_user_args()
	if not "scenery" in args and not "turf" in args:
		await _ground()
	if not "ground" in args and not "turf" in args:
		await _scenery()
	await _turf()
	quit()


## What the filler grass needs to know at every point of the ground's grid (witch_hunter_zone.gd, turf_ground):
##   ground: red = grass and heather, green = mud, blue = nothing grows (roads, water, floors, shrines, the very edge), alpha = rock
##   litter: fallen leaves, where the grass is thin;  soil: the colour of the grassy ground there
func _turf() -> void:
	var zone: ZoneTerrain = load(DIR + "/witch_hunter_zone.gd").new()
	var kinds: Array[Color] = [Color(1, 0, 0, 0), Color(0, 1, 0, 0), Color(1, 0, 0, 0), Color(0, 0, 0, 1),
			Color(0, 0, 0, 1), Color(1, 0, 0, 0), Color(0, 0, 1, 0), Color(0, 0.3, 0.7, 0)]  # terrain_assets.tres, in order
	var tones: Array[Color] = []
	var assets: Resource = load(DIR + "/terrain_assets.tres")
	var paints: Array = assets.get("texture_list")
	for t: Resource in paints:
		var img: Image = (t.get("albedo_texture") as Texture2D).get_image().duplicate()  # (its own copy: unpacking changes it)
		img.decompress()
		img.convert(Image.FORMAT_RGB8)
		var sum := Color(0, 0, 0)
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				sum += img.get_pixel(x, y).srgb_to_linear()
		var tint: Color = (t.get("albedo_color") as Color).srgb_to_linear()
		tones.append(Color(sum.r * tint.r, sum.g * tint.g, sum.b * tint.b) / (ceilf(img.get_width() / 4.0) * ceilf(img.get_height() / 4.0)))
	var land: Node3D = (load(DIR + "/vale_ground.tscn") as PackedScene).instantiate()
	root.add_child(land)
	await process_frame
	var data: Object = land.get("data")
	var ground := Image.create(RES, RES, false, Image.FORMAT_RGBA8)
	var soil := Image.create(RES, RES, false, Image.FORMAT_RGB8)
	var litter := Image.create(RES, RES, false, Image.FORMAT_R8)
	var bare := Color(0, 0, 1, 0)
	for y in RES:
		for x in RES:
			var p := Vector3(x * STEP - 180.0, 0.0, y * STEP - 180.0)
			var i := mini(x, RES - 2)
			var j := mini(y, RES - 2)
			var id: Vector3 = data.call("get_texture_id", place * Vector3((i + 0.25) * STEP - 180.0, 0.0, (j + 0.25) * STEP - 180.0))
			if not id.is_finite():
				id = Vector3(3, 3, 0)
			var a := int(id.x)
			var b := int(id.y)
			ground.set_pixel(x, y, kinds[a].lerp(kinds[b], id.z))
			# (Only what is green gives the blades their colour: at a road's edge they would turn as pale as its cobbles.)
			var of_a := (1.0 - id.z) * float(a in GREEN)
			var of_b := id.z * float(b in GREEN)
			if of_a + of_b > 0.0:
				soil.set_pixel(x, y, tones[a].lerp(tones[b], of_b / (of_a + of_b)).linear_to_srgb())
			else:
				soil.set_pixel(x, y, tones[2 if a == 2 or b == 2 else 0].linear_to_srgb())
			litter.set_pixel(x, y, Color((1.0 - id.z) * float(a == 2) + id.z * float(b == 2), 0, 0))
			if x == 0 or y == 0 or x == RES - 1 or y == RES - 1 or zone.height_at(p.x, p.z) < zone.water_level() + 0.08:
				ground.set_pixel(x, y, bare)
	var whole := (load(DIR + "/vale_scenery.scn") as PackedScene).instantiate()
	var floors: Array = whole.get_meta(&"no_grass", [])
	whole.free()
	for k: Array in floors:
		var out := (k[0] as Transform3D).affine_inverse()
		var mid := out * Vector3.ZERO
		var reach := Vector2(k[1], k[2]).length() * maxf(out.basis.x.length(), out.basis.z.length())
		_dab(ground, mid, reach, func(p: Vector3) -> float:
			var l: Vector3 = (k[0] as Transform3D) * p
			return float(absf(l.x) < k[1] and absf(l.z) < k[2]))
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(DIR + "/source/layout.json")).shrines:
		var mid := Vector3(s.x - 180.0, 0.0, 180.0 - s.y)
		_dab(ground, mid, 2.8, func(p: Vector3) -> float: return smoothstep(2.8, 1.1, p.distance_to(mid)))
	var made := Resource.new()
	made.set_meta(&"ground", ground)
	made.set_meta(&"soil", soil)
	made.set_meta(&"litter", litter)
	print("turf: ", floors.size(), " floors, tones ", tones.map(func(c: Color) -> String: return c.linear_to_srgb().to_html(false)),
			", ", error_string(ResourceSaver.save(made, DIR + "/vale_turf.res", ResourceSaver.FLAG_COMPRESS)))
	zone.free()
	land.free()


## Clears the grid points within `reach` of `mid` (zone metres) as far as `bare` says: 0 = as it is, 1 = nothing grows.
func _dab(ground: Image, mid: Vector3, reach: float, bare: Callable) -> void:
	var from := Vector2i(((Vector2(mid.x, mid.z) + Vector2.ONE * (180.0 - reach)) / STEP).floor()).clampi(0, RES - 1)
	var to := Vector2i(((Vector2(mid.x, mid.z) + Vector2.ONE * (180.0 + reach)) / STEP).ceil()).clampi(0, RES - 1)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var by: float = bare.call(Vector3(x * STEP - 180.0, 0.0, y * STEP - 180.0))
			if by > 0.0:
				ground.set_pixel(x, y, ground.get_pixel(x, y).lerp(Color(0, 0, 1, 0), by))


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
			var own := place.basis.inverse() * Vector3(x, 0.0, z)
			img.set_pixel(c, r, Color(zone.height_at(own.x, own.z) + origin.y, 0, 0))
	to.import_images([img, null, null] as Array[Image], Vector3(a.x * STEP, 0, a.y * STEP), 0.0, 1.0)
	print("ground: ", to.get_region_count(), " regions")
	for r in n.y:
		for c in n.x:
			var gx := c + a.x - x0
			var gz := r + a.y - z0
			var at := Vector3((c + a.x + 0.25) * STEP, 0.0, (r + a.y + 0.25) * STEP)
			# (the same grid point of the unturned ground, a little in from it)
			var src := place.basis.inverse() * Vector3(clampi(gx, 0, RES - 1) * STEP - 180.0, 0.0, clampi(gz, 0, RES - 1) * STEP - 180.0) \
					+ Vector3(0.25, 0.0, 0.25) * STEP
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
		worst = maxf(worst, absf(to.get_height(place * p) - (zone.height_at(p.x, p.z) + origin.y)))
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
		if n.name == &"FarMoor":
			_moor_outside(n as MeshInstance3D)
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


## The painted mountains stood all round the valley: leave out those standing where the other zones are.
func _open_west(hill: MeshInstance3D) -> void:
	var old: PackedVector3Array = hill.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, old.size(), 3):
		var mid := place.basis * (old[i] + old[i + 1] + old[i + 2]) / 3.0
		if mid.x > -175.0 and (mid.z < 0.0 or mid.x > OTHERS_X):
			for k in 3:
				st.add_vertex(old[i + k])
	hill.mesh = st.commit()


## The dark moor under those mountains was one sheet all round, and lay over the low ground of the other zones
## (the Tithelands' river, Highcrown's gorge): only the parts north and east of them are kept.
func _moor_outside(moor: MeshInstance3D) -> void:
	var size := (moor.mesh as PlaneMesh).size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for r: Rect2 in [Rect2(-180.0, -size.y, 180.0 + size.x, size.y + 180.0), Rect2(OTHERS_X, 180.0, size.x - OTHERS_X, size.y - 180.0)]:
		var a := Vector3(r.position.x, 0, r.position.y)
		var b := Vector3(r.end.x, 0, r.position.y)
		var c := Vector3(r.end.x, 0, r.end.y)
		var d := Vector3(r.position.x, 0, r.end.y)
		for v: Vector3 in [a, b, c, a, c, d]:
			st.add_vertex(place.basis.inverse() * v)
	moor.mesh = st.commit()
