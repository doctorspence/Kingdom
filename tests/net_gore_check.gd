extends Node
## Two copies of the game: a guest's killing blow takes the same limb on both screens, and a rest
## puts it back on both. Run "net_gore_check host", then "net_gore_check a"; both must say OK.

const Parts := preload("res://game/combat/gore/body_parts.gd")

var role := "host"


func _ready() -> void:
	role = OS.get_cmdline_user_args()[1]
	Net.player_name = role
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL  %s: nobody came" % role)
		get_tree().quit(3))
	_run()


func _run() -> void:
	while get_tree().get_nodes_in_group(&"player").size() < 2:
		await get_tree().physics_frame
	CombatFx.gore = 2
	var e := get_tree().current_scene.get_node("Enemies/Marauder") as Enemy
	var me := get_tree().get_first_node_in_group(&"local_player") as Player
	if role == "host":
		e.set_physics_process(false)
		e.health = 1.0
		e.data = e.data.duplicate()
		e.data.block_chance = 0.0
		e.data.reflex_block_chance = 0.0
		e.data.dodge_roll_chance = 0.0
	await _seconds(2.0)
	if role == "a":
		me.global_position = e.global_position + Vector3(0, 0, 1.6)
		await _seconds(1.0)
		var sk := e.model._skeleton
		var seg := Parts.segment(sk, Parts.find(sk, &"head"))
		var hit := HitInfo.new()
		hit.damage = 99999.0
		hit.attacker = me
		hit.origin = me.global_position
		hit.part = &"head"
		hit.point = seg[0].lerp(seg[1], 0.5)
		hit.dir = Vector3(0.9, 0.1, -0.4).normalized()
		hit.blade = Vector3(0.3, 0.0, -0.95).normalized()
		hit.edge = CombatFx.Edge.BLADE
		e.receive_hit(hit)
	else:
		while e.state != Enemy.State.DEAD:
			await get_tree().physics_frame
		e.set_physics_process(true)  # held still until now; the guest learns of the death from here
	await _seconds(3.0)
	_check("the head is off", CombatFx.LimbGore.is_severed(e.model))
	_check("it lies in the world", _pieces() >= 1)
	var fell := e.model.ragdoll
	var went := (fell.chest() - e.global_position) * Vector3(1, 0, 1) if fell else Vector3.ZERO
	_check("he fell by himself, away from the blow (%s)" % went.snappedf(0.01), fell != null and went.z < -0.2)
	if role == "host":
		e.reset_from_rest()
	await _seconds(3.0)
	_check("...and standing", e.model.ragdoll == null)
	_check("a rest makes it whole", not CombatFx.LimbGore.is_severed(e.model) and _pieces() == 0)
	await _seconds(2.0 if role == "host" else 0.2)
	get_tree().quit()


func _pieces() -> int:
	return CombatFx.world().get_children().filter(func(n: Node) -> bool:
		return n is RigidBody3D and not n.is_queued_for_deletion()).size()


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _check(label: String, ok: bool) -> void:
	print("%s %s: %s" % ["ok   " if ok else "FAIL ", role, label])
