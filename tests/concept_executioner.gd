extends SceneTree
## CONCEPT PICTURES ONLY: several looks for a town executioner mini boss, posed in the
## Blackthorn Vale square. Builds everything in memory; nothing in the game changes.
## Run (opens a window):
##   godot --path . -s tests/concept_executioner.gd -- <out folder> [scout | A,B,...]

const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Paint := preload("res://assets/characters/bandit/bandit_paint.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const Hair := preload("res://assets/characters/bandit/bandit_hair.gd")
const Clothes := preload("res://assets/characters/bandit/bandit_clothes.gd")
const Armor := preload("res://assets/characters/bandit/bandit_armor.gd")
const RIG := "res://assets/characters/mannequin/UAL1_Standard.glb"

## Town square, in the zone map's metres.
const SPOT := Vector2(101.0, 183.5)

const BLACK := Color(0.075, 0.068, 0.064)
const OXBLOOD := Color(0.30, 0.045, 0.035)

## size = height scale, bulk = extra width. extras are built below.
const LOOKS := {
	"A": {"name": "A - The Engraving", "size": 1.22, "bulk": 1.04, "hood": "sack", "axe": "bearded",
		"sleeves": [], "forearms": {}, "pauldrons": [], "vest": false, "extras": ["rags", "cuffs"],
		"colors": {"tunic": Color(0.115, 0.100, 0.090), "tunic_skirt": Color(0.110, 0.095, 0.085),
			"trousers": Color(0.135, 0.120, 0.105), "hood": BLACK, "wrap": Color(0.62, 0.58, 0.48)}},
	"B": {"name": "B - Bare-armed Butcher", "size": 1.28, "bulk": 1.24, "hood": "sack", "axe": "cleaver",
		"tunic": "bare_torso", "skirt": false, "sleeves": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "pauldrons": [],
		"vest": false, "extras": ["apron", "crossbelts"],
		"colors": {"trousers": Color(0.14, 0.105, 0.080), "hood": Color(0.16, 0.095, 0.060), "vest": Color(0.20, 0.115, 0.075)}},
	"C": {"name": "C - The Red Hood", "size": 1.24, "bulk": 1.12, "hood": "peaked", "axe": "crescent",
		"sleeves": [1.0, -1.0], "forearms": {1.0: "bracer", -1.0: "bracer"}, "pauldrons": [1.0], "vest": true, "extras": [],
		"colors": {"hood_up": OXBLOOD, "cowl": OXBLOOD, "hood_edge": Color(0.16, 0.02, 0.02), "mask": BLACK,
			"tunic": Color(0.13, 0.085, 0.060), "tunic_skirt": OXBLOOD, "sleeve": Color(0.10, 0.085, 0.078),
			"trousers": Color(0.09, 0.08, 0.075), "vest": Color(0.17, 0.095, 0.060)}},
	"D": {"name": "D - White Knights' Headsman", "size": 1.25, "bulk": 1.14, "hood": "sack", "axe": "crescent",
		"sleeves": [1.0, -1.0], "forearms": {1.0: "bracer", -1.0: "bracer"}, "pauldrons": [1.0, -1.0], "plate": true,
		"vest": false, "tunic": "mail", "skirt_style": "mail_skirt", "extras": ["tabard"],
		"colors": {"hood": BLACK, "sleeve": Color(0.22, 0.21, 0.20), "trousers": Color(0.12, 0.11, 0.10),
			"surcoat": Color(0.60, 0.56, 0.47), "lip": Color(0.40, 0.04, 0.03)}},
	"E": {"name": "E - Iron Mask", "size": 1.30, "bulk": 1.20, "hood": "sack", "axe": "double",
		"sleeves": [], "forearms": {1.0: "bracer", -1.0: "bracer"}, "pauldrons": [1.0, -1.0], "plate": true, "vest": true,
		"extras": ["ironmask", "apron", "chains"],
		"colors": {"tunic": Color(0.085, 0.078, 0.072), "tunic_skirt": Color(0.09, 0.08, 0.07), "hood": BLACK,
			"vest": Color(0.11, 0.072, 0.050), "trousers": Color(0.10, 0.09, 0.08)}},
	"F": {"name": "F - The Gaunt Hangman", "size": 1.38, "bulk": 0.90, "hood": "tall", "axe": "long",
		"sleeves": [1.0, -1.0], "forearms": {1.0: "wrap", -1.0: "wrap"}, "pauldrons": [], "vest": false, "cloak": true,
		"extras": ["noose"],
		"colors": {"tunic": Color(0.10, 0.095, 0.092), "tunic_skirt": Color(0.085, 0.08, 0.078), "sleeve": Color(0.11, 0.10, 0.095),
			"cloak": Color(0.060, 0.055, 0.055), "hood": Color(0.085, 0.078, 0.072), "trousers": Color(0.07, 0.065, 0.062)}},
	"G": {"name": "G - Sackcloth Penitent", "size": 1.26, "bulk": 1.16, "hood": "burlap", "axe": "bearded",
		"sleeves": [], "forearms": {1.0: "wrap", -1.0: "wrap"}, "pauldrons": [], "vest": false, "extras": ["rope", "rags"],
		"colors": {"tunic": Color(0.33, 0.265, 0.170), "tunic_skirt": Color(0.30, 0.235, 0.150), "hood": Color(0.45, 0.365, 0.235),
			"trousers": Color(0.17, 0.135, 0.095), "wrap": Color(0.36, 0.29, 0.19)}},
	"H": {"name": "H - The Magistrate's Axe", "size": 1.22, "bulk": 1.06, "hood": "deep", "axe": "long",
		"sleeves": [1.0, -1.0], "forearms": {1.0: "bracer", -1.0: "bracer"}, "pauldrons": [], "vest": true, "cloak": true,
		"extras": ["chains"],
		"colors": {"hood_up": BLACK, "cowl": BLACK, "hood_edge": Color(0.36, 0.27, 0.11), "mask": BLACK, "cloak": BLACK,
			"tunic": Color(0.11, 0.07, 0.12), "tunic_skirt": Color(0.12, 0.075, 0.13), "sleeve": Color(0.08, 0.07, 0.08),
			"vest": Color(0.09, 0.07, 0.06), "trousers": Color(0.08, 0.07, 0.07), "iron": Color(0.45, 0.34, 0.14)}},
}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var mode: String = args[1] if args.size() > 1 else ",".join(LOOKS.keys())
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(820, 1040)
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 180:
		await physics_frame
	var camera := Camera3D.new()
	camera.fov = 38.0
	camera.far = 1500.0
	root.add_child(camera)
	camera.make_current()
	for n in scene.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for p in get_nodes_in_group(&"local_player"):
		(p as Node3D).visible = false
		(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		(p as Node3D).global_position += Vector3(0, -50, 0)
	for n in scene.find_children("*", "Terrain3D", true, false):
		n.set_camera(camera)

	var at := Vector3(SPOT.x - 180.0, 60.0, 180.0 - SPOT.y)
	var space := camera.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 120.0))
	at.y = hit.position.y if hit else 10.0

	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.90, 0.78)
	fill.light_energy = 2.4
	fill.omni_range = 11.0
	root.add_child(fill)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.62, 0.72, 0.95)
	rim.light_energy = 2.6
	rim.omni_range = 6.0
	root.add_child(rim)

	if mode == "scout":
		var fig := _figure(LOOKS["A"])
		root.add_child(fig)
		for i in 8:
			var yaw := TAU * i / 8.0
			await _shoot(camera, fill, rim, fig, at, yaw, 7.5, out.path_join("scout_%d.png" % i))
		quit()
		return

	var yaw_arg := float(args[2]) if args.size() > 2 else 0.0
	if mode.begins_with("detail:"):
		var key := mode.trim_prefix("detail:")
		var fig := _figure(LOOKS[key])
		root.add_child(fig)
		var yaw := deg_to_rad(yaw_arg)
		var size: float = LOOKS[key].size
		# name, camera (side, height, distance), look at (side, height), how far he is turned
		for v in [["front", 0.3, 1.5, 5.0, 0.0, 1.15, 0.0], ["mask", 0.35, 1.78 * size, 1.25, 0.0, 1.66 * size, 0.0],
				["chest", 0.5, 1.6, 2.2, -0.15, 1.45, 0.0], ["axe", -0.3, 1.15, 2.1, -0.62, 0.45, 0.0],
				["side", 0.3, 1.5, 5.0, 0.0, 1.15, 75.0], ["back", 0.3, 1.5, 5.0, 0.0, 1.15, 180.0]]:
			var fwd := Vector3(sin(yaw), 0, cos(yaw))
			var across := Vector3(fwd.z, 0, -fwd.x)
			fig.position = at
			fig.rotation.y = yaw + deg_to_rad(v[6])
			camera.look_at_from_position(at + fwd * v[3] + across * (v[4] + v[1]) + Vector3(0, v[2], 0), at + across * v[4] + Vector3(0, v[5], 0))
			fill.position = at + fwd * 2.4 - across * 1.4 + Vector3(0, 3.0, 0)
			rim.position = at - fwd * 1.6 + across * 1.4 + Vector3(0, 2.8, 0)
			for i in 70:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("detail_%s_%s.png" % [key, v[0]]))
		quit()
		return
	for key in mode.split(","):
		var look: Dictionary = LOOKS[key]
		var fig := _figure(look)
		root.add_child(fig)
		await _shoot(camera, fill, rim, fig, at, deg_to_rad(yaw_arg), 5.4, out.path_join("executioner_%s.png" % key))
		print("shot ", look.name)
		fig.queue_free()
		await process_frame
	quit()


