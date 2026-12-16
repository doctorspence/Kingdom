extends "res://tests/visual_wk_looks.gd"
## Pictures from behind and from the side of calm White Knights, their weapons put away. Windowed:
##   ... --resolution 1800x800 --script res://tests/run.gd -- visual_wk_stowed <out dir>

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	_stage()
	for start in [0, 5, 10]:
		for turn in [PI, PI * 0.5]:
			var es: Array[Enemy] = []
			for i in 5:
				var e: Enemy = load("res://game/enemies/zealot.tscn").instantiate()
				e.net_look = start + i
				e.position = Vector3((i - 2) * 1.5, 0, 0)
				e.rotation.y = PI
				world.add_child(e)
				e.set_physics_process(false)
				e.set_process(false)
				e.model.sheathe(true)
				e.model.rotation.y = turn + atan2(e.position.x, -18.0) * 0.0
				_pose(e.model, &"Idle", 0.3)
				es.append(e)
			_aim(Vector3(0, 1.2, 18.0), Vector3(0, 1.0, 0), 10.0)
			await _frames(12)
			get_tree().root.get_texture().get_image().save_png("%s/stow%d_%s.png" % [out, start, "back" if turn == PI else "side"])
			for e in es:
				e.free()
	get_tree().quit()
