extends SceneTree
## Starts an automated check after the game's autoloads (InputSetup, CombatFx)
## are ready, so check scripts can use them.
##
## Run (from the project folder), naming the check after "--":
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- movement_check
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- combat_check

func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Checks must not change your saved name or join address.
	root.get_node("Net").set(&"save_settings_enabled", false)
	# ...and must not use your saved character choice.
	root.get_node("Net").set(&"character", {})
	root.get_node("Net").set(&"player_name", "Tester")
	# (KINGDOM_TEST_PORT: another port, so checks that host can run side by side. Never the game's own.)
	var port := OS.get_environment("KINGDOM_TEST_PORT")
	root.get_node("Net").set(&"port", int(port) if port.is_valid_int() and int(port) != 31415 else 31499)
	root.get_node("Net").set(&"world_scene", "res://levels/sandbox/combat_test.tscn")
	var args := OS.get_cmdline_user_args()
	var check_name := args[0] if args.size() > 0 else "movement_check"
	var script: GDScript = load("res://tests/%s.gd" % check_name)
	if script == null:
		push_error("No check named %s" % check_name)
		quit(2)
		return
	if not script.can_instantiate():  # it doesn't compile: stop here instead of hanging
		push_error("The check %s has script errors (see above)" % check_name)
		quit(2)
		return
	root.add_child(script.new())
