extends "res://tools/build_martial.gd"
## Builds the Mystic's and the Vanguard's HD looks: draped cloth from tools/martial/classes/finish.py, on the Martial's body,
## with his boots; the Vanguard wears the ring mail, forearm plates and mail hose of the game's own mail armor underneath.
##   Godot_console --headless --path . --script res://tools/build_class_look.gd -- <folder with robe.json, coat.json>
## New pictures in assets/characters/hero/cloth/ need an --import first.

const OUT := "res://assets/characters/hero/cloth/"
const HAUBERK := "res://assets/equipment/Armor/NormanMail/norman_hauberk.scn"
const HOSE := "res://assets/equipment/Armor/NormanMail/norman_hose.scn"
const CLOTHS := {
	"wool": {"weave": "habit", "color": Color("75634c"), "worn": Color("9c8a70"), "dirt": Color("3a2e21"), "stains": 0.24, "weave_size": 0.13, "fuzz": 0.14, "bump": 0.8, "tuck": 0.05},
	"linen": {"weave": "linen", "color": Color("9a8f78"), "worn": Color("bdb39d"), "dirt": Color("4a3d2d"), "stains": 0.36, "weave_size": 0.10, "fuzz": 0.06, "bump": 0.35, "tuck": -0.022},
	"shirt": {"weave": "linen", "color": Color("8a7a62"), "worn": Color("a99a80"), "dirt": Color("443726"), "stains": 0.3, "weave_size": 0.10, "fuzz": 0.06, "bump": 0.35},
	"wood": {"weave": "wool", "color": Color("4a3222"), "worn": Color("7a5a3e"), "dirt": Color("22170f"), "stains": 0.2, "weave_size": 0.30, "fuzz": 0.0, "bump": 0.15, "tuck": 0.05},
	"rope": {"weave": "wool", "color": Color("9a8258"), "worn": Color("b7a27a"), "dirt": Color("4d3c26"), "stains": 0.15, "weave_size": 0.06, "fuzz": 0.3},
}

var _info: Dictionary
var _bind: Skin


