class_name Hud
extends CanvasLayer
## On-screen display: your bars and flasks, party frames, chat, lock-on marker,
## enemy health bars, prompts, the Esc menu and test helpers.
##   F1 = controls   F2 = debug info   F3 = equip load   F4 = reset

const HELP_TEXT := """CONTROLS (F1 to hide)
Move (run): WASD / left stick
Walk: hold Caps Lock / tilt the stick gently
Crouch: Ctrl or C / click left stick (toggle)
Look: mouse / right stick
Roll: tap Shift / tap B
Sprint: hold Shift / hold B
Jump: Space / A
Lock on: Q / click right stick
Switch target: mouse wheel / flick right stick
Light attack: left mouse / RB  (press again to combo)
Heavy attack: middle mouse / RT  (hold to charge)
Block: hold right mouse / LB  (raise it just as a hit lands = parry)
Riposte: light attack on a reeling enemy after a parry
Drink flask: R / X        Interact / rest: E / Y
Revive a downed friend: hold E / Y next to them (costs a flask)
Abilities: 1-6 / hold LT + A, B, X, Y, RB, RT
Talents: T / D-pad left    Inventory: I or Tab / View    Swap weapon set: X / D-pad right
In the inventory: Q E / LB RB change tab, drag items (right-click or R turns them), Z sorts
Thrown abilities land where the center dot points
Chat: Enter        Menu (leave game): Esc
(These are the default keys; change them in Menu > Settings > Controls)

TEST KEYS
F2: debug info (invincibility shows as a blue tint)
F3: change equip load (light / medium / heavy / overloaded)
F4: reset to start, full health
F5: skip ahead 3 hours (host)    F6: rain on/off (host)    F7: start a camp raid now (host)
H: enemy health bars on/off    N: damage numbers on/off
Page Up: gain a level    Page Down: back to level 1"""

const StealthEyeScript := preload("res://game/ui/stealth_eye.gd")
## Enemy names (and bars) show out to this far from the camera, in meters.
const TAG_RANGE := 30.0
## After a blow, the health just lost stays on the bar in light red for this long...
const TRAIL_HOLD := 0.3
## ...then slides down to the new health: this share of the bar per second, and
## faster for big blows so no slide takes much over a third of a second.
const TRAIL_SPEED := 0.8
const TRAIL_COLOR := Color(1.0, 0.5, 0.45)
const CHAT_LINES := 8
const CHAT_FADE_TIME := 12.0

var player: Player

var _health_bar: ResourceBar
var _stamina_bar: ResourceBar
var _eye: Control  # the stealth eye, shown while crouched
var _flask_label: Label
var _prompt_label: Label
var _marker: Control
## Per enemy (instance id): the health bar's trailing light red part.
var _trails: Dictionary = {}
var _debug_label: Label
var _help_label: Label
var _hint_label: Label
var _death_label: Label
var _down_label: Label
var _death_fade := 0.0
var _party_box: VBoxContainer
var _chat_log: Label
var _chat_edit: LineEdit
var _chat_lines: Array[String] = []
var _chat_timer := 0.0
var _menu: PanelContainer
var _hotbar: Hotbar
var _resource_bar: ResourceBar
var _resource_label: Label
var _level_label: Label
var _xp_bar: ResourceBar
var _status_icons: StatusIcons  # buffs and debuffs, under the bars
var _banner: Label
var _banner_time := 0.0
var _talents: TalentPanel
var _book: CharacterScreen
var _shop_panel: ShopPanel
var _bank_panel: BankPanel
var _shrine_menu: PanelContainer
var _shrine_source: Node
var _map_panel: MapPanel
var _subclass_panel: SubclassPanel
var _settings_panel: SettingsPanel
var _camp_panel: CampPanel
var _camp_button: Button
var _camp: Camp
var _path_button: Button
var _roll_box: VBoxContainer
var _money_label: Label
var _ui_was_open := false


