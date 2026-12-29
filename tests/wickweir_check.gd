extends Node
## Run using --headless --fixed-fps 60 --script res://tests/run.gd -- wickweir_check
## Only the initial placement is scripted. The player walks every door with normal movement.
var player: Player
var weir: Node3D
var scene: Node
var problems := 0
var continuous := true

func _ready() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		problems += 1
	print(("ok " if condition else "FAIL ") + label)

func _run() -> void:
	var standalone := OS.get_cmdline_user_args().has("zone_only")
	Net.world_scene = Net.ZONES["sallow_mire"] if standalone else Net.REALM_SCENE
	Net.start_zone = "sallow_mire"
	if Net.host_game() != OK:
		get_tree().quit(2)
		return
	for j in 3600:
		await get_tree().process_frame
		scene = get_tree().current_scene
		player = get_tree().get_first_node_in_group(&"local_player") as Player
		if player and scene and (standalone or scene.name == "Realm"):
			break
	if not player or not scene or (not standalone and scene.name != "Realm"):
		push_error("No player in realm")
		get_tree().quit(2)
		return
	await get_tree().create_timer(1.0).timeout
	var zone: Node3D = scene if standalone else scene.get("zones")["sallow_mire"]
	weir = zone.get_node("Wickweir")
	var terrain := zone.get_node("Terrain") as ZoneTerrain
	var start := weir.to_global(Vector3(0,0,26))
	start.y = terrain.ground_y(start)+.15
	player.global_position = start
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(.5).timeout
	if not weir or not weir.has_node("wickweir_matriarch"):
		push_error("Wickweir did not finish setup")
		get_tree().quit(2)
		return
	_check(weir.get_node("wickweir_matriarch").data.boss,"boss ready before approach")
	_check(_blocked(0,-50) and _blocked(-14,-46) and _blocked(14,-28),"all three gates closed")
	_perimeter()
	await _walk(0,-5)
	_check(absf(weir.to_local(player.global_position).y)<.12,"walk from north bank onto deck")
	_kill("sentry")
	await _walk(0,-34)
	if OS.get_cmdline_user_args().has("east_first"):
		await _east()
		await _west()
	else:
		await _west()
		await _east()
	_check(not _blocked(0,-50),"both traps lift the boss gate")
	await _walk(0,-58)
	_kill("matriarch")
	_check(WorldState.get_flag(&"wickweir_matriarch",false),"boss victory recorded")
	await _walk(0,26)
	_check(continuous, "no scene change, jump or teleport on the round trip")
	var roofs := DayNight.indoor_boxes.size()
	var script := weir.get_script() as Script
	weir.free()
	weir = script.new()
	weir.name = "Wickweir"
	zone.add_child(weir)
	await get_tree().physics_frame
	_check(DayNight.indoor_boxes.size() == roofs,"no stale shelters after reload")
	_check(not _blocked(0,-50) and not _blocked(-14,-46) and not _blocked(14,-28)
		and weir.get_node("wickweir_matriarch").is_dead() and not weir.get_node("Ebb").is_in_group(&"interactables")
		and not weir.get_node("WestCache").is_in_group(&"interactables"),"cleared state restored on zone reload")
	scene.queue_free()
	for i in 5:
		await get_tree().process_frame
	print("WICKWEIR ", "PASS" if not problems else "FAIL", " problems=",problems)
	get_tree().quit(1 if problems else 0)