## Stands the figure at `at` facing `yaw`, with the camera in front of it.
func _shoot(camera: Camera3D, fill: Light3D, rim: Light3D, fig: Node3D, at: Vector3, yaw: float, dist: float, path: String) -> void:
	fig.position = at
	fig.rotation.y = yaw
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(fwd.z, 0, -fwd.x)
	camera.look_at_from_position(at + fwd * dist + side * 0.9 + Vector3(0, 1.25, 0), at + Vector3(0, 1.12, 0))
	fill.position = at + fwd * 2.6 - side * 1.6 + Vector3(0, 3.0, 0)
	rim.position = at - fwd * 1.6 + side * 1.4 + Vector3(0, 2.8, 0)
	for i in 70:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


# ------------------------------------------------------------------ the figure

func _figure(look: Dictionary) -> Node3D:
	var fig := Node3D.new()
	var rig: Node3D = (load(RIG) as PackedScene).instantiate()
	rig.scale = Vector3(look.bulk, 1.0, look.bulk) * float(look.size)
	fig.add_child(rig)
	var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	for old in rig.find_children("*", "MeshInstance3D", true, false):
		(old as MeshInstance3D).visible = false

	var m = Mesh_.new()
	_dress(m, look)
	var atlas := 1024
	m.pack(atlas)
	var mat := _paint(m, atlas, false, look.colors)
	m.scale_bone("Head", Body.HEAD_PIVOT, Body.HEAD_SCALE)
	var bones := {}
	var skin := Skin.new()
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
		skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
		skin.set_bind_name(i, sk.get_bone_name(i))
	var meshes: Dictionary = m.meshes(atlas, mat, bones)
	for group in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[group]
		mi.skin = skin
		sk.add_child(mi)
		mi.skeleton = NodePath("..")

	var anim: AnimationPlayer = rig.find_children("*", "AnimationPlayer", true, false)[0]
	anim.play(&"Idle")
	anim.speed_scale = 0.0

	# the axe, planted on a chopping block, and both hands resting on the end of the haft
	var long: bool = look.axe == "long"
	var size: float = look.size
	var head := Vector3(-0.42 * look.bulk, 0.46, 0.30) * size
	var butt := Vector3(-0.07, 1.36 if long else 1.22, 0.30) * size
	var dir := (butt - head).normalized()
	var a = Mesh_.new()
	_axe(a, look.axe, head.distance_to(butt) / size)
	_block(a)
	a.pack(512)
	var amat := _paint(a, 512, true, {})
	amat.metallic = 0.15
	amat.roughness = 0.7
	var parts: Dictionary = a.meshes(512, amat)
	var axe := MeshInstance3D.new()
	axe.mesh = parts["Axe"]
	var z := (Vector3.BACK - dir * dir.dot(Vector3.BACK)).normalized()
	axe.transform = Transform3D(Basis(dir.cross(z), dir, z).scaled_local(Vector3.ONE * size), head)
	fig.add_child(axe)
	var block := MeshInstance3D.new()
	block.mesh = parts["Block"]
	block.scale = Vector3.ONE * size
	block.position = Vector3(head.x - 0.23 * size, 0.0, head.z)
	fig.add_child(block)

	var pose := Pose.new()
	pose.fig = fig
	pose.hand_r = butt - dir * 0.03 * size + Vector3(-0.015, 0.02, -0.01)
	pose.hand_l = butt - dir * 0.15 * size + Vector3(0.015, 0.0, 0.02)
	pose.haft = dir
	pose.stance = 0.21 * float(look.bulk) * size
	sk.add_child(pose)
	return fig


