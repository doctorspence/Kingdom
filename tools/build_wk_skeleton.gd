extends SceneTree
## Builds the Vigil Knight's body (assets/characters/white_knight/WK_skeleton.scn).
##   Godot_console --headless --path . --script res://tools/build_wk_skeleton.gd

const SK := preload("res://assets/characters/white_knight/wk_skeleton.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var root := SK.build()
	for c in root.get_children():
		c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	var path: String = SK.DIR + SK.NAME + ".scn"
	var err := ResourceSaver.save(ps, path)
	if err != OK:
		push_error("scene: %d" % err)
	print("built %s: %d triangles, %.1f s" % [path, root.get_meta("triangles"), (Time.get_ticks_msec() - t0) / 1000.0])
	root.free()
	quit()