func _run() -> void:
	_robe_tucks()
	var from: String = OS.get_cmdline_user_args()[0]
	_bind = _skin()
	var mats := {}
	for k: String in CLOTHS:
		mats[k] = _cloth(k)
	for look: Array in [["robe", "mystic", "wool"], ["coat", "vanguard", "linen"]]:
		_info = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + look[0] + ".json"))
		_bin = FileAccess.get_file_as_bytes(from + "/" + look[0] + ".bin")
		var root := Node3D.new()
		root.name = "Hero" + String(look[1]).capitalize()
		var body: Node = (load(DIR + "hero_martial.scn") as PackedScene).instantiate()
		for n: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if n.name == "boots" and look[1] == "vanguard":
				_cut(root, "boots", [n.mesh], func(c: Vector3, _s: String) -> bool: return c.y < 0.135)   # the mail hose comes down over them
			elif String(n.name).begins_with("bare_") or n.name == "boots" or (look[1] == "mystic" and String(n.name) in ["trousers", "trousers_top", "leg_wraps"]):
				_piece(root, n.name, _tuckable(n.mesh) if n.name == "leg_wraps" else n.mesh)
		body.free()
		_draped(root, look[0], "cloth", mats[look[2]])
		_draped(root, "rope", "rope", mats["rope"])
		if look[1] == "mystic":
			_draped(root, "undersleeves", "under", mats["shirt"])
			_draped(root, "cross", "wood", mats["wood"])
			for hood: Array in [["hood", "hood_up"], ["hood_down", "hood_down"]]:
				_info = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + hood[1] + ".json"))
				_bin = FileAccess.get_file_as_bytes(from + "/" + hood[1] + ".bin")
				_draped(root, hood[0], "cloth", mats["wool"])
		# below the rope the coat is a piece of its own, so that it can come off when leg armor goes on; the loose habit keeps
		# a hand's breadth of cloth that hangs over the armor's waist
		var low := 0.955 if look[1] == "mystic" else 1.016
		var whole := [root.get_node(look[0]), root.get_node("rope")]
		var meshes := whole.map(func(n: MeshInstance3D) -> Mesh: return n.mesh)
		for n: Node in whole:
			root.remove_child(n)
			n.free()
		_cut(root, look[0], [meshes[0]], func(c: Vector3, _s: String) -> bool: return c.y > low)
		_cut(root, "rope", [meshes[1]], func(c: Vector3, _s: String) -> bool: return c.y > 1.016)
		_cut(root, "skirt", meshes, func(c: Vector3, s: String) -> bool: return c.y <= (1.016 if s == "rope" else low))
		if look[1] == "vanguard":
			_draped(root, "collar", "steel", _steel())
			# the shirt of rings: neck, sleeves and skirt; the forearm plates over their quilted sleeve
			_cut_out(root, "mail", HAUBERK, func(c: Vector3, s: String) -> bool: return absf(c.x) > 0.4 or (s == "knightmail" and ((absf(c.x) > 0.185 and c.y > 1.26) or c.y > 1.475)))
			_cut_out(root, "hose", HOSE, func(_c: Vector3, _s: String) -> bool: return true)
			_under_cloth(root.get_node("hose"))
		var total := 0
		for n: MeshInstance3D in root.get_children():
			var t := 0
			for i in n.mesh.get_surface_count():
				t += (n.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
			if not String(n.name).begins_with("bare_"):
				total += t
				print("  %s %s %d" % [look[1], n.name, t])
		root.set_meta("triangles", total)
		var ps := PackedScene.new()
		ps.pack(root)
		var err := ResourceSaver.save(ps, OUT + "hero_%s_hd.scn" % look[1], ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles dressed, without head and hands%s" % [look[1], total, "" if err == OK else " NOT SAVED %d" % err])
		root.free()
	quit()


func _piece(root: Node3D, called: String, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh
	mi.skin = _bind
	root.add_child(mi)
	mi.owner = root


## The Martial's trousers and wraps as they are drawn under the robe: well behind it, for it hangs close in a deep stance.
func _robe_tucks() -> void:
	for s in ["", "_gear"]:
		var m: ShaderMaterial = (load(DIR + "martial_tucked%s.tres" % s) as ShaderMaterial).duplicate()
		m.set_shader_parameter("depth", 0.16)
		ResourceSaver.save(m, OUT + "under_robe%s.tres" % s)


## The wraps with COLOR.r (how far they give way, tucked.gdshader) full from just above the shoe.
func _tuckable(mesh: Mesh) -> Mesh:
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c := PackedColorArray()
		c.resize(v.size())
		for i in v.size():
			c[i] = Color(smoothstep(0.15, 0.20, v[i].y), 1, 1, 1)
			v[i] -= normals[i] * (0.009 * smoothstep(0.15, 0.20, v[i].y) + 0.014 * smoothstep(0.24, 0.32, v[i].y))   # and drawn in, so they do not push out the back of it
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = c
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mesh.surface_get_material(s), (mesh as ArrayMesh).surface_get_name(s))
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


func _draped(root: Node3D, called: String, surface: String, mat: Material) -> void:
	var im := ImporterMesh.new()
	var a := _arrays(_info.surfaces[surface], true)
	# a point whose weave has no direction there gets any direction square to its normal, or it would shine white
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var along: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	for i in normals.size():
		var n := normals[i]
		if not n.is_finite() or n.length() < 0.5:
			n = Vector3.BACK
			normals[i] = n
		var d := Vector3(along[i * 4], along[i * 4 + 1], along[i * 4 + 2])
		if not d.is_finite() or d.length() < 0.5 or absf(d.normalized().dot(n)) > 0.9:
			d = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			along[i * 4] = d.x
			along[i * 4 + 1] = d.y
			along[i * 4 + 2] = d.z
			along[i * 4 + 3] = 1.0
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_TANGENT] = along
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mat, surface)
	im.generate_lods(25.0, 60.0, [])
	_piece(root, called, im.get_mesh())


