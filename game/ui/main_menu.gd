extends Control
## The main menu: choose your adventurer and enter the world, all on one screen
## (CHARACTER_SELECT_PLAN.md). Left: your saved characters. Middle: the chosen
## one in 3D, standing in a torch-lit hall. Right: who they are, and the world to
## enter. Drawn like the Character tab (UiStyle) on a 1920x1080 stage.
##
## Mouse: click a character, drag the hero to turn it.
## Keyboard / gamepad: arrows / D-pad move; Enter / A picks; Q E / LB RB change
##   character; [ ] / LT RT turn the hero; Esc / B goes back; Start enters the world.
##
## "Create New Character" opens the customization screen (character_creator.gd) in the same hall.

const STAGE := Vector2(1920, 1080)
const ROSTER := Rect2(48, 196, 500, 714)
const RIGHT := Rect2(1372, 60, 500, 850)
## Where the World section starts inside the right frame.
const WORLD_Y := 632.0
const ENTER := Rect2(740, 952, 440, 88)
const CARD := Vector2(424, 100)
const TILE := 58.0
const FaceKit := preload("res://game/characters/faces/face_kit.gd")
const StyleKit := preload("res://game/characters/looks/style_kit.gd")
const Creator := preload("res://game/ui/character_creator.gd")
const PROGRESSION: ProgressionData = preload("res://data/balance/progression.tres")
const TEST_MAP := "res://levels/witch_hunter/witch_hunter_landscape_walk.tscn"
## The dressed zone (trees, graves, camp, mire, night sky).
const DRESSED_MAP := "res://levels/witch_hunter/witch_hunter_walk.tscn"

var _hero: CharacterPreview
var _stage: Control
var _shade: Control
var _cards: Array[Button] = []
var _roster_box: VBoxContainer
var _info: VBoxContainer
var _create_box: VBoxContainer
var _top_gap: Control
var _desc: Label
var _passive: Label
var _ability_row: HBoxContainer
var _name_edit: LineEdit
var _name_note: Label
var _class_buttons: Array[Button] = []
var _body_buttons: Array[Button] = []
var _custom_button: Button
## Everything of the menu that steps aside for the customization screen.
var _home: Control
var _creator: Creator
var _customizing := false
var _roster_scroll: ScrollContainer
var _host_tab: Button
var _join_tab: Button
var _world_edit: LineEdit
var _address_edit: LineEdit
var _world_hint: Label
var _status: Label
var _enter: Button
var _back: Button
var _settings_button: Button
var _test_button: Button
var _dressed_button: Button
var _settings: SettingsPanel

## Saved characters, newest first (SaveSystem.list_characters()).
var _saves: Array = []
## The chosen save, or -1 while making a new character.
var _sel := -1
## The save that was chosen before "Create New Character" (Back returns to it).
var _last_sel := -1
var _class_id := &"class_headsman"
var _body := 0
var _color := 0
## The face-kit code of the hero on show ("" = made before the kit).
var _face := ""
## The style-kit code of their clothes ("" = as the class look is made).
var _style := ""
## The face and clothes of the character being created, kept while you look at others.
var _new_face := ""
var _new_style := ""
var _host_mode := true
var _busy := false
var _pad := ""
var _time := 0.0
var _glow: GradientTexture2D
var _vignette: GradientTexture2D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = UiStyle.theme()
	_glow = UiStyle.radial([Color(1.0, 0.6, 0.25, 0.55), Color(1.0, 0.45, 0.15, 0.0)])
	_vignette = UiStyle.radial([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.78)], 0.5)
	_class_id = Net.character.get("class", _class_id)
	_body = int(Net.character.get("body", 0))
	_color = int(Net.character.get("color", 0))
	# Test shortcuts: "-- --host" or "-- --join=127.0.0.1" (optionally
	# "--class=class_headsman") on the command line.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			_class_id = StringName(arg.trim_prefix("--class="))
	_build()
	_load_roster()
	# Start on the character you played last, else the newest, else a new one.
	var start := -1
	for i in _saves.size():
		if str(_saves[i].get("name", "")) == Net.player_name:
			start = i
	if start < 0 and not _saves.is_empty():
		start = 0
	_select(start)
	if _sel < 0:
		_name_edit.text = Net.player_name if Net.player_name != "Wanderer" else ""
		# nobody saved yet: straight to making someone
		var straight_in := func(a: String) -> bool: return a == "--host" or a.begins_with("--join=")
		if not Array(OS.get_cmdline_user_args()).any(straight_in):
			_customize(true)
	else:
		_enter.grab_focus.call_deferred()
	Net.connection_failed.connect(_show_error)
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			_host_mode = true
			_enter_world.call_deferred()
		elif arg.begins_with("--join="):
			_host_mode = false
			_address_edit.text = arg.trim_prefix("--join=")
			_enter_world.call_deferred()


