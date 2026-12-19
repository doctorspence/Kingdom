extends Node
## Run two copies via tests/run.gd with separate APPDATA folders under build/.
## Example: -- guest_save_check host leave, then -- guest_save_check guest leave.
## Use the same scenario on both sides: leave, travel, or disconnect.

var _departures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var build := ProjectSettings.globalize_path("res://build/").simplify_path().trim_suffix("/") + "/"
	if not OS.get_user_data_dir().simplify_path().begins_with(build) or args.size() != 3 \
			or args[1] not in ["host", "guest"] or args[2] not in ["leave", "travel", "disconnect"]:
		print("Refusing to run outside isolated build/ profiles or without role and scenario.")
		get_tree().quit(2)
		return
	get_tree().create_timer(25.0).timeout.connect(func() -> void:
		print("FAIL  timed out waiting for the other player")
		get_tree().quit(3))
	Net.port = 31567
	Net.player_name = "%s %d" % [args[1], OS.get_process_id()]
	Net.world_name = "World %s %d" % [Net.player_name, Time.get_unix_time_from_system()]
	if args[1] == "host":
		# Count from startup. A fast guest can leave while the host is still
		# waiting for the initial placement and HUD to settle.
		multiplayer.peer_disconnected.connect(func(_peer: int) -> void: _departures += 1)
		if Net.host_game() != OK:
			get_tree().quit(2)
			return
	else:
		Net.join_game("127.0.0.1")
	while get_tree().get_nodes_in_group(&"player").size() < 2:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout  # placement, world name and HUD
	var me := get_tree().get_first_node_in_group(&"local_player") as Player
	var world := Net.world_name
	# Let the sandbox exercise the real world-save gate without building a landscape.
	add_to_group(&"zone_terrain")
	Net.save_settings_enabled = true
	me.inventory.coins = 11
	me.save_character()
	var host := args[1] == "host"
	var coins := 123 if host else 456
	me.inventory.coins = coins
	if host:
		if args[2] == "disconnect":
			await get_tree().create_timer(1.0).timeout
		else:
			var expected := 2 if args[2] == "travel" else 1
			while _departures < expected:
				await get_tree().process_frame
		Net.leave()
	elif args[2] == "leave":
		Net.leave()
	elif args[2] == "travel":
		Net._go_join(Net.world_scene, "")
	# Wait for teardown, including the guest's server_disconnected handler.
	while is_instance_valid(me) and me.is_inside_tree():
		await get_tree().process_frame
	if not host and args[2] == "travel":
		while get_tree().get_first_node_in_group(&"local_player") == null:
			await get_tree().process_frame
		var rejoined := get_tree().get_first_node_in_group(&"local_player") as Player
		if rejoined.inventory.coins != coins:
			print("FAIL  rejoined with %d coins, expected %d" % [rejoined.inventory.coins, coins])
			get_tree().quit(1)
			return
		await get_tree().create_timer(0.3).timeout
		Net.leave()
	var saved := SaveSystem.load_character(Net.player_name)
	var actual := int(saved.get("inventory", {}).get("coins", -1))
	var wrote_world := not SaveSystem.load_world(world).is_empty()
	var ok := actual == coins and wrote_world == host
	print("%s  %s %s  coins=%d expected=%d wrote_world=%s" % [
		"PASS" if ok else "FAIL", args[1], args[2], actual, coins, wrote_world])
	Net.save_settings_enabled = false
	# Let queued scene changes and the loading overlay finish before shutdown.
	await get_tree().create_timer(1.0).timeout
	get_tree().quit(0 if ok else 1)
