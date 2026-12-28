extends Node
## Before/after viewpoints for the Keep look overhaul (docs/highcrown/keep_overhaul/AUDIT.md lists them).
## Not a pass/fail check. Windowed (needs the GPU). Loads the open world (levels/realm/realm.tscn) as the
## game does, makes sure Highcrown is loaded, parks the (hidden) player under the camera so streaming,
## culling and the belt lantern work as in play, and saves user://shots/keep_<name>.png.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_keep [only=name1,name2] [standalone] [enemies]
## standalone: load levels/highcrown/highcrown.tscn on its own (its own sky and light; the Tithelands views are skipped).
## enemies: keep the enemies (by default they are removed so they don't stand in the pictures or attack the camera).
## Time of day: 0.3 (about 12:20, midday; the clock runs 0 = dawn 6:00 .. 0.667 = dusk 20:00), as
## tests/visual_approach.gd and visual_hc_sky.gd use for Highcrown; time=0.45 (about 15:30) changes it.
## Spots: [name, kind, x, y, z, target x, y, z, (optional) "air"]
##   a  Highcrown metres; the camera is at (x, y, z) (y = floor + 1.75 indoors)
##   g  Highcrown metres; the camera is y m above the ground at (x, z)
##   t  open-world (realm) metres, in the Tithelands; the camera is y m above the ground at (x, z)
## The camera looks at the target point (same metres as the spot). "air": the player waits on the ground below.

const EYE := 1.75
var time_of_day := 0.3
var lantern := true   # "nolantern": hide the player belt lantern (to see what the keep light alone does)

