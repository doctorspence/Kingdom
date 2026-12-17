extends "res://tests/visual_vanguard.gd"
## Every armor piece on every class's base look, to spot clunky fits. Not a pass/fail check.
## Run windowed: Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_class_armor tag [look...]
## Pictures: user://shots/classarmor_<tag>_<look>_<sheet>.png (one row per armor: standing, side, jogging, from behind)

const SLOTS := {1: "head", 2: "shoulders", 3: "chest", 4: "hands", 5: "legs", 6: "feet", 7: "cloak"}
const SHEETS := {
	"chest": [["item_chainmail_body"], ["item_platebody"], ["item_leather_body"], ["item_wizard_robe_top"], ["item_mystic_robe_top"]],
	"legs": [["item_chainmail_legs"], ["item_plate_legs"], ["item_leather_breeches"], ["item_wizard_robe_bottom"], ["item_mystic_robe_skirt"], ["item_mail_chausses"]],
	"small": [["item_leather_gloves"], ["item_mail_gauntlets"], ["item_leather_boots"], ["item_leather_pauldrons"], ["item_leather_hood"], ["item_mystic_shoes", "item_mystic_gloves"], ["item_wizard_cloak"]],
	"sets": [["item_chainmail_body", "item_chainmail_legs"], ["item_platebody", "item_plate_legs"],
		["item_leather_body", "item_leather_breeches", "item_leather_gloves", "item_leather_boots"],
		["item_wizard_robe_top", "item_wizard_robe_bottom"], ["item_mystic_robe_top", "item_mystic_robe_skirt", "item_mystic_gloves", "item_mystic_shoes"],
		["item_chainmail_body", "item_leather_breeches", "item_leather_boots", "item_mail_gauntlets", "item_leather_pauldrons"],
		["item_leather_hood", "item_chainmail_body"], ["item_leather_hood", "item_leather_body", "item_leather_breeches"], ["item_mystic_hood", "item_mystic_robe_top"], ["item_mystic_hood"]],
}
const VIEWS := [[&"Idle", 0.5, 25.0], [&"Idle", 0.5, 180.0], [&"Jog_Fwd", 0.15, 50.0], [&"Jog_Fwd", 0.6, -150.0], [&"Sword_Attack", 0.5, 20.0]]


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	for l in [[Vector3(-40, 30, 0), 1.2], [Vector3(-30, 200, 0), 0.9]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		world.add_child(sun)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var args := OS.get_cmdline_user_args()
	var tag: String = args[1] if args.size() > 1 else "a"
	var looks: Array = args.slice(2) if args.size() > 2 else ["vanguard", "mystic", "outcast"]
	for look in looks:
		for sheet in SHEETS:
			for set_ in SHEETS[sheet]:
				var cm := CharacterModel.new()
				cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
				world.add_child(cm)
				cm.set_body(false)
				cm.set_outfit(true, false, look)
				for id in set_:
					var item: ItemData = load("res://data/items/armor/%s.tres" % id)
					cm.set_armor(SLOTS[item.slot], item.model_scene)
				for v in VIEWS:
					await _pose(cm, v[0], cm.anim_length(v[0]) * v[1])
					await _shot(v[2], 4.4, 0.95, 26.0)
				cm.queue_free()
				await _frames(2)
			_sheet("classarmor_%s_%s_%s" % [tag, look, sheet])
	get_tree().quit()


## Two armors a row, half-size cells.
func _sheet(name_: String) -> void:
	var cell := Vector2i(220, 360)
	var cols := VIEWS.size() * 2
	var out := Image.create(cell.x * cols, cell.y * ceili(_cells.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in _cells.size():
		_cells[i].resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols * cell.x, i / cols * cell.y))
	_cells.clear()
	out.save_png("user://shots/%s.png" % name_)
	print("saved ", name_)