func _ready() -> void:
	_build()
	Net.chat_received.connect(_on_chat)
	while player == null:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group(&"local_player") as Player
	var sense := DangerSense.new()
	sense.player = player
	add_child(sense)
	player.health_changed.connect(_health_bar.set_values)
	player.stamina_changed.connect(_stamina_bar.set_values)
	# Out of stamina: the bar blinks with a pulsing green glow until it recovers (Player.exhausted).
	player.exhausted_changed.connect(_stamina_bar.set_exhausted)
	player.stamina_refused.connect(func() -> void: _stamina_bar.flash(Color(0.55, 1.0, 0.45, 0.9), 0.35))
	_stamina_bar.set_exhausted(player.exhausted)
	player.tempo_cue.connect(_on_tempo_cue)
	player.flasks_changed.connect(_on_flasks_changed)
	player.died.connect(_on_died)
	player.respawned.connect(_on_respawned)
	player.menu_requested.connect(_on_menu_requested)
	player.shrine_discovered.connect(_on_shrine_discovered)
	Loot.roll_offered.connect(_on_roll_offered)
	Loot.roll_closed.connect(_on_roll_closed)
	player.leveled_up.connect(_on_leveled_up)
	player.caster.resource_changed.connect(_on_resource_changed)
	_health_bar.set_values(player.health, player.max_health())
	_stamina_bar.set_values(player.stamina, player.max_stamina())
	_on_flasks_changed(player.flasks, player.tuning.flask_count)
	_on_resource_changed(player.caster.resource, player.stats.resource_max())
	_hotbar.player = player
	_talents.player = player
	_resource_bar.fill_color = player.stats.class_data.resource_color
	if player.stats.skill_points_free() > 0:
		show_banner("%d skill points to spend: press %s" % [player.stats.skill_points_free(), Prefs.binding_text(&"talents")])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("chat") and not Net.typing:
		_open_chat()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu") and not Net.typing:
		if _any_panel_open():
			_close_panels()
		else:
			_menu.visible = not _menu.visible
			if _menu.visible:
				(_menu.find_child("Resume", true, false) as Button).grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("talents") and not Net.typing and player and _book_shortcut_ok(event):
		_toggle_book(_skill_page())
	elif event.is_action_pressed("inventory") and not Net.typing and player:
		_toggle_book("inventory")
	elif event.is_action_pressed("map") and not Net.typing and player and _book_shortcut_ok(event):
		_toggle_book("map")
	elif event.is_action_pressed("debug_raid") and multiplayer.is_server():
		var c := get_tree().get_first_node_in_group(&"camp") as Camp
		if c == null:
			show_banner("No camp here")
		elif not c.is_active():
			show_banner("Claim and light the camp first")
		elif c.raids.active:
			show_banner("A raid is already on")
		else:
			c.raids.start_raid()
	elif (event.is_action_pressed("debug_time") or event.is_action_pressed("debug_rain")) and multiplayer.is_server():
		var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
		if dn:
			if event.is_action_pressed("debug_time"):
				dn.set_time(dn.time + 3.0 / 24.0)
			else:
				dn.set_rain(not DayNight.raining)
			show_banner("%s%s" % [dn.clock_text(), "   (rain)" if DayNight.raining else ""], 2.0)
	elif event.is_action_pressed("debug_help"):
		_help_label.visible = not _help_label.visible
		_hint_label.visible = false
	elif event.is_action_pressed("debug_info"):
		_debug_label.visible = not _debug_label.visible
		if player:
			player.show_debug = _debug_label.visible
	elif event.is_action_pressed("toggle_health_bars"):
		CombatFx.show_enemy_health_bars = not CombatFx.show_enemy_health_bars
		Prefs.save()
	elif event.is_action_pressed("toggle_damage_numbers"):
		CombatFx.show_damage_numbers = not CombatFx.show_damage_numbers
		Prefs.save()


func _process(delta: float) -> void:
	_update_health_trails(delta)
	_marker.queue_redraw()
	if _death_label.visible:
		_death_fade = minf(1.0, _death_fade + delta * 0.8)
		_death_label.modulate.a = _death_fade
	_chat_timer -= delta
	_chat_log.modulate.a = 1.0 if Net.typing else clampf(_chat_timer / 2.0, 0.0, 1.0)
	if player != null and (not is_instance_valid(player) or not player.is_inside_tree()):
		player = null  # our character was removed (leaving the game)
	if player == null:
		return
	if _debug_label.visible:
		_debug_label.text = _debug_text()
	_update_eye()
	_update_prompt()
	_update_party()
	_money_label.text = "Coins %d   Souls %d" % [player.inventory.coins, player.inventory.souls]
	_sync_book()
	# While a menu is open: free mouse, the character stands still.
	var ui_open := _any_panel_open() or _menu.visible
	Net.in_menu = ui_open
	if ui_open and not Net.typing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _ui_was_open and not Net.typing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_ui_was_open = ui_open
	var s := player.stats
	_level_label.text = "%s  ·  Level %d" % [s.class_data.display_name, s.level]
	_xp_bar.set_values(float(s.xp), float(maxi(s.xp_to_next(), 1)))
	_status_icons.refresh(player.effects)
	_banner_time -= delta
	_banner.visible = _banner_time > 0.0
	_banner.modulate.a = clampf(_banner_time, 0.0, 1.0)
	_down_label.visible = player.is_downed()
	if player.is_downed():
		_down_label.text = "You're down! Bleeding out: %d\nA friend can hold Interact next to you to revive you." % ceili(player.bleed_time_left())


## The stealth eye, shown only while you are crouched. The host reads the enemies'
## awareness meters (STEALTH_PLAN.md). A friend's game doesn't have them, so it
## guesses from the shared enemy states within 25 m: fighting = open and red,
## suspicious = half open, else closed.
func _update_eye() -> void:
	_eye.visible = player.is_crouching and not player.is_dead()
	if not _eye.visible:
		return
	var host := not multiplayer.has_multiplayer_peer() or multiplayer.is_server()
	var open := 0.0
	var fighting := false
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e.state == Enemy.State.DEAD or e.global_position.distance_to(player.global_position) > 25.0:
			continue
		if host:
			fighting = fighting or (e.is_fighting() and e.target == player)
			open = maxf(open, e.awareness_of(player))
		elif e.state in [Enemy.State.CHASE, Enemy.State.ATTACK, Enemy.State.STAGGER, Enemy.State.PARRIED, Enemy.State.RIPOSTED, Enemy.State.GUARD, Enemy.State.CALL]:
			fighting = true
		elif e.state == Enemy.State.SUSPICIOUS or e.state == Enemy.State.SEARCH:
			open = maxf(open, 0.55)
	_eye.set(&"openness", 1.0 if fighting else open)
	_eye.set(&"alert", fighting)


## What the stealth eye shows ("hidden" while standing), for checks.
func eye_look() -> String:
	return String(_eye.call(&"look")) if _eye.visible else "hidden"


