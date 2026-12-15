extends SceneTree
## Builds player armor with the character kit (assets/characters/hero/hero_armor.gd): one painted texture
## per set, one item scene per piece in assets/equipment/Armor/<Set>/<piece>.scn (the broad body).
## The slender body still wears eq_armor.gd's "<piece>_f.scn" (tools/build_equipment.gd).
##   Godot_console --headless --path . --script res://tools/build_hero_armor.gd [-- leather]
## The first time a set's texture is new it asks for an --import between two runs. Afterwards run
## tools/build_equipment.gd -- <item ids> so the item files point at the scenes, and
## tools/render_equipment_icons.gd for the icons.

const Mesh_ := preload("res://assets/characters/bandit/bandit_mesh.gd")
const Paint := preload("res://assets/characters/bandit/bandit_paint.gd")
const Body := preload("res://assets/characters/bandit/bandit_body.gd")
const HA := preload("res://assets/characters/hero/hero_armor.gd")
const RIG_SCENE := "res://assets/characters/mannequin/UAL1_Standard.glb"
const OUT := "res://assets/equipment/"
const ATLAS := 1024

## set -> [folder, builder, pieces, colours]
static func sets() -> Dictionary:
	return {
		"leather": ["Leather", HA.build_leather, HA.LEATHER, HA.LEATHER_COLORS],
		"mystic": ["Mystic", HA.build_mystic, HA.MYSTIC, HA.MYSTIC_COLORS],
	}


func _initialize() -> void:
	_run.call_deferred()


## A hood's shoulder cape is its own mesh ("Mantle"): CharacterModel wears it only over the
## leather and cloth chest pieces built here; class clothes have a collar or cape of their own there.
const MANTLE := "_mantle"

func _split_mantles(m) -> void:
	for i in m.charts.size():
		var c: Dictionary = m.charts[i]
		if not String(c.group).ends_with("_hood"):
			continue
		var low := []
		var high := []
		for t in c.tris:
			(low if maxf(t[0].p.y, maxf(t[1].p.y, t[2].p.y)) < 1.555 and t[0].p.y + t[1].p.y + t[2].p.y < 4.56 else high).append(t)
		c.tris = high
		if low.is_empty():
			continue
		var d := c.duplicate()
		d.group = String(c.group) + MANTLE
		d.tris = low
		m.charts.append(d)
	m.charts = m.charts.filter(func(c): return not c.tris.is_empty())


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var all := sets()
	var names: Array = all.keys() if args.is_empty() else Array(args[0].split(","))
	var rig: Node = (load(RIG_SCENE) as PackedScene).instantiate()
	var sk: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var bones := {}
	var skin := Skin.new()
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
		skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
		skin.set_bind_name(i, sk.get_bone_name(i))
	rig.free()
	for set_name: String in names:
		var d: Array = all[set_name]
		var m = Mesh_.new()
		(d[1] as Callable).call(m)
		m.pack(ATLAS)
		var img: Image = Paint.bake(m, ATLAS, false, d[3], true)
		var tex_path := "%sTextures/hero_%s.png" % [OUT, set_name]
		img.save_png(tex_path)
		if not ResourceLoader.exists(tex_path):
			print("NEXT: run Godot with --import, then run this tool again.")
			continue
		var mat := StandardMaterial3D.new()
		mat.resource_name = "hero_" + set_name
		mat.albedo_texture = load(tex_path)
		mat.roughness = 0.96
		mat.metallic = 0.0
		mat.metallic_specular = 0.08
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var mat_path := "%sMaterials/hero_%s.tres" % [OUT, set_name]
		ResourceSaver.save(mat, mat_path, ResourceSaver.FLAG_CHANGE_PATH)
		mat.take_over_path(mat_path)
		_split_mantles(m)
		# the hood shrinks with the head it covers (bandit_body.gd HEAD_SCALE)
		m.scale_bone("Head", Body.HEAD_PIVOT, Body.HEAD_SCALE)
		var meshes: Dictionary = m.meshes(ATLAS, mat, bones)
		var report: Array[String] = []
		for piece: String in d[2]:
			if not meshes.has(piece):
				push_error("%s: no mesh for %s" % [set_name, piece])
				continue
			var root := Node3D.new()
			root.name = "Armor_" + piece
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			mi.mesh = meshes[piece]
			mi.skin = skin
			if meshes.has(piece + MANTLE):
				var cape := MeshInstance3D.new()
				cape.name = "Mantle"
				cape.mesh = meshes[piece + MANTLE]
				cape.skin = skin
				root.add_child(cape)
				cape.owner = root
			# a hat sits on the hair instead of hiding it (eq_outcast.gd is_hidden)
			if piece in HA.KEEP_HAIR:
				mi.mesh.set_meta("keep_hair", true)
			root.add_child(mi)
			mi.owner = root
			root.set_meta("kit", "hero")
			var ps := PackedScene.new()
			ps.pack(root)
			var path := "%sArmor/%s/%s.scn" % [OUT, d[0], piece]
			var err := ResourceSaver.save(ps, path)
			if err != OK:
				push_error("%s: %d" % [path, err])
			root.free()
			report.append("%s %d" % [piece, (meshes[piece] as ArrayMesh).surface_get_array_len(0) / 3])
		print("%s: %s" % [set_name, ", ".join(report)])
	quit()