func _paint(m, atlas: int, separate: bool, colors: Dictionary) -> StandardMaterial3D:
	var img: Image = Paint.bake(m, atlas, separate, _with_boots(colors), separate)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.95
	mat.metallic_specular = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _with_boots(colors: Dictionary) -> Dictionary:
	var c := {"boot": Color(0.11, 0.075, 0.050), "boot_cuff": Color(0.14, 0.095, 0.062), "boot_foot": Color(0.10, 0.068, 0.045)}
	c.merge(colors, true)
	return c


func _dress(m, look: Dictionary) -> void:
	var o := {"hair": "none", "beard": false, "hood": false, "mask": false, "cloak": look.get("cloak", false),
		"cowl": "none", "vest": look.vest, "laces": false, "straps": "single", "patches": true, "quiver": false,
		"pauldrons": look.pauldrons, "forearms": look.forearms, "colors": look.colors,
		"pauldron_style": "plate" if look.get("plate", false) else "pauldron"}
	Body.build(m, o)
	m.group = "Clothing"
	Clothes._tunic(m, look.get("tunic", "tunic"))
	if look.get("skirt", true):
		Clothes._skirt(m, look.get("skirt_style", "tunic_skirt"))
	Clothes._trousers(m)
	for s in [1.0, -1.0]:
		if s in look.sleeves:
			Clothes._sleeve(m, s)
		Clothes._leg(m, s)
		Clothes._boot(m, s, "cuffed")
	if o.cloak:
		Clothes._cloak(m)
	match look.hood:
		"peaked", "deep":
			Clothes._hood(m, false, look.hood)
			Clothes._mask(m)
		_:
			_sack_hood(m, look.hood)
	Armor.build(m, o)
	m.group = "Clothing"
	for e: String in look.extras:
		match e:
			"rags": _rags(m)
			"cuffs": _cuffs(m)
			"apron": _panel(m, "vest", 1.30, 0.55, 0.135, 0.215, 1.0, 0.030)
			"tabard": _tabard(m)
			"crossbelts": _crossbelts(m)
			"chains": _chains(m)
			"ironmask": _iron_mask(m)
			"noose": Clothes._noose(m)
			"rope": _rope_belt(m)


