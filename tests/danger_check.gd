extends Node
## Automated danger-sense check: calm at full health, on when one more blow could kill you,
## faint when hurt but alone, off with the setting; warnings are never muffled; breathing.
##   ... --headless --path . --script res://tests/run.gd -- danger_check
## Windowed with "shots" after it: also saves pictures to user://shots/danger_*.png

var failures := 0
var player: Player
var sense: DangerSense


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Prefs.danger_effects = true  # (off unless the player turns them on)
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _seconds(0.5)
	player = get_tree().get_first_node_in_group(&"local_player") as Player
	sense = get_tree().root.find_children("*", "DangerSense", true, false)[0]
	var foe := scene.get_node("Enemies/Marauder") as Enemy
	(scene.get_node("Enemies/Marauder2") as Enemy).global_position = Vector3(60, 0, 60)
	foe.global_position = player.global_position + Vector3(0, 0, -5)
	foe.target = player
	foe._set_state(Enemy.State.CHASE)
	foe.set_physics_process(false)  # it threatens, but never swings

	player.health = player.max_health()
	await _seconds(0.5)
	var blow := sense.next_blow()
	_check("the foe's blow is worked out (%.0f of %.0f health)" % [blow, player.max_health()], blow > 5.0)
	_check("full health: calm", blow >= player.max_health() or sense.level == 0.0)
	_check("calm: no filters left on the sound", _filters() == 0)
	await _shot("calm")

	player.health = blow + 1.0
	await _seconds(0.4)
	_check("just over one blow: not lethal yet (%.2f)" % sense.level, sense.level < DangerSense.LETHAL * 0.6)
	player.health = blow * 0.5
	var beats := sense.beats
	await _seconds(1.5)
	_check("one blow could kill: strong (%.2f), %d beats" % [sense.level, sense.beats - beats],
			sense.level > 0.7 and sense.beats - beats >= 2)
	_check("the three world groups are muffled", _filters() == 3)
	_check("the warnings are not", AudioServer.get_bus_effect_count(AudioServer.get_bus_index(&"Senses")) == 0
			and SfxLibrary.cue(&"warn_glint")["bus"] == &"Senses" and SfxLibrary.cue(&"warn_danger")["bus"] == &"Senses")
	await _shot("lethal")

	foe._set_state(Enemy.State.IDLE)
	foe.target = null
	player.health = player.max_health() * 0.2
	await _seconds(3.0)
	_check("hurt but alone: faint (%.2f)" % sense.level, absf(sense.level - DangerSense.HURT) < 0.05)
	player.health = player.max_health()
	await _seconds(1.5)
	_check("healed: calm again, sound clear", sense.level == 0.0 and _filters() == 0)

	player._spend_stamina(9999.0)
	await _seconds(0.3)
	_check("spent: breathing hard (%.2f)" % sense.breath, sense.breath > 0.5 and sense._breathing.playing)
	await _seconds(6.0)
	_check("wind back: quiet", sense.breath == 0.0 and not sense._breathing.playing)

	player.health = player.max_health() * 0.1
	await _seconds(0.5)
	Prefs.danger_effects = false
	await _seconds(0.1)
	_check("switched off: nothing", sense.level == 0.0 and _filters() == 0 and not sense._rect.visible)
	Prefs.danger_effects = true
	await _seconds(0.5)
	scene.free()
	_check("leaving the level clears the sound", _filters() == 0)
	print("PASS: 0 problem(s)" if failures == 0 else "FAIL: %d problem(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _filters() -> int:
	var n := 0
	for g in DangerSense.MUFFLED:
		n += AudioServer.get_bus_effect_count(AudioServer.get_bus_index(g))
	return n


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(shot_name: String) -> void:
	if not OS.get_cmdline_user_args().has("shots"):
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://shots")
	get_viewport().get_texture().get_image().save_png("user://shots/danger_%s.png" % shot_name)


func _check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1
