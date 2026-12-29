extends SceneTree
## Writes the quarry's ground heights (world x -190..-90, z -150..-60, every metre) so walls_plan.py can lay rock along its faces.
func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _run() -> void:
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	var t: Node3D = scene.get_node("Terrain")
	t.get_parent().remove_child(t)
	scene.free()
	root.add_child(t)
	for i in 3:
		await process_frame
	var f := FileAccess.open("F:/Kingdom-GulletMouth-user/walls/heights.txt", FileAccess.WRITE)
	for z in range(-150, -59):
		var row := PackedStringArray()
		for x in range(-190, -89):
			row.append("%.2f" % t.height_at(x, z))
		f.store_line(" ".join(row))
	f.close()
	print("heights written")
	quit()
