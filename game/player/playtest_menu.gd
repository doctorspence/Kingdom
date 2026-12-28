extends CanvasLayer
## Offline, debug builds only. Preserve the pawn's tuning identity so the
## camera, targeting and controller always see the same live values.
const PATH := "user://kingdom_playtest.cfg"
const NAMES := ["Original Kingdom (approx.)", "Balanced", "Heavy and deliberate", "Fast and responsive"]
const SYSTEMS := ["responsive_motion", "deliberate_combat", "dynamic_camera", "layered_motion", "contact_feedback"]
const GROUPS := {
	"Movement": {
		"walk_speed": [1, 4, 0.1],
		"run_speed": [4, 9, 0.1],
		"sprint_speed": [7, 12, 0.1],
		"acceleration": [12, 60, 1],
		"deceleration": [16, 68, 1],
		"turn_sharpness": [5, 24, 1],
		"sprint_turn_speed": [360, 1200, 10],
		"stick_deadzone": [0.05, 0.35, 0.01],
		"stick_curve": [0.6, 2, 0.05],
		"lock_on_speed": [3, 7, 0.1],
		"stance_side_speed": [1, 4, 0.1],
		"stance_back_mult": [0.4, 1, 0.05],
	},
	"Physics": {
		"gravity": [16, 38, 1],
		"jump_height": [0.6, 1.8, 0.05],
		"air_control": [0.05, 0.6, 0.01],
		"coyote_time": [0, 0.2, 0.01],
		"jump_buffer": [0.06, 0.3, 0.01],
		"floor_snap": [0.1, 0.55, 0.01],
		"step_height": [0, 0.35, 0.01],
		"slope_limit": [30, 52, 1],
		"impact_push": [0, 4, 0.1],
	},
	"Combat": {
		"attack_speed": [0.7, 1.6, 0.05],
		"strike_damage": [0.5, 2, 0.05],
		"strike_poise": [0.5, 2, 0.05],
		"lunge_scale": [0, 1.5, 0.05],
		"attack_turn": [180, 1080, 10],
		"reach_assist": [0, 1.4, 0.05],
		"combo_keep_time": [0.15, 0.8, 0.01],
		"chain_delay": [0, 0.2, 0.01],
		"input_buffer_time": [0.1, 0.35, 0.01],
		"poise": [10, 70, 1],
		"stagger_time": [0.15, 0.8, 0.01],
	},
	"Stamina": {
		"attack_cost": [0.5, 1.6, 0.05],
		"stamina_regen": [15, 60, 1],
		"stamina_regen_delay": [0.2, 1, 0.05],
		"sprint_stamina_per_second": [4, 20, 0.5],
		"block_hit_stamina": [0.04, 0.25, 0.005],
		"jump_stamina": [4, 25, 1],
		"exhaustion_recover": [0.1, 0.45, 0.01],
	},
	"Dodge": {
		"roll_speed_scale": [0.65, 1.4, 0.05],
		"roll_range_scale": [0.6, 1.4, 0.05],
		"iframe_scale": [0.5, 1.4, 0.05],
		"roll_stamina": [12, 35, 1],
		"roll_regen_delay": [0.35, 1.5, 0.05],
		"dodge_hold_time": [0.1, 0.3, 0.005],
	},
	"Parry": {
		"parry_scale": [0.5, 1.5, 0.05],
		"perfect_parry": [0.02, 0.12, 0.005],
		"counter_window": [0.2, 1.2, 0.01],
		"counter_power": [1, 2, 0.05],
		"block_pushback": [0, 6, 0.1],
	},
	"Camera": {
		"follow_response": [8, 32, 1],
		"lock_response": [4, 18, 0.5],
		"sprint_fov": [0, 7, 0.5],
		"duel_zoom": [0, 1, 0.05],
	},
	"Animation": {
		"blend_scale": [0.4, 1.6, 0.05],
		"weight_shift": [0, 1.5, 0.05],
	},
	"Feedback": {
		"hitstop_scale": [0, 1.5, 0.05],
		"shake_scale": [0, 1.5, 0.05],
		"trail_strength": [0, 0.6, 0.01],
		"rumble": [0, 1, 0.05],
	},
}
const STYLES := [
	{},
	{},
	{"acceleration": 22.0, "deceleration": 31.0, "attack_speed": 1.0, "roll_speed_scale": 0.85,
	"stamina_regen": 28.0, "attack_cost": 1.15, "weight_shift": 1.1, "hitstop_scale": 1.05},
	{"acceleration": 46.0, "deceleration": 56.0, "turn_sharpness": 18.0, "attack_speed": 1.35,
	"roll_speed_scale": 1.15, "stamina_regen": 41.0, "blend_scale": 0.65, "dodge_hold_time": 0.13},
]
var pawn: Player
var profile := 1
var _file := ConfigFile.new()
var _status := Label.new()
var _box := VBoxContainer.new()
var _tabs := OptionButton.new()
var _pick := OptionButton.new()
var _previous_mouse: Input.MouseMode


