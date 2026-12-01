extends Node
## Automated check of the abilities section in the menu book (right panel,
## under the stats): one tile per ability, a card with a description for every
## ability of every class and path, pinning, and refreshing on level / path changes.
##   ... --headless --script res://tests/run.gd -- ability_panel_check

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

	# --- Every ability has readable text (description, or the fallback) ---------------
	var missing := []
	var all_abilities: Array[AbilityData] = []
	for c in Classes.ALL:
		all_abilities.append_array(c.abilities)
	for s in Subclasses.ALL:
		all_abilities.append_array(s.abilities)
	for a in all_abilities:
		if a.description.strip_edges() == "":
			missing.append(a.display_name)
		_check("%s: fallback text is a sentence (%s)" % [a.display_name, book._ability_fallback(a)],
				book._ability_fallback(a).ends_with("."))
	print("abilities without description text: ", missing)

	# --- Tab opens the book; the tiles follow the class's kit ----------------------------
	player._set_class(Classes.by_id(&"class_bulwark"))
	player.set_level(5)
	hud._show_book_page("inventory")
	await _frames(5)
	_check("the inventory page (Tab) shows 3 ability tiles", _visible_tiles() == 3)
	hud._show_book_page("character")
	await _frames(5)
	_check("the character page shows 3 ability tiles", _visible_tiles() == 3)
	for i in 3:
		var lines: Array = book._ability_lines(i)
		var a: AbilityData = player.stats.abilities()[i]
		_check("card %d names %s and has its description" % [i, a.display_name],
				lines[0][0] == a.display_name and _has_line(lines, a.description.strip_edges()))
	var locked: Array = book._ability_lines(2)  # Iron Resolve, level 6
	_check("a locked ability says when it unlocks", _has_line(locked, "Unlocks at level 6"))
	# talents change the shown cooldown
	var bash: AbilityData = player.stats.abilities()[0]
	player.stats.talents.append(&"talent_bashing_blow")
	var bash_lines: Array = book._ability_lines(0)
	_check("a picked cooldown talent shortens the shown cooldown (8 s -> 6 s)",
			_has_line(bash_lines, "Cooldown  6 s   (base 8 s)") and _has_line(bash_lines, "Talents: Bashing Blow"))
	player.stats.talents.clear()
	_check("Shield Bash shows its weapon strike", bash.attack != null and _has_prefix(book._ability_lines(0), "Weapon strike"))

	# --- Hover, focus, pin ------------------------------------------------------------------
	book._pin_ability(1)
	_check("clicking a tile pins its card", book._pinned_ability == 1)
	book._pin_ability(1)
	_check("clicking it again unpins", book._pinned_ability == -1)
	book._pin_ability(0)
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	book._input(esc)
	_check("Esc / B closes a pinned card (and not the book)", book._pinned_ability == -1 and book.visible)
	book._ability_tiles[1].grab_focus()
	await _frames(2)
	_check("a focused tile (gamepad) is described", book._ability_tiles[1].has_focus())

	# --- A path adds three tiles, live -----------------------------------------------------------
	player.set_level(12)
	player.stats.set_subclass(Subclasses.by_id(&"subclass_guardian"))
	await _frames(2)
	_check("choosing a path adds its 3 tiles while the book is open", _visible_tiles() == 6)
	var path_lines: Array = book._ability_lines(3)
	_check("a path ability says which path it comes from", String(path_lines[1][0]).begins_with("Guardian path"))
	player.stats.clear_subclass()
	await _frames(2)
	_check("giving the path up removes them", _visible_tiles() == 3)

	# --- Other classes ---------------------------------------------------------------------------
	player._set_class(Classes.by_id(&"class_lamplighter"))
	player.set_level(6)
	hud._close_panels()
	hud._show_book_page("character")
	await _frames(3)
	_check("Mystic's card shows its Mana cost", _has_line(book._ability_lines(0), "Cost  20 Mana"))
	player._set_class(Classes.by_id(&"class_headsman"))
	hud._close_panels()
	hud._show_book_page("character")
	await _frames(3)
	_check("Martial (Tally) abilities say no cost", _has_line(book._ability_lines(0), "No cost"))
	hud._show_book_page("map")
	await _frames(2)
	_check("the tiles hide on other pages", _visible_tiles() == 0)
	hud._close_panels()

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _visible_tiles() -> int:
	var n := 0
	for t in book._ability_tiles:
		if t.visible:
			n += 1
	return n


func _has_line(lines: Array, text: String) -> bool:
	for l in lines:
		if l[0] == text:
			return true
	return false


func _has_prefix(lines: Array, text: String) -> bool:
	for l in lines:
		if String(l[0]).begins_with(text):
			return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
