extends SceneTree
## Bakes the witch hunters' cloak and hat (assets/characters/white_knight/WH_hunter_gear.scn).
##   Godot_console --headless --path . --script res://tools/build_witch_hunter_gear.gd

const GEAR := preload("res://assets/characters/white_knight/witch_hunter_gear.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var root := GEAR.build()
	for c in root.get_children():
		c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "res://assets/characters/white_knight/%s.scn" % GEAR.NAME
	var err := ResourceSaver.save(ps, path)
	print("built %s: %d triangles (%s)" % [path, root.get_meta("triangles"), error_string(err)])
	root.free()
	quit(0 if err == OK else 1)
