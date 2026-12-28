extends Node
## Automated check of the merchant screen, driven by real mouse and key events.
##   ... --headless --script res://tests/run.gd -- shop_check

var player: Player
var hud: Hud
var shop: ShopPanel
var inv: Inventory
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().root.size = Vector2i(1920, 1080)
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().root.find_children("*", "Hud", true, false):
		hud = n
	shop = hud._shop_panel
	inv = player.inventory
	var wenna := scene.get_node("Merchants/OldWenna") as Vendor
	inv.coins = 500
	hud._on_menu_requested(&"shop", wenna)
	await _frames(3)
	_check("opens and shows everything on offer (%d)" % shop._lay.items.size(), shop.visible and shop._lay.items.size() == wenna.data.always.size() + wenna.stock.size())
	_check("nothing overlaps", _no_overlap())

	# --- Pointing and buying with the mouse
	var antidote := _find(&"item_antidote")
	await _move(_at(antidote))
	_check("pointing at an item shows its card", shop._pointed() == antidote)
	var had := inv.backpack.items.size()
	await _click(_at(antidote), MOUSE_BUTTON_LEFT)
	_check("one left click only picks it", inv.coins == 500 and shop._current() == antidote and not shop._action.disabled)
	var price := wenna.price_of(antidote)
	await _click(_at(antidote), MOUSE_BUTTON_RIGHT)
	_check("right-click buys (-%d coins)" % price, inv.coins == 500 - price and _in_pack(&"item_antidote"))
	_check("antidotes never run out", _find(&"item_antidote") != null)
	await _click_button(shop._action)
	_check("the Buy button buys the picked item", inv.coins == 500 - price * 2)

	# --- Gear leaves the shelf, the rest stays put
	inv.coins = 100000
	var gear := wenna.stock[0]
	var places := shop._lay.positions.duplicate()
	had = inv.backpack.items.size()
	await _click(_at(gear), MOUSE_BUTTON_RIGHT)
	places.erase(gear.uid)
	_check("bought gear leaves the grid and is in the pack", not shop._lay.items.has(gear.uid) and inv.backpack.items.has(gear.uid) and inv.backpack.items.size() == had + 1)
	_check("the other goods stay where they were", shop._lay.positions == places)
	inv.coins = 0
	var dear := wenna.stock[0]
	await _click(_at(dear), MOUSE_BUTTON_RIGHT)
	_check("no coins: nothing happens, and it says so (%s)" % shop._msg, wenna.stock.has(dear) and inv.coins == 0 and shop._msg.begins_with("Not enough"))

	# --- Tabs
	for i in ShopPanel.TABS.size():
		await _click(shop._stage.get_global_transform() * Vector2(ShopPanel.TAB_CENTERS[i], 220), MOUSE_BUTTON_LEFT)
		var right := shop._tab == i
		for uid in shop._lay.items:
			right = right and (i == 0 or ShopPanel._tab_of(shop._lay.items[uid].base) == i)
		_check("tab: %s (%d)" % [ShopPanel.TABS[i][0], shop._lay.items.size()], right)
	shop._set_tab(0)

	# --- Selling and buying back
	await _click_button(shop._mode_buttons[1])
	_check("Sell shows the pack", shop._mode == "sell" and shop._lay.items.size() == inv.backpack.items.size())
	var worth := gear.sell_value()
	await _click(_at(gear), MOUSE_BUTTON_RIGHT)
	_check("sold (+%d coins)" % worth, inv.coins == worth and not inv.backpack.items.has(gear.uid))
	await _click_button(shop._mode_buttons[2])
	await _click(_at(gear), MOUSE_BUTTON_RIGHT)
	_check("bought back", inv.coins == 0 and inv.backpack.items.has(gear.uid))
	await _click_button(shop._mode_buttons[1])
	inv.toggle_junk(gear.uid)
	await _click_button(shop._sell_junk)
	_check("sell all junk", inv.coins == worth and inv.junk_items().is_empty())

	# --- Double-click, only on the same item
	inv.add_item(ItemDB.make_item(ItemDB.get_item(&"item_iron_ring"), 1, 0))
	inv.add_item(ItemDB.make_item(ItemDB.get_item(&"item_copper_ring"), 1, 0))
	await _frames(2)
	var a := _find(&"item_iron_ring")
	var b := _find(&"item_copper_ring")
	await _click(_at(a), MOUSE_BUTTON_LEFT)
	await _click(_at(b), MOUSE_BUTTON_LEFT, true)
	_check("a fast click on a second item doesn't sell it", inv.backpack.items.has(a.uid) and inv.backpack.items.has(b.uid))
	await _click(_at(b), MOUSE_BUTTON_LEFT, true)
	_check("a double-click sells", not inv.backpack.items.has(b.uid))

	# --- More than fits: scrolling, by wheel and by keys
	for i in 12:
		inv.backpack.width = 40
		inv.add_item(ItemDB.make_item(ItemDB.get_item(&"item_platebody"), 1, 0))
	await _frames(2)
	_check("a full pack scrolls (%d rows more)" % shop._last_row(), shop._last_row() > 0 and _no_overlap())
	await _click(shop._grid.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	_check("the wheel scrolls", shop._row == 1)
	for i in 30:
		await _key(KEY_UP)
	_check("keys: up to the first row", shop._row == 0 and shop._cursor.y <= 1)
	shop._cursor = Vector2i.ZERO
	shop._grid.grab_focus()
	for i in 12:
		await _key(KEY_DOWN)
	_check("keys: down scrolls along", shop._row > 0)
	shop._grid.grab_focus()
	shop._cursor = Vector2i.ZERO
	await _key(KEY_DOWN)
	await _key(KEY_UP)
	var picked := shop._current()
	await _key(KEY_ENTER)
	_check("Enter sells what the cursor is on", picked != null and not inv.backpack.items.has(picked.uid))

	# --- Every item can be drawn in one cell plan, and a merchant who takes souls
	var missing := PackedStringArray()
	for item: ItemData in ItemDB.all_items():
		if item.category() != ItemData.Category.OTHER and not ShopArt.has_picture(item):
			missing.append(item.id)
	_check("all gear and consumables have a picture %s" % missing, missing.is_empty())
	var souls := wenna.data.duplicate() as VendorData
	souls.currency = VendorData.Currency.SOULS
	souls.buys_items = false
	wenna.data = souls
	hud._close_panels()
	hud._on_menu_requested(&"shop", wenna)
	await _frames(2)
	inv.souls = 100000
	inv.coins = 77
	inv.backpack = ItemGrid.new(10, 6)
	antidote = _find(&"item_antidote")
	await _click(_at(antidote), MOUSE_BUTTON_RIGHT)
	_check("a souls merchant takes souls and doesn't buy", inv.souls < 100000 and inv.coins == 77 and shop._mode_buttons[1].disabled)
	await _click_button(shop._leave)
	_check("Leave closes the shop", not shop.visible)
	print("SHOP CHECK: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(1 if failures else 0)


func _find(id: StringName) -> ItemInstance:
	for uid in shop._lay.items:
		if shop._lay.items[uid].base.id == id:
			return shop._lay.items[uid]
	return null


func _in_pack(id: StringName) -> bool:
	for uid in inv.backpack.items:
		if inv.backpack.items[uid].base.id == id:
			return true
	return false


func _no_overlap() -> bool:
	for uid in shop._lay.items:
		if not shop._lay.can_place(shop._lay.items[uid], shop._lay.positions[uid], uid):
			return false
	return true


## The middle of an item's first cell, on the screen.
func _at(it: ItemInstance) -> Vector2:
	return shop._grid.get_global_transform() * (shop._rect_of(it.uid).position + Vector2(40, 40))


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = Vector2(20, 0)
	get_viewport().push_input(m)
	await _frames(1)


func _click(at: Vector2, button: MouseButton, double := false) -> void:
	await _move(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.double_click = double and down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e)
	await _frames(2)


func _click_button(b: Button) -> void:
	await _click(b.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e)
	await _frames(1)


func _check(what: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
