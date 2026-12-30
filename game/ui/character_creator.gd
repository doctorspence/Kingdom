extends Control
## The customization screen for a new adventurer, over the main menu's hall (main_menu.gd opens it). Left: the choices,
## one page per tab. Middle: the hero in 3D, whole or up close. Right: ready-made looks to start from, and the name.
## Faces are face-kit codes (face_kit.gd), clothes are style-kit codes (style_kit.gd).
##
## Mouse: click a row's left or right half, a tile or a colour; drag the hero to turn it, wheel to move in and out.
## Keyboard / gamepad: up / down moves, left / right changes a row; Q E / LB RB change page; Esc / B goes back.

## Something about the character changed. The menu shows it on the hero.
signal changed
## How close the camera should be: "whole", "chest" or "face".
signal view_wanted(kind: StringName)
signal gear_wanted(on: bool)

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Presets := preload("res://game/characters/faces/face_presets.gd")
const Style := preload("res://game/characters/looks/style_kit.gd")
const Studio := preload("res://game/ui/portrait_studio.gd")
const Outcast := preload("res://assets/equipment/eq_outcast.gd")

const STAGE := Vector2(1920, 1080)
const LEFT := Rect2(40, 118, 520, 792)
const RIGHT := Rect2(1360, 118, 520, 792)
const WIDE := 460.0
const ROW := 42.0
const VIEWS: Array[StringName] = [&"whole", &"chest", &"face"]
## page -> [title, the view it opens with]
const PAGES := {&"class": ["Class", &"whole"], &"face": ["Face", &"face"], &"hair": ["Hair", &"face"], &"marks": ["Marks", &"face"], &"clothes": ["Clothes", &"whole"]}

var class_id := &"class_headsman"
var body := 0
var face := Kit.default_choice()
var style := Style.default_choice()
var name_edit: LineEdit
var page := &"class"
## Makes the little ability pictures (main_menu.gd _ability_tile).
var ability_tile: Callable

var _pages := {}
var _tabs := {}
var _drawn: Array[Control] = []
var _class_cards: Array[Button] = []
var _bodies: Array[Button] = []
var _views: Array[Button] = []
var _gear: Button
var _undo: Button
var _history: Array = []
var _about: Label
var _passive: Label
var _abilities: HBoxContainer
var _note: Label
var _ready_box: VBoxContainer
var _ready_scroll: ScrollContainer
var _ready_for := ""
var _cards: Array[Button] = []
var _studio: Studio
var _view := &"whole"
var _look_wait := 0.0
var _keys := ["Q", "E"]
## The class wears the sculpted head (hd_face.gd): its short list of choices (face_parts.gd PICKS) replaces the long ones.
var _sculpted := false
## The clothes rows on the Clothes page now (style_kit.gd rows).
var _clothes_rows := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = STAGE
	draw.connect(_draw_screen)
	for r in [LEFT, RIGHT]:   # clicks on a frame stay on the frame
		var block := Control.new()
		block.position = r.position
		block.size = r.size
		add_child(block)
	_studio = Studio.new()
	add_child(_studio)
	_studio.taken.connect(func(key: String) -> void:
		for c in _cards:
			if c.get_meta(&"key") == key:
				c.queue_redraw())
	for id: StringName in PAGES:
		var tab := _bare(Vector2(90, 54))
		tab.draw.connect(_draw_tab.bind(tab, id))
		tab.pressed.connect(func() -> void:
			Audio.sfx(&"ui_click")
			open_page(id))
		add_child(tab)
		_tabs[id] = tab
		var box := VBoxContainer.new()
		box.position = LEFT.position + Vector2(30, 104)
		box.size = Vector2(WIDE, LEFT.size.y - 190)
		box.add_theme_constant_override("separation", 6)
		add_child(box)
		_pages[id] = box
	_build_class(_pages[&"class"])
	_build_face_pages()
	_build_foot()
	_build_views()
	_build_right()


# --- Opening and changing --------------------------------------------------------------------

