extends Node
## The face kit: every part builds, codes survive saving and refuse nonsense, helmets fit, the plain
## body loses its own head, the creation screen's keys work, and bandits wear family faces.
##   Godot_console --headless --path . --script res://tests/run.gd -- face_check

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Presets := preload("res://game/characters/faces/face_presets.gd")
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
			if look == "martial" and not female:
				_check(_shown(cm, "kit_head") and _shown(cm, "kit_hair"), tag + ": a character without a kit face gets the Martial's own")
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
	menu._shape_face(true)
	await _frames(3)
	var before: String = menu._face
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	_check(menu._face != before and Kit.decode(menu._face).shape == Kit.decode(before).shape, "down, right changes the brows only")
	await _key(KEY_ENTER)
	_check(Net.mode == Net.Mode.OFFLINE and menu._shaping, "Enter changes a part, it does not start the game")
	menu._face_panel._go_undo()
	menu._face_panel._go_undo()
	_check(menu._face == before, "Undo goes back")
	menu._face_panel._rows[0].grab_focus()
	await _key(KEY_RIGHT)
	_check(Presets.find(menu._face) == 0, "the Preset row puts on a ready-made face")
	await _key(KEY_LEFT)
	_check(Presets.find(menu._face) == Presets.ALL.size() - 1, "...and goes round to the last one")
	await _key(KEY_ESCAPE)
	_check(not menu._shaping and menu._roster_scroll.visible, "Esc closes the face shaper")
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
