extends Node
## Play the approved wizard outfit on the HD character in Wickweir.
## Started by tests/run.gd with saving off, separate from the player's regular character.
func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	Net.save_settings_enabled = false
	Net.character = {"class": &"class_headsman"}
	Net.player_name = "Wizard"
	Net.world_name = "Wizard playtest"
	Net.start_zone = "sallow_mire"
	Net.world_scene = Net.ZONES[Net.start_zone]
	var tree := get_tree()
	if tree.change_scene_to_file(Net.world_scene) != OK:
		tree.quit(1)
		return
	await tree.scene_changed
	for frame in 600:
		await tree.physics_frame
		var player := tree.get_first_node_in_group(&"local_player") as Player
		if not player:
			continue
		var entry := tree.current_scene.get_node("Wickweir") as Node3D
		var ground := tree.current_scene.get_node("Terrain") as ZoneTerrain
		var start := entry.to_global(Vector3(0,0,21))
		start.y = ground.ground_y(start) + .15
		player.set_level(20)
		var gear := {"head":"wizard_hat","chest":"wizard_robe_top","legs":"wizard_robe_bottom","main1":"wooden_staff"}
		for slot: String in gear:
			var base := ItemDB.get_item(StringName("item_" + gear[slot]))
			var item := ItemInstance.make(base,20,ItemInstance.Rarity.LEGENDARY)
			if not player.inventory.add_item(item) or player.inventory.equip(item.uid,slot) != "":
				push_error("Could not equip " + slot)
				tree.quit(2)
				return
		player.rest_at(Transform3D(Basis.IDENTITY,start))
		player.respawn()
		await tree.create_timer(1.8).timeout
		for slot: String in gear:
			if player.inventory.equipped[slot].base.id != StringName("item_" + gear[slot]):
				tree.quit(3)
				return
		print("Wizard ready in Wickweir ", player.net_head, " ", player.net_chest, " ", player.net_legs, " ", player.net_main)
		if OS.get_cmdline_user_args().has("smoke"):
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				tree.root.get_texture().get_image().save_png("user://wizard_wickweir.png")
			tree.quit()
		return
	push_error("Wickweir player did not spawn")
	tree.quit(4)
