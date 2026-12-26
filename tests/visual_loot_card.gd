extends Node
## A picture of Blackthorn Vale's loot for the wiki and Discord. Names, stats, chances and models all come from the
## game's own files, so running it again after a change gives a true picture. Windowed:
##   ... --path . --resolution 1600x900 --script res://tests/run.gd -- visual_loot_card <file.png>
const RIG := preload("res://assets/characters/mannequin/UAL1_Standard.glb")
## enemy file, item, how it is shown
const BIG := [["enemy_wh_witchfinder", "armor/item_witchfinders_hat", "worn"], ["enemy_headsman", "weapons/item_executioners_axe", "weapon"]]
const SMALL := ["enemy_wh_inquisitor", "enemy_wh_templar", "enemy_vale_mother", "enemy_vale_brother"]
var root_: Control


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	root_ = Control.new()
	root_.size = Vector2(1600, 900)
	layer.add_child(root_)
	_rect(Rect2(0, 0, 1600, 900), Color(0.035, 0.034, 0.038), Color.TRANSPARENT, 0)
	_text("BLACKTHORN VALE", Rect2(0, 22, 1600, 30), 22, UiStyle.GOLD, true)
	_text("New loot", Rect2(0, 44, 1600, 62), 48, UiStyle.IVORY, true, true)
	for i in BIG.size():
		_big(BIG[i], Rect2(40 + i * 770, 118, 750, 508))
	_text("Rare foes drop the gear they carry", Rect2(0, 638, 1600, 34), 24, UiStyle.GOLD_BRIGHT, true)
	for i in SMALL.size():
		_small(SMALL[i], Rect2(40 + i * 385, 682, 365, 160))
	_text("In the Vale, enemies drop only what you can see on them.", Rect2(0, 852, 1600, 30), 19, UiStyle.IVORY_DIM, true)
	for k in 50:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	get_tree().quit()


func _loot(enemy: String) -> EnemyLoot:
	return load("res://data/loot/enemies/%s.tres" % enemy)


func _big(row: Array, r: Rect2) -> void:
	var orange: Color = ItemInstance.RARITY_COLORS[4]
	_rect(r, Color(0.075, 0.066, 0.06), orange.darkened(0.35), 2)
	var enemy: EnemyData = load("res://data/enemies/%s.tres" % row[0])
	var loot := _loot(row[0])
	var item: ItemData = load("res://data/items/%s.tres" % row[1])
	var line: LootEntry = loot.signature.filter(func(e: LootEntry) -> bool: return e.item == item)[0]
	var lo := ItemInstance.make(item, loot.item_level.x, 4)
	var hi := ItemInstance.make(item, loot.item_level.y, 4)
	_view(row[2], item, Rect2(r.position + Vector2(8, 8), Vector2(326, r.size.y - 16)))
	var x := r.position.x + 350
	var w := r.size.x - 366
	var y := r.position.y + 18
	y = _text(item.display_name, Rect2(x, y, w, 40), 31, orange, false, true) + 42
	y = _text("Legendary  ·  %s" % ItemData.slot_name(item.slot), Rect2(x, y, w, 26), 19, UiStyle.IVORY_DIM) + 26
	y = _text("Item level %d to %d  ·  for level %d" % [lo.ilvl, hi.ilvl, item.required_level], Rect2(x, y, w, 26), 19, UiStyle.IVORY_DIM) + 38
	var stats: Array = []
	if item.weapon:
		stats.append([_span(item.weapon.damage * lo.scale(), item.weapon.damage * hi.scale()), "Damage"])
		stats.append(["%d" % roundi(item.weapon.poise_damage), "Poise damage"])
		stats.append(["%s / %s" % [ItemInstance._grade(item.weapon.scaling_strength), ItemInstance._grade(item.weapon.scaling_agility)], "Strength / Agility scaling"])
	if item.armor > 0.0:
		stats.append([_span(lo.armor(), hi.armor()), "Armor"])
	for k: String in item.stats:
		stats.append(["+" + _span(lo.stat(k), hi.stat(k)), k.capitalize()])
	for s in stats:
		var num := _text(s[0], Rect2(x, y, 120, 36), 28, UiStyle.GOLD_BRIGHT, false, true)
		_text(s[1], Rect2(x + 128, num + 6, w - 128, 30), 21, UiStyle.IVORY)
		y += 40
	y = _text("+ %d random bonuses" % ItemInstance.BONUS_COUNT[4], Rect2(x, y + 2, w, 28), 20, UiStyle.GOOD) + 40
	_text("\"%s\"" % item.flavor, Rect2(x, y, w, 60), 18, UiStyle.IVORY_DIM)
	# who drops it
	var by := r.end.y - 122
	_portrait(row[0], Rect2(x, by, 106, 106))
	_text("Dropped by", Rect2(x + 120, by + 2, w - 120, 24), 17, UiStyle.MUTED)
	_text(enemy.display_name, Rect2(x + 120, by + 22, w - 120, 32), 24, UiStyle.IVORY, false, true)
	var odds := "1 in %d kills" % roundi(1.0 / line.chance)
	if line.first_time_flag != &"":
		odds = "Certain on the first kill,\nthen " + odds
	_text(odds, Rect2(x + 120, by + 54, w - 120, 50), 18, UiStyle.GOLD_BRIGHT)