## Start on a character: codes as they are saved.
func open(class_: StringName, body_: int, face_code: String, style_code: String, typed: String) -> void:
	class_id = class_
	body = body_
	var f := Kit.decode(face_code)
	if f.is_empty():
		f = Kit.decode(Outcast.own_face(Outcast.look_for(class_), body_ == 1))
	face = f if not f.is_empty() else Kit.default_choice()
	style = Style.decode(style_code)
	name_edit.text = typed
	_history.clear()
	visible = true
	_refresh()
	open_page(&"class")


func face_code() -> String:
	return Kit.encode(face)


func style_code() -> String:
	return Style.encode(style)


## The clothes to show now: a raised hood is laid back while the face and hair are being chosen.
func shown_style() -> String:
	var s := style.duplicate()
	if int(s.hood) == 0 and page in [&"face", &"hair", &"marks"]:
		s.hood = 1
	return Style.encode(s)


func open_page(id: StringName) -> void:
	if not _tabs[id].visible:
		id = &"class"
	page = id
	for k: StringName in _pages:
		_pages[k].visible = k == id
		_tabs[k].queue_redraw()
	set_view(PAGES[id][1])
	var first := _first_choice(_pages[id])
	if first:
		first.grab_focus.call_deferred()


## Next or previous page (Q E / LB RB).
func turn_page(by: int) -> void:
	var there := PAGES.keys().filter(func(k: StringName) -> bool: return _tabs[k].visible)
	Audio.sfx(&"ui_click")
	open_page(there[posmod(there.find(page) + by, there.size())])


func set_view(kind: StringName) -> void:
	_view = kind
	for b in _views:
		b.button_pressed = b.get_meta(&"view") == kind
	view_wanted.emit(kind)


## Closer (+1) or further (-1), from the mouse wheel.
func zoom(by: int) -> void:
	set_view(VIEWS[clampi(VIEWS.find(_view) + by, 0, VIEWS.size() - 1)])


func set_keys(prev: String, next: String) -> void:
	_keys = [prev, next]
	queue_redraw()


## Say why the name won't do ("" = it will).
func say(why: String) -> void:
	_note.text = why


func _first_choice(box: Control) -> Control:
	for c in box.find_children("*", "Button", true, false):
		if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree():
			return c
	return null


func _remember() -> void:
	_history.append([face.duplicate(), style.duplicate()])
	if _history.size() > 60:
		_history.pop_front()


func _put(which: String, key: String, value: int) -> void:
	_remember()
	(face if which == "face" else style)[key] = value
	Audio.sfx(&"ui_click")
	_show_change()


func _step(which: String, key: String, by: int) -> void:
	var from: Dictionary = face if which == "face" else style
	if _sculpted and which == "face":
		var places: Array = Kit.Parts.PICKS[key].map(func(p: Array) -> int: return p[0])
		var now := places.find(int(from[key]))
		_put(which, key, places[posmod(now + by, places.size())] if now >= 0 else places[0])
		return
	_put(which, key, posmod(int(from[key]) + by, _choices(which, key).size()))


func _choices(which: String, key: String) -> Array:
	return Kit.Parts.PARTS[key] if which == "face" else Style.options(key)


## What a row says is chosen.
func _choice_name(which: String, key: String) -> String:
	var at := int((face if which == "face" else style)[key])
	if _sculpted and which == "face":
		for p: Array in Kit.Parts.PICKS[key]:
			if p[0] == at:
				return p[1]
	return _choices(which, key)[at][0]


func _show_change() -> void:
	_redraw()
	changed.emit()


func surprise() -> void:
	_remember()
	face = Kit.random_pick() if _sculpted else Kit.random_choice()
	if _tabs[&"clothes"].visible:
		style = Style.random_choice()
	_show_change()


func undo() -> void:
	if _history.is_empty():
		return
	var was: Array = _history.pop_back()
	face = was[0]
	style = was[1]
	_show_change()


func _wear(face_: String, style_: String) -> void:
	_remember()
	Audio.sfx(&"ui_click")
	face = Kit.decode(face_)
	if style_ != "":
		style = Style.decode(style_)
	_show_change()


func _redraw() -> void:
	for c in _drawn:
		c.queue_redraw()
	for c in _cards:
		c.queue_redraw()
	_undo.disabled = _history.is_empty()


