extends "res://tests/watcher_check.gd"
## The Watcher takes your weapon when he kills you, wears it, and you get it back by killing him; it is never lost.
##   ... --headless --script res://tests/run.gd -- watcher_theft_check


func _run() -> void:
	seed(5)
	scene = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.queue_free()
	him = load("res://game/enemies/watcher.tscn").instantiate()
	him.position = player.global_position + Vector3(0, 0.1, -3)
	scene.get_node("Enemies").add_child(him)
	him.set_physics_process(false)   # only killing and dying matter here
	await _frames(5)
	var back := him.model as WatcherModel
	_check("he holds the Sootsteel shortsword and hooked knife, the dagger at his belt", String(him.model._hand_items["r"].name).contains("sootsteel_shortsword")
			and String(him.model._hand_items["l"].name).contains("hooked_knife") and back._on_back.has("dagger"))
	him.net_bow = true
	_check("bow in hand: both blades hang at his hips, and he aims it", back._on_back.has("sword") and back._on_back.has("knife") and him.model.aimed_weapon() == &"bow")
	him.net_bow = false
	_check("...and back again", not back._on_back.has("knife") and not back._on_back.has("sword") and him.model._hand_items.has("l"))

	# another enemy's kill, or an old wound: nothing is taken
	var inv := player.inventory
	var mine := inv.main_hand()
	var uid := mine.uid
	mine.ilvl = 7
	mine.bonuses = {"strength": 3.0}
	player._last_foe = null
	player._die()
	_check("killed by something else: your weapon stays (%s)" % mine.display_name(), inv.main_hand() == mine and inv.stolen.is_empty())
	await _back_up()

	_kill()
	await _frames(3)
	_check("killed by him: it is gone from your hand", player.state == Player.State.DEAD and inv.main_hand() == null and inv.stolen.get("uid") == uid and player.net_stolen == mine.base.id)
	_check("...and not in what you dropped either", not Loot.piles().any(func(p: Node) -> bool: return str(Loot._host_piles).contains(uid)))
	_check("not on his back while you lie there", not back.has_taken())
	await _back_up()
	await _seconds(0.8)
	_check("you are up again: he wears it", back.has_taken())
	_check("your hands are empty but you can fight", player.weapon == Player.FISTS)

	var saved: Dictionary = JSON.parse_string(JSON.stringify(inv.to_dict()))
	var other := Inventory.new()
	other.load_dict(saved)
	_check("it is in your save", other.stolen.get("uid") == uid and ItemInstance.from_dict(other.stolen).ilvl == 7)
	other.load_dict({"coins": 3})
	_check("a save from before this loads", other.stolen.is_empty())

	# he kills you again with another weapon in hand: he keeps the first, and only that
	var second := ItemDB.make_item(ItemDB.get_item(&"item_iron_sword"), 1, 0)
	inv.backpack.add(second)
	inv.equip(second.uid)
	_kill()
	_check("killed again: he has one weapon of yours, no more", inv.stolen.get("uid") == uid and inv.main_hand() == second)
	await _back_up()

	him.target = null
	_hit(99999.0)
	await _frames(3)
	var got: Array = inv.backpack.items.values().filter(func(i: ItemInstance) -> bool: return i.uid == uid)
	_check("he falls: it is back in your pack, as it was", him.state == Enemy.State.DEAD and got.size() == 1 and got[0].ilvl == 7 and is_equal_approx(float(got[0].bonuses.strength), 3.0) and inv.stolen.is_empty())
	await _seconds(0.8)
	_check("...and off his back", not back.has_taken() and player.net_stolen == &"")

	# empty hand: straight back into it; two-handed and no room anywhere: at your feet
	inv.equip(uid, "main%d" % inv.active_set)
	inv.rob_main_hand()
	player.give_back_stolen()
	_check("with an empty hand it goes straight back into it", inv.main_hand() != null and inv.main_hand().uid == uid)
	inv.rob_main_hand()
	for grid: ItemGrid in [inv.backpack, inv.bank]:
		for i in 200:
			if not grid.add(ItemDB.make_item(ItemDB.get_item(&"item_iron_sword"), 1, 0)):
				break
	for i in 200:   # and the small gaps
		if not inv.backpack.add(ItemDB.make_item(ItemDB.get_item(&"item_bandage"), 1, 0)):
			break
	var drops := Loot.drop_count()
	player.give_back_stolen()
	_check("no room at all: it lies at your feet", Loot.drop_count() == drops + 1 and inv.stolen.is_empty())
	print("watcher_theft_check: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(failures)


func _kill() -> void:
	player._iframe_timer = 0.0
	player.effects.clear_all()
	player.health = 1.0
	player.is_blocking = false
	var h := him.make_hit(0)
	h.damage = 500.0
	player.receive_hit(h)


func _back_up() -> void:
	await _seconds(Player.RESPAWN_DELAY + 0.4)
	player.global_position = him.global_position + Vector3(0, 0, 3)
