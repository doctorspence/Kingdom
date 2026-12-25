extends VBoxContainer
## The face shaper on the character creation screen: a row of ready-made faces, one row per part of the face kit
## (game/characters/faces/face_kit.gd), skin and hair colours, and a "Surprise Me" button.
## Mouse: click a row's left or right half (or its arrows). Keys / gamepad: up / down picks a row,
## left / right changes it.

signal changed(code: String)
signal done

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Presets := preload("res://game/characters/faces/face_presets.gd")
const ROW := 35.0

var _choice := Kit.default_choice()
var _rows: Array[Button] = []
var _swatches: Array[Button] = []
var _history: Array[String] = []
var _undo: Button
## The last preset looked at, so the arrows carry on from it after changing a part.
var _preset := -1


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	add_child(_part_row("preset"))
	for k in Kit.Parts.ORDER:
		add_child(_part_row(k))
	add_child(_swatch_row("Skin", "skin", Kit.Parts.SKINS))
	add_child(_swatch_row("Hair colour", "hair_color", Kit.Parts.HAIRS))
	var gap := Control.new()
	gap.custom_minimum_size.y = 2
	add_child(gap)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	add_child(foot)
	for spec: Array in [["Surprise Me", _surprise], ["Undo", _go_undo], ["Done", func() -> void: done.emit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size.y = 42
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.6 if spec[0] == "Surprise Me" else 1.0
		b.pressed.connect(func() -> void:
			Audio.sfx(&"ui_click")
			spec[1].call())
		foot.add_child(b)
		if spec[0] == "Undo":
			_undo = b


## Show the face being shaped and take the keys.
func open(code: String) -> void:
	var c := Kit.decode(code)
	_choice = c if not c.is_empty() else Kit.default_choice()
	_history.clear()
	_preset = Presets.find(code)
	_redraw()
	_rows[0].grab_focus()


func _set_choice(c: Dictionary) -> void:
	_history.append(Kit.encode(_choice))
	_choice = c
	_redraw()
	changed.emit(Kit.encode(_choice))


func _step(part: String, by: int) -> void:
	if part == "preset":
		_preset = posmod(_preset + by, Presets.ALL.size()) if _preset >= 0 or by > 0 else Presets.ALL.size() - 1
		Audio.sfx(&"ui_click")
		_set_choice(Kit.decode(Presets.code(_preset)))
		return
	var c := _choice.duplicate()
	c[part] = posmod(int(c[part]) + by, Kit.Parts.PARTS[part].size())
	Audio.sfx(&"ui_click")
	_set_choice(c)


func _surprise() -> void:
	_set_choice(Kit.random_choice())


func _go_undo() -> void:
	if _history.is_empty():
		return
	_choice = Kit.decode(_history.pop_back())
	_redraw()
	changed.emit(Kit.encode(_choice))


func _redraw() -> void:
	for b in _rows + _swatches:
		b.queue_redraw()
	if _undo:
		_undo.disabled = _history.is_empty()


func _bare(size_: Vector2) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = size_
	b.focus_mode = Control.FOCUS_ALL
	for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for sig: Signal in [b.focus_entered, b.focus_exited, b.mouse_entered, b.mouse_exited]:
		sig.connect(b.queue_redraw)
	return b


func _part_row(part: String) -> Button:
	var b := _bare(Vector2(0, ROW))
	b.draw.connect(func() -> void:
		var lit := b.has_focus() or b.is_hovered()
		var r := Rect2(Vector2.ZERO, b.size)
		b.draw_rect(r, Color(0.16, 0.13, 0.1, 0.97) if lit else UiStyle.PANEL_LIGHT)
		b.draw_rect(r.grow(-1), UiStyle.GOLD if lit else UiStyle.GOLD_DARK, false, 1.5)
		UiStyle.text(b, Vector2(12, 24), {"preset": "Preset", "hair": "Hair", "marks": "Marks"}.get(part, Kit.Parts.TITLES.get(part, "")), 19, UiStyle.IVORY_DIM)
		var x0 := 146.0
		var word := "Your own"
		if part != "preset":
			word = Kit.Parts.PARTS[part][_choice[part]][0]
		elif Presets.find(Kit.encode(_choice)) >= 0:
			word = Presets.ALL[Presets.find(Kit.encode(_choice))][0]
		UiStyle.text(b, Vector2(x0 + 24, 24), word, 20, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - x0 - 48)
		var col := UiStyle.GOLD_BRIGHT if lit else UiStyle.GOLD
		var y := r.size.y * 0.5
		b.draw_colored_polygon(PackedVector2Array([Vector2(x0 + 6, y), Vector2(x0 + 17, y - 7), Vector2(x0 + 17, y + 7)]), col)
		var x1 := r.size.x - 10
		b.draw_colored_polygon(PackedVector2Array([Vector2(x1, y), Vector2(x1 - 11, y - 7), Vector2(x1 - 11, y + 7)]), col))
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			b.grab_focus()
			_step(part, -1 if e.position.x < 146.0 + (b.size.x - 146.0) * 0.5 else 1)
			b.accept_event()
		elif e.is_action_pressed("ui_left", true):
			_step(part, -1)
			b.accept_event()
		elif e.is_action_pressed("ui_right", true) or e.is_action_pressed("ui_accept"):
			_step(part, 1)
			b.accept_event())
	_rows.append(b)
	return b


func _swatch_row(title: String, key: String, colors: Array[Color]) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l := Label.new()
	l.text = title
	l.custom_minimum_size.x = 140
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", UiStyle.IVORY_DIM)
	row.add_child(l)
	for i in colors.size():
		var b := _bare(Vector2(34, 34))
		b.tooltip_text = "%s colour %d" % [title, i + 1]
		b.draw.connect(func() -> void:
			var r := Rect2(Vector2(2, 2), b.size - Vector2(4, 4))
			var on := i == int(_choice[key])
			b.draw_rect(r, colors[i])
			b.draw_rect(r, UiStyle.GOLD_BRIGHT if on else (UiStyle.GOLD if b.has_focus() or b.is_hovered() else UiStyle.GOLD_DARK), false, 3.0 if on else 1.5))
		b.pressed.connect(func() -> void:
			Audio.sfx(&"ui_click")
			var c := _choice.duplicate()
			c[key] = i
			_set_choice(c))
		row.add_child(b)
		_swatches.append(b)
	return row
