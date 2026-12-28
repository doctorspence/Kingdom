extends RefCounted
## Shared PBR materials of the equipment pack. Each is a StandardMaterial3D with color / normal /
## roughness textures (512px, tileable, in Materials/tex) and a metallic value. Textures are mapped
## triplanar in object space, so meshes need no UVs. Materials are saved as .tres by
## tools/build_equipment.gd and reused by every item (few draw calls, no duplicate textures).

const DIR := "res://assets/equipment/Materials/"
const WOOD_DIR := "res://assets/textures_painted/wood/"

static var _cache := {}

# name -> [group folder, texture set, tint, metallic, uv tile size (m), roughness mult, extra]
const DEFS := {
	"bronze": ["Metals", "bronze", Color(1, 1, 1), 0.8, 0.30],
	"iron": ["Metals", "iron", Color(1, 1, 1), 0.55, 0.30],
	"steel": ["Metals", "steel", Color(1, 1, 1), 0.72, 0.30],
	"dark_steel": ["Metals", "steel", Color(0.5, 0.51, 0.55), 0.6, 0.30],
	"chainmail": ["Metals", "chainmail", Color(1, 1, 1), 0.6, 1.3],
	"leather": ["Leather", "leather", Color(1, 1, 1), 0.0, 0.5],
	"leather_dark": ["Leather", "leather", Color(0.6, 0.5, 0.45), 0.0, 0.5],
	"wood": ["Wood", "wood", Color(1.05, 0.86, 0.7), 0.0, 0.8],
	"wood_dark": ["Wood", "wood", Color(0.55, 0.46, 0.4), 0.0, 0.8],
	"cloth_coarse": ["Cloth", "cloth", Color(0.5, 0.42, 0.33), 0.0, 0.3],
	"cloth_blue": ["Cloth", "cloth", Color(0.17, 0.23, 0.4), 0.0, 0.3],
	"cloth_grey": ["Cloth", "cloth", Color(0.32, 0.32, 0.34), 0.0, 0.3],
	"cloth_red": ["Cloth", "cloth", Color(0.5, 0.15, 0.12), 0.0, 0.3],
	"cloth_trim": ["Cloth", "cloth", Color(0.62, 0.47, 0.2), 0.0, 0.3],
	# the base Outcast outfit (eq_outcast.gd)
	"linen": ["Cloth", "cloth", Color(0.9, 0.84, 0.7), 0.0, 0.3],
	"wool_olive": ["Cloth", "cloth", Color(0.32, 0.36, 0.17), 0.0, 0.3],
	"wool_brown": ["Cloth", "cloth", Color(0.3, 0.22, 0.16), 0.0, 0.3],
	"leather_boot": ["Leather", "leather", Color(0.85, 0.68, 0.52), 0.0, 0.5],
	"hair_brown": ["Cloth", "cloth", Color(0.2, 0.12, 0.07), 0.0, 0.12],
	"hair_auburn": ["Cloth", "cloth", Color(0.36, 0.17, 0.08), 0.0, 0.12],
	# tier 2 weapons (eq_spec_weapons.gd)
	"cold_steel": ["Metals", "steel", Color(0.74, 0.76, 0.8), 0.65, 0.42],
	"honed_edge": ["Metals", "steel", Color(0.98, 0.98, 0.98), 0.6, 0.6],
	"reaver_iron": ["Metals", "iron", Color(0.56, 0.53, 0.51), 0.5, 0.34],
	"soot_steel": ["Metals", "iron", Color(0.3, 0.31, 0.35), 0.35, 0.4],
	"worn_edge": ["Metals", "steel", Color(0.6, 0.6, 0.61), 0.55, 0.5],
	"inlay": ["Metals", "steel", Color(1.05, 1.0, 0.88), 0.5, 0.6],
	"horn_dark": ["Leather", "leather", Color(0.32, 0.27, 0.23), 0.0, 0.6],
	"river_stone": ["Metals", "iron", Color(1.0, 0.97, 0.9), 0.0, 0.3],
	"leather_warm": ["Leather", "leather", Color(0.95, 0.72, 0.52), 0.0, 0.3],
	"feather": ["Cloth", "cloth", Color(0.56, 0.5, 0.43), 0.0, 0.2],
	"fur_dark": ["Cloth", "cloth", Color(0.3, 0.23, 0.17), 0.0, 0.12],
	"cord_black": ["Cloth", "cloth", Color(0.13, 0.12, 0.13), 0.0, 0.12],
	"cloth_banner": ["Cloth", "cloth", Color(0.42, 0.1, 0.09), 0.0, 0.3],
	"shield_field": ["Cloth", "cloth", Color(0.21, 0.26, 0.34), 0.0, 0.3],
	"shield_border": ["Cloth", "cloth", Color(0.55, 0.5, 0.41), 0.0, 0.3],
	"yew_heart": ["Wood", "wood", Color(0.82, 0.56, 0.4), 0.0, 0.7],
	"yew_sap": ["Wood", "wood", Color(1.7, 1.45, 1.05), 0.0, 0.7],
	"wood_scraped": ["Wood", "wood", Color(1.0, 0.98, 0.9), 0.0, 0.5],
	"antler": ["Cloth", "cloth", Color(0.8, 0.72, 0.57), 0.0, 0.5],
	"sinew": ["Cloth", "cloth", Color(0.74, 0.63, 0.45), 0.0, 0.15],
	"venom_stain": ["Cloth", "cloth", Color(0.17, 0.22, 0.1), 0.0, 0.2],
	"gem_purple":["Gemstones", "", Color(0.45, 0.2, 0.75), 0.0, 1.0],
}


static func get_mat(name: String) -> StandardMaterial3D:
	if _cache.has(name):
		return _cache[name]
	var d: Array = DEFS[name]
	var path := "%s%s/%s.tres" % [DIR, d[0], name]
	var m: StandardMaterial3D
	if ResourceLoader.exists(path):
		m = load(path)
	else:
		m = build(name)
	_cache[name] = m
	return m


static func build(name: String) -> StandardMaterial3D:
	var d: Array = DEFS[name]
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = d[2]
	m.metallic = d[3]
	if name == "gem_purple":
		m.roughness = 0.12
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = Color(0.45, 0.2, 0.8)
		m.emission_energy_multiplier = 0.7
		return m
	var tex: String = d[1]
	if tex == "wood":
		m.albedo_texture = load(WOOD_DIR + "color.png")
		m.normal_enabled = true
		m.normal_texture = load(WOOD_DIR + "normal.png")
		m.roughness_texture = load(WOOD_DIR + "rough.png")
		m.roughness = 1.0
	else:
		m.albedo_texture = load("%stex/%s_color.png" % [DIR, tex])
		m.normal_enabled = true
		m.normal_texture = load("%stex/%s_normal.png" % [DIR, tex])
		m.roughness_texture = load("%stex/%s_rough.png" % [DIR, tex])
		m.roughness = 1.0
	m.normal_scale = 0.2 if name == "honed_edge" else 0.8   # a ground edge is smooth
	if d[0] == "Cloth" or d[0] == "Leather" or name == "chainmail":
		m.cull_mode = BaseMaterial3D.CULL_DISABLED   # open hems and sleeve ends show their inside
	m.metallic_specular = 0.5
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	var s := 1.0 / float(d[4])
	m.uv1_scale = Vector3(s, s, s)
	return m


static func all_names() -> Array:
	return DEFS.keys()


## The name a shared material was built under, or "".
static func name_of(mat: Material) -> String:
	for k in _cache:
		if _cache[k] == mat:
			return k
	return ""