func _refresh() -> void:
	var c := Classes.by_id(class_id)
	var sculpted := Outcast.has_hd_face(Outcast.look_for(class_id), body == 1)
	if sculpted != _sculpted:
		_sculpted = sculpted
		_build_face_pages()
	_tabs[&"marks"].visible = not _sculpted   # they are a row on the Face page
	if not _tabs[page].visible:
		open_page.call_deferred(&"class")
	var rows := Style.rows(Outcast.look_for(class_id), body == 1)
	_tabs[&"clothes"].visible = not rows.is_empty()
	if rows != _clothes_rows:
		_clothes_rows = rows
		_empty_page(&"clothes")
		_build_clothes(_pages[&"clothes"])
	var there := PAGES.keys().filter(func(k: StringName) -> bool: return _tabs[k].visible)
	var w := (LEFT.size.x - 116.0) / there.size()
	for i in there.size():
		_tabs[there[i]].position = LEFT.position + Vector2(58 + i * w, 24)
		_tabs[there[i]].size = Vector2(w, 54)
	for i in _bodies.size():
		_bodies[i].button_pressed = i == body
	_about.text = c.description
	_passive.text = "%s — %s" % [c.passive_name, c.passive_description] if c.passive_name != "" else ""
	for t in _abilities.get_children():
		t.queue_free()
	if ability_tile.is_valid():
		for a in c.abilities:
			_abilities.add_child(ability_tile.call(a))
	_fill_ready()
	_redraw()
	queue_redraw()


# --- The pages ---------------------------------------------------------------------------------

func _build_class(box: VBoxContainer) -> void:
	for c in Classes.ALL:
		var b := _bare(Vector2(WIDE, 66))
		b.draw.connect(_draw_class.bind(b, c))
		b.pressed.connect(func() -> void:
			Audio.sfx(&"ui_click")
			class_id = c.id
			_refresh()
			changed.emit())
		box.add_child(b)
		_class_cards.append(b)
		_drawn.append(b)
	_gap(box, 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	row.add_child(_label("Body", 20, UiStyle.IVORY_DIM, 96))
	for i in Classes.BODY_NAMES.size():
		var b := _toggle(Classes.BODY_NAMES[i], func() -> void:
			body = i
			_refresh()
			changed.emit())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		_bodies.append(b)
	_gap(box, 4)
	_about = _label("", 19, UiStyle.IVORY_DIM)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_about)
	_passive = _label("", 17, UiStyle.GOLD)
	_passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_passive)
	_gap(box, 2)
	_abilities = HBoxContainer.new()
	_abilities.alignment = BoxContainer.ALIGNMENT_CENTER
	_abilities.add_theme_constant_override("separation", 14)
	box.add_child(_abilities)


func _build_face_pages() -> void:
	for id: StringName in [&"face", &"hair", &"marks"]:
		_empty_page(id)
	_build_face(_pages[&"face"])
	_build_hair(_pages[&"hair"])
	if not _sculpted:
		_build_marks(_pages[&"marks"])


func _empty_page(id: StringName) -> void:
	for c in _pages[id].get_children():
		for d in c.find_children("*", "Control", true, false) + [c]:
			_drawn.erase(d)
		_pages[id].remove_child(c)
		c.queue_free()


func _build_face(box: VBoxContainer) -> void:
	if _sculpted:
		for k: String in ["shape", "brow", "nose", "eyes", "marks"]:
			box.add_child(_row("face", k, {"shape": "Face shape", "eyes": "Eye colour", "marks": "Marks"}.get(k, Kit.Parts.TITLES[k])))
		_gap(box, 4)
		box.add_child(_heading("Skin"))
		box.add_child(_swatches("face", "skin", Kit.Parts.SKINS, 66.0))
		return
	for k: String in ["shape", "brow", "eyes", "nose", "mouth", "chin", "ears"]:
		box.add_child(_row("face", k, Kit.Parts.TITLES[k]))
	_gap(box, 4)
	box.add_child(_heading("Expression"))
	box.add_child(_row("face", "mood", "At rest"))
	_gap(box, 4)
	box.add_child(_heading("Skin"))
	box.add_child(_swatches("face", "skin", Kit.Parts.SKINS, 66.0))


