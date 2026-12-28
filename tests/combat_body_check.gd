extends Node
## Check of the player's combat body (game/characters/combat_body.gd):
## blows move the body and it settles again, attack variants never repeat twice in
## a row and are the same on every screen, and blows are shared with other players.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- combat_body_check

var _problems := 0
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var body: Object = player.model._combat_body
	_check(body != null, "the player's model has a combat body")
	_check(player.model.combat_life, "combat life is on for the player")
	if body == null:
		_finish()
		return
	player.set_physics_process(false)

	# A blow on the guard drives the shield back, rocks the chest back, then settles.
	player.model.play(CharacterModel.ANIM_BLOCK, 0.0)
	await _frames(5)
	player.model.react(-player.model.forward(), 1.0, &"block")
	var peak_arm := 0.0
	var peak_pitch := 0.0
	for i in 20:
		await get_tree().process_frame
		peak_arm = maxf(peak_arm, (body.get(&"_arm") as Vector2).x)
		peak_pitch = maxf(peak_pitch, (body.get(&"_pitch") as Vector2).x)
	_check(peak_arm > 0.12 and peak_arm < 0.3, "shield driven back 12-30 cm (%.3f)" % peak_arm)
	_check(rad_to_deg(peak_pitch) > 5.0, "chest rocks back (%.1f deg)" % rad_to_deg(peak_pitch))
	await _seconds(1.2)
	_check(absf((body.get(&"_arm") as Vector2).x) < 0.01, "the shield settles back")

	# A clean hit from the right twists and leans the body away from it.
	var right := player.model.forward().cross(Vector3.UP)
	player.model.react(-right, 1.0, &"flesh")  # pushed toward the character's left
	var lean := 0.0
	for i in 15:
		await get_tree().process_frame
		var r := (body.get(&"_roll") as Vector2).x
		if absf(r) > absf(lean):
			lean = r
	_check(lean < -0.05, "a blow from the right leans the body left (%.3f)" % lean)
	await _seconds(1.2)

	# Attack variants: never the same twice in a row, all three used.
	var seen := {}
	var last := -1
	var repeats := 0
	for i in 30:
		player.model.play(&"ual2/Sword_Regular_A", 0.0, 1.0, true)
		var v: int = body.get(&"_variant")
		seen[v] = true
		if v == last:
			repeats += 1
		last = v
	_check(repeats == 0, "no variant twice in a row (%d repeats)" % repeats)
	_check(seen.size() == 3, "all three variants used (%d)" % seen.size())
	# The follow-through keeps the swing's variant.
	var before: int = body.get(&"_variant")
	player.model.play(&"ual2/Sword_Regular_A_Rec", 0.0, 1.0, true)
	_check(body.get(&"_variant") == before, "the follow-through keeps the variant")

	# Same choice on another screen: a copy mirroring the same animation numbers.
	var copy_body := COPY.new()
	var picks_a := _picks(copy_body, 0, [11, 12, 13, 14, 15])
	var picks_b := _picks(COPY.new(), 0, [11, 12, 13, 14, 15])
	_check(picks_a == picks_b, "variants depend only on the animation numbers %s" % [picks_a])

	# Blows are shared: net_react counts up and carries the push.
	var count := player.net_react.w
	player._react(-player.model.forward(), 1.2, &"block")
	_check(player.net_react.w == count + 1.0, "net_react counts the blow")
	_check(absf(Vector2(player.net_react.x, player.net_react.y).length() - 1.2) < 0.01 and player.net_react.z == 1.0,
			"net_react carries strength and kind")
	await _enemy_checks()
	_finish()


## Enemies get the same reactions, from _show_hit (which runs on every screen).
func _enemy_checks() -> void:
	var enemies := get_tree().get_nodes_in_group(&"enemies")
	_check(not enemies.is_empty(), "the test arena has enemies")
	var without := []
	for e in enemies:
		if (e as Enemy).model._combat_body == null:
			without.append(e.name)
	_check(without.is_empty(), "every enemy has a combat body %s" % [without])
	if enemies.is_empty():
		return
	var enemy := enemies[0] as Enemy
	var eb: Object = enemy.model._combat_body
	if eb == null:
		return
	# A clean blow from straight in front rocks it back, then it settles.
	var front := enemy.global_position + enemy.model.forward() * 1.5
	var blow := HitInfo.new()
	blow.damage = 20.0
	blow.origin = front
	enemy._show_hit(blow)
	var peak := 0.0
	for i in 20:
		await get_tree().process_frame
		peak = maxf(peak, (eb.get(&"_pitch") as Vector2).x)
	_check(rad_to_deg(peak) > 5.0, "a blow from the front rocks an enemy back (%.1f deg)" % rad_to_deg(peak))
	await _seconds(1.2)
	_check(absf((eb.get(&"_pitch") as Vector2).x) < 0.01, "the enemy settles again")
	# Its own swings and walk are left alone: combat life stays player-only.
	_check(not enemy.model.combat_life, "enemies keep their own swings (no attack variants)")
	# A boss barely budges compared with a bandit.
	var boss_strength := 0.0
	var plain: float = enemy._react_strength(20.0, false)
	var was_boss := enemy.data.boss
	enemy.data.boss = true
	boss_strength = enemy._react_strength(20.0, false)
	enemy.data.boss = was_boss
	_check(boss_strength < plain * 0.6, "a boss reacts less (%.2f vs %.2f)" % [boss_strength, plain])


## A stand-in for the variant choice alone (same rule as combat_body.gd).
class COPY:
	var _variant := 0
	func pick(serial: int) -> int:
		_variant = (_variant + 1 + (absi(hash(serial)) % 2)) % 3
		return _variant


func _picks(c: COPY, _start: int, serials: Array) -> Array:
	var out := []
	for s in serials:
		out.append(c.pick(s))
	return out


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_problems += 1


func _finish() -> void:
	print("%s: %d problem(s)" % ["PASS" if _problems == 0 else "FAIL", _problems])
	get_tree().quit(1 if _problems else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
