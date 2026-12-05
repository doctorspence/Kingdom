extends SceneTree
## Builds the player character (assets/characters/hero/) from code, the same way as the bandits:
## paints its texture, then saves hero_male.scn (one skinned mesh per piece, named after the piece in
## hero_parts.gd PIECES) and hero_weights.res (the body's skin weights, which armor copies).
## Run it again after changing hero_parts.gd or any bandit_*.gd it borrows from:
##   Godot_console --headless --path . --script res://tools/build_hero.gd
## The first time (no texture yet) it asks for an import between two runs:
##   Godot_console --headless --path . --import

const DIR := "res://assets/characters/hero/"
const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Paint := preload("res://assets/characters/bandit/bandit_paint.gd")
const Parts := preload("res://assets/characters/hero/hero_parts.gd")
const RIG_SCENE := "res://assets/characters/mannequin/UAL1_Standard.glb"

## Bigger than a bandit's 768: the player is the character seen closest, all game long.
const ATLAS := 1024


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(DIR + "textures")
	DirAccess.make_dir_recursive_absolute(DIR + "materials")
	var m = Mesh_.new()
	Parts.build(m)
	m.pack(ATLAS)
	var img: Image = Paint.bake(m, ATLAS, false, Parts.COLORS, true)
	var tex_path := DIR + "textures/hero_male.png"
	img.save_png(tex_path)
	print("painted in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if not ResourceLoader.exists(tex_path):
		print("NEXT: run Godot with --import, then run this tool again.")
		quit()
		return

	var rig: Node = (load(RIG_SCENE) as PackedScene).instantiate()
	var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var bones := {}
	var skin := Skin.new()
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
		skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
		skin.set_bind_name(i, sk.get_bone_name(i))
	rig.free()

	var mat := StandardMaterial3D.new()
	mat.resource_name = "hero_male"
	mat.albedo_texture = load(tex_path)
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.metallic_specular = 0.08
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # open hems, cuffs and the cloak show their inside
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(mat, DIR + "materials/hero_male.tres", ResourceSaver.FLAG_CHANGE_PATH)
	mat.take_over_path(DIR + "materials/hero_male.tres")

	m.scale_bone("Head", Parts.Body.HEAD_PIVOT, Parts.Body.HEAD_SCALE)
	var meshes: Dictionary = m.meshes(ATLAS, mat, bones)
	var root := Node3D.new()
	root.name = "HeroMale"
	var total := 0
	var report: Array[String] = []
	for piece: String in Parts.PIECES:
		if not meshes.has(piece):
			push_error("hero: no mesh for piece " + piece)
			continue
		var mi := MeshInstance3D.new()
		mi.name = piece
		mi.mesh = meshes[piece]
		mi.skin = skin
		root.add_child(mi)
		mi.owner = root
		var tris: int = (meshes[piece] as ArrayMesh).surface_get_array_len(0) / 3
		total += tris
		report.append("%s %d" % [piece, tris])
	root.set_meta("triangles", total)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, DIR + "hero_male.scn", ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("hero_male.scn: %d" % err)
	root.free()
	print("hero_male %d triangles (%s)" % [total, ", ".join(report)])

	# the weight source for armor
	var src = Mesh_.new()
	Parts.build_weight_source(src)
	src.scale_bone("Head", Parts.Body.HEAD_PIVOT, Parts.Body.HEAD_SCALE)
	src.pack(256)
	var sm: ArrayMesh = src.meshes(256, null, bones)["src"]
	err = ResourceSaver.save(sm, DIR + "hero_weights.res", ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("hero_weights.res: %d" % err)
	print("weight source %d vertices" % (sm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	print("done in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit()