const SPOTS := [
	# ---- OUTSIDE ----
	["out_inner_se", "g", 34.0, 1.75, -46.0, 0.0, 52.0, -84.5],
	["out_ward_se", "g", 24.0, 1.75, -64.0, 0.0, 46.0, -84.5],
	["out_ward_sw", "g", -24.0, 1.75, -64.0, 0.0, 46.0, -84.5],
	["out_ward_ne", "g", 26.0, 1.75, -98.0, 0.0, 46.0, -84.5],
	["out_forecourt_gate", "g", -11.0, 1.75, -68.2, 0.0, 28.0, -71.9],
	["out_forecourt_up", "g", 9.0, 1.75, -68.6, 0.0, 36.0, -71.0],
	["out_east_postern", "g", 24.0, 1.75, -78.0, 12.6, 30.0, -84.5],
	["out_forebuilding_bridge", "a", 0.0, 35.0 + EYE, -68.6, 0.0, 41.0, -80.0],
	["out_north_walk", "a", 9.0, 46.0 + EYE, -102.6, 0.0, 53.0, -92.0],
	["out_north_walk_far", "a", 36.0, 46.0 + EYE, -102.6, 0.0, 58.0, -85.0],
	["out_high_34", "a", 55.0, 100.0, -20.0, 0.0, 55.0, -84.5, "air"],
	# ---- INSIDE: K1 Keep Guardroom (floor 24) ----
	["k1_from_gate", "a", 0.0, 24.0 + EYE, -74.0, 0.0, 25.0, -95.0],
	["k1_winch_racks", "a", -6.0, 24.0 + EYE, -88.0, 10.0, 25.0, -77.0],
	["k1_from_postern", "a", 10.0, 24.0 + EYE, -84.5, -11.0, 25.0, -84.5],
	# ---- K2 Knights' Quarters (35) ----
	["k2_from_bridge_door", "a", 0.0, 35.0 + EYE, -74.0, 0.0, 36.0, -95.0],
	["k2_from_stair_top", "a", -8.6, 35.0 + EYE, -94.0, 6.0, 36.0, -76.0],
	["k2_bunks", "a", 6.0, 35.0 + EYE, -90.0, -10.0, 36.0, -80.0],
	# ---- K3 Command Chambers and the Keep Shrine (46) ----
	["k3_from_north_door", "a", 0.0, 46.0 + EYE, -94.5, 0.0, 47.0, -73.0],
	["k3_stair_top", "a", 8.6, 46.0 + EYE, -75.5, -4.0, 46.5, -88.0],
	["k3_shrine", "a", -3.0, 46.0 + EYE, -80.0, 3.0, 47.0, -86.0],
	# ---- K4 Throne Hall (57, 18 m high) ----
	["chapel_nave", "a", -59.6, 24.0 + EYE, -36.0, -59.6, 27.0, -56.0],
	["chapel_shrine", "a", -60.6, 24.0 + EYE, -49.6, -64.4, 24.9, -56.0],
	["chapel_back", "a", -59.6, 24.0 + EYE, -52.5, -58.6, 26.4, -34.0],
	["k4_stair_arrival", "a", -8.6, 57.0 + EYE, -91.0, 0.0, 58.5, -94.5],
	["k4_from_south", "a", 0.0, 57.0 + EYE, -74.5, 0.0, 60.0, -95.0],
	["k4_look_up", "a", 0.0, 57.0 + EYE, -78.0, 0.0, 72.0, -95.0],
	["k4_windows_east", "a", -6.0, 57.0 + EYE, -84.5, 11.0, 67.0, -84.5],
	# ---- Stairs ----
	["stair_k1_k2_mid", "a", -8.6, 24.0 + 3.55 + EYE, -82.0, -8.6, 34.0, -92.5],
	["spire_door", "a", -5.0, 57.0 + EYE, -79.0, -10.3, 58.5, -74.2],
	["spire_stair_inside", "a", -14.1, 69.6 + EYE, -71.9, -13.6, 71.2, -73.63],
	# ---- The roof, the Spire Walk (78) ----
	["roof_to_spire", "a", 9.0, 78.0 + EYE, -75.0, 0.0, 92.0, -84.5],
	["roof_over_parapet", "a", 0.0, 78.0 + 4.5, -73.5, 0.0, 40.0, -10.0],
	# ---- Close views of the light pools and their falloff (keep lighting rework) ----
	["pool_k1_sconce", "a", 1.5, 24.0 + EYE, -80.0, 5.0, 28.0, -73.4],
	["pool_k2_hearth", "a", 0.5, 35.0 + EYE, -88.0, -4.5, 36.0, -95.7],
	["pool_k3_map_table", "a", 2.5, 46.0 + EYE, -83.5, -4.0, 46.8, -88.5],
	["pool_k4_throne", "a", 0.0, 57.0 + EYE, -84.0, 0.0, 58.5, -96.0],
	["pool_k4_hearth", "a", 1.0, 57.0 + EYE, -90.0, 1.0, 59.0, -72.0],
	["pool_roof_post", "a", -6.0, 78.0 + EYE, -86.0, -6.9, 79.5, -74.9],
	# ---- From the Tithelands (last: Highcrown streams out for the far one) ----
	["t_road_north", "t", 0.0, 1.8, -100.0, 0.0, 70.0, -496.5],
	["t_far_south", "t", 0.0, 1.8, 120.0, 0.0, 70.0, -496.5],
]