## The executioner's hood: a sack over the whole head with two ragged eye holes.
## "sack" = the engraving's pointed hood, "tall" = a long drooping point, "burlap" = lumpy and tied.
func _sack_hood(m, kind: String) -> void:
	var tip_h: float = {"sack": 2.01, "tall": 2.13, "burlap": 1.90}[kind]
	# [height, half width, front z, back z]
	var rows := [
		[1.455, 0.235, 0.180, -0.215], [1.505, 0.168, 0.150, -0.180], [1.560, 0.104, 0.128, -0.140], [1.620, 0.100, 0.136, -0.135],
		[1.700, 0.106, 0.142, -0.140], [1.775, 0.100, 0.130, -0.140], [1.840, 0.078, 0.092, -0.128],
		[lerpf(1.84, tip_h, 0.55), 0.040, 0.020, -0.105],
	]
	var n := 14
	var rings := []
	for i in rows.size():
		var r: Array = rows[i]
		var ring := []
		for k in n:
			var a := TAU * k / n
			var cz: float = (r[2] + r[3]) * 0.5
			var fold := 1.0 + (0.05 if k % 2 == 0 else -0.02) * (2.0 if i < 2 else 1.0)
			if kind == "burlap" and i > 2:
				fold += sin(k * 2.7 + i * 1.9) * 0.07
			var p := Vector3(sin(a) * r[1] * fold, r[0], cz + cos(a) * (r[2] - cz) * fold)
			if i == 0 and k % 2 == 1:
				p.y -= 0.035
			ring.append(p)
		rings.append(ring)
	var w := func(q: Vector3) -> Dictionary:
		if q.y < 1.52:
			return Clothes.cowl_weights(q)
		if q.y < 1.57:
			return {"spine_03": 0.3, "neck_01": 0.4, "Head": 0.3}
		return {"Head": 1.0}
	m.loft("hood", rings, w, {"inside": Vector3(0, 1.6, -0.02)})
	var tip := Vector3(0.0, tip_h, -0.130 if kind != "tall" else -0.200)
	var top: Array = rings[rings.size() - 1]
	for k in n:
		m.poly("hood", [top[k], top[(k + 1) % n], tip], {"Head": 1.0}, Vector3(0, 1.84, -0.05))
	var head := {"Head": 1.0}
	for s in [1.0, -1.0]:
		var c := Vector3(s * 0.036, 1.692, 0.1475)
		var hole := []
		for k in 8:
			var a := TAU * k / 8
			hole.append(c + Vector3(cos(a) * 0.022, sin(a) * 0.012 + s * cos(a) * 0.004, -absf(cos(a)) * 0.004))
		m.poly("hood_lining", hole, head, c + Vector3.BACK * 0.05)
	# a seam down the front, and the tie round the neck
	m.bar("trim", Vector3(0, 1.66, 0.149), Vector3(0, 1.56, 0.136), 0.006, 0.004, Vector3.BACK, head)
	var tie: Array = rings[2]
	for k in n:
		m.bar("rope" if kind == "burlap" else "strap", tie[k] * Vector3(1.04, 1, 1.04), tie[(k + 1) % n] * Vector3(1.04, 1, 1.04),
				0.016, 0.012, tie[k] - Vector3(0, tie[k].y, 0), {"neck_01": 0.5, "spine_03": 0.5})


