extends Node
## Before/after viewpoints for the Gullet art overhaul (docs/gullet_overhaul/AUDIT.md lists them).
## Not a pass/fail check. Windowed. Loads the Tithelands once, parks the (hidden) player under the
## camera so streaming, culling and the cave light work as in play, and saves user://shots/go_<name>.png.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_gullet_overhaul [only=name1,name2] [time=0.35]
## Spot kinds (yaw: 0 = north (-z), 90 = west, -90 = east, 180 = south; pitch in degrees, negative = down):
##   w  world x, z; camera h m above the terrain
##   d  distance s (m) along the descent tunnel from the adit mouth; yaw is added to the tunnel's direction
##   g  Gullet-local x, z (floor y 0, decks y 4); camera at y = h
##   o  straight-down overview of the whole Gullet (orthographic, extra light)

const SPOTS := [
	# Area 0: Mill Lane through the approach to the quarry clearing
	["a0_1_lane_weir", "w", -100.0, -34.0, 2.0, 29.0, 0.0],
	["a0_2_lane_mid", "w", -110.0, -52.0, 2.0, 24.0, 0.0],
	["a0_3_lane_late", "w", -118.0, -70.0, 2.0, 21.0, 0.0],
	["a0_4_clearing", "w", -122.0, -78.0, 2.2, 55.0, -2.0],
	# Area 0 additions (2026-12-01, area 0 build): deep in the woods, the woods opening onto the
	# felled clearing, and from the clearing back at the wall of trees.
	["a0_5_woods_deep", "w", -96.0, -26.0, 2.0, 29.0, 0.0],
	["a0_6_woods_to_clearing", "w", -113.0, -58.0, 2.0, 28.0, -1.0],
	["a0_7_clearing_back", "w", -124.0, -82.0, 2.2, -153.0, 0.0],
	# Area 1: quarry floor, adit mouth, inside the adit, the descent
	["a1_1_quarry_floor", "w", -140.0, -96.0, 2.0, 86.0, 0.0],
	["a1_2_adit_mouth", "w", -158.0, -98.0, 1.8, 90.0, 2.0],
	["a1_3_adit_inside", "d", 4.0, 0.0, 1.7, 0.0, -3.0],
	["a1_4_adit_lookout", "d", 8.5, 0.0, 1.7, 180.0, 0.0],
	["a1_5_descent_s20", "d", 20.0, 0.0, 1.7, 0.0, -6.0],
	["a1_6_descent_s50", "d", 50.0, 0.0, 1.7, 0.0, -6.0],
	["a1_7_descent_s80", "d", 80.0, 0.0, 1.7, 0.0, -4.0],
	# Area 2: Entrance Yard
	["a2_1_yard_from_door", "g", -57.0, 22.5, 1.8, -90.0, -5.0],
	["a2_2_yard_to_door", "g", -44.0, 25.0, 1.8, 90.0, -5.0],
	# Area 3: Old Tunnels and side loops
	["a3_1_tunnel_from_yard", "g", -38.0, 25.0, 1.8, -90.0, -3.0],
	["a3_2_long_hall", "g", -27.0, 26.0, 1.8, 0.0, -3.0],
	["a3_3_archer_nook", "g", -29.0, 14.0, 1.8, 42.0, -5.0],
	["a3_4_west_tunnel", "g", -39.0, 12.0, 1.8, 0.0, -3.0],
	["a3_5_secret_wall", "g", -39.0, 4.0, 1.8, 90.0, -5.0],
	["a3_6_hidden_chest", "g", -49.5, 4.0, 1.8, 90.0, -12.0],
	["a3_7_barricade_camp_side", "g", -18.0, -2.0, 1.8, 180.0, -5.0],
	["a3_8_barricade_front", "g", -18.0, 12.0, 1.8, 0.0, -5.0],
	["a3_9_leg_to_camp", "g", -38.0, -5.0, 1.8, -90.0, -3.0],
	# Area 4: Bandit Camp
	["a4_1_camp_entry", "g", -13.0, -5.0, 1.8, -90.0, -5.0],
	["a4_2_campfire", "g", 0.0, 3.0, 1.8, -47.0, -8.0],
	["a4_3_camp_from_east", "g", 24.0, -3.0, 1.8, 90.0, -3.0],
	["a4_4_walkway", "g", -10.0, -16.0, 5.8, -90.0, -5.0],
	["a4_5_walkway_overlook", "g", 8.0, -14.0, 5.8, 180.0, -25.0],
	# Area 5: Halfway Shrine
	["a5_1_shrine_corridor", "g", 17.0, 12.0, 1.8, 180.0, -5.0],
	["a5_2_shrine_alcove", "g", 12.0, 17.6, 1.8, -90.0, -8.0],
	# Area 6: Excavation
	["a6_1_dig_entry", "g", 31.0, -2.0, 1.8, -90.0, -3.0],
	["a6_2_rope_bridge", "g", 25.5, -15.9, 5.8, -90.0, -5.0],
	["a6_3_north_gallery", "g", 36.0, -24.3, 5.8, -90.0, -15.0],
	["a6_4_dig_from_east", "g", 66.0, -8.0, 1.8, 90.0, -3.0],
	["a6_5_falls", "g", 48.0, -6.0, 1.8, 180.0, 5.0],
	["a6_6_blackstone_dig", "g", 44.0, -9.0, 1.8, 128.0, -10.0],
	# Area 7: Deep Chamber, Harl's arena
	["a7_1_approach", "g", 49.0, 5.0, 1.8, 180.0, -3.0],
	["a7_2_fog_gate", "g", 49.0, 18.5, 1.8, 180.0, -3.0],
	["a7_3_arena_from_gate", "g", 49.0, 25.5, 1.8, 108.0, -5.0],
	["a7_4_blackstone", "g", 30.0, 31.0, 1.8, 180.0, -8.0],
	["a7_5_shortcut_gate", "g", 12.0, 30.0, 1.8, 90.0, -5.0],
	["a7_6_arena_high", "g", 57.0, 32.0, 6.0, 90.0, -18.0],
	# Area 8: river and water
	["a8_1_seep", "g", 16.0, -10.0, 1.8, 0.0, -8.0],
	["a8_2_stream_camp", "g", 19.0, -6.0, 1.8, -117.0, -10.0],
	["a8_3_stream_dig", "g", 38.0, -1.0, 1.8, -90.0, -10.0],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var only := PackedStringArray()
	# time=0.35 shoots at another time of day (default 0.45, late morning); the file name gets _t0.35.
	var day_time := 0.45
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("only="):
			only = String(a).substr(5).split(",")
		if String(a).begins_with("time="):
			day_time = String(a).substr(5).to_float()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(600)  # ForestFelling builds over ~7 s in slices; let it finish before the first shot
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var g: Node3D = scene.get_node("Gullet")
	var o := g.global_position
	var dn := get_tree().get_first_node_in_group(&"day_night")
	if dn and dn.has_method(&"set_time"):
		dn.call(&"set_time", day_time)
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	get_tree().root.add_child(cam)
	QuarryDescent.compute()
	for spot in SPOTS:
		var name: String = spot[0]
		if not only.is_empty() and not only.has(name):
			continue
		var kind: String = spot[1]
		var pos := Vector3.ZERO
		var yaw: float = spot[5]
		var sun: DirectionalLight3D = null
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.far = 1500.0
		match kind:
			"w":
				var at := Vector3(spot[2], 0, spot[3])
				var terrain := ZoneTerrain.at(get_tree(), at)
				pos = Vector3(at.x, terrain.ground_y(at) + spot[4], at.z)
			"d":
				var s: float = spot[2]
				var k := 0
				while k < QuarryDescent.cum.size() - 2 and QuarryDescent.cum[k + 1] < s:
					k += 1
				var a3: Vector3 = QuarryDescent.pts[k]
				var b3: Vector3 = QuarryDescent.pts[k + 1]
				var t := clampf((s - QuarryDescent.cum[k]) / maxf(0.001, QuarryDescent.cum[k + 1] - QuarryDescent.cum[k]), 0.0, 1.0)
				pos = a3.lerp(b3, t) + Vector3(0, spot[4], 0)
				var dir := b3 - a3
				yaw += rad_to_deg(atan2(-dir.x, -dir.z))
			"g":
				pos = o + Vector3(spot[2], spot[4], spot[3])
			"o":
				cam.projection = Camera3D.PROJECTION_ORTHOGONAL
				cam.size = 105.0
				cam.far = 200.0
				pos = o + Vector3(0, 14.5, 0)
				sun = DirectionalLight3D.new()
				sun.light_energy = 2.5
				sun.rotation_degrees = Vector3(-90, 0, 0)
				get_tree().root.add_child(sun)
		if player:
			player.global_position = Vector3(pos.x, pos.y - (spot[4] as float) + 0.3, pos.z) if kind != "o" else o + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			_hide_body(player)
		cam.global_position = pos
		cam.rotation = Vector3(deg_to_rad(-90.0 if kind == "o" else float(spot[6])), deg_to_rad(yaw), 0)
		for i in 50:
			cam.make_current()
			if hud:
				hud.visible = false
			if player:
				_hide_body(player)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/go_%s%s.png" % [name, "" if is_equal_approx(day_time, 0.45) else "_t%.2f" % day_time])
		if sun:
			sun.queue_free()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Hide the player's body but keep the belt lantern lit, as in play (the camera is where the player stands).
func _hide_body(p: Player) -> void:
	p.visible = true
	for c in p.get_children():
		if c is Node3D and c.name != &"Visual" and not (c is CollisionShape3D):
			(c as Node3D).visible = false
	var v := p.get_node_or_null(^"Visual")
	if v:
		for c in v.get_children():
			if c is Node3D and c.name != &"Lantern":
				(c as Node3D).visible = false
