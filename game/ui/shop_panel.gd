class_name ShopPanel
extends Control
## Trading with a merchant, full screen: the goods lie on a grid of cells on the left,
## the merchant's alcove is on the right. Buy, Sell and Buy back (coins merchants only).
## Mouse: point at an item to read about it, right-click or double-click to trade it.
## Keyboard / gamepad: arrows move, Enter / A trades, the filter keys / triggers change tab.
##
## The frame, cells and alcove are one picture (assets/ui/shop/backdrop.png). The numbers
## below must match tools/shop_art/build_shop_art.py, which draws it.

signal close_requested

const STAGE := Vector2(1920, 1080)
const GRID_POS := Vector2(68, 296)
const COLUMNS := 9
const ROWS := 7
const CELL := 96.0
const TAB_CENTERS := [290.0, 430.0, 570.0, 710.0]
const FOOT := Rect2(68, 990, 864, 72)
const ALCOVE_X := 1465.0

const MODES := ["buy", "sell", "buyback"]
const MODE_NAMES := {"buy": "Buy", "sell": "Sell", "buyback": "Buy back"}
const TABS := [["Everything", &"item_censors_papers"], ["Weapons", &"blade"],
		["Armor", &"item_platebody"], ["Goods", &"item_health_potion"]]

const INK := Color(0.80, 0.77, 0.68)
const INK_DIM := Color(0.60, 0.57, 0.49)
const HOVER_GLOW := Color(0.15, 1.0, 0.2)
const TAB_GLOW := Color(0.1, 0.75, 0.6)
const CARD_MIN := 440.0
const CARD_MAX := 620.0
const MESSAGE_TIME := 2.5

## Draws a painting as a flat, glowing silhouette in the given colour.
const GLOW_SHADER := "shader_type canvas_item;
render_mode blend_add;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() { COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a); }"

var player: Player
var vendor: Vendor

var _stage: Control
var _glow: Control  # under the items: the light round the one you point at
var _tab_glow: Control
var _tab_icons: Control
var _item_icons: Control
var _grid: Control
var _overlay: Control
var _mode_buttons: Array[Button] = []
var _action: Button
var _sell_junk: Button
var _leave: Button
var _mode := "buy"
var _tab := 0
var _lay := ItemGrid.new(COLUMNS, 400)  # where each item lies; rows below ROWS scroll into view
var _always: Array[ItemInstance] = []
var _row := 0  # first row in view
var _cursor := Vector2i.ZERO
var _selected_uid := ""
var _hover_uid := ""
var _keys := false  # the keyboard or a gamepad was used last: the cursor counts, not the mouse
var _pad := ""  # "", "xbox" or "ps"
var _msg := ""
var _msg_time := 0.0


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.theme()
	_stage = Control.new()
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -STAGE.x * 0.5
	_stage.offset_top = -STAGE.y * 0.5
	_stage.offset_right = STAGE.x * 0.5
	_stage.offset_bottom = STAGE.y * 0.5
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage.gui_input.connect(_on_stage_input)
	_stage.draw.connect(_draw_stage)
	add_child(_stage)

	var shader := Shader.new()
	shader.code = GLOW_SHADER
	var glow_material := ShaderMaterial.new()
	glow_material.shader = shader
	_tab_glow = _layer(_draw_tab_glow)
	_tab_glow.material = glow_material
	_tab_icons = _layer(_draw_tabs)

	_grid = Control.new()
	_grid.position = GRID_POS
	_grid.size = Vector2(COLUMNS, ROWS) * CELL
	_grid.clip_contents = true
	_grid.focus_mode = Control.FOCUS_ALL
	_grid.draw.connect(_draw_cells)
	_grid.gui_input.connect(_on_grid_input)
	_grid.focus_entered.connect(_redraw)
	_grid.focus_exited.connect(_redraw)
	_grid.mouse_exited.connect(func() -> void:
		_hover_uid = ""
		_redraw())
	_stage.add_child(_grid)
	_glow = _layer(_draw_item_glow, _grid)
	_glow.material = glow_material
	_item_icons = _layer(_draw_items, _grid)

	var x := FOOT.position.x + 10
	for m: String in MODES:
		var b := _button(MODE_NAMES[m], Rect2(x, FOOT.position.y + 12, 122, 48))
		b.toggle_mode = true
		b.pressed.connect(_set_mode.bind(m))
		_mode_buttons.append(b)
		x += 128
	_action = _button("", Rect2(FOOT.position.x + 404, FOOT.position.y + 12, 226, 48))
	_action.pressed.connect(_trade)
	_sell_junk = _button("", Rect2(FOOT.position.x + 636, FOOT.position.y + 12, 218, 48))
	_sell_junk.pressed.connect(_on_sell_junk)
	_leave = _button("Leave", Rect2(1780, 24, 116, 44))
	_leave.pressed.connect(func() -> void: close_requested.emit())
	_overlay = _layer(_draw_overlay)


