extends Node
## The fixes from the playtest of 2026-12-29 that show in a fight and on the screen: texts that stay small and apart,
## rewards in one list, cooldowns you can read, spells that leave the enemy in sight, the F1 panel, the quest lead and
## the map's fog. With a window it also saves pictures to user://shots/pt_<tag>_*.png (-- playtest_fixes_check tag=after).

var player: Player
var hud: Node
var tag := "after"
var old := false  # pictures only, on the code before the fixes
var bad := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tag="):
			tag = a.substr(4)
	old = tag == "before"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	player = get_tree().get_first_node_in_group(&"player") as Player
	hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	var foe := scene.get_node("Enemies/Marauder") as Enemy
	(scene.get_node("Enemies/Marauder2") as Node3D).global_position = Vector3(60, 0, 60)
	player.call(&"_set_class", Classes.by_id(&"class_lamplighter"))
	player.call(&"_give_starting_gear")
	player.net_subclass = &""
	player.set_level(12)
	player.caster.refill()
	await _frames(2)
	player.global_position = Vector3(0, 0.05, 0)
	player.model.face_instantly(Vector3.FORWARD)
	player.camera_rig.yaw = 0.0
	player.reset_physics_interpolation()
	foe.global_position = Vector3(0, 0, -2.5)
	foe.model.face_instantly(Vector3.BACK)
	foe.reset_physics_interpolation()
	await _frames(3)
	foe.set_physics_process(false)
	await get_tree().create_timer(0.5).timeout

	# --- Spells ---
	for kind: Array in [["mend", AbilityData.Kind.MEND], ["hex", AbilityData.Kind.HEX], ["pyre", AbilityData.Kind.PYRE]]:
		var a := _ability(kind[1])
		if a == null:
			print("  no ability for %s" % kind[0])
			continue
		player.health = player.max_health() * 0.5
		player.caster.cast_effect(a)
		await get_tree().create_timer(0.25 if kind[0] != "pyre" else 1.5).timeout
		await _shot(kind[0])
		await get_tree().create_timer(1.5).timeout

	# --- Floating texts ---
	for i in 9:
		CombatFx.word(foe.global_position + Vector3.UP * 1.7, ["Weak point!", "Stagger", "Parried", "+12 coins", "Blocked", "Guard broken", "Dodge", "Hexed!", "Poise"][i])
	for i in 5:
		CombatFx.damage_number(foe.global_position + Vector3.UP * 1.7, 100.0 + i * 37.0, CombatFx.NumberKind.CRIT if i == 2 else CombatFx.NumberKind.NORMAL)
	if old:
		CombatFx.word(player.global_position + Vector3.UP * 2.4, "+120 XP")
	else:
		player.emit_signal(&"rewarded", &"xp", 120, null)
	await _frames(3)
	if not old:
		player.emit_signal(&"rewarded", &"coins", 14, null)
		player.emit_signal(&"rewarded", &"xp", 30, null)
		var sword := player.inventory.main_hand()
		if sword:
			player.emit_signal(&"rewarded", &"item", 1, sword)
		_texts_apart()
		var feed := hud.get(&"_rewards") as RewardFeed
		_ok(feed.lines().has("+150 XP   +14 coins"), "rewards add up in one line: %s" % [feed.lines()])
	await _frames(6)
	await _shot("texts")
	await get_tree().create_timer(1.2).timeout

	# --- Hotbar ---
	var list := player.stats.abilities()
	for a in list:
		player.caster.cooldowns[a.id] = a.cooldown
	if not old:
		player.caster.call(&"_start_cooldown", list[1])
		_ok(is_equal_approx(player.caster.call(&"cooldown_share", list[1]), 1.0), "a cooldown starts full")
	player.caster.cooldowns[list[0].id] = 1.6
	await get_tree().create_timer(0.3).timeout
	await _shot("cooldown")
	await get_tree().create_timer(1.45).timeout
	if not old:
		var bar := hud.get(&"_hotbar") as Hotbar
		_ok(bar.call(&"just_ready", list[0].id), "the slot shines when its ability is ready again")
	await _shot("ready")

	# --- F1 ---
	var press := InputEventAction.new()
	press.action = &"debug_help"
	press.pressed = true
	hud.call(&"_unhandled_input", press)
	await _frames(4)
	await _shot("f1")
	if not old:
		var panel := hud.get(&"_help_panel") as HelpPanel
		for size: Vector2i in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1720, 720), Vector2i(700, 900)]:
			get_window().size = size
			await _frames(4)
			var room := panel.get_viewport_rect()
			_ok(room.encloses(Rect2(panel.position, panel.size * panel.scale)), "the controls fit a %s window (scale %.2f)" % [size, panel.scale.x])
		var none := panel.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return "(none)" in l.text)
		_ok(none.is_empty(), "every control shows its key")
		get_window().size = Vector2i(1280, 720)
		await _frames(4)
	hud.call(&"_unhandled_input", press)

	# --- Level up banner, quest page ---
	player.set_level(player.stats.level + 1)
	await _frames(4)
	await _shot("levelup")
	hud.call(&"_show_book_page", "quests")
	await _frames(10)
	await _shot("quests")
	if not old:
		var book := hud.get(&"_book") as CharacterScreen
		var key := "%s/tithelands" % Net.world_name
		_ok((book.call(&"quest_steps") as Array).size() == 4 and not (book.call(&"quest_steps") as Array)[0][1], "a new character has a first lead")
		player.exploration.discover_shrine(key, &"quarry")
		_ok((book.call(&"quest_steps") as Array)[0][1] and (book.call(&"quest_steps") as Array)[1][1] and not (book.call(&"quest_steps") as Array)[2][1], "the lead moves on with the shrines you find")
		_fog()
	print("%s playtest_fixes_check: %d problem(s)" % ["PASS" if bad == 0 else "FAIL", bad])
	get_tree().quit(0 if bad == 0 else 1)