## A hanging cloth or leather panel on the front (side 1) or back (-1) of the body.
func _panel(m, style: String, top: float, low: float, top_w: float, low_w: float, side: float, margin: float) -> void:
	var rings := []
	var steps := 8
	for i in steps + 1:
		var y := lerpf(top, low, float(i) / steps)
		var hw := lerpf(top_w, low_w, float(i) / steps)
		var ring := []
		for k in 7:
			var x := lerpf(-hw, hw, k / 6.0)
			var p: Vector3 = preload("res://assets/characters/bandit/bandit_shape.gd").torso_face(x, maxf(y, 0.98), side, margin)
			p.x = x
			p.y = y
			if y < 0.98:
				p.z += side * (0.98 - y) * 0.12
			if i == steps and k % 2 == 1:
				p.y += 0.06
			ring.append(p)
		rings.append(ring)
	var w := func(q: Vector3) -> Dictionary:
		return Clothes.skirt_weights(q) if q.y < 1.0 else preload("res://assets/characters/bandit/bandit_shape.gd").torso_weights(q)
	m.loft(style, rings, w, {"closed": false, "inside": Vector3(0, 1.0, 0)})


func _tabard(m) -> void:
	for side in [1.0, -1.0]:
		_panel(m, "surcoat", 1.47, 0.56, 0.120, 0.170, side, 0.032)
	# a red cross on the breast
	var w := {"spine_03": 0.6, "spine_02": 0.4}
	m.bar("lip", Vector3(0, 1.42, 0.178), Vector3(0, 1.14, 0.152), 0.050, 0.010, Vector3.BACK, w)
	m.bar("lip", Vector3(-0.095, 1.335, 0.177), Vector3(0.095, 1.335, 0.177), 0.050, 0.010, Vector3.BACK, w)


## The pale rags hanging out over the belt in the engraving.
func _rags(m) -> void:
	var n := 20
	var a_ring := []
	var b_ring := []
	for k in n:
		var a := TAU * k / n
		a_ring.append(Vector3(sin(a) * 0.178, 1.035, -0.005 + cos(a) * 0.138))
		var drop := 0.075 + (0.055 if k % 2 == 0 else 0.0) + (0.03 if k % 5 == 0 else 0.0)
		b_ring.append(Vector3(sin(a) * 0.215, 1.035 - drop, -0.005 + cos(a) * 0.175))
	m.loft("wrap", [a_ring, b_ring], {"pelvis": 1.0}, {"inside": Vector3(0, 0.9, 0)})


