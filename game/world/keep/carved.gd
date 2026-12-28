extends RefCounted
## Sculpted pieces for the Great Keep, made by tools/keep/sculpt.py: the mesh and its material, each made once.
## Looks: "tint", "paint_a", "paint_b", "gilt" (Color), "paint_left", "dirt", "rough", "metal", "tile", "grain_amount" (0..1): see carved.gdshader.

const SHADER := preload("res://game/world/keep/carved.gdshader")

static var _mats := {}


static func look(name: String, looks := {}) -> ShaderMaterial:
	var key := name + str(looks)
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.resource_name = name.get_file()
		m.set_shader_parameter(&"carve", load(name + "_n.png"))
		m.set_shader_parameter(&"marks", load(name + "_m.png"))
		m.set_shader_parameter(&"grain", load(String(looks.get("grain", "res://assets/castle/stone/castle_dressed.png"))))
		m.set_shader_parameter(&"macro", load("res://assets/castle/stone/castle_macro.png"))
		m.set_shader_parameter(&"tint", looks.get("tint", Color(1.25, 1.2, 1.1)))
		for k: String in looks:
			if k != "grain":
				m.set_shader_parameter(k, looks[k])
		_mats[key] = m
	return _mats[key]


static func shape(name: String) -> Mesh:
	return load(name + ".obj") as Mesh
