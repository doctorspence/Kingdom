extends SceneTree
## Rebuilds the hideout's two decorative chests (chest_closed, chest_open) from the loot chests' models
## (game/world/chest_models.gd), so no old-style chest is left beside the new ones. Run it again after
## tools/export_hideout.gd, which would bring the old ones back.
##   Godot_console.exe --headless --path . --script res://tools/build_decor_chests.gd

const DIR := "res://assets/hideout/Storage_Containers/"


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var chests: GDScript = load("res://game/world/chest_models.gd")
	for spec: Array in [["chest_closed", false], ["chest_open", true]]:
		var m: Dictionary = chests.build(chests.BOARDED)
		var top := Node3D.new()
		top.name = spec[0]
		var model := Node3D.new()
		model.name = "Model"
		model.scale = Vector3.ONE * 0.8
		top.add_child(model)
		var body := MeshInstance3D.new()
		body.name = "Body"
		body.mesh = m.body
		model.add_child(body)
		var lid := MeshInstance3D.new()
		lid.name = "Lid"
		lid.mesh = m.lid
		lid.position = m.hinge
		if spec[1]:
			lid.rotation_degrees.x = m.open_deg
		model.add_child(lid)
		var sb := StaticBody3D.new()
		sb.name = "Body3D"
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = (m.size as Vector3) * 0.8
		cs.shape = box
		cs.position.y = box.size.y * 0.5
		sb.add_child(cs)
		top.add_child(sb)
		for n in top.find_children("*", "", true, false):
			n.owner = top
		var ps := PackedScene.new()
		ps.pack(top)
		print(spec[0], " saved: ", error_string(ResourceSaver.save(ps, DIR + spec[0] + ".scn", ResourceSaver.FLAG_COMPRESS)))
		top.free()
	quit()
