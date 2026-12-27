extends Node
## The Town Headsman, in the real Blackthorn Vale: he is at his post leaning on his axe, takes it
## up when a player comes, swings it, and drops loot. With a folder, saves pictures (needs a window).
##   Godot_console --path . --script res://tests/run.gd -- headsman_check [folder]

var _fails := 0
var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _run() -> void:
	print("headsman_check")
	var args := OS.get_cmdline_user_args()
	_out = args[1] if args.size() > 1 else ""
	get_window().size = Vector2i(1100, 1000)
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "witch_hunter"
	_ok(Net.host_game() == OK, "host started in Blackthorn Vale")
	var p: Player = null
	for i in 600:
		await _secs(0.1)
		p = get_tree().get_first_node_in_group(&"local_player") as Player
		if p and _find():
			break
	var him := _find()
	_ok(him != null, "the Headsman is in the town")
	if p == null or him == null:
		return _end()
	p.set(&"god_mode", true)
	await _secs(2.0)
	var model: Node = him.get(&"model")
	_ok(not model.carried_axe().visible, "calm: he leans on the planted axe")
	# through a few breaths, not just one moment
	var worst := {"l": 0.0, "r": 0.0}
	for i in 30:
		await _secs(0.1)
		for s in worst:
			worst[s] = maxf(worst[s], model.get(&"_hold").miss[s])
	_ok(maxf(worst.l, worst.r) < 0.01, "both hands are round the haft (off by %.3f, %.3f)" % [worst.l, worst.r])
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var at := him.global_position
	var fwd: Vector3 = (model as Node3D).global_basis.z.normalized()
	var side := Vector3(fwd.z, 0, -fwd.x)
	await _shot(cam, at + fwd * 6.0 + side * 1.0 + Vector3(0, 1.7, 0), at + Vector3(0, 1.3, 0), "rest_front")
	await _shot(cam, at + fwd * 2.8 - side * 0.8 + Vector3(0, 2.2, 0), at + Vector3(0, 1.8, 0), "rest_close")
	await _shot(cam, at - fwd * 5.0 + side * 1.5 + Vector3(0, 2.0, 0), at + Vector3(0, 1.2, 0), "rest_back")
	# a player walks up
	var max_hp: float = him.get(&"max_health")
	p.global_position = at + fwd * 5.0 + Vector3(0, 0.3, 0)
	var attacked := false
	var shots := 0
	var armed_while_attacking := true
	for i in 160:
		await _secs(0.05)
		if not is_instance_valid(him):
			break
		var f: Vector3 = (p.global_position - him.global_position).normalized()
		var s := Vector3(f.z, 0, -f.x)
		cam.make_current()
		cam.look_at_from_position(him.global_position + s * 5.0 + f * 2.0 + Vector3(0, 2.0, 0), him.global_position + f * 1.2 + Vector3(0, 1.2, 0))
		if him.get(&"state") == 3 or String(model.current_anim()).contains("Attack") or String(model.current_anim()).contains("Regular"):
			attacked = true
			if him.get(&"state") != 0:
				armed_while_attacking = armed_while_attacking and model.carried_axe().visible
			if _out != "" and shots < 4 and i % 4 == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(_out.path_join("fight_%d.png" % shots))
				shots += 1
	print("  (at the end: state %s, anim %s, player health %s)" % [him.get(&"state"), model.current_anim(), p.get(&"health")])
	_ok(armed_while_attacking, "fighting: the axe is in his hand")
	_ok(attacked, "he attacks")
	_ok(max_hp >= 1900.0, "mini boss health (%d)" % int(max_hp))
	_ok(ItemDB.enemy_loot(&"enemy_headsman") != null, "he has loot")
	_end()


func _find() -> Node3D:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e.get(&"data") and e.get(&"data").id == &"enemy_headsman":
			return e
	return null


func _shot(cam: Camera3D, from: Vector3, to: Vector3, name_: String) -> void:
	if _out == "":
		return
	cam.make_current()
	cam.look_at_from_position(from, to)
	var fill := OmniLight3D.new()   # pictures only: the town is very dark
	fill.light_energy = 2.0
	fill.omni_range = 12.0
	add_child(fill)
	fill.global_position = from + Vector3(0, 1.0, 0)
	for n in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await _secs(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(name_ + ".png"))
	fill.queue_free()


func _end() -> void:
	print("headsman_check: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails else 0)