func _ready() -> void:
	pawn = get_parent() as Player
	layer = 110
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_file.load(PATH)
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_right = -32
	panel.offset_left = -640
	panel.offset_top = -422
	panel.offset_bottom = 422
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 26)
	panel.add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	margin.add_child(list)
	var header := Label.new()
	header.text = "KINGDOM    /    PLAYTEST                     F12   Close"
	header.add_theme_font_size_override("font_size", 21)
	header.modulate = Color("e9c58a")
	list.add_child(header)
	for title in NAMES:
		_pick.add_item(title)
	_pick.select(profile)
	_pick.item_selected.connect(select_profile)
	list.add_child(_pick)
	for group in GROUPS:
		_tabs.add_item(group)
	_tabs.item_selected.connect(_rows)
	list.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_box)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(scroll)
	var actions := HBoxContainer.new()
	list.add_child(actions)
	for title in ["Save slot", "Reset slot", "Resume"]:
		var button := Button.new()
		button.text = title
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_action.bind(title))
		actions.add_child(button)
	var gear := HBoxContainer.new()
	list.add_child(gear)
	for id: StringName in [&"subclass_knight", &"subclass_warrior", &"subclass_ranger", &"subclass_rogue"]:
		var give := Button.new()
		give.text = Subclasses.by_id(id).display_name + " gear"
		give.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		give.pressed.connect(_give.bind(id))
		gear.add_child(give)
	list.add_child(_status)
	if _file.has_section(NAMES[1]):
		select_profile(1)
	else:
		_rows(0)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F12 or (visible and event.keycode == KEY_ESCAPE):
		if not visible and (Net.in_menu or Net.typing or get_tree().paused):
			return
		get_viewport().set_input_as_handled()
		toggle()


func toggle() -> void:
	visible = not visible
	if visible:
		_previous_mouse = Input.mouse_mode
		pawn._buffered = &""
		pawn._jump_left = 0.0
		pawn._dodge_held = -1.0
	get_tree().paused = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else _previous_mouse


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
		Input.mouse_mode = _previous_mouse


func select_profile(index: int) -> void:
	profile = index
	_pick.select(index)
	var base := PlayerTuning.new() if index == 0 else preload("res://data/balance/player_tuning.tres")
	for flag in SYSTEMS:
		pawn.tuning.set(flag, index != 0)
	for fields: Dictionary in GROUPS.values():
		for key in fields:
			var value: float = STYLES[index].get(key, base.get(key))
			var saved: Variant = _file.get_value(NAMES[index], key, value)
			if (saved is float or saved is int) and is_finite(saved):
				value = clampf(saved, fields[key][0], fields[key][1])
			pawn.tuning.set(key, value)
	_status.text = "Changes apply on resume. Save to keep this slot."
	_rows(_tabs.selected)


func _action(title: String) -> void:
	if title == "Resume":
		toggle()
		return
	var slot: String = NAMES[profile]
	if title == "Save slot":
		for fields: Dictionary in GROUPS.values():
			for key in fields:
				_file.set_value(slot, key, pawn.tuning.get(key))
	else:
		if _file.has_section(slot):
			_file.erase_section(slot)
		select_profile(profile)
	var result := _file.save(PATH)
	_status.text = ("Saved" if title == "Save slot" else "Defaults restored") if result == OK else error_string(result)


## Put everything made for a path in the backpack, to try it out.
func _give(path: StringName) -> void:
	var got := PackedStringArray()
	for item: ItemData in ItemDB.all_items():
		if item.made_for == path and pawn.inventory.add_item(ItemInstance.make(item, item.required_level, ItemInstance.Rarity.COMMON)):
			got.append(item.display_name)
	_status.text = "In your backpack: " + ", ".join(got) if not got.is_empty() else "No room in your backpack."


func _rows(group: int) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var fields: Dictionary = GROUPS[GROUPS.keys()[group]]
	for key: String in fields:
		var row := HBoxContainer.new()
		_box.add_child(row)
		row.custom_minimum_size.y = 46
		var label := Label.new()
		label.text = key.capitalize()
		label.custom_minimum_size.x = 235
		row.add_child(label)
		var bar := HSlider.new()
		var limits: Array = fields[key]
		bar.min_value = limits[0]
		bar.max_value = limits[1]
		bar.step = limits[2]
		bar.value = pawn.tuning.get(key)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		var number := Label.new()
		number.text = str(bar.value)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.custom_minimum_size.x = 78
		row.add_child(number)
		bar.value_changed.connect(func(value: float) -> void:
			number.text = str(value)
			pawn.tuning.set(key, value)
			_status.text = "Adjusted    /    " + key.capitalize())