func _build_hair(box: VBoxContainer) -> void:
	box.add_theme_constant_override("separation", 4)
	box.add_child(_heading("Hair" if _sculpted else "Hair and headwear"))
	box.add_child(_tiles("face", "hair"))
	box.add_child(_heading("Beard"))
	box.add_child(_tiles("face", "beard"))
	box.add_child(_heading("Hair colour"))
	box.add_child(_swatches("face", "hair_color", Kit.Parts.HAIRS, 60.0))


func _build_marks(box: VBoxContainer) -> void:
	box.add_child(_heading("What life left on them"))
	box.add_child(_tiles("face", "marks"))
	_gap(box, 8)
	box.add_child(_heading("Expression"))
	box.add_child(_tiles("face", "mood"))


func _build_clothes(box: VBoxContainer) -> void:
	box.add_child(_heading("What they wear"))
	for k: String in _clothes_rows.filter(func(r: String) -> bool: return Style.GARMENTS.has(r)):
		box.add_child(_row("style", k, Style.TITLES[k]))
	_gap(box, 6)
	var dyes := _clothes_rows.filter(func(r: String) -> bool: return not Style.GARMENTS.has(r))
	if not dyes.is_empty():
		box.add_child(_heading("Dyes"))
	for k: String in dyes:
		var colors: Array[Color] = []
		for i in Style.options(k).size():
			colors.append(Style.swatch(k, i))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 0)
		line.add_child(_label(Style.TITLES[k], 19, UiStyle.IVORY_DIM, 92))
		line.add_child(_swatches("style", k, colors, 30.0))
		box.add_child(line)
	_gap(box, 2)
	var hint := _label("Armor you find goes over these clothes." if not dyes.is_empty() else "You can also raise and lower the hood on your character screen.", 16, UiStyle.MUTED)
	box.add_child(hint)


func _build_foot() -> void:
	var foot := HBoxContainer.new()
	foot.position = Vector2(LEFT.position.x + 30, LEFT.end.y - 72)
	foot.size = Vector2(WIDE, 46)
	foot.add_theme_constant_override("separation", 10)
	add_child(foot)
	var lucky := Button.new()
	lucky.text = "Surprise Me"
	lucky.tooltip_text = "A new face and clothes, picked by luck"
	lucky.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		surprise())
	_undo = Button.new()
	_undo.text = "Undo"
	_undo.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		undo())
	for b in [lucky, _undo]:
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)
	lucky.size_flags_stretch_ratio = 1.6


func _build_views() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(STAGE.x * 0.5 - 262, 838)
	add_child(row)
	for spec: Array in [["Whole", &"whole"], ["Chest", &"chest"], ["Face", &"face"]]:
		var b := _toggle(spec[0], func() -> void: set_view(spec[1]))
		b.set_meta(&"view", spec[1])
		b.custom_minimum_size = Vector2(104, 38)
		row.add_child(b)
		_views.append(b)
	_gear = _toggle("Starting gear", func() -> void: gear_wanted.emit(_gear.button_pressed))
	_gear.custom_minimum_size = Vector2(188, 38)
	_gear.tooltip_text = "Show the armor and weapon this class starts with"
	row.add_child(_gear)


func gear_shown() -> bool:
	return _gear.button_pressed


# --- Ready-made looks --------------------------------------------------------------------------

func _build_right() -> void:
	_ready_scroll = ScrollContainer.new()
	_ready_scroll.position = RIGHT.position + Vector2(28, 92)
	_ready_scroll.size = Vector2(RIGHT.size.x - 48, RIGHT.size.y - 232)
	_ready_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ready_scroll.follow_focus = true
	add_child(_ready_scroll)
	_ready_box = VBoxContainer.new()
	_ready_box.add_theme_constant_override("separation", 10)
	_ready_scroll.add_child(_ready_box)
	var line := HBoxContainer.new()
	line.position = Vector2(RIGHT.position.x + 30, RIGHT.end.y - 104)
	line.size = Vector2(WIDE, 46)
	line.add_theme_constant_override("separation", 10)
	add_child(line)
	line.add_child(_label("Name", 22, UiStyle.IVORY, 70))
	name_edit = LineEdit.new()
	name_edit.max_length = 20
	name_edit.placeholder_text = "Who are they?"
	name_edit.custom_minimum_size.y = 46
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_edit)
	_note = _label("", 16, UiStyle.BAD)
	_note.position = Vector2(RIGHT.position.x + 110, RIGHT.end.y - 50)
	add_child(_note)


