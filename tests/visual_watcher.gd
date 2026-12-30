extends "res://tests/visual_martial.gd"
## Pictures of the Watcher, the hunter who follows you. Not a pass/fail check. Same sheets as visual_martial (stand, close, move, live, raise, portrait).
## Run windowed: Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_watcher <tag> <sheet>
## Pictures: user://shots/watcher_<tag>_<sheet>.png


func _init() -> void:
	CLASS_ID = "class_watcher"
	MARTIAL = load("res://data/classes/class_headsman.tres")


func _martial(_armor: Array) -> CharacterModel:
	var cm := WatcherModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	world.add_child(cm)
	if OS.get_environment("KINGDOM_TAKEN") != "":
		cm.show_taken((load("res://data/weapons/%s.tres" % OS.get_environment("KINGDOM_TAKEN")) as WeaponData).visual_scene)
	# to find which piece shows through: KINGDOM_HIDE=mail,coat
	for piece in OS.get_environment("KINGDOM_HIDE").split(",", false):
		for m: MeshInstance3D in cm._outfit.get(piece, []):
			m.transparency = 1.0
	return cm