# --- Choosing -------------------------------------------------------------------------

func _load_roster() -> void:
	_saves = SaveSystem.list_characters()
	for c in _cards:
		c.queue_free()
	_cards.clear()
	for i in _saves.size() + 1:
		var b := _flat_button(CARD)
		var index := i if i < _saves.size() else -1
		if index < 0:
			# "Create New Character" stays in sight under the list, however long it is.
			b.position = Vector2(ROSTER.position.x + 32, ROSTER.end.y - 150)
			b.draw.connect(_draw_card.bind(b, index))
			b.pressed.connect(func() -> void:
				Audio.sfx(&"ui_click")
				_select(-1)
				_customize(true))
			b.mouse_entered.connect(b.queue_redraw)
			b.mouse_exited.connect(b.queue_redraw)
			_home.add_child(b)
			_cards.append(b)
			continue
		b.draw.connect(_draw_card.bind(b, index))
		b.pressed.connect(func() -> void:
			Audio.sfx(&"ui_click")
			_select(index)
			if index < 0:
				_name_edit.grab_focus())
		b.mouse_entered.connect(b.queue_redraw)
		b.mouse_exited.connect(b.queue_redraw)
		_roster_box.add_child(b)
		_cards.append(b)


func _select(index: int) -> void:
	if index >= 0:
		_customize(false)
	if index >= 0 and _sel != index:
		_last_sel = index
	_sel = index
	if _sel >= 0:
		var c: Dictionary = _saves[_sel]
		_class_id = StringName(c.get("class", _class_id))
		_body = int(c.get("body", 0))
		_color = int(c.get("color", 0))
		_face = str(c.get("face", ""))
		_style = str(c.get("style", ""))
	else:
		if _new_face == "":
			_new_face = StyleKit.version_face(0)
		_face = _new_face
		_style = _new_style
	_show_hero()
	_refresh()


func _show_hero() -> void:
	var inv: Dictionary = _saves[_sel].get("inventory", {}) if _sel >= 0 else {}
	_hero.show_look(_class_id, _body, _color, inv, _face, _creator.shown_style() if _customizing else _style)


## Open or close the customization screen. The menu steps aside and the camera moves in.
func _customize(on: bool) -> void:
	if on == _customizing:
		return
	_customizing = on
	_home.visible = not on
	_creator.visible = on
	if on:
		_hero.show_gear(_creator.gear_shown())
		_creator.open(_class_id, _body, _face, _style, _name_edit.text)
	else:
		_hero.show_gear(true)
		_hero.look(&"hall")
	_show_hero()
	_refresh()
	if not on:
		(_custom_button if _name_problem() == "" else _name_edit).grab_focus()


## The customization screen changed something.
func _take_look() -> void:
	_class_id = _creator.class_id
	_body = _creator.body
	_new_face = _creator.face_code()
	_new_style = _creator.style_code()
	_face = _new_face
	_style = _new_style
	_show_hero()


## "Continue" on the customization screen: back to the menu, ready to enter the world.
func _finish_customizing() -> void:
	var why := _name_problem()
	_creator.say(why)
	if why != "":
		_creator.name_edit.grab_focus()
		return
	_customize(false)
	_enter.grab_focus()


func _cycle(step: int) -> void:
	var n := _saves.size() + 1
	var at := _sel if _sel >= 0 else _saves.size()
	at = posmod(at + step, n)
	_select(at if at < _saves.size() else -1)
	Audio.sfx(&"ui_click")
	_cards[at].grab_focus()


## Back: leave the new character for the one you had, or quit.
func _go_back() -> void:
	if _busy:
		return
	if _customizing:
		_customize(false)
		return
	if _sel < 0 and _last_sel >= 0 and _last_sel < _saves.size():
		_select(_last_sel)
		_cards[_last_sel].grab_focus()
	else:
		get_tree().quit()


func _typed_name() -> String:
	return _name_edit.text.strip_edges().left(20)


## Why a new character can't be made with the typed name ("" = it can).
func _name_problem() -> String:
	var n := _typed_name()
	if n == "":
		return "Give your adventurer a name."
	if SaveSystem.exists(n):
		return "You already have an adventurer called %s." % n
	return ""