func _fill_ready() -> void:
	var clothes: bool = Outcast.look_for(class_id) == "martial" and body == 0   # the ready-made selves are his
	var now := "%s/%d" % [Outcast.look_for(class_id), body]
	if now == _ready_for:
		return
	_ready_for = now
	_studio.clear()
	_cards.clear()
	for c in _ready_box.get_children():
		c.queue_free()
	_ready_scroll.scroll_vertical = 0
	if clothes:
		var grid := _grid(2, 12)
		for i in Style.VERSIONS.size():
			grid.add_child(_card(Vector2(222, 252), Style.VERSIONS[i][0], Style.VERSIONS[i][1], Style.version_face(i), Style.version_style(i), true))
		_ready_box.add_child(grid)
		_ready_box.add_child(_heading("Faces"))
	var faces := _grid(3, 10)
	var men: Array = Presets.SCULPTED if _sculpted else Presets.ALL
	for i in men.size():
		faces.add_child(_card(Vector2(145, 174), men[i][0], "", Presets.code(i, men), "", false))
	_ready_box.add_child(faces)


func _grid(columns: int, gap: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	return g


func _card(size_: Vector2, title: String, about: String, face_: String, style_: String, bust: bool) -> Button:
	var b := _bare(size_)
	b.tooltip_text = about
	var worn := style_
	if worn == "":   # a face alone is pictured with the hood laid back, so that the hair shows
		var s := Style.default_choice()
		s.hood = 1
		worn = Style.encode(s)
	b.set_meta(&"want", [class_id, body, face_, worn, bust])
	b.set_meta(&"key", Studio.key_of(class_id, body, face_, worn, bust))
	b.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, b.size)
		var on := face_ == face_code() and (style_ == "" or style_ == style_code())
		var lit := b.has_focus() or b.is_hovered()
		b.draw_rect(r, Color(0.16, 0.13, 0.1, 0.97) if on or lit else UiStyle.PANEL_LIGHT)
		var p := Rect2(5, 5, r.size.x - 10, r.size.y - 38)
		var pic := Studio.picture(b.get_meta(&"key"))
		if pic:
			var s := pic.get_size()
			var cut := Vector2(s.x, s.x * p.size.y / p.size.x) if p.size.y <= p.size.x else Vector2(s.y * p.size.x / p.size.y, s.y)
			b.draw_texture_rect_region(pic, p, Rect2((s - cut) * 0.5, cut))
		else:
			UiStyle.well(b, p)
			UiStyle.diamond(b, p.get_center(), 7, UiStyle.GOLD_DARK)
		b.draw_rect(p, UiStyle.GOLD_DARK, false, 1.0)
		b.draw_rect(r.grow(-1), UiStyle.GOLD_BRIGHT if on else (UiStyle.GOLD if lit else UiStyle.GOLD_DARK), false, 2.5 if on else 1.5)
		var fs := 20 if bust else 15
		UiStyle.text(b, Vector2(4, r.size.y - 11), title, fs, UiStyle.IVORY if on or lit else UiStyle.IVORY_DIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8,
				UiStyle.serif_bold() if bust else null))
	b.pressed.connect(func() -> void: _wear(face_, style_))
	_cards.append(b)
	return b


## Portraits are taken only for the cards in sight.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.12
	var window := Rect2(0, _ready_scroll.scroll_vertical - 60, 1, _ready_scroll.size.y + 120)
	for c in _cards:
		if Studio.picture(c.get_meta(&"key")):
			continue
		var y: float = c.position.y + c.get_parent().position.y
		if y < window.end.y and y + c.size.y > window.position.y:
			var w: Array = c.get_meta(&"want")
			_studio.want(w[0], w[1], w[2], w[3], w[4])


# --- Pieces of the pages -------------------------------------------------------------------------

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


func _toggle(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size.y = 40
	b.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		action.call())
	return b