func _layer(draw_with: Callable, parent: Control = null) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(draw_with)
	(parent if parent else _stage).add_child(c)
	return c


func _button(text: String, r: Rect2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.38, 0.30))
	for state: Array in [["normal", Color(0.07, 0.045, 0.022, 0.75), Color(0.40, 0.31, 0.16)], ["hover", Color(0.14, 0.095, 0.045, 0.9), Color(0.72, 0.58, 0.32)],
			["pressed", Color(0.055, 0.15, 0.115, 0.95), Color(0.62, 0.55, 0.32)], ["disabled", Color(0.05, 0.035, 0.02, 0.5), Color(0.22, 0.17, 0.09)]]:
		b.add_theme_stylebox_override(state[0], UiStyle._box(state[1], state[2], 2, 4))
	_stage.add_child(b)
	return b


# --- Opening and what is shown ------------------------------------------------------

func open(p: Player, v: Vendor) -> void:
	player = p
	vendor = v
	if not player.inventory.changed.is_connected(refresh):
		player.inventory.changed.connect(refresh)
	# (offers() makes new copies of the goods that never run out, so ask once per visit.)
	_always = vendor.offers().slice(0, vendor.data.always.size())
	_tab = 0
	_msg_time = 0.0
	_hover_uid = ""
	_mode = "buy"
	visible = true
	_repack()
	refresh()
	_grid.grab_focus()


func close() -> void:
	visible = false


func _set_mode(m: String) -> void:
	_mode = m
	_repack()
	refresh()


func _set_tab(i: int) -> void:
	_tab = wrapi(i, 0, TABS.size())
	Audio.sfx(&"ui_click")
	_repack()
	refresh()


## Everything the current mode and tab show.
func _goods() -> Array[ItemInstance]:
	var all: Array[ItemInstance] = []
	match _mode:
		"buy":
			all.append_array(_always)
			all.append_array(vendor.stock)
		"sell":
			for uid in player.inventory.backpack.items:
				all.append(player.inventory.backpack.items[uid])
		"buyback":
			all.append_array(player.inventory.buyback)
	return all.filter(func(it: ItemInstance) -> bool: return _tab == 0 or _tab_of(it.base) == _tab)


static func _tab_of(base: ItemData) -> int:
	match base.category():
		ItemData.Category.WEAPON:
			return 1
		ItemData.Category.ARMOR:
			return 2
		ItemData.Category.OFF_HAND:
			return 2 if base.shield else 1
	return 3


## Lay everything out again from the first cell.
func _repack() -> void:
	_lay.items.clear()
	_lay.positions.clear()
	_lay.rotated.clear()
	_row = 0
	_cursor = Vector2i.ZERO
	_selected_uid = ""
	_hover_uid = ""


