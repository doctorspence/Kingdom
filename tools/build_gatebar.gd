extends SceneTree
## Builds Odo Vane's Gatebar model (assets/equipment/eq_gatebar.gd) into
## assets/equipment/Weapons/Bars/gatebar.scn:
##   Godot_console --headless --path . --script res://tools/build_gatebar.gd

const Gatebar := preload("res://assets/equipment/eq_gatebar.gd")
const OUT := "res://assets/equipment/Weapons/Bars/gatebar.scn"


func _initialize() -> void:
	var root := Gatebar.build()
	for c in root.get_children():
		c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	DirAccess.make_dir_recursive_absolute("res://assets/equipment/Weapons/Bars")
	var err := ResourceSaver.save(ps, OUT)
	print("saved ", OUT, " ", error_string(err))
	root.free()
	quit()
