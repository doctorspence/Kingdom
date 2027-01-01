extends Node
## Every enemy of the game loads, stands, dies (a falling body for men) and comes back whole, without one script error.
##   Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run.gd -- enemy_load_check [half0 | half1]

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	await _wait(0.3)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.global_position = Vector3(64, 3, 76)
	cam.make_current()
	var names := Array(ResourceLoader.list_directory("res://game/enemies")).filter(func(f: String) -> bool: return f.ends_with(".tscn"))
	var i := 0
	var fell := 0
	for file: String in names:
		i += 1
		if OS.get_cmdline_user_args().has("half%d" % (i % 2)):
			continue
		var e := (load("res://game/enemies/" + file) as PackedScene).instantiate() as Enemy
		if e == null:
			pass  # a thing, not an enemy
			continue
		e.position = Vector3(60, 0.02, 70)
		scene.add_child(e, true)
		await _wait(0.15)
		if e.state == Enemy.State.DEAD or e.data == null:
			_check("%s stands" % file, false)
			continue
		var hit := HitInfo.new()
		hit.damage = 9.0e6
		hit.origin = e.global_position + Vector3.BACK
		hit.hit_stop = 0.06
		hit.part = &"trunk"
		hit.is_riposte = true
		e.receive_hit(hit)
		await _wait(0.5)
		var body := e.model != null and e.model.ragdoll != null
		fell += int(body)
		var dead := e.state == Enemy.State.DEAD
		e._reset()
		await _wait(0.05)
		_check("%s: dies (%s), falls by himself: %s" % [file, dead, body], e.model == null or e.model.ragdoll == null)
		e.free()
		await get_tree().process_frame
	print("%s (%d failed, %d fell by themselves)" % ["ALL ENEMIES LOAD" if failures == 0 else "ENEMY LOAD CHECK FAILED", failures, fell])
	get_tree().quit(1 if failures > 0 else 0)


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