func _west() -> void:
	var west := weir.get_node("Ebb")
	west.interact(player)
	_check(not WorldState.get_flag(&"wickweir_ebb"),"cannot release a guarded trap")
	await _walk(0,-34)
	await _walk(-7,-34)
	await _walk(-9,-38)
	await _walk(-16,-38)
	await _walk(-16,-26)
	_kill("herbalist")
	await _walk(-41,-26)
	await _walk(-41,-12)
	await _walk(-29.55,-12)
	_claim("WestCache")
	await _walk(-41,-12)
	await _walk(-41,-43)
	_kill("miller")
	west.interact(player)
	_check(not WorldState.get_flag(&"wickweir_ebb"),"cannot release a distant trap")
	await _walk(-41,-47)
	await _walk(-34,-47)
	await _walk(-34,-66)
	await _walk(-24,-66.38)
	_check(player.nearest_interactable()==west,"west prompt")
	west.interact(player)
	await _walk(-24,-51)
	_check(not _blocked(-14,-46) and _blocked(0,-50)!=WorldState.get_flag(&"wickweir_flood"),"drain opens independently")
	await _walk(-14,-51)
	await _walk(-14,-42)
	await _walk(0,-42)
	await _walk(0,-34)

func _east() -> void:
	await _walk(0,-34)
	await _walk(7,-34)
	await _walk(9,-38)
	await _walk(18,-38)
	await _walk(18,-52)
	_kill("chapel")
	await _walk(26,-52)
	await _walk(26,-67)
	await _walk(40.35,-67)
	_claim("EastCache")
	await _walk(26,-67)
	await _walk(26,-52)
	await _walk(42,-52)
	await _walk(42,-36)
	_kill("loom")
	await _walk(42,-31)
	await _walk(35,-31)
	await _walk(35,-13)
	_kill("thorn")
	await _walk(23.62,-13)
	var east := weir.get_node("Flood")
	_check(player.nearest_interactable()==east,"east prompt")
	east.interact(player)
	await _walk(24,-10.5)
	await _walk(14,-12)
	_check(not _blocked(14,-28) and _blocked(0,-50)!=WorldState.get_flag(&"wickweir_ebb"), "east return opens independently")
	await _walk(14,-34)
	await _walk(0,-34)

func _claim(label: String) -> void:
	var chest := weir.get_node(label)
	_check(player.nearest_interactable()==chest,label+" in reach")
	chest.interact(player)
	_check(not chest.is_in_group(&"interactables"),label+" claimed")

func _kill(key: String) -> void:
	weir.get_node("wickweir_"+key)._die()

func _blocked(x: float,z: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(weir.to_global(Vector3(x,1,z+1)),weir.to_global(Vector3(x,1,z-1)),1)
	return not weir.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _perimeter() -> void:
	var layout := preload("res://levels/sallow_mire/wickweir/layout.gd")
	var cells := {}
	for box: Rect2 in layout.ROOMS+layout.PATHS:
		for x in range(int(box.position.x),int(box.end.x)):
			for z in range(int(box.position.y),int(box.end.y)):
				cells[Vector2i(x,z)] = true
	var openings := []
	for cell: Vector2i in cells:
		for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if cells.has(cell+d):
				continue
			var p := weir.to_global(Vector3(cell.x+.5,1.35,cell.y+.5))
			var q := PhysicsRayQueryParameters3D.create(p,p+Vector3(d.x,0,d.y),1)
			if weir.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				openings.append(cell)
	var expected := openings.size()==6
	for cell: Vector2i in openings:
		expected = expected and cell.x in range(-3,3) and cell.y==-1
	_check(expected,"one six-metre entrance across entire perimeter: %s" % [openings])

func _walk(x: float, z: float) -> void:
	if problems > 4:
		return
	var goal := Vector2(x,z)
	var prev := player.global_position
	Input.action_press("move_forward")
	for j in 1200:
		var p := weir.to_local(player.global_position)
		var d := goal-Vector2(p.x,p.z)
		if d.length()<.22:
			break
		(player.camera_rig as PlayerCamera).yaw = atan2(-d.x,-d.y)
		await get_tree().physics_frame
		if get_tree().current_scene != scene or prev.distance_to(player.global_position) > .45:
			continuous = false
		prev = player.global_position
	Input.action_release("move_forward")
	await get_tree().create_timer(.11).timeout
	var at := weir.to_local(player.global_position)
	_check(goal.distance_to(Vector2(at.x,at.z)) < .65, "walk to %s, reached %s" % [goal,at])