# --- Entering the world ------------------------------------------------------------------

## The big button at the bottom.
func _on_enter() -> void:
	if _customizing:
		_finish_customizing()
	else:
		_enter_world()


func _enter_world() -> void:
	if _busy:
		return
	var who := ""
	if _sel >= 0:
		who = str(_saves[_sel].get("name", "Wanderer"))
	else:
		var why := _name_problem()
		if why != "":
			_show_error(why)
			_name_edit.grab_focus()
			return
		who = _typed_name()
	Net.player_name = who
	Net.character = {"class": _class_id, "body": _body, "color": _color, "face": _face, "style": _style}
	if _host_mode:
		var w := _world_edit.text.strip_edges()
		Net.world_name = w if w != "" else "World"
		_set_status("Opening %s..." % Net.world_name)
		_busy = true
		var err := Net.host_game()
		if err != OK:
			_busy = false
			_show_error("Could not host: port %d is already in use (is another copy hosting?)." % Net.PORT)
	else:
		var address := _address_edit.text.strip_edges()
		if address == "":
			_show_error("Type the host's address first.")
			_address_edit.grab_focus()
			return
		_set_status("Connecting to %s..." % address)
		_busy = true
		Net.join_game(address)
	_refresh()


## The walk test of a map that is not a real zone yet, with the chosen look.
## The scene switches saving off itself, so no character or world is touched.
func _enter_test_map(map := TEST_MAP) -> void:
	if _busy:
		return
	_busy = true
	Audio.sfx(&"ui_click")
	Net.player_name = str(_saves[_sel].get("name", "Wanderer")) if _sel >= 0 else Net.player_name
	Net.character = {"class": _class_id, "body": _body, "color": _color, "face": _face, "style": _style}
	_set_status("Loading the Witch-Hunter Zone...")
	_refresh()
	# Let the message show: building the zone takes a few seconds.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(map)


func _set_status(text: String) -> void:
	_status.text = text
	_status.modulate = UiStyle.IVORY_DIM


func _show_error(text: String) -> void:
	if is_instance_valid(_status):
		_busy = false
		_status.text = text
		_status.modulate = UiStyle.BAD
		_refresh()


# --- Showing what's chosen ----------------------------------------------------------------

func _refresh() -> void:
	var creating := _sel < 0
	var c := Classes.by_id(_class_id)
	_create_box.visible = creating
	_top_gap.visible = not creating
	for b in _class_buttons:
		b.button_pressed = b.get_meta("id") == _class_id
	for i in _body_buttons.size():
		_body_buttons[i].button_pressed = i == _body
	_desc.text = c.description
	_passive.text = "%s — %s" % [c.passive_name, c.passive_description] if c.passive_name != "" else ""
	for t in _ability_row.get_children():
		t.queue_free()
	for a in c.abilities:
		_ability_row.add_child(_ability_tile(a))
	if creating:
		var why := _name_problem() if _typed_name() != "" else ""
		_name_note.text = why
		_name_note.visible = why != ""
	_host_tab.button_pressed = _host_mode
	_join_tab.button_pressed = not _host_mode
	_world_edit.get_parent().visible = _host_mode
	_address_edit.get_parent().visible = not _host_mode
	var ips := Net.local_addresses()
	_world_hint.text = ("Friends join you at %s (port %d)." % [", ".join(ips) if not ips.is_empty() else "your IP address", Net.PORT]) if _host_mode \
			else "The address your friend gave you, or a Tailscale / ZeroTier / Radmin address."
	_creator.set_keys(_key("prev"), _key("next"))
	for b in [_test_button, _dressed_button]:
		if b:
			b.visible = not _customizing
	_back.queue_redraw()
	_enter.queue_redraw()
	_home.queue_redraw()
	for b in _cards:
		b.queue_redraw()
	_stage.queue_redraw()


