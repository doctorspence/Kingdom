extends "res://assets/characters/white_knight/white_knight_model.gd"
## A witch hunter of the Ashen Chapter: the White Knight in a dark cloak and a tall hat, his
## ivory tabard gone the colour of ash and his steel blackened. Gear: witch_hunter_gear.gd.

const GEAR := preload("res://assets/characters/white_knight/WH_hunter_gear.scn")
## White Knight material -> the colour that darkens it (the red cross stays readable).
const DARK := {
	"wk_cloth": Color(0.40, 0.36, 0.33),
	"wk_helm": Color(0.42, 0.41, 0.42),
	"wk_metal": Color(0.42, 0.40, 0.39),
	"wk_leather": Color(0.55, 0.50, 0.46),
	"wk_mail": Color(0.5, 0.5, 0.5),
}

static var _dark := {}


func _ready() -> void:
	super._ready()
	for n: MeshInstance3D in _armor.get("white_knight", []):
		_darken(n)
	set_armor("witch_hunter", GEAR)


## The shield is as grimy as the rest.
func attach_to_hand(item: Node3D, side: String) -> void:
	super.attach_to_hand(item, side)
	if side == "l" and is_instance_valid(item):
		for n in item.find_children("*", "MeshInstance3D", true, false):
			_darken(n as MeshInstance3D)


static func _darken(n: MeshInstance3D) -> void:
	for s in n.mesh.get_surface_count():
		var d := _darkened(n.mesh.surface_get_material(s))
		if d:
			n.set_surface_override_material(s, d)


## One darkened copy of each knight material, shared by every witch hunter.
static func _darkened(m: Material) -> Material:
	if m == null or not DARK.has(m.resource_name):
		return null
	if not _dark.has(m.resource_name):
		var c := m.duplicate() as StandardMaterial3D
		c.albedo_color = c.albedo_color * (DARK[m.resource_name] as Color)
		_dark[m.resource_name] = c
	return _dark[m.resource_name]
