extends Node
## The bugs found in the December 25 scan that show in a single fight: each one must stay fixed.
##   ... --headless --script res://tests/run.gd -- scan_fixes_check

var player: Player
var scene: Node
var hud: Node
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _s(t: float) -> void:
	for i in int(t * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _blow(dmg: float, poise := 0.0, status := Effects.Status.BLEED, amount := 0.0, unblock := false) -> int:
	var h := HitInfo.new()
	h.damage = dmg
	h.poise_damage = poise
	h.status = status
	h.status_amount = amount
	h.unblockable = unblock
	h.parryable = false
	h.origin = player.global_position + player.model.forward() * 2.0
	return player.receive_hit(h)


func _run() -> void:
	get_tree().create_timer(80.0).timeout.connect(func() -> void:
		print("SCAN FIXES CHECK: FAIL (timeout)")
		get_tree().quit(3))
	scene = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _s(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	hud = scene.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method(&"_open_chat"))[0]
	for n in get_tree().get_nodes_in_group(&"enemies"):
		(n as Node3D).global_position = Vector3(60, 0, 60)
	await _s(0.4)
	await _deaths()
	await _shift()
	await _hold_the_line()
	await _helpers()
	_sleeping_places()
	hud._open_chat()
	var was := Net.typing
	scene.queue_free()
	await _s(0.2)
	_check("the game ends with the chat line open: the next one listens to your keys", was and not Net.typing)
	print("SCAN FIXES CHECK: ", "PASS" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(mini(failures, 1))


func _coins_in_piles() -> int:
	var sum := 0
	for p in Loot.piles():
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			sum += int(p.coins)
	return sum


## A blow whose bleed or frost kills, and which also breaks your balance, must leave you dead.
func _deaths() -> void:
	for status in [Effects.Status.BLEED, Effects.Status.FROST]:
		var word: String = Effects.Status.keys()[status].to_lower()
		player.respawn()
		await _s(0.3)
		player.inventory.coins = 500
		player.health = 12.0
		var r := _blow(3.0, 500.0, status, 1000.0)
		_check("%s kills through a balance break: dead (%s), 500 coins in the pile" % [word, player.state_name()],
				r == HitInfo.Result.KILLED and player.state == Player.State.DEAD and _coins_in_piles() == 500)
		await _s(0.5)
		_check("...and stays dead", player.state == Player.State.DEAD)
		player.inventory.coins = 7
		_check("...and another blow does nothing to you or your pile", _blow(3.0) == HitInfo.Result.IGNORED and _coins_in_piles() == 500)
	player.respawn()
	await _s(0.3)
	# A deadly fall in the middle of a swing, with the next swing already asked for.
	player._start_attack(player.weapon.light_combo[0], Vector3.ZERO)
	player._air_attack = true
	player._attack.t = 0.9
	player._buffer(&"light")
	player._fall_peak_y = player.global_position.y + 200.0
	player.velocity.y = -1.0
	await _s(0.3)
	_check("a deadly fall during an air attack: dead (%s)" % player.state_name(), player.state == Player.State.DEAD)
	player.respawn()
	await _s(0.5)


func _tap_shift() -> bool:
	var rolled := false
	Input.action_press("dodge_sprint")
	await _s(0.07)
	Input.action_release("dodge_sprint")
	for i in 20:
		await get_tree().physics_frame
		rolled = rolled or player.state == Player.State.ROLL
	return rolled


func _shift() -> void:
	hud._open_chat()
	await _s(0.1)
	_check("Shift while typing in chat doesn't roll", not await _tap_shift())
	hud._close_chat()
	await _s(0.3)
	hud._toggle_book("inventory")
	await get_tree().process_frame
	await _s(0.1)
	_check("Shift in a menu doesn't roll", Net.in_menu and not await _tap_shift())
	hud._close_panels()
	await get_tree().process_frame
	await _s(0.5)
	_check("...and it still rolls when you play", await _tap_shift())
	await _s(1.2)


func _hold_the_line() -> void:
	player._set_class(Classes.by_id(&"class_bulwark"))
	player.set_level(20)
	player.stats.set_subclass(Subclasses.by_id(&"subclass_guardian"))
	await _s(0.3)
	var slot := -1
	for i in player.caster.abilities().size():
		if player.caster.abilities()[i].kind == AbilityData.Kind.HOLD_THE_LINE:
			slot = i
	_check("the Guardian has Hold the Line", slot >= 0)
	for broken in [false, true]:
		player.respawn()
		await _s(0.3)
		player.caster.refill()
		player.caster._set_resource(999.0)
		player._buffer(StringName("ability_%d" % slot))
		await _s(0.6)
		_check("Hold the Line covers you while you hold it", player.effects.has_mod(&"hold_line") and _blow(5.0) == HitInfo.Result.BLOCKED)
		if broken:
			_blow(3.0, 500.0, Effects.Status.BLEED, 0.0, true)
		else:
			player._buffer(&"roll")
		await _s(1.5)
		var r := _blow(20.0)
		_check("...%s, it stops: a blow on an open guard hurts" % ("broken by an unblockable blow" if broken else "let go"),
				not player.effects.has_mod(&"hold_line") and r == HitInfo.Result.HIT)
		await _s(0.8)


## Boss helpers stand round the boss also in a zone that isn't at the world's origin.
func _helpers() -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0, 5, -412)
	scene.add_child(holder)
	for id in ["hc_odo_vane", "hc_aldous_grey"]:
		var boss := (load("res://game/enemies/%s.tscn" % id) as PackedScene).instantiate() as Enemy
		boss.position = Vector3(5, 0, 5)
		holder.add_child(boss)
		await _s(0.05)
		boss._finish_roar()
		var far := 0.0
		for a in boss._adds:
			far = maxf(far, (a as Node3D).global_position.distance_to(boss.global_position))
		_check("%s calls %d helpers, at most %.1f m away" % [id, boss._adds.size(), far], boss._adds.size() == 2 and far < 8.0)
		boss._free_adds()
		boss.queue_free()
		await _s(0.05)


## A sleeper that was removed leaves its place free, and doesn't stop the look at the places beside it.
func _sleeping_places() -> void:
	var here := get_tree().get_nodes_in_group(&"enemies")
	var asks := here[0] as Enemy
	var sleeper := here[1] as Enemy
	var fire := Vector3(1, 2, 3)
	var gone := (load("res://game/enemies/marauder.tscn") as PackedScene).instantiate() as Enemy
	EnemyPost._rest_claims["%s:0" % fire] = gone
	gone.free()
	_check("a removed sleeper's place is free", not asks.post._slot_taken(fire, 0))
	EnemyPost._rest_claims["%s:1" % fire] = sleeper
	sleeper.post.resting = true
	_check("...and the living one beside it still counts", asks.post._slot_taken(fire, 0))
	sleeper.post.resting = false
	EnemyPost._rest_claims.clear()