func _ability_tile(a: AbilityData) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(118, 0)
	box.add_theme_constant_override("separation", 4)
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(TILE, TILE)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.tooltip_text = "%s (level %d)\n%s" % [a.display_name, a.unlock_level, a.description]
	tile.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, Vector2(TILE, TILE))
		tile.draw_rect(r.grow(2), Color(0, 0, 0, 0.7))
		AbilityIcons.draw(tile, a, r)
		tile.draw_rect(r, UiStyle.GOLD, false, 1.5))
	box.add_child(tile)
	var l := _label("%s\nlevel %d" % [a.display_name, a.unlock_level], 16, UiStyle.IVORY_DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


# --- Input --------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var p := UiStyle.pad_kind(event, _pad)
	if p != _pad:
		_pad = p
		_refresh()
	if _busy or (_settings and _settings.visible):
		return
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_on_enter()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()
	elif not typing and event.is_action_pressed("menu_tab_prev"):
		if _customizing:
			_creator.turn_page(-1)
		else:
			_cycle(-1)
		get_viewport().set_input_as_handled()
	elif not typing and event.is_action_pressed("menu_tab_next"):
		if _customizing:
			_creator.turn_page(1)
		else:
			_cycle(1)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if not typing:
		var turn := Input.get_action_strength("menu_filter_next") - Input.get_action_strength("menu_filter_prev")
		if absf(turn) > 0.1:
			_hero.turn(turn * delta * 2.5)
	_enter.queue_redraw()  # the slow glow on Enter World


func _key(action: String) -> String:
	match action:
		"accept": return {"": "Enter", "xbox": "A", "ps": "✕"}[_pad]
		"back": return {"": "Esc", "xbox": "B", "ps": "○"}[_pad]
		"prev": return {"": "Q", "xbox": "LB", "ps": "L1"}[_pad]
		"next": return {"": "E", "xbox": "RB", "ps": "R1"}[_pad]
		"turn_l": return {"": "[", "xbox": "LT", "ps": "L2"}[_pad]
		"turn_r": return {"": "]", "xbox": "RT", "ps": "R2"}[_pad]
	return ""


# --- Building the screen ---------------------------------------------------------------------

func _build() -> void:
	# The hall: the 3D hero fills the whole screen behind everything.
	_hero = CharacterPreview.new()
	_hero.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_hero)
	_hero.use_hall_framing()

	_shade = Control.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(func() -> void:
		var s := _shade.size
		_shade.draw_texture_rect(_vignette, Rect2(Vector2(-s.x * 0.12, -s.y * 0.18), s * Vector2(1.24, 1.36)), false)
		# the footer band, like the Character tab's tab bar
		var y := (s.y - STAGE.y) * 0.5 + 932.0
		_shade.draw_rect(Rect2(0, y, s.x, s.y - y), Color(0.02, 0.018, 0.016, 0.9))
		_shade.draw_rect(Rect2(0, y, s.x, 2), Color(0, 0, 0, 0.8))
		UiStyle.rule(_shade, Vector2(60, y + 3), Vector2(s.x - 60, y + 3), UiStyle.GOLD, 1.5))
	_shade.resized.connect(_shade.queue_redraw)
	add_child(_shade)

	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -STAGE.x * 0.5
	_stage.offset_top = -STAGE.y * 0.5
	_stage.offset_right = STAGE.x * 0.5
	_stage.offset_bottom = STAGE.y * 0.5
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_turn_hint)
	add_child(_stage)
	_home = Control.new()
	_home.size = STAGE
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.draw.connect(_draw_stage)
	_stage.add_child(_home)

	# Clicks on a frame stay on the frame (elsewhere they turn the hero).
	for r in [ROSTER, RIGHT]:
		var block := Control.new()
		block.position = r.position
		block.size = r.size
		block.mouse_filter = Control.MOUSE_FILTER_STOP
		_home.add_child(block)

	# Left: the roster.
	var scroll := ScrollContainer.new()
	_roster_scroll = scroll
	scroll.position = ROSTER.position + Vector2(32, 96)
	scroll.size = Vector2(ROSTER.size.x - 64, ROSTER.size.y - 268)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_home.add_child(scroll)
	_roster_box = VBoxContainer.new()
	_roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_roster_box)

	# The customization screen, in place of all this.
	_creator = Creator.new()
	_creator.ability_tile = _ability_tile
	_creator.visible = false
	_creator.changed.connect(_take_look)
	_creator.view_wanted.connect(func(kind: StringName) -> void:
		if _customizing:
			_hero.look(kind)
			_show_hero())
	_creator.gear_wanted.connect(func(on: bool) -> void:
		_hero.show_gear(on)
		_show_hero())
	_stage.add_child(_creator)
	_creator.name_edit.text_changed.connect(func(t: String) -> void:
		_name_edit.text = t
		_creator.say(_name_problem() if _typed_name() != "" else ""))
	_creator.name_edit.text_submitted.connect(func(_t: String) -> void: _finish_customizing())
	_hero.zoomed.connect(func(by: int) -> void:
		if _customizing:
			_creator.zoom(by))

	# Right: the character (drawn above), class text, abilities; or the creator.
	_info = VBoxContainer.new()
	_info.position = RIGHT.position + Vector2(36, 32)
	_info.size = Vector2(RIGHT.size.x - 72, WORLD_Y - 50)
	_info.add_theme_constant_override("separation", 10)
	_home.add_child(_info)
	_top_gap = Control.new()
	_top_gap.custom_minimum_size = Vector2(0, 150)
	_info.add_child(_top_gap)
	_build_creator()
	_info.add_child(_create_box)
	_desc = _label("", 19, UiStyle.IVORY_DIM)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(_desc)
	_passive = _label("", 17, UiStyle.GOLD)
	_passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(_passive)
	_ability_row = HBoxContainer.new()
	_ability_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ability_row.add_theme_constant_override("separation", 14)
	_info.add_child(_ability_row)

	# Right, lower part: the world.
	var world := VBoxContainer.new()
	world.position = RIGHT.position + Vector2(36, WORLD_Y + 60)
	world.size = Vector2(RIGHT.size.x - 72, RIGHT.size.y - WORLD_Y - 80)
	world.add_theme_constant_override("separation", 8)
	_home.add_child(world)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	world.add_child(tabs)
	_host_tab = _toggle("Host World", func() -> void:
		_host_mode = true
		_refresh())
	_join_tab = _toggle("Join World", func() -> void:
		_host_mode = false
		_refresh())
	for t in [_host_tab, _join_tab]:
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.custom_minimum_size.y = 44
		tabs.add_child(t)
	var host_row := HBoxContainer.new()
	host_row.add_child(_label("World", 18, UiStyle.IVORY_DIM))
	_world_edit = LineEdit.new()
	_world_edit.text = Net.world_name
	_world_edit.max_length = 24
	_world_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_edit.placeholder_text = "name of the world you host"
	_world_edit.tooltip_text = "Each world keeps its own time, opened shortcuts and death piles.\nType a new name to start a fresh world."
	_world_edit.text_submitted.connect(func(_t: String) -> void: _enter_world())
	host_row.add_child(_world_edit)
	world.add_child(host_row)
	var join_row := HBoxContainer.new()
	join_row.add_child(_label("Address", 18, UiStyle.IVORY_DIM))
	_address_edit = LineEdit.new()
	_address_edit.text = Net.join_address
	_address_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address_edit.placeholder_text = "e.g. 192.168.1.20"
	_address_edit.text_submitted.connect(func(_t: String) -> void: _enter_world())
	join_row.add_child(_address_edit)
	world.add_child(join_row)
	_world_hint = _label("", 15, UiStyle.MUTED)
	_world_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world.add_child(_world_hint)
	_status = _label("", 17, UiStyle.IVORY_DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world.add_child(_status)

	# Footer: Back and Settings on the left, Enter World in the middle.
	_back = _flat_button(Vector2(150, 48))
	_back.position = Vector2(60, 972)
	_back.draw.connect(func() -> void: _draw_prompt(_back, _key("back"), "Back" if _customizing or (_sel < 0 and _last_sel >= 0) else "Quit"))
	_back.pressed.connect(_go_back)
	_stage.add_child(_back)
	_settings = SettingsPanel.new()
	_settings_button = _flat_button(Vector2(170, 48))
	_settings_button.position = Vector2(230, 972)
	_settings_button.draw.connect(func() -> void: _draw_prompt(_settings_button, "⚙", "Settings"))
	_settings_button.pressed.connect(func() -> void: _settings.open())
	_stage.add_child(_settings_button)
	_enter = _flat_button(ENTER.size)
	_enter.position = ENTER.position
	_enter.draw.connect(_draw_enter)
	_enter.pressed.connect(_on_enter)
	_stage.add_child(_enter)
	# A way into maps still being built. Only in the editor and debug runs, never in a release.
	if OS.is_debug_build() and ResourceLoader.exists(TEST_MAP):
		_test_button = _flat_button(Vector2(372, 48))
		_test_button.position = Vector2(RIGHT.end.x - 372, 972)
		_test_button.tooltip_text = "Walk the map being built. Nothing is saved."
		_test_button.draw.connect(func() -> void: _draw_prompt(_test_button, "✦", "Test: Bare Landscape"))
		_test_button.pressed.connect(_enter_test_map)
		_stage.add_child(_test_button)
	if OS.is_debug_build() and ResourceLoader.exists(DRESSED_MAP):
		# The full world: terrain, buildings, abbey, weather. Sits above the footer so it stands out.
		_dressed_button = _flat_button(Vector2(500, 52))
		_dressed_button.position = Vector2(RIGHT.position.x, RIGHT.end.y + 4)
		_dressed_button.tooltip_text = "Walk the Witch-Hunter world with its buildings and weather (F8 rain, F10 time of day, M map). Nothing is saved."
		_dressed_button.draw.connect(func() -> void: _draw_prompt(_dressed_button, "✦", "Test: Enter Witch-Hunter World"))
		_dressed_button.pressed.connect(_enter_test_map.bind(DRESSED_MAP))
		_stage.add_child(_dressed_button)
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.offset_left = -380
	_settings.offset_right = 380
	_settings.offset_top = -330
	_settings.offset_bottom = 330
	add_child(_settings)  # on top of everything


func _build_creator() -> void:
	_create_box = VBoxContainer.new()
	_create_box.add_theme_constant_override("separation", 8)
	var head := _label("A New Adventurer", 34, UiStyle.IVORY)
	head.add_theme_font_override("font", UiStyle.serif_bold())
	_create_box.add_child(head)
	_name_edit = LineEdit.new()
	_name_edit.max_length = 20
	_name_edit.placeholder_text = "Name"
	_name_edit.custom_minimum_size.y = 42
	_name_edit.text_changed.connect(func(_t: String) -> void: _refresh())
	_name_edit.text_submitted.connect(func(_t: String) -> void: _enter_world())
	_create_box.add_child(_name_edit)
	_name_note = _label("", 16, UiStyle.BAD)
	_name_note.visible = false
	_create_box.add_child(_name_note)
	var class_row := HBoxContainer.new()
	class_row.add_theme_constant_override("separation", 8)
	_create_box.add_child(class_row)
	for c in Classes.ALL:
		var b := _toggle("%s\n%s" % [c.display_name, c.role], func() -> void:
			_class_id = c.id
			_show_hero()
			_refresh())
		b.set_meta("id", c.id)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 62
		class_row.add_child(b)
		_class_buttons.append(b)
	var look_row := HBoxContainer.new()
	look_row.add_theme_constant_override("separation", 8)
	_create_box.add_child(look_row)
	for i in Classes.BODY_NAMES.size():
		var b := _toggle(Classes.BODY_NAMES[i], func() -> void:
			_body = i
			_show_hero()
			_refresh())
		b.custom_minimum_size = Vector2(96, 38)
		look_row.add_child(b)
		_body_buttons.append(b)
	_custom_button = Button.new()
	_custom_button.text = "Customize"
	_custom_button.custom_minimum_size = Vector2(150, 38)
	_custom_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_custom_button.tooltip_text = "Choose the face, hair, marks and clothes"
	_custom_button.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		_customize(true))
	look_row.add_child(_custom_button)