func _update_prompt() -> void:
	var text := ""
	var reviving := player.revive_target()
	if reviving:
		text = "Reviving %s...  %d%%" % [reviving.player_name, roundi(player.revive_progress() * 100.0)]
	elif player.state == Player.State.MOVE:
		var downed := player._nearest_downed_friend()
		if downed:
			text = "[Hold E]  Revive %s  (costs a flask)" % downed.player_name if player.flasks > 0 \
					else "No flasks left to revive %s" % downed.player_name
		else:
			var thing := player.nearest_interactable()
			if thing:
				text = "[%s]  %s" % [Prefs.binding_text(&"interact"), thing.call(&"get_interact_text")]
	_prompt_label.visible = text != ""
	_prompt_label.text = text


## Small frames for everyone else in the party: name, health, down/dead.
func _update_party() -> void:
	var others: Array[Player] = []
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and p != player:
			others.append(p)
	while _party_box.get_child_count() < others.size():
		_party_box.add_child(_make_party_frame())
	for i in _party_box.get_child_count():
		var frame := _party_box.get_child(i) as Control
		frame.visible = i < others.size()
		if not frame.visible:
			continue
		var p := others[i]
		var label := frame.get_child(0) as Label
		var bar := frame.get_child(1) as ResourceBar
		var status := ""
		if p.is_downed():
			status = "  DOWN %ds" % ceili(p.bleed_time_left())
		elif p.is_dead():
			status = "  dead"
		label.text = p.player_name + status
		label.modulate = Color(1.0, 0.55, 0.45) if p.is_out_of_fight() else Color(1, 1, 1)
		bar.set_values(p.health, p.max_health())


func _make_party_frame() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(_make_label(16))
	var bar := ResourceBar.new()
	bar.pixels_per_point = 1.6
	bar.custom_minimum_size = Vector2(160, 8)
	bar.fill_color = Color(0.58, 0.07, 0.06)
	box.add_child(bar)
	return box


func _on_resource_changed(current: float, maximum: float) -> void:
	var c := player.stats.class_data if player else null
	if c and c.resource_kind == ClassData.ResourceKind.TALLY:
		# Notches, not a bar.
		var marks := ""
		for i in roundi(maximum):
			marks += "| " if i < roundi(current) else ". "
		_resource_label.text = "%s  %s" % [c.resource_label, marks]
		_resource_bar.visible = false
	else:
		_resource_bar.visible = true
		_resource_bar.set_values(current, maximum)
		_resource_label.text = "%s  %d" % [c.resource_label if c else "", roundi(current)]


## A big message in the middle of the screen for a few seconds.
func show_banner(text: String, seconds := 4.0) -> void:
	if _map_panel.visible:
		_map_panel.say(text.replace("\n", "  "))
		return
	_banner.text = text
	_banner_time = seconds


func _on_leveled_up(new_level: int) -> void:
	var text := "Level %d" % new_level
	for a in player.stats.abilities():
		if a.unlock_level == new_level:
			text += ("\nYou can now learn %s" if player.stats.skill_for(a) else "\nNew ability: %s") % a.display_name
	if player.stats.skill_points_total() > 0:
		text += "\nSkill points! Press %s" % Prefs.binding_text(&"talents")
	if new_level % CharacterStats.PROGRESSION.levels_per_talent_point == 0:
		text += "\nTalent point! See Talents in the menu"
	if new_level == Subclasses.CHOOSE_LEVEL and player.stats.subclass == null:
		text += "\nChoose your path: rest at any shrine"
	_banner.text = text
	_banner_time = 4.0


# --- The menu book: Character, Inventory, Map, Talents, Quests, System tabs ----------

## Inside the book the D-pad moves the cursor, so it doesn't jump to the map or talents.
func _book_shortcut_ok(event: InputEvent) -> bool:
	return not (_book.visible and event is InputEventJoypadButton)


## T opens the path's skill tree, or the class talents while there is no path to follow yet.
## Pressed on either of the two pages, it closes the book.
func _skill_page() -> String:
	if _book.visible and _book.page in ["talents", "skills"]:
		return _book.page
	return "skills" if player.stats.level >= Subclasses.CHOOSE_LEVEL else "talents"


func _toggle_book(page: String) -> void:
	if _book.visible and _book.page == page:
		_close_panels()
		return
	if page == "map" and player.zone() == null:
		show_banner("No map here", 2.0)
		return
	_show_book_page(page)


## Open the book on a page. Map, Talents and System are the existing panels laid
## over the book's backdrop, under its tab bar.
func _show_book_page(page: String) -> void:
	if not _book.visible:
		_close_panels()
		_book.open(player, page)
	else:
		if _talents.visible:
			_talents.toggle()
		_map_panel.close()
		if _settings_panel.visible:
			_settings_panel.close_panel()
		_menu.visible = false
		_book.set_page(page)
	match page:
		"talents":
			_talents.open_page("class")
		"skills":
			_talents.open_page("path")
		"map":
			if player.zone():
				_map_panel.open(player)
			else:
				show_banner("No map here", 2.0)
		"system":
			_menu.visible = true
			(_menu.find_child("Resume", true, false) as Button).grab_focus()


## A page's own panel was closed with its own button: close the book with it.
func _sync_book() -> void:
	if not _book.visible:
		return
	match _book.page:
		"talents", "skills":
			if not _talents.visible:
				_book.close()
		"map":
			if not _map_panel.visible and player and player.zone():
				_book.close()
		"system":
			if not _menu.visible and not _settings_panel.visible:
				_book.close()


# --- Menus: inventory, shrine, merchants, bank, loot rolls -------------------------

