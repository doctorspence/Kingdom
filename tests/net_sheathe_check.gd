extends Node
## Does a friend see your weapon put away, drawn and swapped? Two copies on this PC, started a few seconds apart:
##   ... --script res://tests/run.gd -- net_sheathe_check host     (then: net_sheathe_check a)
## Alda ("a") sheathes, draws, sheathes and swings; the host prints what it sees of her.

var role := "host"
var failures := 0


func _ready() -> void:
	role = OS.get_cmdline_user_args()[1]
	Net.player_name = "Host" if role == "host" else "Alda"
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	_run.call_deferred()


func _run() -> void:
	var alda := await _find_alda()
	if alda == null:
		print("RESULT %s FAIL: nobody joined" % role)
		get_tree().quit(1)
		return
	if role == "a":
		await _wait(3.0)
		for step in ["sheathe", "draw", "sheathe", "swing"]:
			match step:
				"sheathe": alda.weapons_out = false
				"draw": alda.weapons_out = true
				"swing": alda._start_attack(alda.weapon.light_combo[0], Vector3.ZERO)
			await _wait(2.5)
		await _wait(1.0)
		get_tree().quit()
		return
	_check("in hand at first", not alda.model.is_sheathed())
	for want in [true, false, true, false]:
		var t := 0.0
		while alda.model.is_sheathed() != want and t < 8.0:
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
		_check("sees it %s" % ("put away" if want else "in hand"), alda.model.is_sheathed() == want and alda.weapons_out != want)
		await _wait(0.8)
		_check("...and it stays so", alda.model.is_sheathed() == want)
	print("RESULT host %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(mini(failures, 1))


## Alda's character on this machine: her own there, the friend's copy on the host.
func _find_alda() -> Player:
	for i in 2400:
		await get_tree().physics_frame
		for p: Player in get_tree().get_nodes_in_group(&"player"):
			if p.is_multiplayer_authority() == (role == "a") and p.weapon != null and p.weapon != Player.FISTS:
				return p
	return null


func _check(what: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print("ok    " if ok else "FAIL  ", what)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