## Rolled-back sleeves: a thick roll above each elbow.
func _cuffs(m) -> void:
	for s in [1.0, -1.0]:
		var bone := "upperarm_l" if s > 0.0 else "upperarm_r"
		var rings := []
		for r in [[0.175, 0.066], [0.26, 0.072], [0.33, 0.076], [0.385, 0.056]]:
			rings.append(Mesh_.ring(Vector3(s * r[0], 1.455, -0.050), Vector3.UP, Vector3.BACK, r[1], r[1], 9))
		m.loft("tunic", rings, {bone: 1.0})


func _crossbelts(m) -> void:
	var w := {"spine_03": 0.5, "spine_02": 0.5}
	for s in [1.0, -1.0]:
		m.bar("strap", Vector3(s * 0.165, 1.46, 0.125), Vector3(0, 1.28, 0.178), 0.050, 0.014, Vector3.BACK, w)
		m.bar("strap", Vector3(0, 1.28, 0.178), Vector3(-s * 0.135, 1.08, 0.135), 0.050, 0.014, Vector3.BACK, w)
	m.box("iron", Vector3(0, 1.28, 0.192), Vector3(0.075, 0.075, 0.012), w)


func _chains(m) -> void:
	var w := {"spine_03": 0.5, "spine_02": 0.5}
	var path := [Vector3(0.19, 1.47, 0.11), Vector3(0.09, 1.36, 0.185), Vector3(-0.02, 1.24, 0.170), Vector3(-0.11, 1.12, 0.165), Vector3(-0.16, 1.05, 0.12)]
	for i in path.size() - 1:
		for j in 4:
			var p: Vector3 = (path[i] as Vector3).lerp(path[i + 1], j / 4.0)
			var q: Vector3 = (path[i] as Vector3).lerp(path[i + 1], (j + 0.8) / 4.0)
			var across := (q - p).cross(Vector3.BACK).normalized() * (0.016 if j % 2 == 0 else 0.004)
			m.bar("iron", p + across, q + across, 0.008, 0.012, Vector3.BACK, w)
			m.bar("iron", p - across, q - across, 0.008, 0.012, Vector3.BACK, w)


## A riveted iron plate strapped over the hood: eye slit and breathing holes.
func _iron_mask(m) -> void:
	var rings := []
	for r in [[1.775, 0.092, 0.150], [1.715, 0.112, 0.170], [1.640, 0.106, 0.172], [1.565, 0.060, 0.152]]:
		var ring := []
		for k in 9:
			var a := lerpf(-1.25, 1.25, k / 8.0)
			ring.append(Vector3(sin(a) * r[1], r[0], lerpf(0.02, r[2], cos(a))))
		rings.append(ring)
	var head := {"Head": 1.0}
	m.loft("plate", rings, head, {"closed": false, "inside": Vector3(0, 1.66, -0.02)})
	for s in [1.0, -1.0]:
		m.box("hood_lining", Vector3(s * 0.040, 1.700, 0.174), Vector3(0.052, 0.016, 0.006), head)
		for j in 3:
			m.box("hood_lining", Vector3(s * (0.016 + j * 0.018), 1.615, 0.170 - j * 0.008), Vector3(0.008, 0.040, 0.006), head)
		for y in [1.755, 1.655, 1.590]:
			m.box("iron", Vector3(s * 0.066, y, 0.156), Vector3(0.014, 0.014, 0.014), head)
	m.bar("iron", Vector3(0, 1.79, 0.150), Vector3(0, 1.57, 0.158), 0.018, 0.012, Vector3(0, 0, 1), head)


func _rope_belt(m) -> void:
	var w := {"pelvis": 0.6, "spine_02": 0.4}
	var n := 16
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		for y in [1.055, 1.090]:
			m.bar("rope", Vector3(sin(a) * 0.180, y, -0.004 + cos(a) * 0.140), Vector3(sin(b) * 0.180, y, -0.004 + cos(b) * 0.140),
					0.026, 0.026, Vector3.UP, w)
	for x in [0.05, 0.085]:
		m.bar("rope", Vector3(x, 1.06, 0.145), Vector3(x + 0.02, 0.74 + x, 0.175), 0.022, 0.022, Vector3.BACK, {"pelvis": 1.0})