## Part of an armor piece the game already has, chosen by where its triangles lie in the resting pose.
func _cut_out(root: Node3D, called: String, scene: String, keep: Callable) -> void:
	var from: Node = (load(scene) as PackedScene).instantiate()
	_cut(root, called, from.find_children("*", "MeshInstance3D", true, false).map(func(n: MeshInstance3D) -> Mesh: return n.mesh), keep)
	from.free()


## The hose under the coat is drawn a little behind it, from the knee up.
func _under_cloth(n: MeshInstance3D) -> void:
	var im := ImporterMesh.new()
	for s in n.mesh.get_surface_count():
		var a := n.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c := PackedColorArray()
		if a[Mesh.ARRAY_COLOR] != null:
			c = a[Mesh.ARRAY_COLOR]
		else:
			c.resize(v.size())
			c.fill(Color.WHITE)
		for i in v.size():
			c[i].a = smoothstep(0.36, 0.50, v[i].y)
		a[Mesh.ARRAY_COLOR] = c
		var own: StandardMaterial3D = n.mesh.surface_get_material(s)
		var m := ShaderMaterial.new()
		m.resource_name = own.resource_name + "_under"
		m.shader = load(OUT + "under_cloth.gdshader")
		m.set_shader_parameter("tex_albedo", own.albedo_texture)
		m.set_shader_parameter("tex_normal", own.normal_texture)
		m.set_shader_parameter("tex_orm", own.roughness_texture)
		ResourceSaver.save(m, OUT + m.resource_name + ".tres")
		m.take_over_path(OUT + m.resource_name + ".tres")
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m, (n.mesh as ArrayMesh).surface_get_name(s))
	im.generate_lods(25.0, 60.0, [])
	n.mesh = im.get_mesh()


func _cut(root: Node3D, called: String, meshes: Array, keep: Callable) -> void:
	var im := ImporterMesh.new()
	for mesh: Mesh in meshes:
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var of := (mesh as ArrayMesh).surface_get_name(s)
			var index := PackedInt32Array()
			for i in range(0, t.size(), 3):
				if keep.call((v[t[i]] + v[t[i + 1]] + v[t[i + 2]]) / 3.0, of):
					index.append_array([t[i], t[i + 1], t[i + 2]])
			if index.is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = index
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mesh.surface_get_material(s), of)
	im.generate_lods(25.0, 60.0, [])
	_piece(root, called, im.get_mesh())


func _steel() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "collar_steel"
	m.albedo_texture = load(OUT + "steel_albedo.png")
	m.normal_enabled = true
	m.normal_texture = load(OUT + "steel_normal.png")
	m.normal_scale = 0.25
	m.roughness_texture = load(OUT + "steel_orm.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = load(OUT + "steel_orm.png")
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.uv1_scale = Vector3(5, 5, 5)
	ResourceSaver.save(m, OUT + "collar_steel.tres")
	m.take_over_path(OUT + "collar_steel.tres")
	return m


func _cloth(k: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "draped_" + k
	m.shader = load(OUT + "draped_cloth.gdshader")
	m.set_shader_parameter("tex_weave", load(OUT + CLOTHS[k].weave + "_weave.png"))
	m.set_shader_parameter("tex_weave_normal", load(OUT + CLOTHS[k].weave + "_weave_normal.png"))
	m.set_shader_parameter("tex_stains", load(OUT + "cloth_stains.png"))
	for p: String in ["color", "worn", "dirt", "stains", "weave_size", "fuzz"]:
		m.set_shader_parameter(p, CLOTHS[k][p])
	m.set_shader_parameter("bump", CLOTHS[k].get("bump", 0.6))
	ResourceSaver.save(m, OUT + "draped_%s.tres" % k)
	m.take_over_path(OUT + "draped_%s.tres" % k)
	if CLOTHS[k].has("tuck"):
		var t: ShaderMaterial = m.duplicate()
		t.set_shader_parameter("depth", CLOTHS[k].tuck)
		ResourceSaver.save(t, OUT + "draped_%s_tucked.tres" % k)
	return m
