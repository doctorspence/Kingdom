extends Node
## The face kit: every part builds, codes survive saving and refuse nonsense, helmets fit, the plain
## body loses its own head, the creation screen's keys work, and bandits wear family faces.
##   Godot_console --headless --path . --script res://tests/run.gd -- face_check

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Presets := preload("res://game/characters/faces/face_presets.gd")
const Style := preload("res://game/characters/looks/style_kit.gd")
const Outcast := preload("res://assets/equipment/eq_outcast.gd")
const Bandits := preload("res://game/characters/faces/bandit_faces.gd")
const HELM := "Leather/leather_hood"
var bad := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Codes
	for i in 50:
		var c := Kit.random_choice()
		if Kit.decode(Kit.encode(c)) != c:
			_check(false, "code round trip %s" % c)
	_check(true, "50 random faces survive their code")
	for junk in ["", "hello", "1.2.3", "0.0.0.0.0.0.0.0.0.0.0.0.x", "1".repeat(5000)]:
		_check(Kit.decode(junk).is_empty(), "nonsense refused: '%s'" % junk.left(24))
	var wild := Kit.decode("999.-4.999.0.0.0.0.99.0.0.0.77.-1")
	_check(not wild.is_empty() and Kit.encode(Kit.decode(Kit.encode(wild))) == Kit.encode(wild), "out-of-range numbers are pulled back in")
	# Presets
	var codes := {}
	for i in Presets.ALL.size():
		codes[Presets.code(i)] = true
		for k in Presets.ALL[i][3]:
			if not Kit.Parts.PARTS.has(k) or Presets.ALL[i][3][k] >= Kit.Parts.PARTS[k].size():
				_check(false, "preset %s: no such part %s" % [Presets.ALL[i][0], k])
	_check(codes.size() == Presets.ALL.size(), "%d presets, all different" % codes.size())
	codes.clear()
	for i in Presets.SCULPTED.size():
		codes[Presets.code(i, Presets.SCULPTED)] = true
		for k: String in Presets.SCULPTED[i][3]:
			if not Kit.Parts.PICKS[k].any(func(p: Array) -> bool: return p[0] == Presets.SCULPTED[i][3][k]):
				_check(false, "sculpted face %s: %s is not on the short list" % [Presets.SCULPTED[i][0], k])
	_check(codes.size() == Presets.SCULPTED.size(), "%d sculpted faces, all different" % codes.size())
	for k: String in Kit.Parts.PICKS:
		for pick: Array in Kit.Parts.PICKS[k]:
			if pick[0] >= Kit.Parts.PARTS[k].size():
				_check(false, "short list %s: no such part %d" % [k, pick[0]])
	# Every part of the sculpted head builds, and quickly enough
	const Hd := preload("res://game/characters/faces/hd_face.gd")
	Hd.meshes("")
	var slowest := 0
	var wrong := 0
	for k: String in Kit.Parts.ORDER:
		for i in Kit.Parts.PARTS[k].size():
			var c := Kit.default_choice()
			c[k] = i
			var t := Time.get_ticks_msec()
			var m: Dictionary = Hd.meshes(Kit.encode(c))
			slowest = maxi(slowest, Time.get_ticks_msec() - t)
			for part in ["head", "hair"]:
				if m[part] == null:
					wrong += int(not (k == "hair" and i == 1))
					continue
				var box: AABB = m[part].get_aabb()
				if box.size.y > 0.62 or box.size.x > 0.32 or box.position.y < 1.2:
					wrong += 1
					print("  odd size: %s %d %s %s" % [k, i, part, box])
	_check(wrong == 0, "every part of the sculpted head builds")
	print("  slowest sculpted face: %d ms" % slowest)
	# Every part builds, for both bodies
	var most := 0
	var odd := 0
	for k: String in Kit.Parts.ORDER:
		for i in Kit.Parts.PARTS[k].size():
			var c := Kit.default_choice()
			c[k] = i
			var m := Kit.meshes(Kit.encode(c), i % 2 == 1)
			var tris := 0
			for part in ["head", "hair"]:
				if m[part] == null:
					continue
				var v: PackedVector3Array = m[part].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				tris += v.size() / 3
				for q in v:
					if not q.is_finite() or q.y < 1.2 or q.y > 2.1 or absf(q.x) > 0.25:
						odd += 1
			most = maxi(most, tris)
	_check(odd == 0, "no stray corners in any part (%d)" % odd)
	_check(most < 900, "a head stays simple (most: %d triangles)" % most)
	# On the character model
	var loud := Kit.default_choice()
	loud.merge({"shape": 8, "hair": 9, "ears": 1}, true)
	var code := Kit.encode(loud)
	for female in [false, true]:
		for look in ["outcast", "vanguard", "mystic", "martial"]:
			var cm: CharacterModel = CharacterModel.new()
			cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
			add_child(cm)
			cm.set_face(code)
			cm.set_body(female)
			cm.set_outfit(true, female, look)
			await get_tree().process_frame
			var tag := "%s%s" % [look, " slender" if female else ""]
			if look == "mystic" and not female:   # the habit's own hood is up until it is lowered
				_check(_shown(cm, "kit_helm") and not _shown(cm, "kit_hair") and _shown(cm, "hood"), tag + ": hood up, hair away")
				var down := Style.default_choice()
				down.hood = 1
				cm.set_style(Style.encode(down))
				cm.set_outfit(true, female, look)
				await get_tree().process_frame
			_check(_shown(cm, "kit_head") and _shown(cm, "kit_hair") and not _shown(cm, "kit_helm"), tag + ": face and hair on")
			_check(not _any(cm, ["head", "hair", "scalp", "beard"]), tag + ": the old head is gone")
			var helm: PackedScene = load("res://assets/equipment/Armor/%s.scn" % HELM)
			cm.set_armor("head", helm)
			await get_tree().process_frame
			_check(_shown(cm, "kit_helm") and not _shown(cm, "kit_head") and not _shown(cm, "kit_hair"), tag + ": helmet on, hair away")
			cm.set_armor("head", null)
			await get_tree().process_frame
			_check(_shown(cm, "kit_head") and not _shown(cm, "kit_helm"), tag + ": helmet off again")
			cm.set_face("")
			cm.set_outfit(true, female, look)
			await get_tree().process_frame
			if look != "outcast" and not female:
				_check(_shown(cm, "kit_head") and _shown(cm, "kit_hair"), tag + ": a character without a kit face gets the look's own")
			else:
				_check(not _shown(cm, "kit_head"), tag + ": a character without a kit face keeps the old head")
			cm.queue_free()
	# Bandits
	for kind: String in Bandits.KINDS:
		var seen := {}
		for i in 200:
			var f := Bandits.face_for(kind, "Bandit%d" % i)
			if f:
				seen[f.resource_path] = true
		_check(seen.size() == int(Bandits.KINDS[kind].count), "bandit %s: %d faces in use" % [kind, seen.size()])
	# The creation screen, with keys
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(10)
	menu._select(-1)
	_check(not Kit.decode(menu._face).is_empty(), "a new character starts with a face")
	menu._customize(true)
	var creator: Control = menu._creator
	creator.open_page(&"face")
	await _frames(3)
	var before: String = menu._face
	await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	_check(menu._face != before and Kit.decode(menu._face).shape == Kit.decode(before).shape, "down, right changes the brows only")
	await _key(KEY_ENTER)
	_check(Net.mode == Net.Mode.OFFLINE and menu._customizing, "Enter changes a part, it does not start the game")
	creator.undo()
	creator.undo()
	_check(menu._face == before, "Undo goes back")
	await _key(KEY_E)
	_check(creator.page == &"hair", "E turns the page")
	await _key(KEY_Q)
	_check(creator.page == &"face", "...and Q turns it back")
	# Clothes: only for looks made for it, and they reach the hero
	menu._customize(false)
	menu._class_id = &"class_headsman"
	menu._body = 0
	menu._customize(true)
	creator.open_page(&"clothes")
	_check(creator.page == &"clothes" and creator._cards.size() == Style.VERSIONS.size() + Presets.SCULPTED.size(), "the Martial has clothes to choose and %d ready-made looks" % creator._cards.size())
	creator._cards[2].pressed.emit()
	await _frames(3)
	_check(menu._style == Style.version_style(2) and menu._face == Style.version_face(2), "a ready-made look puts on its face and clothes")
	var hero: CharacterModel = menu._hero._model
	_check(not _shown(hero, "cloak") and _shown(hero, "bare_chest"), "bare-chested, without the cloak")
	creator.surprise()
	_check(not Kit.decode(menu._face).is_empty() and Style.encode(Style.decode(menu._style)) == menu._style, "Surprise Me makes a sound look")
	creator._class_cards[1].pressed.emit()
	_check(creator._tabs[&"clothes"].visible and creator._clothes_rows == ["hood"] and menu._class_id == Classes.ALL[1].id, "the Mystic's Clothes page has only the hood")
	creator.style.hood = 0   # Surprise Me may have picked it down
	creator.open_page(&"face")
	await _frames(3)
	_check(not _shown(menu._hero._model, "hood") and _shown(menu._hero._model, "hood_down"), "the hood is laid back while his face is chosen")
	creator.open_page(&"clothes")
	await _frames(3)
	_check(_shown(menu._hero._model, "hood"), "and up again on the Clothes page")
	for i in Classes.ALL.size():
		if Outcast.look_for(Classes.ALL[i].id) == "vanguard":
			creator._class_cards[i].pressed.emit()
			_check(not creator._tabs[&"clothes"].visible, "a class without its own clothes has no Clothes page")
	creator._class_cards[1].pressed.emit()
	creator.name_edit.text = ""
	creator.name_edit.text_changed.emit("")
	menu._on_enter()
	_check(menu._customizing and creator._note.text != "", "Continue asks for a name")
	creator.name_edit.text = "Face Check"
	creator.name_edit.text_changed.emit("Face Check")
	menu._on_enter()
	_check(not menu._customizing and menu._home.visible and menu._name_edit.text == "Face Check", "with a name, Continue goes back to the menu")
	menu._customize(true)
	await _key(KEY_ESCAPE)
	_check(not menu._customizing and menu._roster_scroll.is_visible_in_tree(), "Esc closes the customization screen")
	# Clothes codes: the same care as face codes
	for k in 50:
		var c := Style.random_choice()
		if Style.decode(Style.encode(c)) != c:
			_check(false, "clothes round trip %s" % c)
	for junk in ["", "hello", "1.2", "9".repeat(5000), "99.99.99.99.99.99.99.99.99.99", "-1.-1.-1.-1.-1.-1.-1.-1.-1.-1"]:
		var c := Style.decode(junk)
		_check(Style.ORDER.all(func(k: String) -> bool: return int(c[k]) >= 0 and int(c[k]) < Style.options(k).size()), "nonsense clothes are made safe: '%s'" % junk.left(16))
	print("FACE CHECK: ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	get_tree().quit(0 if bad == 0 else 1)


func _nodes(cm: Node, piece: String) -> Array:
	return (cm as CharacterModel)._outfit.get(piece, [])


func _shown(cm: Node, piece: String) -> bool:
	return _nodes(cm, piece).any(func(n: MeshInstance3D) -> bool: return n.visible)


func _any(cm: Node, pieces: Array) -> bool:
	return pieces.any(func(p: String) -> bool: return not _nodes(cm, p).is_empty())


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		bad += 1
