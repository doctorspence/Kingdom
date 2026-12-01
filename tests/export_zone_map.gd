extends Node
## Exports a top-down map picture of a zone for the owner to draw on (2048 x 2048 px, north
## up, no fog, daylight): a 50 m grid with coordinates (x east, z south, as in the layout files)
## and labels on the main places. Saves maps/<zone>_map.png in the project.
##   Godot --path . --script res://tests/run.gd -- export_zone_map highcrown
##   Godot --path . --script res://tests/run.gd -- export_zone_map sallow_mire

const PX := 2048

## Labels: [text, x, z]. Highcrown's numbers are the layout's own (metres, the v3/v4 layout: already scaled,
## no further x 0.9). The room names are the scene's names; docs/highcrown/HIGHCROWN_AS_BUILT*.png (made by
## tests/export_highcrown_asbuilt.gd) has the full labelled plans.
const LABELS := {
	"highcrown": [
		["SIEGE LINES", 0, 175], ["Great Gate", 0, 90], ["Gate Yard", 0, 70], ["OUTER BAILEY", 0, 30],
		["Barracks", -126, 40], ["Granary", -126, 9], ["Mess Hall", -88, 52], ["Stables", 90, 40], ["Armoury", 88, 5],
		["Smithy", 56, 70], ["Kennels", 104, 70], ["Rule Gate", 0, -6], ["INNER CASTLE", -30, -12],
		["Great Hall", 0, -47], ["Chapel", -59, -43], ["Noble Wing", 61, -45], ["Guard Quarters", -58, -85],
		["Commandery", 33, -21], ["Archive", -33, -68], ["KEEP", 0, -84], ["North Postern", 36, -108],
		["Cliff Path", 150, 60], ["Gorge Tower", 135, 26], ["Armoury Tower", 101, -5], ["Noble Tower", 75, -57],
		["Scarp Tower", -101, -79], ["Scarp Ledges", -108, -45], ["Midden", -128, -60], ["Westfoot", -144, 40],
		["North Ravine", -160, -116], ["Graves", -90, -29], ["Crown Water (gorge)", 190, -60],
		["to Tithelands", 121, 193], ["to Sallow Mire", 36, -145],
	],
	"sallow_mire": [
		["Postern Stair (arrival)", 0, 160], ["Old Causeway", -20, 100], ["Drowned Hamlet", -100, 60],
		["Peat Cuttings", 96, 96], ["Dark Ages war camp", 128, 36], ["Witch's Hut", 104, -40],
		["river Sallow", 0, -58], ["Sunken Chapel", -24, -116], ["Old Barrow", 60, -130],
		["to Highcrown", 0, 176],
	],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var zone := String(args[1]) if args.size() > 1 else "highcrown"
	if zone == "highcrown_underground":
		await _underground()
		return
	Net.world_scene = Net.ZONES[zone]
	var scene: Node = load(Net.ZONES[zone]).instantiate()
	scene.get_node(^"SpawnDirector").free()
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(scene)
	for i in 90:
		await get_tree().process_frame
	# Daylight, no fog, no HUD, no players.
	var dn := scene.get_node(^"DayNight")
	dn.set_process(false)
	var env: Environment = (scene.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.tonemap_exposure = 1.6
	var sun := scene.get_node(^"Sun") as DirectionalLight3D
	sun.light_energy = 1.6
	sun.rotation_degrees = Vector3(-60, 25, 0)
	sun.directional_shadow_max_distance = 600.0
	for n in [^"Mist", ^"Hud", ^"Vignette"]:
		var node := scene.get_node_or_null(n)
		if node:
			node.queue_free()
	for p in get_tree().get_nodes_in_group(&"player"):
		(p as Node3D).visible = false
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var size: float = terrain.size
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	cam.far = 1000.0
	cam.position = Vector3(0, 400, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	scene.add_child(cam)
	cam.make_current()
	_grid(scene, size)
	for l: Array in LABELS.get(zone, []):
		_label(scene, l[0], Vector3(l[1], 200, l[2]), 40 if String(l[0]).to_upper() == String(l[0]) else 30)
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://maps"))
	var path := ProjectSettings.globalize_path("res://maps/%s_map.png" % zone)
	vp.get_texture().get_image().save_png(path)
	print("RESULT saved ", path)
	get_tree().quit()


## A plan of Highcrown's underground drawn from highcrown_layout.gd: rooms and tunnels
## coloured by depth (light = near the surface, dark red = deepest), stairs marked, with
## the surface walls and buildings as faint outlines on top so you can see what is above.
func _underground() -> void:
	var L: Script = load("res://levels/highcrown/highcrown_layout.gd")
	var size := 460.0
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.09, 0.085, 0.08)
	root.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	cam.far = 1000.0
	cam.position = Vector3(0, 400, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	root.add_child(cam)
	cam.make_current()
	# The surface, faint: walls, halls, the keep.
	for w: Array in L.WALLS:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		_flat(root, (a + b) * 0.5, Vector2(w[3], a.distance_to(b)), atan2(b.x - a.x, b.y - a.y), Color(0.32, 0.31, 0.29), 1.0)
	for h: Array in L.HALLS:
		_flat(root, Vector2(h[1], h[2]), Vector2(h[4], h[5]), 0.0, Color(0.22, 0.21, 0.2), 0.5)
		_label(root, String(h[0]), Vector3(h[1], 200, h[2] - h[5] * 0.5 - 3.0), 18)
	_flat(root, L.KEEP, Vector2(L.KEEP_SIZE.x, L.KEEP_SIZE.z), 0.0, Color(0.22, 0.21, 0.2), 0.5)
	_label(root, "KEEP (above)", Vector3(L.KEEP.x, 200, L.KEEP.y - 16.0), 18)
	# The underground.
	for r: Array in L.ROOMS:
		_flat(root, Vector2(r[1], r[2]), Vector2(r[4], r[5]), 0.0, _depth_color(r[3]), 3.0)
		_label(root, "%s\n%d m" % [r[0], int(r[3])], Vector3(r[1], 200, r[2]), 24)
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var flat := Vector2(b.x - a.x, b.z - a.z)
			if flat.length() < 0.05:
				continue
			_flat(root, Vector2(a.x + b.x, a.z + b.z) * 0.5, Vector2(t[2], flat.length() + t[2]), atan2(flat.x, flat.y),
					_depth_color(minf(a.y, b.y)), 2.0 + i * 0.01)
			if absf(b.y - a.y) > 0.5:
				_label(root, "stairs %d→%d m" % [int(a.y), int(b.y)], Vector3((a.x + b.x) * 0.5 + 6.0, 200, (a.z + b.z) * 0.5), 16)
		var first: Vector3 = pts[0]
		_label(root, String(t[0]), Vector3(first.x + 4.0, 200, first.z - 4.0), 20)
	_label(root, "HIGHCROWN UNDERGROUND (plan from highcrown_layout.gd)   light = near the surface, dark red = deepest", Vector3(0, 200, -size * 0.5 + 14.0), 26)
	_grid(root, size)
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://maps"))
	var path := ProjectSettings.globalize_path("res://maps/highcrown_underground_map.png")
	vp.get_texture().get_image().save_png(path)
	print("RESULT saved ", path)
	get_tree().quit()


func _depth_color(y: float) -> Color:
	var t := clampf((12.0 - y) / 18.0, 0.0, 1.0)  # 12 m (bailey) .. -6 m (the depths)
	return Color(0.85, 0.78, 0.55).lerp(Color(0.55, 0.12, 0.1), t)


func _flat(parent: Node, center: Vector2, size: Vector2, yaw: float, color: Color, y: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, 0.2, size.y)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	mi.material_override = m
	mi.position = Vector3(center.x, y, center.y)
	mi.rotation.y = yaw
	parent.add_child(mi)


func _grid(parent: Node, size: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	var half := size * 0.5
	var v := -floorf(half / 50.0) * 50.0
	while v <= half:
		for along_x: bool in [true, false]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var w := 0.5 if v != 0.0 else 1.2
			bm.size = Vector3(size, 0.1, w) if along_x else Vector3(w, 0.1, size)
			mi.mesh = bm
			mi.material_override = mat
			mi.position = Vector3(0, 150, v) if along_x else Vector3(v, 150, 0)
			parent.add_child(mi)
		_label(parent, "x %d" % int(v), Vector3(v + 2, 200, -half + 6), 20)
		_label(parent, "z %d" % int(v), Vector3(-half + 10, 200, v - 3), 20)
		v += 50.0


func _label(parent: Node, text: String, pos: Vector3, font: int) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = font
	l.pixel_size = 0.1
	l.outline_size = 8
	l.modulate = Color(1, 0.95, 0.75)
	l.no_depth_test = true
	l.rotation_degrees = Vector3(-90, 0, 0)
	l.position = pos
	parent.add_child(l)