# ------------------------------------------------------------------ axe and block

## A flat blade cut from an outline in the XY plane.
func _plate(m, style: String, pts: Array, thick: float) -> void:
	var front := []
	var back := []
	var mid := Vector2.ZERO
	for p: Vector2 in pts:
		mid += p / pts.size()
	for p: Vector2 in pts:
		front.append(Vector3(p.x, p.y, thick * 0.5))
		back.append(Vector3(p.x, p.y, -thick * 0.5))
	var c := Vector3(mid.x, mid.y, 0)
	m.poly(style, front, {}, c)
	m.poly(style, back, {}, c)
	for i in pts.size():
		var j := (i + 1) % pts.size()
		m.poly(style, [front[i], front[j], back[j], back[i]], {}, c)


## The axe, in its own space: head at the origin, haft running up +Y, blade toward -X.
func _axe(m, kind: String, length: float) -> void:
	m.group = "Axe"
	var rings := []
	for r in [[-0.08, 0.020], [0.0, 0.028], [0.20, 0.022], [length * 0.6, 0.021], [length - 0.04, 0.024], [length, 0.034], [length + 0.035, 0.020]]:
		rings.append(Mesh_.ring(Vector3(0, r[0], 0), Vector3.RIGHT, Vector3.BACK, r[1], r[1], 8))
	m.loft("haft", rings, {}, {"cap_start": true, "cap_end": true})
	for i in 7:
		var y := length - 0.30 + i * 0.038
		m.loft("grip", [Mesh_.ring(Vector3(0, y, 0), Vector3.RIGHT, Vector3.BACK, 0.028, 0.028, 8),
				Mesh_.ring(Vector3(0, y + 0.030, 0), Vector3.RIGHT, Vector3.BACK, 0.028, 0.028, 8)], {})
	m.box("iron", Vector3(0, 0.07, 0), Vector3(0.068, 0.16, 0.058), {})
	match kind:
		"bearded", "long":
			_plate(m, "plate", [Vector2(-0.02, 0.14), Vector2(-0.20, 0.19), Vector2(-0.25, 0.02), Vector2(-0.21, -0.16),
					Vector2(-0.12, -0.07), Vector2(-0.02, 0.01)], 0.022)
			_plate(m, "axe_edge", [Vector2(-0.20, 0.19), Vector2(-0.245, 0.20), Vector2(-0.295, 0.02), Vector2(-0.245, -0.18),
					Vector2(-0.21, -0.16), Vector2(-0.25, 0.02)], 0.009)
			_plate(m, "plate", [Vector2(0.02, 0.11), Vector2(0.11, 0.075), Vector2(0.02, 0.035)], 0.030)
			if kind == "long":
				_plate(m, "axe_edge", [Vector2(-0.018, -0.07), Vector2(0.018, -0.07), Vector2(0.0, -0.25)], 0.016)
		"crescent", "double":
			for s in ([-1.0, 1.0] if kind == "double" else [-1.0]):
				_plate(m, "plate", [Vector2(s * 0.02, 0.12), Vector2(s * 0.12, 0.14), Vector2(s * 0.22, 0.27), Vector2(s * 0.27, 0.07),
						Vector2(s * 0.22, -0.16), Vector2(s * 0.12, -0.02), Vector2(s * 0.02, 0.02)], 0.022)
				_plate(m, "axe_edge", [Vector2(s * 0.22, 0.27), Vector2(s * 0.29, 0.24), Vector2(s * 0.325, 0.06), Vector2(s * 0.28, -0.13),
						Vector2(s * 0.22, -0.16), Vector2(s * 0.27, 0.07)], 0.009)
		"cleaver":
			_plate(m, "plate", [Vector2(-0.02, 0.19), Vector2(-0.27, 0.22), Vector2(-0.29, -0.13), Vector2(-0.10, -0.13), Vector2(-0.02, -0.02)], 0.028)
			_plate(m, "axe_edge", [Vector2(-0.27, 0.22), Vector2(-0.33, 0.20), Vector2(-0.35, -0.12), Vector2(-0.29, -0.13)], 0.010)