## A button that draws itself (its draw signal), with the focus frame left to us.
func _flat_button(min_size: Vector2) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = min_size
	b.size = min_size
	b.focus_mode = Control.FOCUS_ALL
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(s, empty)
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	return b


func _toggle(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		action.call())
	return b


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


# --- Drawing ------------------------------------------------------------------------------

func _draw_stage() -> void:
	var s := _home
	# Title with a small crown.
	var cx := ROSTER.get_center().x
	_crown(s, Vector2(cx, 44))
	UiStyle.text(s, Vector2(ROSTER.position.x, 140), "KINGDOM", 80, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, ROSTER.size.x, UiStyle.serif_bold())
	UiStyle.rule(s, Vector2(cx - 150, 164), Vector2(cx + 150, 164))
	UiStyle.diamond(s, Vector2(cx, 164), 6)

	# Left frame.
	UiStyle.frame(s, ROSTER, false)
	UiStyle.text(s, Vector2(ROSTER.position.x, ROSTER.position.y + 62), "Characters", 36, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, ROSTER.size.x, UiStyle.serif_bold())
	UiStyle.rule(s, Vector2(ROSTER.position.x + 40, ROSTER.position.y + 82), Vector2(ROSTER.end.x - 40, ROSTER.position.y + 82))
	var hint := "%s / %s  change character" % [_key("prev"), _key("next")]
	UiStyle.text(s, Vector2(ROSTER.position.x, ROSTER.end.y - 14), hint, 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, ROSTER.size.x)

	# Right frame: the character, then the world.
	UiStyle.frame(s, RIGHT, false)
	if _sel >= 0:
		_draw_character_head(s, _saves[_sel])
	var wy := RIGHT.position.y + WORLD_Y
	UiStyle.rule(s, Vector2(RIGHT.position.x + 24, wy), Vector2(RIGHT.end.x - 24, wy))
	UiStyle.text(s, Vector2(RIGHT.position.x, wy + 44), "World", 32, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x, UiStyle.serif_bold())


