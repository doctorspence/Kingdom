extends Node
## Do friends see the White Knights dressed as the host does? Two copies on this PC:
##   ... --script res://tests/run.gd -- net_looks_check host     (and: net_looks_check a)
## Five Zealots spawned after the friend joined, five before, and one placed in the level.
## Each prints "RESULT <role> looks=..."; the two lines must be the same.

const SCENES := ["zealot", "wk_crossbowman", "wk_recruit"]
var role := "host"
var root_: Node3D


func _init() -> void:
	name = "NetLooksCheck"   # the same path on both machines


func _ready() -> void:
	role = OS.get_cmdline_user_args()[1]
	Net.player_name = "Host" if role == "host" else "Alda"
	root_ = Node3D.new()
	root_.name = "Men"
	add_child(root_)
	var sp := MultiplayerSpawner.new()
	sp.name = "Spawner"
	for s: String in SCENES:
		sp.add_spawnable_scene("res://game/enemies/%s.tscn" % s)
	add_child(sp)
	sp.spawn_path = sp.get_path_to(root_)
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	var placed: Enemy = load("res://game/enemies/zealot.tscn").instantiate()
	placed.name = "Placed"
	placed.position = Vector3(40, 0, 40)
	add_child(placed)
	if role == "host":
		_add(5)
	_run.call_deferred()


func _add(n: int) -> void:
	for i in n:
		var e: Enemy = load("res://game/enemies/%s.tscn" % SCENES[i % SCENES.size()]).instantiate()
		e.position = Vector3(40 + root_.get_child_count() * 1.5, 0, 34)
		e.name = "Man%d" % root_.get_child_count()
		root_.add_child(e, true)


func _run() -> void:
	for i in 1200:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group(&"player").size() >= 2:
			break
	await get_tree().create_timer(2.0).timeout
	if role == "host":
		_add(5)
	await get_tree().create_timer(4.0).timeout
	var out := []
	for e: Node in [get_node("Placed")] + root_.get_children():
		var k := e as Enemy
		out.append("%s:%d:%s:%s" % [k.name, k.net_look, k.outfit_key().get_file(), k._weapon.scene_file_path.get_file() if k._weapon else "-"])
	out.sort()
	print("RESULT %s looks=%s" % [role, out])
	await get_tree().create_timer(3.0 if role == "host" else 0.5).timeout
	get_tree().quit()