func _label(text: String, size_: int, color: Color, wide := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = wide
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	return l


func _gap(box: Control, high: float) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = high
	box.add_child(g)


## A small gold heading with a line after it.
func _heading(text: String) -> Control:
	var h := Control.new()
	h.custom_minimum_size = Vector2(WIDE, 28)
	h.draw.connect(func() -> void:
		UiStyle.text(h, Vector2(0, 21), text, 20, UiStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.serif_bold())
		var x := UiStyle.text_width(text, 20, UiStyle.serif_bold()) + 14.0
		h.draw_line(Vector2(x, 15), Vector2(h.size.x, 15), Color(UiStyle.GOLD, 0.35), 1.0)
		UiStyle.diamond(h, Vector2(x, 15), 3.5, UiStyle.GOLD))
	return h


func _box(b: Button, on: bool) -> bool:
	var lit := b.has_focus() or b.is_hovered()
	var r := Rect2(Vector2.ZERO, b.size)
	b.draw_rect(r, Color(0.19, 0.15, 0.105, 0.97) if on else (Color(0.16, 0.13, 0.1, 0.97) if lit else UiStyle.PANEL_LIGHT))
	b.draw_rect(r.grow(-1), UiStyle.GOLD_BRIGHT if on else (UiStyle.GOLD if lit else UiStyle.GOLD_DARK), false, 2.0 if on else 1.5)
	return lit


## One choice in a row, with an arrow on each side.
func _row(which: String, key: String, title: String) -> Button:
	var b := _bare(Vector2(WIDE, ROW))
	var x0 := 150.0
	b.draw.connect(func() -> void:
		var lit := _box(b, false)
		UiStyle.text(b, Vector2(14, 28), title, 20, UiStyle.IVORY_DIM)
		UiStyle.text(b, Vector2(x0 + 24, 28), _choice_name(which, key), 21, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, b.size.x - x0 - 48)
		var col := UiStyle.GOLD_BRIGHT if lit else UiStyle.GOLD
		var y := b.size.y * 0.5
		var x1 := b.size.x - 12
		b.draw_colored_polygon(PackedVector2Array([Vector2(x0 + 6, y), Vector2(x0 + 18, y - 8), Vector2(x0 + 18, y + 8)]), col)
		b.draw_colored_polygon(PackedVector2Array([Vector2(x1, y), Vector2(x1 - 12, y - 8), Vector2(x1 - 12, y + 8)]), col))
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			b.grab_focus()
			_step(which, key, -1 if e.position.x < x0 + (b.size.x - x0) * 0.5 else 1)
			b.accept_event()
		elif e.is_action_pressed("ui_left", true):
			_step(which, key, -1)
			b.accept_event()
		elif e.is_action_pressed("ui_right", true) or e.is_action_pressed("ui_accept"):
			_step(which, key, 1)
			b.accept_event())
	b.set_meta(&"row", key)
	_drawn.append(b)
	return b


## Every choice of one part, in two columns.
func _tiles(which: String, key: String) -> GridContainer:
	var g := _grid(2, 4)
	var all := []   # [place in the list, name]
	if _sculpted and which == "face":
		all = Kit.Parts.PICKS[key]
	else:
		for part: Array in _choices(which, key):
			all.append([all.size(), part[0]])
	if all.size() > 12:   # many: three columns
		g.columns = 3
	for pick: Array in all:
		var i: int = pick[0]
		var b := _bare(Vector2((WIDE - 4.0 * (g.columns - 1)) / g.columns, 34))
		b.draw.connect(func() -> void:
			var from: Dictionary = face if which == "face" else style
			var on := int(from[key]) == i
			var lit := _box(b, on)
			if on:
				UiStyle.diamond(b, Vector2(16, b.size.y * 0.5), 5, UiStyle.GOLD_BRIGHT)
			UiStyle.text(b, Vector2(28, 24), pick[1], 18 if g.columns == 2 else 16, UiStyle.GOLD_BRIGHT if on else (UiStyle.IVORY if lit else UiStyle.IVORY_DIM), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 30))
		b.pressed.connect(_put.bind(which, key, i))
		g.add_child(b)
		_drawn.append(b)
	return g