func _ability(kind: int) -> AbilityData:
	for c in Classes.ALL:
		for a in c.abilities:
			if a.kind == kind:
				return a
	for s in Subclasses.ALL:
		for a in s.abilities:
			if a.kind == kind:
				return a
	return null


func _texts_apart() -> void:
	var cam := get_viewport().get_camera_3d()
	var high := get_viewport().get_visible_rect().size.y
	var tall := 2.0 * tan(deg_to_rad(cam.fov) * 0.5)
	var rects: Array[Rect2] = []
	var biggest := 0.0
	for t: Dictionary in CombatFx.get(&"_texts"):
		var l := t.label as Label3D
		var metres := tall * -cam.to_local(l.global_position).z
		var px := l.pixel_size / metres * high
		var size := Vector2(float(t.wide), l.font_size) * px
		biggest = maxf(biggest, size.y / high)
		rects.append(Rect2(cam.unproject_position(l.global_position) - size * 0.5, size))
	var over := 0
	for i in rects.size():
		for j in i:
			if rects[i].grow(-1.5).intersects(rects[j].grow(-1.5)):
				over += 1
	_ok(rects.size() == 8 and over == 0, "%d texts at one spot, %d pairs overlap" % [rects.size(), over])
	_ok(biggest <= 0.041, "the tallest is %.1f%% of the picture" % (biggest * 100.0))


## The quick fog picture shows exactly what the slow, cell by cell one did.
func _fog() -> void:
	var ex := Exploration.new()
	ex.reveal("t/z", Vector3(30, 0, -50), 45.0, 400.0)
	var seen := ex.fog_image("t/z")
	var t0 := Time.get_ticks_usec()
	var img := Image.create_from_data(Exploration.GRID, Exploration.GRID, false, Image.FORMAT_RGBA8, ex.call(&"fog_pixels", "t/z", Color(0.03, 0.03, 0.035, 1.0)))
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var wrong := 0
	var open := 0
	for y in Exploration.GRID:
		for x in Exploration.GRID:
			var clear := img.get_pixel(x, y).a < 0.5
			open += int(clear)
			wrong += int(clear != (seen.get_pixel(x, y).r > 0.5))
	_ok(wrong == 0 and open > 100, "the map's fog matches what was explored (%d cells open, %d wrong, made in %.1f ms)" % [open, wrong, ms])
	_ok(is_equal_approx(ex.revealed_fraction("t/z"), float(open) / (Exploration.GRID * Exploration.GRID)), "the share explored is counted right")


func _shot(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/pt_%s_%s.png" % [tag, what])


func _ok(good: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if good else "BAD ", what])
	bad += int(not good)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
