extends Node
## Temporary vanguard for an unsaved expedition in the actual Sallow Mire.
var fort:Node3D
var player:Player

func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	Net.player_name = "Cutter's Friend"
	Net.world_name = "Buried Fort Test"
	Net.world_scene = Net.ZONES["sallow_mire"]
	Net.start_zone = "sallow_mire"
	var tree := get_tree()
	var in_realm := OS.get_cmdline_user_args().has("realm")
	if in_realm:
		Net.world_scene = Net.REALM_SCENE
		if Net.host_game()!=OK:
			tree.quit(1)
			return
	elif tree.change_scene_to_file(Net.world_scene) != OK:
		tree.quit(1)
		return
	await tree.scene_changed
	for i in 3600:
		await tree.physics_frame
		player = tree.get_first_node_in_group(&"local_player") as Player
		if player: break
	var zone: Node = tree.current_scene.get("zones")["sallow_mire"] if in_realm else tree.current_scene
	fort = zone.get_node("BuriedFort")
	if not player or not fort.has_node("Rescue"):
		tree.quit(2)
		return
	var spawn := fort.to_global(Vector3(0,28,100))
	spawn.y = zone.get_node("Terrain").ground_y(spawn)+.12
	player.set_level(18)
	for item in player.stats.class_data.starting_items:
		var gear := ItemInstance.make(item,18,ItemInstance.Rarity.RARE)
		if player.inventory.add_item(gear):
			player.inventory.equip(gear.uid)
	player.rest_at(Transform3D(Basis.IDENTITY,spawn))
	player.respawn()
	await tree.create_timer(.6).timeout
	print("FORT ready ",fort.to_local(player.global_position))
	await run_test()

func run_test() -> void:
	if OS.get_cmdline_user_args().has("smoke"):
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://fort_entrance.png")
		get_tree().quit()
