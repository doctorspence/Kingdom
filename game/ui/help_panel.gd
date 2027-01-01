class_name HelpPanel
extends PanelContainer
## The controls (F1), in two columns on a dark panel in the middle of the screen. The keys shown are the ones you have
## set (Menu > Settings > Controls), not the defaults. It shrinks to fit when the screen is small.

const EDGE := 24.0  # kept free at every side of the screen

var _box: VBoxContainer


func _ready() -> void:
	theme = UiStyle.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	add_child(_box)
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)


func toggle() -> void:
	visible = not visible
	if visible:
		_fill()
		reset_size()
		_fit()


func _fit() -> void:
	var room := get_viewport_rect().size
	var k := minf(1.0, minf((room.x - EDGE * 2.0) / maxf(size.x, 1.0), (room.y - EDGE * 2.0) / maxf(size.y, 1.0)))
	scale = Vector2(k, k)
	position = ((room - size * k) * 0.5).floor()


func _fill() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var k := func(action: StringName) -> String: return Prefs.binding_text(action)
	var title := Label.new()
	title.text = "Controls"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	_box.add_child(row)
	_column(row, [
		["MOVING", "", ""],
		["Move", "%s %s %s %s" % [k.call(&"move_forward"), k.call(&"move_left"), k.call(&"move_back"), k.call(&"move_right")], "Left stick"],
		["Walk (hold)", k.call(&"walk"), "Tilt gently"],
		["Sprint (hold), roll (tap)", k.call(&"dodge_sprint"), "B"],
		["Jump", k.call(&"jump"), "A"],
		["Crouch", k.call(&"crouch"), "Click left stick"],
		["Look", "Mouse", "Right stick"],
		["OTHER", "", ""],
		["Interact, rest, revive (hold)", k.call(&"interact"), "Y"],
		["Drink flask", k.call(&"flask"), "X"],
		["Inventory", k.call(&"inventory"), "View"],
		["Talents", k.call(&"talents"), "D-pad left"],
		["Map", k.call(&"map"), ""],
		["Chat", k.call(&"chat"), ""],
		["Menu", k.call(&"menu"), "Menu"],
	])
	var fight := [
		["FIGHTING", "", ""],
		["Light attack", k.call(&"light_attack"), "RB"],
		["Heavy attack (hold: charge)", k.call(&"heavy_attack"), "RT"],
		["Block (hold)", k.call(&"block"), "LB"],
		["Parry", "Block just as a hit lands", ""],
		["Riposte", "Light attack after a parry", ""],
		["Lock on", k.call(&"lock_on"), "Click right stick"],
		["Switch target", "Mouse wheel", "Flick right stick"],
		["Abilities", "%s to %s" % [k.call(&"ability_1"), k.call(&"ability_6")], "LT + a button"],
		["Sheathe or draw your weapon", k.call(&"sheathe"), "D-pad down"],
		["Swap weapon set", k.call(&"swap_weapons"), "D-pad right"],
		["SHOW OR HIDE", "", ""],
		["Enemy health bars", k.call(&"toggle_health_bars"), ""],
		["Damage numbers", k.call(&"toggle_damage_numbers"), ""],
	]
	if OS.is_debug_build():
		fight.append_array([
			["TEST KEYS", "", ""],
			["Debug info, equip load, reset", "F2, F3, F4", ""],
			["Skip 3 hours, rain, camp raid", "F5, F6, F7", ""],
			["Send the Watcher after you", "F8", ""],
			["Gain a level, back to level 1", "Page Up, Page Down", ""],
		])
	_column(row, fight)
	var foot := Label.new()
	foot.text = "F1 closes this.  Change the keys in Menu, Settings, Controls."
	foot.add_theme_font_size_override("font_size", 17)
	foot.add_theme_color_override("font_color", UiStyle.IVORY_DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(foot)


func _column(row: HBoxContainer, entries: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 4)
	row.add_child(grid)
	for e: Array in entries:
		var heading: bool = e[1] == "" and e[2] == ""
		for i in 3:
			var l := Label.new()
			l.text = e[i]
			l.add_theme_font_size_override("font_size", 20 if heading else 19)
			l.add_theme_color_override("font_color", UiStyle.GOLD if heading else [UiStyle.IVORY, UiStyle.GOLD_BRIGHT, UiStyle.IVORY_DIM][i])
			grid.add_child(l)
