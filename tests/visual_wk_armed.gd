extends "res://tests/visual_wk_looks.gd"
## Pictures of real White Knight enemies, every look with its weapon. Windowed:
##   ... --resolution 1800x800 --script res://tests/run.gd -- visual_wk_armed <out dir>

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	_stage()
	for row in [["zealot", 0, 8], ["zealot", 8, 15], ["mix", 0, 9]]:
		var list: Array = []
		if row[0] == "mix":
			list = [["wk_recruit", 0], ["wk_recruit", 1], ["wk_recruit", 2], ["wk_recruit", 3], ["wk_cleanser", 1], ["wk_cleanser", 3], ["wk_crossbowman", 0], ["wk_crossbowman", 1], ["wk_crossbowman", 4]]
		else:
			for i in range(row[1], row[2]):
				list.append([row[0], i])
		var es: Array[Enemy] = []
		for i in list.size():
			var e: Enemy = load("res://game/enemies/%s.tscn" % list[i][0]).instantiate()
			e.net_look = list[i][1]
			e.position = Vector3((i - (list.size() - 1) * 0.5) * 1.35, 0, 0)
			e.rotation.y = PI
			world.add_child(e)
			e.set_physics_process(false)
			e.set_process(false)
			es.append(e)
		_aim(Vector3(0, 1.4, 12.0), Vector3(0, 0.97, 0), 25.0)
		for pose in ["ready", "swing", "stowed"]:
			for e in es:
				e.model.sheathe(pose == "stowed")
				e.model.rotation.y = (PI * 0.8 if pose == "stowed" else 0.15)
				_pose(e.model, &"Idle" if pose == "stowed" else (&"Sword_Attack" if pose == "swing" else &"Sword_Idle"), 0.3)
			await _frames(12)
			get_tree().root.get_texture().get_image().save_png("%s/armed_%s%d_%s.png" % [out, row[0], row[1], pose])
		for e in es:
			e.free()
	get_tree().quit()