## The headsman's block: a split oak stump with an iron band.
func _block(m) -> void:
	m.group = "Block"
	var rings := []
	for r in [[0.0, 0.255], [0.08, 0.225], [0.34, 0.215], [0.40, 0.225]]:
		rings.append(Mesh_.ring(Vector3(0, r[0], 0), Vector3.RIGHT, Vector3.BACK, r[1], r[1], 11))
	m.loft("timber", rings, {}, {"cap_end": true, "cap_style": "wood"})
	var band := []
	for y in [0.27, 0.32]:
		band.append(Mesh_.ring(Vector3(0, y, 0), Vector3.RIGHT, Vector3.BACK, 0.224, 0.224, 11))
	m.loft("iron_rim", band, {})


## Stands the figure with its feet apart and both hands on the haft (two-bone reach).
class Pose extends SkeletonModifier3D:
	var fig: Node3D
	var hand_r: Vector3
	var hand_l: Vector3
	var haft: Vector3
	var stance := 0.25

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		var to := sk.global_transform.affine_inverse() * fig.global_transform
		var b := to.basis.orthonormalized()
		var right := b * Vector3.RIGHT   # the figure's own left is +X
		var up := b * Vector3.UP
		var fwd := b * Vector3.BACK
		for s in [1.0, -1.0]:
			var side := "l" if s > 0.0 else "r"
			var foot := sk.find_bone("foot_" + side)
			var here := sk.get_bone_global_pose(foot)
			var local := to.affine_inverse() * here.origin
			local.x = s * stance
			local.z = 0.02
			_reach(sk, "thigh_" + side, "calf_" + side, "foot_" + side, to * local, fwd)
			var after := sk.get_bone_global_pose(foot)
			after.basis = here.basis
			sk.set_bone_global_pose(foot, after)
		for s in [1.0, -1.0]:
			var side := "l" if s > 0.0 else "r"
			var along := (b * haft).normalized()
			# fingers wrap across the haft, from the hand's own side
			var fingers: Vector3 = (-right * s + fwd * 0.25).normalized()
			fingers = (fingers - along * fingers.dot(along)).normalized()
			var thumb: Vector3 = along if s < 0.0 else -along
			var target: Vector3 = to * (hand_l if s > 0.0 else hand_r)
			var pole: Vector3 = (right * s - up * 0.35 - fwd * 0.25).normalized()
			_reach(sk, "upperarm_" + side, "lowerarm_" + side, "hand_" + side, target - fingers * 0.07 - fwd * 0.02, pole)
			var h := sk.find_bone("hand_" + side)
			var pose := sk.get_bone_global_pose(h)
			pose.basis = Basis(fingers.cross(thumb).normalized(), fingers, thumb).orthonormalized()
			sk.set_bone_global_pose(h, pose)

	func _reach(sk: Skeleton3D, top: String, mid: String, end: String, target: Vector3, pole: Vector3) -> void:
		var i := sk.find_bone(top)
		var j := sk.find_bone(mid)
		var k := sk.find_bone(end)
		var s := sk.get_bone_global_pose(i).origin
		var e := sk.get_bone_global_pose(j).origin
		var w := sk.get_bone_global_pose(k).origin
		var a := s.distance_to(e)
		var c := e.distance_to(w)
		var to := target - s
		var d := clampf(to.length(), absf(a - c) * 1.01, (a + c) * 0.998)
		var u := to.normalized()
		var cs := clampf((a * a + d * d - c * c) / (2.0 * a * d), -1.0, 1.0)
		var n := (pole - u * pole.dot(u)).normalized()
		var bend := s + u * a * cs + n * a * sqrt(1.0 - cs * cs)
		_aim(sk, i, e - s, bend - s)
		e = sk.get_bone_global_pose(j).origin
		w = sk.get_bone_global_pose(k).origin
		_aim(sk, j, w - e, s + u * d - e)

	func _aim(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
		var pose := sk.get_bone_global_pose(bone)
		pose.basis = Basis(Quaternion(from.normalized(), to.normalized())) * pose.basis
		sk.set_bone_global_pose(bone, pose)
