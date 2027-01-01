extends Node
## Checks the smoother movement of human enemies (Enemy.lifelike): a blow reaches as far and lands at the same moment
## as with the plain clips, the wind-up is as long, planted feet slide less, and what eight of them cost.
##   Godot_console.exe --headless --fixed-fps 60 --path . --script res://tests/run.gd -- enemy_motion_check [enemy ids]

const MEN := ["bandit_sword", "bandit_captain", "wk_templar", "da_raider"]

var failures := 0
var _scene: Node
var _rows: Array = []
var _model: CharacterModel


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_scene = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(_scene)
	get_tree().current_scene = _scene
	await _wait(0.3)
	var cam := Camera3D.new()
	_scene.add_child(cam)
	cam.global_position = Vector3(64, 2, 74)
	cam.make_current()
	var only := Array(OS.get_cmdline_user_args().slice(1))
	for id: String in (only if not only.is_empty() else MEN):
		if not ResourceLoader.exists("res://game/enemies/%s.tscn" % id):
			print("      no scene for ", id)
			continue
		var plain := await _swings(id, false)
		var now := await _swings(id, true)
		for i in plain.size():
			var a: Dictionary = plain[i]
			var b: Dictionary = now[i]
			_check("%s %s: lands after %.2f s (was %.2f), reaches %.2f m (was %.2f), feet slide %.1f cm (was %.1f)" % [id, a.name, b.at, a.at, b.reach, a.reach, b.slide * 100.0, a.slide * 100.0],
					absf(a.at - b.at) < 0.001 and b.reach > a.reach - 0.12 and b.slide < maxf(a.slide, 0.06) + 0.01)
	await _cost()
	print("%s (%d failed)" % ["ALL ENEMY MOTION CHECKS PASSED" if failures == 0 else "ENEMY MOTION CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _add(id: String, at: Vector3) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % id) as PackedScene).instantiate() as Enemy
	e.position = at
	_scene.add_child(e, true)
	e.model.face_instantly(Vector3.BACK)
	e.reset_physics_interpolation()
	return e


func _swings(id: String, on: bool) -> Array:
	Enemy.lifelike = on
	seed(3)
	var e := _add(id, Vector3(60, 0.02, 70))
	_model = e.model
	var out := []
	_model._skeleton.skeleton_updated.connect(_record)
	await _wait(0.4)
	for i in e.data.attacks.size():
		var a := e.data.attacks[i]
		if a.projectile_speed > 0.0:
			continue
		e.global_position = Vector3(60, 0.02, 70)
		e.velocity = Vector3.ZERO
		e.model.face_instantly(Vector3.BACK)
		e.model.sheathe(false)
		e.reset_physics_interpolation()
		e.start_attack(i, 1.0)
		_rows.clear()
		var t := 0.0
		var at := -1.0
		var reach := 0.0
		while e.state == Enemy.State.ATTACK and t < 4.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if at < 0.0 and e._attack.past(a.hit_start):
				at = t
			if e._attack.past(a.hit_start) and not e._attack.past(a.hit_end) and not _rows.is_empty():
				var tip: Vector3 = _rows[-1][0] - e.global_position
				reach = maxf(reach, tip.z)
		out.append({"name": String(a.anim).get_file(), "at": at, "reach": reach, "slide": _slide()})
		e._set_state(Enemy.State.IDLE)
		await _wait(0.5)
	e.queue_free()
	await get_tree().process_frame
	return out


func _record() -> void:
	if Engine.is_in_physics_frame() or not is_instance_valid(_model):
		return
	var sk := _model._skeleton
	var x := sk.get_global_transform_interpolated()
	var hand := x * sk.get_bone_global_pose(sk.find_bone("hand_r"))
	var row := [hand.origin]
	for s in ["ball_l", "ball_r"]:
		row.append(x * sk.get_bone_global_pose(sk.find_bone(s)).origin)
	_rows.append(row)


## The furthest a foot that stays on the ground wanders while it does (m).
func _slide() -> float:
	var worst := 0.0
	for f in [1, 2]:
		var from := Vector3.INF
		for r: Array in _rows:
			var p: Vector3 = r[f]
			if p.y > 0.05:
				from = Vector3.INF
				continue
			if from == Vector3.INF:
				from = p
			worst = maxf(worst, Vector2(p.x - from.x, p.z - from.z).length())
	return worst


func _cost() -> void:
	var took := []
	for on in [false, true]:
		Enemy.lifelike = on
		var men: Array[Enemy] = []
		for i in 8:
			men.append(_add("bandit_sword", Vector3(56 + i * 1.2, 0.02, 70)))
		await _wait(0.5)
		for e in men:
			e.start_attack(0, 1.0)
		var sum := 0
		for k in 60:
			var t := Time.get_ticks_usec()
			await get_tree().process_frame
			sum += Time.get_ticks_usec() - t
		took.append(sum / 60000.0)
		for e in men:
			e.queue_free()
		await get_tree().process_frame
	print("      eight men swinging: the whole picture takes %.2f ms, %.2f before" % [took[1], took[0]])


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