func _any_panel_open() -> bool:
	return _book.visible or _shop_panel.visible or _bank_panel.visible \
			or _shrine_menu.visible or _talents.visible or _map_panel.visible or _subclass_panel.visible or _settings_panel.visible or _camp_panel.visible


func _close_panels() -> void:
	_book.close()
	_shop_panel.close()
	_bank_panel.close()
	_shrine_menu.visible = false
	_map_panel.close()
	_subclass_panel.close_panel()
	_camp_panel.close_panel()
	_settings_panel.close_panel()  # (Esc leaves settings and the menu together)
	_menu.visible = false
	if _talents.visible:
		_talents.toggle()


func _on_menu_requested(kind: StringName, source: Node) -> void:
	_close_panels()
	match kind:
		&"shrine":
			_shrine_source = source
			_path_button.visible = player.stats.can_choose_subclass()
			_camp_button.visible = source is Camp
			_shrine_menu.visible = true
			(_shrine_menu.find_child("Rest", true, false) as Button).grab_focus()
		&"shop":
			_shop_panel.open(player, source as Vendor)


func _shrine_camp() -> void:
	var camp := _shrine_source as Camp
	_close_panels()
	if camp:
		_camp_panel.open(player, camp)


func _shrine_path() -> void:
	_close_panels()
	_subclass_panel.open(player)


func _shrine_rest() -> void:
	if _shrine_source and is_instance_valid(_shrine_source):
		_shrine_source.call(&"rest", player)
	_close_panels()


func _shrine_travel() -> void:
	_close_panels()
	if player.zone() == null:
		show_banner("No map here")
		return
	_map_panel.open(player, true)


func _on_travel_chosen(shrine: Shrine) -> void:
	var why := player.travel_to(shrine)
	if why != "":
		show_banner(why)
		return
	_close_panels()
	show_banner(shrine.shrine_name)


## A shrine in another zone, picked on the map: the party travels there.
func _on_zone_travel_chosen(zone_id: String, shrine_id: String) -> void:
	var why := player.travel_to_zone_shrine(zone_id, shrine_id)
	if why != "":
		show_banner(why)
		return
	_close_panels()


func _on_shrine_discovered(shrine_name: String) -> void:
	Audio.sfx(&"shrine_found")
	show_banner("Shrine found: %s\nRest at any shrine to travel here" % shrine_name)


func _shrine_bank() -> void:
	_close_panels()
	_bank_panel.open(player)


## A Need / Greed / Pass pop-up for a drop (30 s to answer).
func _on_roll_offered(drop_id: int, item: ItemInstance, seconds: float) -> void:
	Audio.sfx(&"roll_offer")
	var box := PanelContainer.new()
	box.name = "Roll%d" % drop_id
	var v := VBoxContainer.new()
	box.add_child(v)
	var title := Label.new()
	title.text = "%s  (%s, ilvl %d)" % [item.display_name(), ItemInstance.RARITY_NAMES[item.rarity], item.ilvl]
	title.modulate = item.color()
	v.add_child(title)
	var detail := Label.new()
	detail.text = "\n".join(item.describe().slice(1, 6))
	detail.add_theme_font_size_override("font_size", 13)
	v.add_child(detail)
	var row := HBoxContainer.new()
	v.add_child(row)
	for c in [["Need", Loot.Choice.NEED], ["Greed", Loot.Choice.GREED], ["Pass", Loot.Choice.PASS]]:
		var b := Button.new()
		b.text = c[0]
		b.pressed.connect(func() -> void:
			Loot.choose(drop_id, c[1])
			box.queue_free())
		row.add_child(b)
	var timer := ProgressBar.new()
	timer.show_percentage = false
	timer.custom_minimum_size = Vector2(0, 6)
	timer.max_value = seconds
	timer.value = seconds
	v.add_child(timer)
	var tw := timer.create_tween()
	tw.tween_property(timer, "value", 0.0, seconds)
	tw.tween_callback(box.queue_free)
	_roll_box.add_child(box)


func _on_roll_closed(drop_id: int) -> void:
	var box := _roll_box.get_node_or_null("Roll%d" % drop_id)
	if box:
		box.queue_free()


func _on_flasks_changed(current: int, maximum: int) -> void:
	_flask_label.text = "Flasks  %d / %d" % [current, maximum]
	_flask_label.modulate = Color(1, 1, 1) if current > 0 else Color(0.6, 0.4, 0.4)


func _debug_text() -> String:
	var p := player
	var tier_names := ["light", "medium", "heavy", "OVERLOADED"]
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	var lines := PackedStringArray([
		"State: %s%s" % [p.state_name(), "  (sprinting)" if p.is_sprinting else ("  (crouching)" if p.is_crouching else ("  (walking)" if p.is_walking else ""))],
		"Speed: %.1f m/s" % speed,
		"Health: %d / %d    Stamina: %d / %d" % [p.health, p.max_health(), p.stamina, p.max_stamina()],
		"Equip load: %d%% (%s)   [F3 to change]" % [roundi(p.equip_load * 100.0), tier_names[p.load_tier()]],
		"Invincible: %s    Blocking: %s%s" % ["YES" if p.is_invulnerable() else "no", "yes" if p.is_blocking else "no", "  (PARRY WINDOW)" if p.is_parrying() else ""],
		"Last fall: %.1f m" % p.last_fall_height,
		"Lock target: %s" % (p.targeting.target.name if p.targeting.has_target() else "none"),
		"Network: %s, %d player(s), ping n/a" % [["offline", "hosting", "joined"][Net.mode], get_tree().get_nodes_in_group(&"player").size()],
		"FPS: %d" % Engine.get_frames_per_second(),
	])
	return "\n".join(lines)