func _draw_turn_hint() -> void:
	var s := _stage
	# Under the hero: how to turn it.
	var tx := STAGE.x * 0.5
	var turn_text := "Rotate"
	var tw := UiStyle.text_width(turn_text, 21)
	var bl := _key("turn_l")
	var br := _key("turn_r")
	UiStyle.text(s, Vector2(tx - tw * 0.5, 914), turn_text, 21, UiStyle.IVORY_DIM)
	UiStyle.badge(s, Vector2(tx - tw * 0.5 - 60, 893), bl, 15)
	UiStyle.badge(s, Vector2(tx + tw * 0.5 + 18, 893), br, 15)
	UiStyle.diamond(s, Vector2(tx - tw * 0.5 - 76, 906), 4, UiStyle.GOLD)
	UiStyle.diamond(s, Vector2(tx + tw * 0.5 + 76, 906), 4, UiStyle.GOLD)


func _draw_character_head(s: CanvasItem, c: Dictionary) -> void:
	var cls := Classes.by_id(StringName(c.get("class", "")))
	var x0 := RIGHT.position.x + 36
	var y0 := RIGHT.position.y + 32
	_crest(s, Vector2(x0 + 34, y0 + 46), cls.resource_color, 28)
	UiStyle.text(s, Vector2(x0 + 84, y0 + 50), str(c.get("name", "?")), 44, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.serif_bold())
	var level := int(c.get("level", 1))
	var line := "Level %d %s" % [level, cls.display_name]
	if str(c.get("subclass", "")) != "":
		var sub := Subclasses.by_id(StringName(c.get("subclass", "")))
		if sub:
			line += "  ·  " + sub.display_name
	UiStyle.text(s, Vector2(x0 + 84, y0 + 82), line, 22, UiStyle.GOLD)
	var bar := Rect2(x0 + 8, y0 + 108, RIGHT.size.x - 88, 12)
	var xp := int(c.get("xp", 0))
	if level >= PROGRESSION.max_level:
		UiStyle.xp_bar(s, bar, 1.0)
		UiStyle.text(s, Vector2(x0, y0 + 142), "Highest level", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x - 72)
	else:
		var need := PROGRESSION.xp_to_next(level)
		UiStyle.xp_bar(s, bar, float(xp) / maxf(need, 1.0))
		UiStyle.text(s, Vector2(x0, y0 + 142), "Experience  %d / %d" % [xp, need], 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x - 72)


