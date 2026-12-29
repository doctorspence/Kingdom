extends Node
## Offline playtest. tests/run.gd turns saving off before the session starts.
func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	Net.save_settings_enabled = false
	Net.player_name = "Wickweir Tester"
	Net.world_name = "Wickweir Playtest"
	Net.world_scene = Net.ZONES["sallow_mire"]
	Net.start_zone = "sallow_mire"
	var tree := get_tree()
	if tree.change_scene_to_file(Net.world_scene) != OK:
		tree.quit(1)
		return
	await tree.scene_changed
	for frame in 300:
		await tree.physics_frame
		var player := tree.get_first_node_in_group(&"local_player") as Player
		if not player:
			continue
		var zone := tree.current_scene
		var entry := zone.get_node("Wickweir") as Node3D
		var ground := zone.get_node("Terrain") as ZoneTerrain
		var start := entry.to_global(Vector3(0,0,21))
		start.y = ground.ground_y(start)+.15
		player.set_level(20)
		for base in player.stats.class_data.starting_items:
			var gear := ItemInstance.make(base,20,ItemInstance.Rarity.RARE)
			if player.inventory.add_item(gear):
				player.inventory.equip(gear.uid)
		player.rest_at(Transform3D(Basis.IDENTITY,start))
		player.respawn()
		if OS.get_cmdline_user_args().has("smoke"):
			await tree.create_timer(1.2).timeout
			print("Wickweir playtest ready: ",player.level()," at ",entry.to_local(player.global_position))
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				tree.root.get_texture().get_image().save_png("user://wickweir_entry.png")
			tree.quit()
		return
	push_error("Could not place the Wickweir test player")
	tree.quit(2)