func _on_died() -> void:
	_death_fade = 0.0
	_death_label.modulate.a = 0.0
	_death_label.visible = true


func _on_respawned() -> void:
	_death_label.visible = false


# --- Chat ---------------------------------------------------------------------

func _open_chat() -> void:
	Net.typing = true
	_chat_edit.visible = true
	_chat_edit.text = ""
	_chat_edit.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_chat() -> void:
	Net.typing = false
	_chat_edit.release_focus()
	_chat_edit.visible = false
	_chat_timer = CHAT_FADE_TIME
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_chat_submitted(text: String) -> void:
	Net.send_chat(text)
	_close_chat()


func _on_chat_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close_chat()
		_chat_edit.accept_event()


func _on_chat(sender: String, text: String, is_system: bool) -> void:
	_chat_lines.append(("* " + text) if is_system else "%s: %s" % [sender, text])
	while _chat_lines.size() > CHAT_LINES:
		_chat_lines.pop_front()
	_chat_log.text = "\n".join(_chat_lines)
	_chat_timer = CHAT_FADE_TIME


# --- Marker and enemy bars ----------------------------------------------------

func _draw_marker() -> void:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var cam := player.camera_rig.camera
	# Small crosshair: where thrown abilities (Kindle, lanterns...) will land.
	var center := _marker.size * 0.5
	_marker.draw_circle(center, 2.5, Color(0, 0, 0, 0.5))
	_marker.draw_circle(center, 1.5, Color(1, 1, 1, 0.7))
	_draw_boss_bar()
	_draw_raid_status()
	_draw_enemy_tags(cam)
	# Off balance and close enough: a bright diamond says "strike now for a critical".
	for n in get_tree().get_nodes_in_group(&"hittable"):
		var e := n as Node3D
		if e == null or not e.has_method(&"can_be_riposted") or not e.call(&"can_be_riposted"):
			continue
		var at: Vector3 = e.call(&"get_lock_point")
		if cam.is_position_behind(at) or player.global_position.distance_to(e.global_position) > 12.0:
			continue
		var c := cam.unproject_position(at)
		var s := 9.0 * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.02))
		var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
		_marker.draw_colored_polygon(pts, Color(1.0, 0.82, 0.35, 0.9))
		pts.append(pts[0])
		_marker.draw_polyline(pts, Color(0.2, 0.05, 0.0, 0.9), 1.5)
	if not player.targeting.has_target():
		return
	var point := player.targeting.target_point()
	if cam.is_position_behind(point):
		return
	var pos := cam.unproject_position(point)
	_marker.draw_circle(pos, 7.0, Color(0, 0, 0, 0.6))
	_marker.draw_circle(pos, 4.5, Color(0.95, 0.9, 0.8, 0.95))


## Follows every enemy's health, seen or not, so a bar always drains from where it
## really was. "at" is the far end of the light red part (a share of the bar).
func _update_health_trails(delta: float) -> void:
	var next := {}
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null:
			continue
		var id := e.get_instance_id()
		var ratio := clampf(e.health_ratio(), 0.0, 1.0) if e.state != Enemy.State.DEAD else 0.0
		var t: Dictionary = _trails.get(id, {"at": ratio, "last": ratio, "wait": 0.0, "speed": TRAIL_SPEED})
		if ratio < float(t.last):
			t.wait = TRAIL_HOLD
			t.speed = maxf(TRAIL_SPEED, (float(t.at) - ratio) * 3.0)
		t.last = ratio
		if ratio >= float(t.at):
			t.at = ratio
		elif float(t.wait) > 0.0:
			t.wait = float(t.wait) - delta
		else:
			t.at = move_toward(float(t.at), ratio, float(t.speed) * delta)
		next[id] = t
	_trails = next


func _trail_of(e: Enemy) -> float:
	var t: Dictionary = _trails.get(e.get_instance_id(), {})
	return float(t.get("at", 0.0))


## Over every enemy's head: its name, and once you have hit it (or locked on) its
## health bar. A bar that has been hit also shows the hit points left.
func _draw_enemy_tags(cam: Camera3D) -> void:
	var font: Font = ThemeDB.fallback_font
	var space := cam.get_world_3d().direct_space_state
	var skip := Enemy.see_through(get_tree())
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null:
			continue
		# A killing blow still drains the bar before it goes.
		var dead := not e.can_be_locked()
		var trail := _trail_of(e)
		if dead and trail <= 0.0:
			continue
		var at := e.bar_point()
		var distance := cam.global_position.distance_to(at)
		if distance > TAG_RANGE or cam.is_position_behind(at):
			continue
		# Not through walls or hills.
		var sight := PhysicsRayQueryParameters3D.create(cam.global_position, at, 1, skip)
		if not space.intersect_ray(sight).is_empty():
			continue
		var fade := clampf((TAG_RANGE - distance) / 6.0, 0.0, 1.0)
		var p := cam.unproject_position(at)
		var hurt := e.wants_health_bar() or dead
		if CombatFx.show_enemy_health_bars and (hurt or player.targeting.target == e):
			var w := 120.0
			var h := 16.0 if hurt else 7.0
			var r := Rect2(p - Vector2(w * 0.5, 0), Vector2(w, h))
			_marker.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.8))
			var left := 0.0 if dead else clampf(e.health_ratio(), 0.0, 1.0)
			_marker.draw_rect(Rect2(r.position, Vector2(w * trail, h)), TRAIL_COLOR)
			_marker.draw_rect(Rect2(r.position, Vector2(w * left, h)), Color(0.62, 0.08, 0.06))
			if hurt and not dead:
				# never "0" while it still stands
				var points := "%d / %d" % [maxi(ceili(e.health), 1), ceili(e.max_health)]
				_draw_tag_text(font, p + Vector2(0, 13), points, 14, Color(1, 1, 1))
			if not dead:
				_draw_balance(Rect2(r.position + Vector2(0, h + 3), Vector2(w, 4)), e.balance_ratio())
		var color := Color(0.95, 0.8, 0.45) if e.is_named() else Color(0.93, 0.9, 0.83)
		_draw_tag_text(font, p + Vector2(0, -6), e.display_name(), 8, Color(color, fade))