func _draw_card(b: Button, index: int) -> void:
	var r := Rect2(Vector2.ZERO, b.size)
	var on := index == _sel
	var lit := b.has_focus() or b.is_hovered()
	if on:
		var gs := Vector2(r.size.x * 1.3, r.size.y * 2.2)
		b.draw_texture_rect(_glow, Rect2(r.get_center() - gs * 0.5, gs), false, Color(1, 0.85, 0.5, 0.45))
	b.draw_rect(r, Color(0.16, 0.13, 0.1, 0.97) if on else UiStyle.PANEL_LIGHT)
	b.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)), Color(1, 0.85, 0.6, 0.04))
	if on:
		b.draw_rect(r.grow(-1), UiStyle.GOLD_BRIGHT, false, 2.5)
		b.draw_rect(r.grow(-6), Color(UiStyle.GOLD, 0.5), false, 1.0)
	else:
		b.draw_rect(r.grow(-1), UiStyle.GOLD if lit else UiStyle.GOLD_DARK, false, 1.5)
	if index < 0:
		# Create New Character
		var c := Vector2(54, r.size.y * 0.5)
		var col := UiStyle.GOLD_BRIGHT if on or lit else UiStyle.GOLD
		b.draw_rect(Rect2(c - Vector2(16, 3), Vector2(32, 6)), col)
		b.draw_rect(Rect2(c - Vector2(3, 16), Vector2(6, 32)), col)
		UiStyle.diamond(b, c, 6, Color(0.1, 0.08, 0.06))
		UiStyle.text(b, Vector2(100, r.size.y * 0.5 + 10), "Create New Character", 27, UiStyle.IVORY if on or lit else UiStyle.IVORY_DIM)
		return
	var c2: Dictionary = _saves[index]
	var cls := Classes.by_id(StringName(c2.get("class", "")))
	# Portrait well (a rendered likeness comes in the polish step).
	var p := Rect2(10, 10, 80, 80)
	UiStyle.well(b, p)
	b.draw_rect(p, UiStyle.GOLD_DARK if not on else UiStyle.GOLD, false, 1.5)
	var who := str(c2.get("name", "?"))
	UiStyle.text(b, Vector2(p.position.x, p.get_center().y + 16), who.left(1).to_upper(), 46,
			cls.resource_color.lerp(UiStyle.IVORY, 0.35), HORIZONTAL_ALIGNMENT_CENTER, p.size.x, UiStyle.serif_bold())
	UiStyle.text(b, Vector2(106, 46), who, 30, UiStyle.IVORY if on or lit else UiStyle.IVORY_DIM, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 170, UiStyle.serif_bold())
	UiStyle.text(b, Vector2(106, 78), "Level %d %s" % [int(c2.get("level", 1)), cls.display_name], 21, UiStyle.IVORY_DIM)
	_crest(b, Vector2(r.size.x - 38, r.size.y * 0.5), cls.resource_color, 16 if not on else 18)