func _small(id: String, r: Rect2) -> void:
	_rect(r, Color(0.075, 0.066, 0.06), UiStyle.GOLD_DARK, 1)
	var enemy: EnemyData = load("res://data/enemies/%s.tres" % id)
	var loot := _loot(id)
	var item := loot.main_hand
	_portrait(id, Rect2(r.position + Vector2(8, 8), Vector2(144, 144)))
	var x := r.position.x + 164
	var w := r.size.x - 172
	_text(enemy.display_name, Rect2(x, r.position.y + 10, w, 28), 20, UiStyle.IVORY, false, true)
	_text(item.display_name, Rect2(x, r.position.y + 40, w, 28), 20, ItemInstance.RARITY_COLORS[1])
	var lo := ItemInstance.make(item, loot.item_level.x, 0)
	var hi := ItemInstance.make(item, loot.item_level.y, 0)
	_text("Damage %s" % _span(item.weapon.damage * lo.scale(), item.weapon.damage * hi.scale()), Rect2(x, r.position.y + 68, w, 26), 18, UiStyle.GOLD_BRIGHT)
	var rules := ItemDB.enemy_rules
	var any := rules.pick(rules.equipment_chance, loot.tier, loot.equipment_chance) + rules.pick(rules.uncommon_chance, loot.tier, loot.uncommon_chance)
	_text("A piece of its gear:\n%d%% of kills" % roundi(any * 100.0), Rect2(x, r.position.y + 98, w, 50), 16, UiStyle.IVORY_DIM)


func _span(a: float, b: float) -> String:
	return "%d" % roundi(a) if roundi(a) == roundi(b) else "%d–%d" % [roundi(a), roundi(b)]


## The real 3D model: a hat on a hero's head, a weapon on its own.
func _view(kind: String, item: ItemData, r: Rect2) -> void:
	var box := SubViewportContainer.new()
	box.position = r.position
	box.size = r.size
	box.stretch = true
	root_.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.052, 0.056)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.68)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[Vector3(-28, 38, 0), Color(1.0, 0.90, 0.78), 1.5], [Vector3(-15, -150, 0), Color(1.0, 0.62, 0.40), 0.5]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24.0
	vp.add_child(cam)
	if kind == "worn":
		var cm := CharacterModel.new()
		cm.add_child(RIG.instantiate())
		cm.rotation_degrees.y = 24.0
		vp.add_child(cm)
		cm.set_body(false)
		cm.set_outfit(true, false)
		cm.set_armor("head", item.model_scene)
		cm.play(&"Idle", 0.0)
		cam.look_at_from_position(Vector3(0, 1.66, 2.35), Vector3(0, 1.57, 0))
	else:
		var n: Node3D = item.weapon.visual_scene.instantiate()
		var hold := Node3D.new()
		vp.add_child(hold)
		hold.add_child(n)
		var bb := AABB()
		var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		n.position -= bb.get_center()
		# its thin side away from us, so the blade's face shows; leaning
		hold.basis = Basis(Vector3.BACK, deg_to_rad(-16.0)) * Basis(Vector3.UP, deg_to_rad(18.0 + (90.0 if bb.size.x < bb.size.z else 0.0)))
		cam.position = Vector3(0, 0, bb.size.y * 0.5 / tan(deg_to_rad(12.0)) * 1.12)
	cam.make_current()


func _portrait(id: String, r: Rect2) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://tools/wiki/portraits/%s.png" % id))
	var t := TextureRect.new()
	# head and shoulders, lit up: the wiki's pictures are dark at this size
	img = img.get_region(Rect2i(img.get_width() * 15 / 100, 0, img.get_width() * 70 / 100, img.get_height() * 70 / 100))
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(1.75, 1.08, 1.1)
	img.generate_mipmaps()
	t.texture = ImageTexture.create_from_image(img)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.position = r.position
	t.size = r.size
	root_.add_child(t)


func _rect(r: Rect2, c: Color, edge: Color, width: int) -> void:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(5 if width > 0 else 0)
	p.add_theme_stylebox_override("panel", s)
	p.position = r.position
	p.size = r.size
	root_.add_child(p)


## Returns the top it was written at, so lines can be stacked.
func _text(t: String, r: Rect2, size: int, c: Color, centred := false, bold := false) -> float:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiStyle.serif_bold() if bold else UiStyle.serif())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	l.position = r.position
	l.size = r.size
	root_.add_child(l)
	return r.position.y