func _swatches(which: String, key: String, colors: Array, wide: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for i in colors.size():
		var b := _bare(Vector2(wide, 36))
		b.tooltip_text = _choices(which, key)[i][0] if which == "style" else "Colour %d" % (i + 1)
		b.draw.connect(func() -> void:
			var from: Dictionary = face if which == "face" else style
			var r := Rect2(Vector2(2, 3), b.size - Vector2(4, 6))
			var on := int(from[key]) == i
			b.draw_rect(r, colors[i])
			b.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)), Color(1, 1, 1, 0.05))
			b.draw_rect(r, UiStyle.GOLD_BRIGHT if on else (UiStyle.GOLD if b.has_focus() or b.is_hovered() else UiStyle.GOLD_DARK), false, 3.0 if on else 1.5)
			if on:
				UiStyle.diamond(b, Vector2(r.get_center().x, r.end.y), 5, UiStyle.GOLD_BRIGHT))
		b.pressed.connect(_put.bind(which, key, i))
		row.add_child(b)
		_drawn.append(b)
	return row


# --- Drawing ---------------------------------------------------------------------------------------

func _draw_screen() -> void:
	var cx := STAGE.x * 0.5
	UiStyle.text(self, Vector2(0, 74), "Create Your Adventurer", 50, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, STAGE.x, UiStyle.serif_bold())
	UiStyle.rule(self, Vector2(cx - 300, 96), Vector2(cx + 300, 96))
	UiStyle.diamond(self, Vector2(cx, 96), 6)
	UiStyle.frame(self, LEFT, false)
	UiStyle.badge(self, LEFT.position + Vector2(22, 38), _keys[0], 15)
	UiStyle.badge(self, Vector2(LEFT.end.x - 22 - maxf(UiStyle.text_width(_keys[1], 15, UiStyle.serif_bold()) + 14.0, 26.0), LEFT.position.y + 38), _keys[1], 15)
	UiStyle.rule(self, LEFT.position + Vector2(24, 90), Vector2(LEFT.end.x - 24, LEFT.position.y + 90))
	UiStyle.rule(self, Vector2(LEFT.position.x + 24, LEFT.end.y - 86), LEFT.end - Vector2(24, 86))
	UiStyle.frame(self, RIGHT, false)
	UiStyle.text(self, RIGHT.position + Vector2(0, 58), "Ready-Made Looks", 34, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x, UiStyle.serif_bold())
	UiStyle.rule(self, RIGHT.position + Vector2(40, 78), Vector2(RIGHT.end.x - 40, RIGHT.position.y + 78))
	UiStyle.rule(self, Vector2(RIGHT.position.x + 24, RIGHT.end.y - 122), RIGHT.end - Vector2(24, 122))


func _draw_tab(b: Button, id: StringName) -> void:
	var on := id == page
	var lit := b.has_focus() or b.is_hovered()
	var word: String = PAGES[id][0]
	UiStyle.text(b, Vector2(0, 36), word, 22 if on else 20, UiStyle.GOLD_BRIGHT if on else (UiStyle.IVORY if lit else UiStyle.IVORY_DIM), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, UiStyle.serif_bold())
	if on:
		UiStyle.rule(b, Vector2(4, 50), Vector2(b.size.x - 4, 50), UiStyle.GOLD_BRIGHT, 2.5)
		UiStyle.diamond(b, Vector2(b.size.x * 0.5, 50), 5, UiStyle.GOLD_BRIGHT)
	elif lit:
		UiStyle.rule(b, Vector2(10, 50), Vector2(b.size.x - 10, 50), UiStyle.GOLD, 1.5)


func _draw_class(b: Button, c: ClassData) -> void:
	var on := c.id == class_id
	var lit := _box(b, on)
	var m := Vector2(46, b.size.y * 0.5)
	UiStyle.diamond(b, m, 25, Color(0, 0, 0, 0.7))
	UiStyle.diamond(b, m, 23, UiStyle.GOLD)
	UiStyle.diamond(b, m, 20, c.resource_color.darkened(0.35))
	UiStyle.diamond(b, m, 9, c.resource_color.lerp(UiStyle.IVORY, 0.4))
	UiStyle.text(b, Vector2(92, 32), c.display_name, 25, UiStyle.IVORY if on or lit else UiStyle.IVORY_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.serif_bold())
	UiStyle.text(b, Vector2(92, 54), c.role, 17, UiStyle.GOLD if on else UiStyle.MUTED)