## A badge and a word, for the footer buttons.
func _draw_prompt(b: Button, key: String, word: String) -> void:
	var lit := b.has_focus() or b.is_hovered()
	var round := _pad != "" and key.length() <= 1
	var bw := UiStyle.badge(b, Vector2(0, 11), key, 15, round)
	UiStyle.text(b, Vector2(bw + 10, 33), word, 23, UiStyle.GOLD_BRIGHT if lit else UiStyle.IVORY)


func _draw_enter() -> void:
	var b := _enter
	var r := Rect2(Vector2.ZERO, b.size)
	var ready := not _busy
	var lit := b.has_focus() or b.is_hovered()
	var pulse := 0.5 + 0.5 * sin(_time * 2.2)
	if ready:
		var gs := Vector2(r.size.x * 1.5, r.size.y * 3.0)
		b.draw_texture_rect(_glow, Rect2(r.get_center() - gs * 0.5, gs), false, Color(1, 0.85, 0.5, 0.25 + 0.25 * pulse + (0.2 if lit else 0.0)))
	UiStyle.frame(b, r, true, Color(0.13, 0.105, 0.075, 0.98) if lit else Color(0.09, 0.075, 0.06, 0.97))
	var word := "Entering..." if _busy else ("Continue" if _customizing else "Enter World")
	var key := _key("accept")
	var fs := 40
	var ww := UiStyle.text_width(word, fs, UiStyle.serif_bold())
	var round := _pad != "" and key.length() <= 1
	var bw := 36.0 if round else UiStyle.text_width(key, 15, UiStyle.serif_bold()) + 14.0
	var x := (r.size.x - ww - bw - 14) * 0.5
	UiStyle.badge(b, Vector2(x, r.size.y * 0.5 - 13), key, 15, round)
	var col := UiStyle.GOLD_BRIGHT if ready else UiStyle.MUTED
	UiStyle.text(b, Vector2(x + bw + 14, r.size.y * 0.5 + 14), word, fs, col, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.serif_bold())


## A class crest: a gold-rimmed diamond in the class color.
func _crest(ci: CanvasItem, c: Vector2, col: Color, r: float) -> void:
	UiStyle.diamond(ci, c, r + 3, Color(0, 0, 0, 0.7))
	UiStyle.diamond(ci, c, r + 1, UiStyle.GOLD)
	UiStyle.diamond(ci, c, r - 2, col.darkened(0.35))
	UiStyle.diamond(ci, c, r * 0.45, col.lerp(UiStyle.IVORY, 0.4))


func _crown(ci: CanvasItem, c: Vector2) -> void:
	var g := UiStyle.GOLD
	var pts := PackedVector2Array([c + Vector2(-30, 14), c + Vector2(-34, -12), c + Vector2(-16, 0), c + Vector2(0, -20),
			c + Vector2(16, 0), c + Vector2(34, -12), c + Vector2(30, 14)])
	ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
	var inner := PackedVector2Array()
	for q in pts:
		inner.append(q + Vector2(0, -2))
	ci.draw_colored_polygon(inner, g)
	ci.draw_rect(Rect2(c + Vector2(-30, 12), Vector2(60, 6)), UiStyle.GOLD_DARK)
	for x in [-34.0, 0.0, 34.0]:
		ci.draw_circle(c + Vector2(x, -14 if x != 0.0 else -22), 3.5, UiStyle.GOLD_BRIGHT)
	UiStyle.diamond(ci, c + Vector2(0, 4), 4, Color(0.6, 0.15, 0.12))
