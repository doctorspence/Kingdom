extends SceneTree
## Puts the aged oak and iron (tools/paint_aged_textures.gd) on every baked hideout prop. Each .scn carries its
## own copy of the wood and iron materials, so changing Materials/*.tres alone does not reach them.
## Safe to run again. chest_closed / chest_open are the real chest models (tools/build_decor_chests.gd): skipped.
##   Godot_console.exe --headless --path . --script res://tools/age_hideout_props.gd

const BASE := "res://assets/hideout/"
const OAK := "res://assets/textures_aged/oak/"
const IRON := "res://assets/textures_aged/iron/color.png"
const Kit := preload("res://assets/hideout/Materials/kit.gd")
## The tints the old bakes used, and the kinds they stand for.
const OLD := {Color(1.4, 1.2, 1.02): "aged", Color(0.9, 0.78, 0.68): "dark", Color(1.4, 1.34, 1.28): "grey",
		Color(1.95, 1.62, 1.25): "fresh", Color(0.3, 0.27, 0.25): "burnt"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var changed := 0
	for dir in DirAccess.get_directories_at(BASE):
		for f in DirAccess.get_files_at(BASE + dir):
			if f.get_extension() == "scn" and not f.get_basename() in ["chest_closed", "chest_open"]:
				if _age(BASE + dir + "/" + f):
					changed += 1
	print("props changed: ", changed)
	quit()


func _age(path: String) -> bool:
	var top := (load(path) as PackedScene).instantiate()
	var hit := false
	for n: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		for i in n.mesh.get_surface_count():
			hit = _swap(n.mesh.surface_get_material(i) as StandardMaterial3D) or hit
	if hit:
		var ps := PackedScene.new()
		ps.pack(top)
		var err := ResourceSaver.save(ps, path)
		if err != OK:
			push_error("%s: %s" % [path, error_string(err)])
	top.free()
	return hit


func _swap(m: StandardMaterial3D) -> bool:
	if m == null or m.albedo_texture == null:
		return false
	if m.albedo_texture.resource_path.contains("/wood/color."):
		m.albedo_texture = load(OAK + "color.png")
		m.normal_texture = load(OAK + "normal.png")
		m.roughness_texture = null
		m.roughness = 0.9
		for c: Color in OLD:
			if m.albedo_color.is_equal_approx(c):
				m.albedo_color = Kit.WOOD_TINTS[OLD[c]]
				break
		return true
	if m.albedo_texture is NoiseTexture2D and m.metallic > 0.7:
		m.albedo_texture = load(IRON)
		m.metallic = 0.45
		m.roughness = 0.65
		return true
	return false