## Outlined text centred on `at` (its baseline).
func _draw_tag_text(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := (at - Vector2(width * 0.5, 0)).round()
	_marker.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2 if size <= 8 else 4, Color(0, 0, 0, 0.85 * color.a))
	_marker.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## The camp: raid messages, and a strength bar at the top while a raid is on.
func _draw_raid_status() -> void:
	if _camp == null or not is_instance_valid(_camp):
		_camp = get_tree().get_first_node_in_group(&"camp") as Camp
		if _camp and _camp.raids:
			_camp.raids.message.connect(func(text: String) -> void: show_banner(text, 6.0))
		return
	var raids := _camp.raids
	if raids == null or not raids.active:
		return
	if _camp.global_position.distance_to(player.global_position) > 160.0:
		return
	var size := _marker.size
	var w := minf(size.x * 0.34, 480.0)
	var r := Rect2(Vector2((size.x - w) * 0.5, 64.0), Vector2(w, 10))
	var strength := clampf(raids.strength / 100.0, 0.0, 1.0)
	_marker.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.85))
	_marker.draw_rect(r, Color(0.1, 0.1, 0.07))
	_marker.draw_rect(Rect2(r.position, Vector2(w * strength, r.size.y)), Color(0.85, 0.65, 0.2).lerp(Color(0.8, 0.15, 0.1), 1.0 - strength))
	var font: Font = ThemeDB.fallback_font
	var label := "The camp is raided: %d raider%s left" % [raids.raiders_left(), "" if raids.raiders_left() == 1 else "s"]
	var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_marker.draw_string(font, Vector2((size.x - tw) * 0.5 + 1, r.position.y - 6 + 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0, 0, 0, 0.9))
	_marker.draw_string(font, Vector2((size.x - tw) * 0.5, r.position.y - 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.93, 0.8, 0.55))


## Balance lost, as a bar that grows out from the middle: amber, then white-hot near breaking.
func _draw_balance(r: Rect2, ratio: float) -> void:
	if ratio <= 0.02:
		return
	ratio = clampf(ratio, 0.0, 1.0)
	_marker.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.7))
	var fill := r.size.x * ratio
	var col := Color(0.85, 0.55, 0.15).lerp(Color(1.0, 0.93, 0.7), clampf((ratio - 0.6) / 0.4, 0.0, 1.0))
	_marker.draw_rect(Rect2(r.position + Vector2((r.size.x - fill) * 0.5, 0), Vector2(fill, r.size.y)), col)


## The boss bar at the top of the screen while a boss is fighting you (the hotbar
## covers the bottom). Sits above the centre banner (y 120).
func _draw_boss_bar() -> void:
	for n in get_tree().get_nodes_in_group(&"bosses"):
		var b := n as Enemy
		if b == null or not b.net_engaged or b.state == Enemy.State.DEAD:
			continue
		if b.global_position.distance_to(player.global_position) > 70.0:
			continue
		var size := _marker.size
		var w := minf(size.x * 0.5, 720.0)
		var r := Rect2(Vector2((size.x - w) * 0.5, 52.0), Vector2(w, 12))
		_marker.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.85))
		_marker.draw_rect(r, Color(0.14, 0.03, 0.03))
		_marker.draw_rect(Rect2(r.position, Vector2(w * _trail_of(b), r.size.y)), TRAIL_COLOR)
		_marker.draw_rect(Rect2(r.position, Vector2(w * clampf(b.health_ratio(), 0.0, 1.0), r.size.y)), Color(0.66, 0.1, 0.07))
		if b.data.phase2_at > 0.0:
			_marker.draw_rect(Rect2(r.position + Vector2(w * b.data.phase2_at - 1.0, -2.0), Vector2(2, r.size.y + 4.0)), Color(0.9, 0.8, 0.5, 0.8))
		_draw_balance(Rect2(r.position + Vector2(w * 0.2, 17), Vector2(w * 0.6, 5)), b.balance_ratio())
		var font: Font = ThemeDB.fallback_font
		var label: String = b.data.display_name
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_marker.draw_string(font, Vector2((size.x - tw) * 0.5 + 1, r.position.y - 6 + 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0, 0, 0, 0.9))
		_marker.draw_string(font, Vector2((size.x - tw) * 0.5, r.position.y - 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.93, 0.85, 0.65))
		return


