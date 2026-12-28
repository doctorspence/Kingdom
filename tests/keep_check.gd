extends SceneTree
## Do these scripts and shaders work? Headless.   -- res://a.gd res://b.gd   (tools/keep/keep.py check)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for p in OS.get_cmdline_user_args():
		var r := load(p)
		var fine := r != null and (not r is GDScript or (r as GDScript).can_instantiate())
		print("%s %s" % ["OK      " if fine else "BROKEN  ", p])
	quit()
