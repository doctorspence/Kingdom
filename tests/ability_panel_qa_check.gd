extends Node
## QA probe for the abilities section: edge cases beyond ability_panel_check.
##   ... --headless --script res://tests/run.gd -- ability_panel_qa_check

var player: Player
var hud: Hud
var book: CharacterScreen
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().root.find_children("*", "Hud", true, false):
		hud = n
	book = hud._book

	# signals connected once across reopen
	for i in 3:
		hud._show_book_page("inventory")
		await _frames(2)
		hud._close_panels()
	var n_conn := 0
	for c in player.stats.changed.get_connections():
		if c["callable"].get_object() == book:
			n_conn += 1
	_check("stats.changed connected to the book exactly once after 3 reopens (%d)" % n_conn, n_conn == 1)

	# state cleared on close
	hud._show_book_page("inventory")
	await _frames(3)
	book._pin_ability(0)
	book._hover_ability = 1
	hud._close_panels()
	_check("close clears pin and hover", book._pinned_ability == -1 and book._hover_ability == -1)
	_check("closed book: tiles not drawing a card (book hidden)", not book.visible)

	# Esc while pinned; focus left on tile after unpin
	hud._show_book_page("inventory")
	await _frames(3)
	var tile: Control = book._ability_tiles[0]
	_click(tile)
	await _frames(2)
	_check("click pins tile 0", book._pinned_ability == 0)
	_check("[focus] tile keeps focus after click", tile.has_focus())
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	book._input(esc)
	await _frames(2)
	_check("Esc unpins", book._pinned_ability == -1)
	_check("[BUG?] after Esc unpin the tile no longer has focus (so the card is really closed); has_focus=%s" % tile.has_focus(), not tile.has_focus())
	# click again toggles pin off
	_click(tile)
	_click(tile)
	await _frames(2)
	_check("[BUG?] after click-click (unpin) card is not still shown via focus; has_focus=%s" % tile.has_focus(), not tile.has_focus())
	# click empty stage
	_click(tile)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(5, 5)
	book._on_stage_input(ev)
	await _frames(2)
	_check("[BUG?] click on empty space closes the card (pin %d, focus %s)" % [book._pinned_ability, tile.has_focus()], book._pinned_ability == -1 and not tile.has_focus())

	# Tab (inventory action) still closes the book on inventory page
	var closed := [false]
	book.close_requested.connect(func() -> void: closed[0] = true)
	tile.grab_focus()
	var tab := InputEventAction.new()
	tab.action = &"inventory"
	tab.pressed = true
	book._input(tab)
	_check("Tab with a tile focused still asks the book to close", closed[0])

	# hover stuck when page changes while hovered
	hud._close_panels()
	hud._show_book_page("inventory")
	await _frames(3)
	book._ability_tiles[0].mouse_entered.emit()
	hud._show_book_page("character")
	hud._show_book_page("talents")
	await _frames(3)
	print("INFO _hover_ability after switching to talents page: ", book._hover_ability, " (card only drawn on own pages)")
	hud._close_panels()

	# no player / no stats: draw callbacks must not crash
	var fresh := CharacterScreen.new()
	get_tree().root.add_child(fresh)
	await _frames(3)
	fresh._refresh_abilities()
	fresh._on_changed()
	for i in fresh._ability_tiles.size():
		fresh._draw_ability_tile(i, fresh._ability_tiles[i])
	fresh.close()
	_check("fresh book without player: refresh/draw/close do not crash", true)

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _click(c: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	c.gui_input.emit(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