# --- Building the screen ------------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_marker = Control.new()
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(_draw_marker)
	root.add_child(_marker)

	_eye = StealthEyeScript.new()
	_eye.position = Vector2(40, 2)
	_eye.visible = false
	root.add_child(_eye)

	var bars := VBoxContainer.new()
	bars.position = Vector2(40, 36)
	bars.add_theme_constant_override("separation", 6)
	root.add_child(bars)

	_health_bar = ResourceBar.new()
	_health_bar.custom_minimum_size = Vector2(300, 14)
	_health_bar.pixels_per_point = 2.2
	_health_bar.fill_color = Color(0.58, 0.07, 0.06)
	bars.add_child(_health_bar)

	_stamina_bar = ResourceBar.new()
	_stamina_bar.custom_minimum_size = Vector2(300, 9)
	_stamina_bar.pixels_per_point = 2.5
	_stamina_bar.fill_color = Color(0.3, 0.52, 0.2)
	_stamina_bar.chip_color = Color(0.75, 0.7, 0.35)
	bars.add_child(_stamina_bar)

	_resource_bar = ResourceBar.new()
	_resource_bar.custom_minimum_size = Vector2(300, 8)
	_resource_bar.pixels_per_point = 3.0
	bars.add_child(_resource_bar)

	_resource_label = _make_label(16)
	bars.add_child(_resource_label)

	_flask_label = _make_label(18)
	bars.add_child(_flask_label)

	_level_label = _make_label(16)
	bars.add_child(_level_label)

	_xp_bar = ResourceBar.new()
	_xp_bar.custom_minimum_size = Vector2(300, 5)
	_xp_bar.pixels_per_point = 0.0
	_xp_bar.fill_color = Color(0.55, 0.45, 0.85)
	_xp_bar.chip_color = Color(0.55, 0.45, 0.85)
	bars.add_child(_xp_bar)

	_hotbar = Hotbar.new()
	_place(_hotbar, Control.PRESET_CENTER_BOTTOM, Rect2(-224, -110, 448, 90))
	root.add_child(_hotbar)

	_banner = _make_label(40)
	_banner.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	_place(_banner, Control.PRESET_CENTER_TOP, Rect2(-500, 120, 1000, 160))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	root.add_child(_banner)

	_party_box = VBoxContainer.new()
	_party_box.position = Vector2(40, 290)
	_party_box.add_theme_constant_override("separation", 8)
	root.add_child(_party_box)

	_chat_log = _make_label(17)
	_place(_chat_log, Control.PRESET_BOTTOM_LEFT, Rect2(40, -330, 640, 220))
	_chat_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_chat_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_chat_log)

	_chat_edit = LineEdit.new()
	_place(_chat_edit, Control.PRESET_BOTTOM_LEFT, Rect2(40, -100, 640, 36))
	_chat_edit.placeholder_text = "Say something (Enter to send, Esc to cancel)"
	_chat_edit.max_length = 200
	_chat_edit.visible = false
	_chat_edit.text_submitted.connect(_on_chat_submitted)
	_chat_edit.gui_input.connect(_on_chat_input)
	root.add_child(_chat_edit)

	_prompt_label = _make_label(24)
	_place(_prompt_label, Control.PRESET_CENTER_BOTTOM, Rect2(-400, -140, 800, 40))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	root.add_child(_prompt_label)

	_down_label = _make_label(30)
	_down_label.add_theme_color_override("font_color", Color(0.9, 0.35, 0.3))
	_place(_down_label, Control.PRESET_CENTER, Rect2(-500, 80, 1000, 100))
	_down_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_down_label.visible = false
	root.add_child(_down_label)

	_debug_label = _make_label(18)
	_place(_debug_label, Control.PRESET_BOTTOM_RIGHT, Rect2(-640, -280, 600, 240))
	_debug_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_debug_label.visible = false
	root.add_child(_debug_label)

	_help_label = _make_label(18)
	_help_label.text = HELP_TEXT if OS.is_debug_build() else HELP_TEXT.split("\nTEST KEYS")[0] + "\nH: enemy health bars on/off    N: damage numbers on/off"
	_place(_help_label, Control.PRESET_TOP_RIGHT, Rect2(-720, 36, 680, 640))
	_help_label.visible = false
	root.add_child(_help_label)

	_hint_label = _make_label(18)
	_hint_label.text = "F1: controls"
	_place(_hint_label, Control.PRESET_TOP_RIGHT, Rect2(-240, 36, 200, 30))
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_hint_label)

	_death_label = _make_label(64)
	_death_label.text = "Your light goes out"
	var death_sub := _make_label(22)
	death_sub.text = "You kept your 3 most valuable things. Everything else lies where you fell.\nRecover it before you die again, or it's gone for good."
	death_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_sub.offset_top = 110
	death_sub.offset_bottom = 200
	_death_label.add_child(death_sub)
	_death_label.add_theme_color_override("font_color", Color(0.6, 0.08, 0.06))
	_place(_death_label, Control.PRESET_CENTER, Rect2(-500, -60, 1000, 120))
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_label.visible = false
	root.add_child(_death_label)

	_menu = PanelContainer.new()
	_place(_menu, Control.PRESET_CENTER, Rect2(-180, -100, 360, 200))
	_menu.visible = false
	var menu_box := VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 12)
	_menu.add_child(menu_box)
	var resume := Button.new()
	resume.name = "Resume"
	resume.text = "Resume"
	resume.custom_minimum_size = Vector2(0, 44)
	resume.pressed.connect(func() -> void:
		_menu.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	menu_box.add_child(resume)
	var settings := Button.new()
	settings.name = "Settings"
	settings.text = "Settings"
	settings.custom_minimum_size = Vector2(0, 44)
	settings.pressed.connect(func() -> void:
		_menu.visible = false
		_settings_panel.open())
	menu_box.add_child(settings)
	var leave := Button.new()
	leave.text = "Leave game" if Net.mode != Net.Mode.HOST else "Close game (everyone leaves)"
	leave.custom_minimum_size = Vector2(0, 44)
	leave.pressed.connect(func() -> void: Net.leave())
	menu_box.add_child(leave)
	root.add_child(_menu)
	# The book sits under the menu, map and talent panels, which open on top of it.
	_book = CharacterScreen.new()
	_book.page_requested.connect(_show_book_page)
	_book.close_requested.connect(_close_panels)
	root.add_child(_book)
	root.move_child(_book, _menu.get_index())

	_shop_panel = ShopPanel.new()
	_shop_panel.close_requested.connect(_close_panels)
	root.add_child(_shop_panel)
	_bank_panel = BankPanel.new()
	_place(_bank_panel, Control.PRESET_CENTER, Rect2(-560, -280, 1120, 560))
	root.add_child(_bank_panel)

	_shrine_menu = PanelContainer.new()
	_place(_shrine_menu, Control.PRESET_CENTER, Rect2(-150, -180, 300, 360))
	_shrine_menu.visible = false
	var shrine_box := VBoxContainer.new()
	shrine_box.add_theme_constant_override("separation", 10)
	_shrine_menu.add_child(shrine_box)
	for entry in [["Rest", _shrine_rest], ["Travel", _shrine_travel], ["Bank", _shrine_bank], ["Camp", _shrine_camp], ["Path", _shrine_path], ["Close", _close_panels]]:
		var b := Button.new()
		b.name = entry[0]
		b.text = "Choose your path" if entry[0] == "Path" else entry[0]
		if entry[0] == "Camp":
			_camp_button = b
			b.text = "Camp upgrades"
			b.visible = false
		if entry[0] == "Path":
			_path_button = b
			b.visible = false
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(entry[1])
		shrine_box.add_child(b)
	root.add_child(_shrine_menu)

	_map_panel = MapPanel.new()
	_place(_map_panel, Control.PRESET_CENTER, Rect2(-440, -350, 880, 700))
	_map_panel.travel_chosen.connect(_on_travel_chosen)
	_map_panel.zone_travel_chosen.connect(_on_zone_travel_chosen)
	root.add_child(_map_panel)

	_roll_box = VBoxContainer.new()
	_place(_roll_box, Control.PRESET_CENTER_RIGHT, Rect2(-400, -200, 360, 400))
	_roll_box.add_theme_constant_override("separation", 8)
	root.add_child(_roll_box)

	_money_label = _make_label(16)
	_money_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	bars.add_child(_money_label)

	# Buffs and debuffs (Iron Resolve, slowed, poisoned...): icons with seconds left.
	_status_icons = StatusIcons.new()
	bars.add_child(_status_icons)

	_talents = TalentPanel.new()
	_place(_talents, Control.PRESET_CENTER, Rect2(-770, -425, 1540, 880))
	root.add_child(_talents)

	_camp_panel = CampPanel.new()
	_place(_camp_panel, Control.PRESET_CENTER, Rect2(-330, -250, 660, 500))
	_camp_panel.closed.connect(func() -> void: _shrine_menu.visible = true)
	root.add_child(_camp_panel)

	_settings_panel = SettingsPanel.new()
	_place(_settings_panel, Control.PRESET_CENTER, Rect2(-380, -330, 760, 660))
	_settings_panel.closed.connect(func() -> void:
		_menu.visible = true
		(_menu.find_child("Resume", true, false) as Button).grab_focus())
	root.add_child(_settings_panel)

	_subclass_panel = SubclassPanel.new()
	_place(_subclass_panel, Control.PRESET_CENTER, Rect2(-760, -360, 1520, 720))
	_subclass_panel.chosen.connect(func(_id: StringName) -> void:
		var s := player.stats
		if s.skill_points_free() > 0:
			show_banner("You follow the path of the %s\n%d skill point%s to spend: press %s" % [s.subclass.display_name,
					s.skill_points_free(), "" if s.skill_points_free() == 1 else "s", Prefs.binding_text(&"talents")])
		else:
			show_banner("You follow the path of the %s\nNew abilities are on your hotbar" % s.subclass.display_name))
	root.add_child(_subclass_panel)

	# The panels that open as book pages share the book's gold-and-serif look.
	for page_panel: Control in [_talents, _map_panel, _menu, _settings_panel]:
		page_panel.theme = UiStyle.theme()

	# Panels rustle open and shut (a book for the inventory, talents and map).
	for panel: Control in [_book, _shop_panel, _bank_panel, _shrine_menu, _menu, _talents, _map_panel, _subclass_panel, _settings_panel, _camp_panel]:
		panel.visibility_changed.connect(func() -> void:
			if is_inside_tree():
				Audio.sfx(&"ui_open" if panel.visible else &"ui_close"))


## Pin a control to a screen corner (or the center), offset by `rect`.
func _place(c: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = rect.position.x
	c.offset_top = rect.position.y
	c.offset_right = rect.position.x + rect.size.x
	c.offset_bottom = rect.position.y + rect.size.y


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.9, 0.87, 0.8))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Timing cues on the stamina bar: a pale outline when Steady is ready, bright when it lands.
func _on_tempo_cue(kind: StringName) -> void:
	match kind:
		&"window":
			_stamina_bar.flash(Color(0.7, 0.85, 1.0, 0.7), player.tuning.tempo_window)
		&"steady":
			_stamina_bar.flash(Color(0.85, 0.95, 1.0, 1.0), 0.35)
		&"evaded":
			_stamina_bar.flash(Color(1.0, 1.0, 1.0, 1.0), 0.45)