## Take away what is gone and find a place for what is new. The rest stays where it lies.
func refresh() -> void:
	if not visible or vendor == null or not is_instance_valid(vendor):
		return
	var goods := _goods()
	var here := {}
	for it in goods:
		here[it.uid] = true
	for uid: String in _lay.items.keys():
		if not here.has(uid):
			_lay.remove(uid)
	goods.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return ItemGrid._sort_key(a) < ItemGrid._sort_key(b))
	for it in goods:
		if not _lay.items.has(it.uid):
			_lay.place(it, _free_spot(it))
	if not _lay.items.has(_selected_uid):
		_selected_uid = ""
	if not _lay.items.has(_hover_uid):
		_hover_uid = ""
	_row = clampi(_row, 0, _last_row())
	for i in MODES.size():
		_mode_buttons[i].set_pressed_no_signal(MODES[i] == _mode)
		_mode_buttons[i].disabled = i > 0 and not vendor.data.buys_items
	var junk := player.inventory.junk_items()
	_sell_junk.visible = _mode == "sell"
	_sell_junk.disabled = junk.is_empty()
	_sell_junk.text = "Sell all junk (%d)" % junk.size()
	_redraw()


func _free_spot(it: ItemInstance) -> Vector2i:
	for y in _lay.height:
		for x in COLUMNS:
			if _lay.can_place(it, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i.ZERO


## The furthest the grid can scroll.
func _last_row() -> int:
	var bottom := 0
	for uid: String in _lay.items:
		bottom = maxi(bottom, _lay.positions[uid].y + _lay.size_of(uid).y)
	return maxi(0, bottom - ROWS)


func _scroll(by: int) -> void:
	_row = clampi(_row + by, 0, _last_row())
	_redraw()


func _redraw() -> void:
	var it := _current()
	_action.disabled = it == null
	_action.text = "Pick an item" if it == null else "%s  ·  %d %s" % [MODE_NAMES[_mode], _price(it), _currency()]
	for c: Control in [_stage, _tab_glow, _tab_icons, _grid, _glow, _item_icons, _overlay]:
		c.queue_redraw()


func _process(delta: float) -> void:
	if visible and _msg_time > 0.0:
		_msg_time -= delta
		_overlay.queue_redraw()


# --- Trading ----------------------------------------------------------------------

func _price(it: ItemInstance) -> int:
	return vendor.price_of(it) if _mode == "buy" else it.sell_value()


func _currency() -> String:
	return vendor.currency_name() if _mode == "buy" else "coins"


func _souls() -> bool:
	return vendor.data.currency == VendorData.Currency.SOULS


func _wallet() -> int:
	return player.inventory.souls if _mode == "buy" and _souls() else player.inventory.coins


## The item the action button is about: the one you clicked, or under the keyboard cursor.
func _current() -> ItemInstance:
	return _lay.items.get(_selected_uid)


## The item whose card shows.
func _pointed() -> ItemInstance:
	if _keys and _grid.has_focus():
		return _current()
	return _lay.items.get(_hover_uid)


func _trade() -> void:
	var it := _current()
	if it == null:
		return
	var price := _price(it)
	var why := ""
	match _mode:
		"buy":
			why = vendor.buy(player, it)
		"sell":
			player.inventory.sell(it.uid)
		"buyback":
			why = player.inventory.buy_back(it.uid)
	if why != "":
		Audio.sfx(&"ui_click")
		_say(why)
	else:
		Audio.sfx(&"coins")
		_say({"buy": "Bought: %s", "sell": "Sold: %s  (+%d coins)", "buyback": "Bought back: %s"}[_mode]
				% ([it.display_name(), price] if _mode == "sell" else [it.display_name()]))
	refresh()
	if _keys:
		_point_cursor()


## Sell everything marked as junk in the inventory, in one go.
func _on_sell_junk() -> void:
	var total := 0
	for it in player.inventory.junk_items():
		total += player.inventory.sell(it.uid)
	if total > 0:
		Audio.sfx(&"coins")
		_say("Sold all junk  (+%d coins)" % total)
	refresh()


func _say(text: String) -> void:
	_msg = text
	_msg_time = MESSAGE_TIME
	_overlay.queue_redraw()


# --- Input ------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible or player == null:
		return
	var kind := UiStyle.pad_kind(event, _pad)
	if kind != _pad:
		_pad = kind
		_redraw()
	if (event is InputEventKey and event.pressed) or event is InputEventJoypadButton:
		if not _keys:
			_keys = true
			_point_cursor()
	elif event is InputEventMouseMotion and _keys and event.relative.length() > 3.0:
		_keys = false
		_redraw()
	if event.is_action_pressed("menu_filter_prev"):
		_set_tab(_tab - 1)
	elif event.is_action_pressed("menu_filter_next"):
		_set_tab(_tab + 1)
	elif event.is_action_pressed("menu_tab_prev"):
		_step_mode(-1)
	elif event.is_action_pressed("menu_tab_next"):
		_step_mode(1)
	elif event.is_action_pressed("ui_cancel") and event is InputEventJoypadButton:
		close_requested.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _step_mode(by: int) -> void:
	if vendor.data.buys_items:
		Audio.sfx(&"ui_click")
		_set_mode(MODES[wrapi(MODES.find(_mode) + by, 0, MODES.size())])
		_grid.grab_focus()


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in TABS.size():
			if _tab_rect(i).has_point(event.position):
				_set_tab(i)
				_stage.accept_event()


func _on_grid_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var under := _lay.item_at(_cell_at(event.position))
		var uid := under.uid if under else ""
		if uid != _hover_uid:
			_hover_uid = uid
			_redraw()
		return
	if event is InputEventMouseButton:
		if not event.pressed:
			return
		_keys = false
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_scroll(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_scroll(1)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				_cursor = _cell_at(event.position)
				var it := _lay.item_at(_cursor)
				# A quick second click on something else must not buy it.
				var again := it != null and it.uid == _selected_uid
				_selected_uid = it.uid if it else ""
				_hover_uid = _selected_uid
				_grid.grab_focus()
				if it and (event.button_index == MOUSE_BUTTON_RIGHT or (event.double_click and again)):
					_trade()
				_redraw()
		_grid.accept_event()
		return
	if event.is_action_pressed("ui_accept"):
		_trade()
		_grid.accept_event()
		return
	var move := Vector2i.ZERO
	if event.is_action_pressed("ui_left", true):
		move = Vector2i.LEFT
	elif event.is_action_pressed("ui_right", true):
		move = Vector2i.RIGHT
	elif event.is_action_pressed("ui_up", true):
		move = Vector2i.UP
	elif event.is_action_pressed("ui_down", true):
		move = Vector2i.DOWN
	if move == Vector2i.ZERO:
		return
	var next := _cursor + move
	var here := _lay.item_at(_cursor)
	if here:  # one press leaves a big item
		var p: Vector2i = _lay.positions[here.uid]
		var s := _lay.size_of(here.uid)
		if move.x > 0:
			next.x = p.x + s.x
		elif move.x < 0:
			next.x = p.x - 1
		elif move.y > 0:
			next.y = p.y + s.y
		else:
			next.y = p.y - 1
	if next.x < 0 or next.y < 0 or next.x >= COLUMNS or next.y >= _last_row() + ROWS:
		return  # let the focus move on to the buttons
	_cursor = next
	_point_cursor()
	_grid.accept_event()


## The keyboard cursor picks what lies under it, and scrolls it into view.
func _point_cursor() -> void:
	var it := _lay.item_at(_cursor)
	_selected_uid = it.uid if it else ""
	var top := _cursor.y
	var bottom := _cursor.y + 1
	if it:
		top = _lay.positions[it.uid].y
		bottom = top + _lay.size_of(it.uid).y
	_row = clampi(clampi(_row, bottom - ROWS, top), 0, _last_row())
	_redraw()


func _cell_at(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor()) + Vector2i(0, _row)


## Where an item lies, inside the grid.
func _rect_of(uid: String) -> Rect2:
	return Rect2(Vector2(_lay.positions[uid] - Vector2i(0, _row)) * CELL, Vector2(_lay.size_of(uid)) * CELL)


func _tab_rect(i: int) -> Rect2:
	return Rect2(TAB_CENTERS[i] - 58, 158, 116, 118)


# --- Drawing ----------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.04, 0.027))


func _draw_stage() -> void:
	_stage.draw_texture_rect(ShopArt.BACKDROP, Rect2(Vector2.ZERO, STAGE), false)
	if player == null or vendor == null:
		return
	var inv := player.inventory
	# what you carry (left), the merchant (middle), your purse (right)
	_stage.draw_texture_rect(ShopArt.SCALES, Rect2(66, 14, 92, 92), false)
	var cap := Inventory.load_capacity(player.stats.strength())
	UiStyle.text(_stage, Vector2(168, 78), "%.1f/%.0f" % [inv.equipped_weight(), cap], 40, INK if inv.equipped_weight() <= cap else UiStyle.BAD)
	UiStyle.text(_stage, Vector2(360, 66), vendor.data.display_name, 34, INK, HORIZONTAL_ALIGNMENT_CENTER, 280)
	ShopArt.draw(_stage, &"souls" if _souls() else &"coins", Rect2(866, 24, 74, 74))
	UiStyle.text(_stage, Vector2(660, 78), _thousands(inv.souls if _souls() else inv.coins), 40, INK, HORIZONTAL_ALIGNMENT_RIGHT, 194)
	# on the leather band: what lies on the grid, and what the merchant has to say
	UiStyle.text(_stage, Vector2(20, 212), {"buy": "For sale", "sell": "Your pack", "buyback": "Sold"}[_mode], 28, INK, HORIZONTAL_ALIGNMENT_CENTER, 190)
	if vendor.data.greeting != "":
		_stage.draw_multiline_string(UiStyle.serif(), Vector2(784, 202), "\"%s\"" % vendor.data.greeting, HORIZONTAL_ALIGNMENT_CENTER, 268, 21, 2, INK_DIM)


func _draw_tab_glow() -> void:
	_halo(_tab_glow, TABS[_tab][1], null, _tab_icon_rect(_tab), TAB_GLOW, 0.075, 9.0)


func _tab_icon_rect(i: int) -> Rect2:
	return Rect2(TAB_CENTERS[i] - 36, 180, 72, 84)


func _draw_tabs() -> void:
	for i in TABS.size():
		ShopArt.draw(_tab_icons, TABS[i][1], _tab_icon_rect(i), Color(0.92, 0.9, 0.82) if i == _tab else Color(0.34, 0.31, 0.24))


## A soft light in the shape of the painting.
func _halo(c: CanvasItem, id: StringName, base: ItemData, r: Rect2, color: Color, strength: float, reach: float) -> void:
	for ring in 3:
		for i in 12:
			var off := Vector2.from_angle(TAU * i / 12.0) * reach * (ring + 1) / 3.0
			var tint := Color(color, strength * (1.0 - ring * 0.27))
			if base:
				ShopArt.item(c, base, r, tint, off)
			else:
				ShopArt.draw(c, id, r, tint, off)


## Under the items: a red cell for what you can't pay, and the keyboard cursor on an empty cell.
func _draw_cells() -> void:
	if player == null or vendor == null:
		return
	for uid: String in _lay.items:
		var it: ItemInstance = _lay.items[uid]
		if _mode != "sell" and _price(it) > _wallet():
			_grid.draw_rect(_rect_of(uid).grow(-3), Color(0.40, 0.035, 0.015, 0.42))
	if _keys and _grid.has_focus() and _current() == null:
		_grid.draw_rect(Rect2(Vector2(_cursor - Vector2i(0, _row)) * CELL, Vector2(CELL, CELL)).grow(-4), Color(HOVER_GLOW, 0.5), false, 2.0)


func _item_rect(uid: String) -> Rect2:
	var r := _rect_of(uid)
	return r.grow_individual(-7, -9, -7, -9)


func _draw_item_glow() -> void:
	var pointed := _pointed()
	for uid: String in _lay.items:
		var it: ItemInstance = _lay.items[uid]
		var r := _item_rect(uid)
		if it == pointed:
			_halo(_glow, &"", it.base, r, HOVER_GLOW, 0.26, 5.0)
		elif uid == _selected_uid:
			_halo(_glow, &"", it.base, r, HOVER_GLOW, 0.10, 4.0)
		elif it.rarity > ItemInstance.Rarity.COMMON:
			_halo(_glow, &"", it.base, r, it.color(), 0.045, 7.0)


func _draw_items() -> void:
	var c := _item_icons
	if player == null:
		return
	for uid: String in _lay.items:
		var it: ItemInstance = _lay.items[uid]
		var r := _item_rect(uid)
		if it != _pointed():
			ShopArt.item(c, it.base, r, Color(0, 0, 0, 0.45), Vector2(4, 5))
		ShopArt.item(c, it.base, r, Color(0.93, 0.92, 0.88))
		var cell := _rect_of(uid)
		if not ShopArt.has_picture(it.base):
			UiStyle.text(c, Vector2(cell.position.x, cell.get_center().y + 6), it.display_name().get_slice(" ", 0), 19, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_CENTER, cell.size.x)
		if it.count > 1:
			UiStyle.text(c, Vector2(cell.position.x, cell.end.y - 10), str(it.count), 24, UiStyle.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, cell.size.x - 10, UiStyle.serif_bold())
		if it.junk:
			UiStyle.text(c, cell.position + Vector2(8, 22), "junk", 17, Color(1, 0.68, 0.55))


func _draw_overlay() -> void:
	if player == null or vendor == null:
		return
	if _lay.items.is_empty():
		var empty: String = {"buy": "Nothing for sale here.", "sell": "You have nothing to sell here.", "buyback": "You haven't sold anything."}[_mode]
		UiStyle.text(_overlay, GRID_POS + Vector2(0, ROWS * CELL * 0.5), empty, 28, INK, HORIZONTAL_ALIGNMENT_CENTER, COLUMNS * CELL)
	_draw_scroll_bar()
	if _msg_time > 0.0:
		var a := clampf(_msg_time * 2.0, 0.0, 1.0)
		var w := UiStyle.text_width(_msg, 28) + 60
		_plate(Rect2(ALCOVE_X - w * 0.5, 560, w, 62), a)
		UiStyle.text(_overlay, Vector2(ALCOVE_X - w * 0.5, 601), _msg, 28, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, w)
	var it := _pointed()
	if it:
		_draw_card(it)


func _draw_scroll_bar() -> void:
	var last := _last_row()
	if last == 0:
		return
	var track := Rect2(GRID_POS.x + COLUMNS * CELL + 8, GRID_POS.y + 26, 6, ROWS * CELL - 40)
	_overlay.draw_rect(track, Color(0, 0, 0, 0.5))
	var part := float(ROWS) / (last + ROWS)
	_overlay.draw_rect(Rect2(track.position + Vector2(0, track.size.y * (1.0 - part) * _row / last), Vector2(6, track.size.y * part)), Color(0.62, 0.51, 0.30))


func _plate(r: Rect2, alpha := 1.0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.94 * alpha)
	s.set_corner_radius_all(26)
	s.shadow_color = Color(0, 0, 0, 0.4 * alpha)
	s.shadow_size = 10
	s.draw(_overlay.get_canvas_item(), r)


## The black card about an item: name, what it does, price and weight, then its bonuses.
func _draw_card(it: ItemInstance) -> void:
	var worn := _worn_like(it)
	var lines := _card_lines(it, worn)
	var main := _main_number(it, worn)
	var w := maxf(CARD_MIN, UiStyle.text_width(it.display_name(), 38) + 70)
	for l: Array in lines:
		w = maxf(w, UiStyle.text_width(l[0], l[1]) + 60)
	w = minf(w, CARD_MAX)
	var h := 72.0 + 58.0 + (58.0 if not main.is_empty() else 0.0) + 22.0
	for l: Array in lines:
		h += _line_height(l, w)
	# below the item, or above it when there is no room
	var r := _rect_of(it.uid)
	r.position += GRID_POS
	var at := Vector2(r.get_center().x - w * 0.5, r.end.y + 10)
	if at.y + h > STAGE.y - 12:
		at.y = r.position.y - h - 10
	if at.y < 12:  # neither: beside it
		at = Vector2(r.end.x + 14, clampf(r.get_center().y - h * 0.5, 12, maxf(12, STAGE.y - 12 - h)))
	at.x = clampf(at.x, 24, STAGE.x - w - 24)
	_plate(Rect2(at, Vector2(w, h)))

	var c := _overlay
	UiStyle.text(c, at + Vector2(0, 50), it.display_name(), 38, INK if it.rarity == ItemInstance.Rarity.COMMON else it.color(), HORIZONTAL_ALIGNMENT_CENTER, w)
	var y := at.y + 72
	if not main.is_empty():
		var mw := 52 + UiStyle.text_width(main[1], 36) + UiStyle.text_width(main[2], 24)
		var mx := at.x + (w - mw) * 0.5
		ShopArt.draw(c, main[0], Rect2(mx, y + 2, 42, 42), Color(0.75, 0.7, 0.6))
		UiStyle.text(c, Vector2(mx + 52, y + 36), main[1], 36, INK)
		UiStyle.text(c, Vector2(mx + 52 + UiStyle.text_width(main[1], 36), y + 34), main[2], 24, main[3])
	# four gems, one lit for each step above Common
	for i in 4:
		var g := Vector2(at.x + w - 62 + (i % 2) * 27, y + 8 + floorf(i / 2.0) * 27)
		c.draw_circle(g, 11, Color(0.42, 0.35, 0.21), true, -1, true)
		c.draw_circle(g, 8.5, Color(0.03, 0.03, 0.025), true, -1, true)
		if i < it.rarity:
			c.draw_circle(g, 7.5, it.color().darkened(0.35), true, -1, true)
			c.draw_circle(g - Vector2(2, 2.5), 3, it.color().lightened(0.45), true, -1, true)
	if not main.is_empty():
		y += 58
	# price and weight
	var price := _price(it)
	var short := _mode != "sell" and price > _wallet()
	var left := at.x + 44
	ShopArt.draw(c, &"souls" if _mode == "buy" and _souls() else &"coins", Rect2(left, y + 2, 44, 40), Color(0.85, 0.8, 0.7))
	UiStyle.text(c, Vector2(left + 54, y + 36), _thousands(price), 36, UiStyle.BAD if short else INK)
	var weight := "%.1f" % (it.weight() * it.count)
	var right := at.x + w - (44 if not main.is_empty() else 108) - UiStyle.text_width(weight, 36)
	c.draw_texture_rect(ShopArt.SCALES, Rect2(right - 62, y - 5, 54, 54), false)
	UiStyle.text(c, Vector2(right, y + 36), weight, 36, INK)
	y += 58
	for l: Array in lines:
		if l[3]:
			c.draw_multiline_string(UiStyle.serif(), Vector2(at.x + 30, y + l[1]), l[0], HORIZONTAL_ALIGNMENT_CENTER, w - 60, l[1], -1, l[2])
		else:
			UiStyle.text(c, Vector2(at.x, y + l[1]), l[0], l[1], l[2], HORIZONTAL_ALIGNMENT_CENTER, w)
		y += _line_height(l, w)


func _line_height(l: Array, w: float) -> float:
	if l[3]:
		return UiStyle.serif().get_multiline_string_size(l[0], HORIZONTAL_ALIGNMENT_CENTER, w - 60, l[1]).y + 6.0
	return l[1] + 11.0


## The big number of an item: [symbol, number, change against what you wear, its colour].
func _main_number(it: ItemInstance, worn: ItemInstance) -> Array:
	var symbol := &""
	var now := 0
	var before := 0
	var suffix := ""
	if it.base.weapon:
		symbol = &"attack"
		now = roundi(it.base.weapon.damage * it.scale())
		before = roundi(worn.base.weapon.damage * worn.scale()) if worn and worn.base.weapon else now
	elif it.base.shield:
		symbol = &"defense"
		suffix = "%"
		now = roundi(it.base.shield.block_reduction * 100.0)
		before = roundi(worn.base.shield.block_reduction * 100.0) if worn and worn.base.shield else now
	elif it.armor() > 0.0:
		symbol = &"defense"
		now = roundi(it.armor())
		before = roundi(worn.armor()) if worn else now
	else:
		return []
	var change := now - before
	return [symbol, "%d%s" % [now, suffix], "" if change == 0 or _mode == "sell" else "  %+d" % change, UiStyle.GOOD if change > 0 else UiStyle.BAD]


## The lines under the price: [text, size, colour, wraps].
func _card_lines(it: ItemInstance, worn: ItemInstance) -> Array:
	var L := []
	if it.base.weapon:
		L.append(["Attack Speed: %s" % it.attack_speed(), 26, INK, false])
		if it.base.weapon.two_handed:
			L.append(["Two-handed", 26, INK, false])
	if it.base.shield and it.armor() > 0.0:
		L.append(["Armor: %d" % roundi(it.armor()), 26, INK, false])
	for k: String in it.base.stats:
		L.append([ItemInstance._stat_line(k, float(it.base.stats[k]) * it.scale()), 26, INK, false])
	for k: String in it.bonuses:
		var v := float(it.bonuses[k])
		if k == "armor":
			if v > 0.0:
				L.append(["+%d armor" % roundi(v), 26, UiStyle.GOOD, false])
		else:
			L.append([ItemInstance._stat_line(k, v), 26, UiStyle.GOOD, false])
	if it.base.legendary_text != "":
		L.append([it.base.legendary_text, 23, ItemInstance.RARITY_COLORS[4], true])
	if it.base.use_effect != &"":
		L.append([{"cure_poison": "Cures poison", "cure_frost": "Cures frost", "heal": "Heals %d" % roundi(it.base.use_amount),
				"heal_percent": "Heals %d%% of your health" % roundi(it.base.use_amount * 100.0)}.get(String(it.base.use_effect), "Can be used"), 26, INK, false])
	L.append(["Required Level: %d" % it.base.required_level, 26, INK if player.stats.level >= it.base.required_level else UiStyle.BAD, false])
	if it.base.made_for_text() != "":
		L.append([it.base.made_for_text(), 22, INK_DIM, false])
	if it.base.flavor != "":
		L.append(["\"%s\"" % it.base.flavor, 20, INK_DIM, true])
	if worn and _mode != "sell":
		L.append(["You have on: %s" % worn.display_name(), 20, INK_DIM, false])
	var how: String = {"": "Enter" if _keys else "Right-click", "xbox": "A", "ps": "✕"}[_pad]
	L.append(["%s to %s" % [how, String(MODE_NAMES[_mode]).to_lower()], 20, INK_DIM, false])
	return L


## What you wear in the slot this item would take.
func _worn_like(it: ItemInstance) -> ItemInstance:
	var slots := player.inventory.slots_for(it)
	return player.inventory.equipped.get(slots[0]) if not slots.is_empty() else null


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