var realm: Node = null


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args()
	var only := PackedStringArray()
	for a in args:
		if String(a).begins_with("time="):
			time_of_day = float(String(a).substr(5))
		if String(a) == "nolantern":
			lantern = false
		if String(a).begins_with("only="):
			only = String(a).substr(5).split(",")
	var standalone := "standalone" in args
	var origin := Vector3.ZERO
	var scene: Node
	if standalone:
		Net.world_scene = Net.ZONES["highcrown"]
		scene = load(Net.ZONES["highcrown"]).instantiate()
		get_tree().root.add_child(scene)
		await _frames(120)
	else:
		Net.world_scene = Net.REALM_SCENE
		scene = load(Net.REALM_SCENE).instantiate()
		get_tree().root.add_child(scene)
		realm = scene
		origin = Net.ZONE_ORIGINS["highcrown"]
		await _frames(30)
		realm.call(&"ensure", "highcrown", 1.0e6)
		var t0 := Time.get_ticks_msec()
		while not realm.call(&"is_loaded", "highcrown"):
			await get_tree().process_frame
			if Time.get_ticks_msec() - t0 > 600000:
				push_error("visual_keep: Highcrown did not load in 10 minutes")
				get_tree().quit(1)
				return
		print("KEEP Highcrown loaded in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
		await _frames(60)
	if not "enemies" in args:
		_clear_enemies(scene)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	get_tree().root.add_child(cam)
	for spot: Array in SPOTS:
		var name: String = spot[0]
		if not only.is_empty() and not only.has(name):
			continue
		var kind: String = spot[1]
		if kind == "t" and standalone:
			continue
		if kind != "t" and realm and not realm.call(&"is_loaded", "highcrown"):
			await _load_highcrown(player)
		if kind == "t" and realm:
			await _to_tithelands(player, Vector3(spot[2], 0, spot[4]))
		var off := Vector3.ZERO if kind == "t" else origin
		var pos := Vector3(spot[2], spot[3], spot[4]) + off
		var target := Vector3(spot[5], spot[6], spot[7]) + off
		var ground := pos.y - EYE
		if kind == "g" or kind == "t":
			var terrain := ZoneTerrain.at(get_tree(), pos)
			ground = terrain.ground_y(pos) if terrain else pos.y
			pos.y = ground + float(spot[3])
		if spot.size() > 8 and spot[8] == "air":
			var terrain := ZoneTerrain.at(get_tree(), pos)
			ground = terrain.ground_y(pos) if terrain else 0.0
		var d := target - pos
		var yaw := rad_to_deg(atan2(-d.x, -d.z))
		var pitch := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
		var dn := get_tree().get_first_node_in_group(&"day_night")
		if dn and dn.has_method(&"set_time"):
			dn.call(&"set_time", time_of_day)
		if player:
			player.global_position = Vector3(pos.x, ground + 0.3, pos.z)
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			_hide_body(player)
		cam.global_position = pos
		cam.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)
		for i in 60:
			cam.make_current()
			if hud:
				hud.visible = false
			if player:
				_hide_body(player)
				if spot.size() > 8:
					player.global_position = Vector3(pos.x, ground + 0.3, pos.z)
					player.velocity = Vector3.ZERO
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/keep_%s.png" % name)
		var local := pos - off
		print("KEEP %-24s at (%.1f, %.1f, %.1f) %s  yaw %6.1f  pitch %5.1f  fps %.0f" % [name, local.x, local.y, local.z,
			"realm" if kind == "t" else "hc", yaw, pitch, Engine.get_frames_per_second()])
	get_tree().quit()


## The Tithelands views: the Tithelands must be loaded, and Highcrown shows as the game would show it
## from there (loaded within the realm's streaming distance, else the painted skyline stand-in).
func _to_tithelands(player: Player, at: Vector3) -> void:
	var pinned: Variant = realm.get(&"_pinned")
	if pinned is Dictionary:
		(pinned as Dictionary).erase("highcrown")
	if player:
		player.global_position = Vector3(at.x, 200.0, at.z)
		player.velocity = Vector3.ZERO
	realm.call(&"ensure", "tithelands", 30.0)
	var t0 := Time.get_ticks_msec()
	while not realm.call(&"is_loaded", "tithelands") and Time.get_ticks_msec() - t0 < 600000:
		await get_tree().process_frame
	await _frames(90)  # the realm decides every 0.5 s what stays loaded
	var terrain := ZoneTerrain.at(get_tree(), at)
	if player and terrain:
		player.global_position = Vector3(at.x, terrain.ground_y(at) + 0.3, at.z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
	await _frames(30)
	print("KEEP tithelands view at z %.0f: Highcrown %s" % [at.z, "loaded (real castle)" if realm.call(&"is_loaded", "highcrown") else "not loaded (skyline stand-in)"])
	_clear_enemies(realm)


func _clear_enemies(scene: Node) -> void:
	for n in scene.find_children("*", "", true, false):
		if n is SpawnDirector:
			n.free()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node).queue_free()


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
			if c is Light3D and c.name == &"Lantern" and not lantern:
				(c as Light3D).light_cull_mask = 0   # the player script re-shows it every frame: switch its light off for every surface instead
			elif c is Node3D and c.name != &"Lantern":
				(c as Node3D).visible = false


## Back from the Tithelands: load Highcrown again (it streams out when you are far away).
func _load_highcrown(player: Player) -> void:
	realm.call(&"ensure", "highcrown", 1.0e6)
	if player:
		player.global_position = Vector3(0, 60, -496.5)
		player.velocity = Vector3.ZERO
	while not realm.call(&"is_loaded", "highcrown"):
		await get_tree().process_frame
	await _frames(60)
	_clear_enemies(realm)
