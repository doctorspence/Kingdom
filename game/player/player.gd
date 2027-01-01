class_name Player
extends CharacterBody3D
## The player character: movement, rolling, jumping, stamina, health, falls,
## attacks, blocking, parrying, flasks, class abilities and taking hits.
##
## Movement numbers come from data/balance/player_tuning.tres; class, weapon
## and ability numbers from the files in data/.
## The character is in one "state" at a time:
##   MOVE        on the ground: walk, run, sprint, block
##   AIR         jumping or falling
##   ROLL        dodge roll (invincible for the first part)
##   LANDING     stumbling after a hard landing
##   ATTACK      swinging (also ripostes and strike abilities)
##   DRINK       drinking a flask
##   CAST        using a class ability (shouts, throws, charges...)
##   CLIMB       on a ladder
##   STAGGER     knocked off balance by a hit
##   GUARD_BREAK shield knocked aside after running out of stamina
##   DOWNED      at 0 health in co-op: crawling, bleeding out, waiting for a revive
##   DEAD        waiting to respawn
##
## Multiplayer: each player's own game runs their character ("authority") and
## shares its position, animation and health. Everyone else's copy of that
## character is a "proxy" that just mirrors what it's told.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
## Stamina ran out (true) or came back past PlayerTuning.exhaustion_recover (false). The HUD blinks the bar.
signal exhausted_changed(exhausted: bool)
## A roll, guard or sprinting attack was refused for lack of stamina (the HUD nudges the bar).
signal stamina_refused
## Timing cues for the HUD: &"window" (tap guard now for Steady), &"steady" (it worked), &"evaded" (perfect dodge).
signal tempo_cue(kind: StringName)
signal flasks_changed(current: int, maximum: int)
signal leveled_up(level: int)
signal died
signal respawned
## A shrine, merchant or similar wants a menu opened (the HUD shows it).
signal menu_requested(kind: StringName, source: Node)
## Something gained: "xp", "coins", "souls" (how much), or "item" (`what` = the ItemInstance). The HUD lists them.
signal rewarded(kind: StringName, amount: int, what: ItemInstance)
## You found a shrine for the first time (in this world).
signal shrine_discovered(shrine_name: String)

enum State { MOVE, AIR, ROLL, LANDING, ATTACK, DRINK, CAST, CLIMB, STAGGER, GUARD_BREAK, DOWNED, DEAD }

const RESPAWN_DELAY := 3.0
## Below this height you've fallen out of the world.
const KILL_HEIGHT := -60.0
## Attacking this far above the ground (meters) while falling is a plunge.
const PLUNGE_HEIGHT := 2.5

const INTERACT_RANGE := 2.2
## You keep this many of your most valuable items when you die.
const KEEP_ON_DEATH := 3
const FISTS: WeaponData = preload("res://data/weapons/weapon_fists.tres")
const ARROW_SCRIPT := preload("res://game/items/arrow.gd")
const BladeTrace := preload("res://game/combat/gore/blade_trace.gd")
## Your character is saved this often (seconds), and when you rest, level up or leave.
const AUTOSAVE_INTERVAL := 300.0
## Debug weights F3 adds on top of your gear (share of capacity).
const TEST_EXTRA_LOADS := [0.0, 0.3, 0.6, 1.0]
## The legendary "cheat death" effect can only save you this often (seconds).
const CHEAT_DEATH_COOLDOWN := 120.0
## The map clears this far around you as you explore (meters).
const EXPLORE_RADIUS := 45.0
## You find a shrine when you come this close to it.
const SHRINE_FIND_RANGE := 14.0

@export var tuning: PlayerTuning = preload("res://data/balance/player_tuning.tres")
## Used when no class was picked (e.g. running a test map straight from the editor).
@export var default_class: ClassData = preload("res://data/classes/class_bulwark.tres")
## Gear weight Ã· carrying capacity. Phase 6 will compute this from your gear.
@export var equip_load := 0.2

## Behind the travel screen, waiting for a zone to load (Net.wait_for_zone): you stand still and nothing can hurt you.
var travelling := false
var weapon: WeaponData
## Everything you carry: gear, backpack, bank, coins, souls.
var inventory := Inventory.new()
## Your explored map, found shrines and last shrine, per world (saved).
var exploration := Exploration.new()
var shield: ShieldData
var stats: CharacterStats
var effects := Effects.new()

var state := State.MOVE
var health := 100.0
var stamina := 100.0
var flasks := 4
var is_sprinting := false
var is_walking := false
## Crouched (toggle with the crouch key). Quiet and slow; see seen_mult() and heard_mult().
var is_crouching := false
## Set when you swing from a crouch; you drop back into the crouch after it only if nothing was hit.
var _recrouch := false
var _attack_landed := false
var is_blocking := false
## Show debug visuals (invincibility tint). The HUD's F2 toggles this.
var show_debug := false
var last_fall_height := 0.0

var _state_time := 0.0
var _iframe_timer := 0.0
var _regen_cooldown := 0.0
## Stamina hit 0 and hasn't come back to exhaustion_recover yet: no rolls, guard or sprinting attacks.
var exhausted := false
## The current attack is a sprinting light / heavy attack; its run speed fading into the strike.
var _sprint_attack := false
var _sprint_carry := 0.0
var _sprint_carry_left := 0.0
var _sprint_carry_time := 0.0
var _sprint_attack_cd := 0.0
## The last blow charged to the guard (one attack is only ever charged once).
var _last_block_attacker: Object
var _last_block_attack: Object
var _last_block_at := -99.0
var _sprint_locked := false
const GroundMotor := preload("res://game/player/ground_motor.gd")
var _jump_left := 0.0
var _leaning_on := Vector3.ZERO  # the wall or trunk touched last tick (GroundMotor.glide)
var _off_floor_time := 0.0
var _fall_peak_y := 0.0
var _jumped := false
var _roll_dir := Vector3.FORWARD
var _roll_duration := 0.6
var _roll_distance := 3.5
var _since_roll := 99.0
var _roll_backward := false
var _air_attack := false
var _plunging := false
var _buffered := &""
var _buffer_timer := 0.0
var _dodge_held := -1.0
## Last input was a gamepad: the stick runs by itself instead of needing shift.
var _using_pad := false
## Shift / gamepad B held past the roll tap: sprinting (tests may set it to fake the key).
var _sprint_held := false
var _spawn: Transform3D
# Combat
var _attack := AttackRunner.new()
var _pose := preload("res://game/characters/duel_pose.gd").new()
var _combo_index := 0
## A light swing just played out: a light press before this runs down carries on the combo.
var _combo_keep := 0.0
var _combo_next := 0
var _charge := 0.0
var _charging := false
var _strike_heading := Vector3.ZERO
var _swing_cued := false
var _pad_id := -1
var last_damage_dealt := 0.0
var _counter_left := 0.0
var _counter_strike := false
var _perfect_guard := false
var _counter_source: Node3D
var _is_riposte := false
var _riposte_victim: Node3D
var _poise := 30.0
var _poise_timer := 0.0
var _hitstop := 0.0
var _block_started := -99.0
var _clock := 0.0
## Timing and rhythm (see PlayerTuning "Timing and rhythm").
var _deflect_window := 0.15
var _last_guard_press := -99.0
var _guard_spam := 0
var _guard_pressed_at := -99.0
var _guard_react := 0.0
var _tempo_open_at := -99.0
var _tempo_spent := 0.0
var _tempo_used := true
var _evade_timer := 0.0
var _evaded_this_roll := false
var _deflect_chain := 0
var _last_deflect_at := -99.0
var _attack_target: Node3D  # who this swing was aimed at (attack reach closes the gap to it)
var _reach_used := 0.0       # how far attack reach has stepped us in this swing
var _drink_healed := false
## Eating or drinking a potion reuses the flask drink: share of max health, how long, when the heal lands.
var _drink_frac := 0.4
var _drink_total := 1.2
var _drink_heal_at := 0.9
var _stun_time := 0.0
# Abilities
var _ability_strike: AbilityData
var _strike_hits := 0  # enemies this ability's swing has hit
var _cast: AbilityData
var _cast_from := Vector3.ZERO
var _charge_over := false
var _cast_done := false
var _cast_hits: Array[Node] = []
var _cast_dir := Vector3.FORWARD
# Co-op
var _downs := 0
var _bleed := 0.0
var _revive_target: Player
var _revive_progress := 0.0
# Gear
var _debug_load := 0.0
var _cheat_death_cd := 0.0
var _arrow_fired := false
var _last_safe_pos := Vector3.ZERO
var _died_falling := false
var _ladder: Ladder
var _climb_h := 0.0
var _terrain: ZoneTerrain

## Shared with everyone (see the Sync node in player.tscn).
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_anim := &""
var net_anim_speed := 1.0
var net_anim_count := 0
var net_state := 0
## How noisy and visible this player is for enemies: 0 normal, 1 walking or still, 2 crouch moving, 3 crouch still, 4 loud (sprint, attack, roll).
var net_stealth := 0
var net_health := 100.0
var net_max_health := 100.0
var net_bleed := 0.0
var net_class := &""
var net_body := 0
var net_color := 0
## The face from the face kit, as a short code (face_kit.gd); "" = the class look's own head.
var net_face := ""
## The clothes chosen at character creation, as a short code (style_kit.gd); "" = as the class look is made.
var net_style := ""
var net_level := 1
## The last blow this player took, for the body's reaction on every screen:
## (push x, push z, kind 0 = flesh / 1 = block, count). The push's length is its strength.
var net_react := Vector4.ZERO
var _seen_react := 0.0
## The subclass id friends see (empty = none).
var net_subclass := &""
## Item IDs in your hands (so friends see your weapon and shield).
var net_main := &""
## The weapon a hunter has of yours (Inventory.stolen): he wears it on his back.
var net_stolen := &""
var _last_foe: Enemy       # who hurt you last, and when
var _last_foe_at := -99.0
var _downed_by: Enemy
var net_off := &""
## Weapon and shield in hand (true) or put away (Z). Shared, so friends see it.
var weapons_out := true
## Worn armor item IDs (head / chest / legs), so friends see your armor too.
var net_head := &""
var net_shoulders := &""
var net_chest := &""
var net_legs := &""
var net_hands := &""
var net_feet := &""
var net_cloak := &""
## Cosmetic detail levels for head, chest and legs. Item IDs and saves are unchanged.
var net_finish := Vector3i.ZERO
var spawn_yaw := 0.0
var player_name := ""

var _name_label: Label3D
var _shown_look := ""
## Where the weapon and shield go when sheathed (CharacterModel.STOW), for what is in the hands now.
var _stow := {"r": "hip", "l": "back"}
var _placed := true
var _spawn_pos := Vector3.ZERO

@onready var model: CharacterModel = $Visual
@onready var camera_rig: PlayerCamera = $CameraRig
@onready var targeting: Targeting = $Targeting
@onready var caster: AbilityCaster = $AbilityCaster


func _enter_tree() -> void:
	# Characters are named after their owner's network id ("1" = host).
	if name.is_valid_int():
		set_multiplayer_authority(name.to_int())


func _ready() -> void:
	# Each local test and network pawn owns its settings.
	tuning = tuning.duplicate(true) as PlayerTuning
	add_to_group(&"player")
	model.combat_life = true
	model.real_gait = tuning.real_gait
	model.foot_lock = tuning.foot_lock
	model.counter_twist = tuning.counter_twist
	model.turn_lean = tuning.turn_lean
	model.run_stride = tuning.run_stride
	model.soft_landing = tuning.soft_landing
	model.inertia = tuning.inertia
	model.kinetic_chain = tuning.kinetic_chain
	model.loose_gear = tuning.loose_gear
	if is_multiplayer_authority() and model._combat_body:
		model._combat_body.set(&"duel", _pose)  # guard walk, low roll, attack variants (combat_body.gd)
	model.walk_stride_mult = tuning.walk_stride  # longer, slower steps (StrideScale)
	model.walk_relax = tuning.walk_relax  # laid-back stroll posture (StrideScale)
	_make_lantern()
	# The body itself never rotates; only the visible model turns.
	if net_pos != Vector3.ZERO:
		global_position = net_pos
		global_rotation.y = spawn_yaw
	_spawn = global_transform
	global_basis = Basis.IDENTITY
	camera_rig.follow = self
	camera_rig.tuning = tuning
	targeting.tuning = tuning
	camera_rig.targeting = targeting
	targeting.camera = camera_rig.camera
	player_name = Net.name_of(get_multiplayer_authority())
	Net.names_changed.connect(func() -> void: player_name = Net.name_of(get_multiplayer_authority()))
	_spawn_pos = net_pos
	if is_multiplayer_authority():
		var choice := Net.character
		net_class = choice.get("class", default_class.id)
		net_body = choice.get("body", 0)
		net_color = choice.get("color", 0)
		net_face = str(choice.get("face", ""))
		net_style = str(choice.get("style", ""))
		var saved := SaveSystem.load_character(Net.player_name) if Net.save_settings_enabled else {}
		if not saved.is_empty():
			_load_character(saved)
		else:
			_set_class(Classes.by_id(net_class))
			_give_starting_gear()
			save_character()
		add_to_group(&"local_player")
		get_tree().create_timer(AUTOSAVE_INTERVAL, false).timeout.connect(_autosave)
		var explore_timer := Timer.new()
		explore_timer.wait_time = 0.5
		explore_timer.autostart = true
		explore_timer.timeout.connect(_explore)
		add_child(explore_timer)
		camera_rig.activate()
		if OS.is_debug_build() and Net.mode == Net.Mode.OFFLINE:
			var menu := preload("res://game/player/playtest_menu.gd").new()
			menu.name = "PlaytestMenu"
			add_child(menu)
		if DisplayServer.get_name() != "headless":
			add_child(preload("res://game/combat/edge_trail.gd").new())
		_face_spawn_direction()
		if not multiplayer.is_server():
			# Joined a friend's game: wait for the host to say where we start.
			_placed = false
			visible = false
			_request_placement.rpc_id(1)
		else:
			_write_net_state()
			_start_at_last_shrine.call_deferred()
	else:
		_set_class(Classes.by_id(net_class) if net_class != &"" else default_class)
		_become_proxy()


## Set up class, stats and gear (also used when a proxy learns its class).
func _set_class(c: ClassData) -> void:
	stats = CharacterStats.new(c)
	stats.gear = inventory
	stats.leveled_up.connect(_on_leveled_up)
	if not inventory.changed.is_connected(_on_gear_changed):
		inventory.changed.connect(_on_gear_changed)
	_refresh_gear()
	health = max_health()
	stamina = max_stamina()
	flasks = tuning.flask_count
	_poise = max_poise()
	caster.refill()
	_apply_look()


## A brand-new character: equip the class's starting gear.
func _give_starting_gear() -> void:
	inventory.load_dict({})
	for base in stats.class_data.starting_items:
		var it := ItemInstance.make(base, 1, ItemInstance.Rarity.COMMON)
		inventory.backpack.add(it)
		inventory.equip(it.uid)
	_refresh_gear()
	health = max_health()


## Which weapon and shield are in your hands, how heavy you are, what others see.
func _refresh_gear() -> void:
	if is_multiplayer_authority():
		var main := inventory.main_hand()
		var off := inventory.off_hand()
		net_main = main.base.id if main and main.base.weapon else &""
		net_off = off.base.id if off and off.base.shield else &""
		net_stolen = StringName(inventory.stolen.get("id", ""))
		net_head = _worn_id("head")
		net_shoulders = _worn_id("shoulders")
		net_chest = _worn_id("chest")
		net_legs = _worn_id("legs")
		net_hands = _worn_id("hands")
		net_feet = _worn_id("feet")
		net_cloak = _worn_id("cloak")
		net_finish = Vector3i(_finish("head"), _finish("chest"), _finish("legs"))
	var main_item := ItemDB.get_item(net_main) if net_main != &"" else null
	var off_item := ItemDB.get_item(net_off) if net_off != &"" else null
	weapon = main_item.weapon if main_item and main_item.weapon else FISTS
	model.swing_weight(weapon.impact * (1.25 if weapon.two_handed else 1.0))
	if not is_multiplayer_authority():  # his own machine tells the model as each swing starts
		for a: AttackData in weapon.light_combo + [weapon.heavy, weapon.running_attack]:
			model.learn_swing(a, &"", a == weapon.heavy)
	shield = off_item.shield if off_item and off_item.shield and not weapon.two_handed else null
	if stats:
		equip_load = inventory.equipped_weight() / (60.0 + 0.5 * stats.strength()) + _debug_load


func _on_gear_changed() -> void:
	_refresh_gear()
	_apply_look()
	if stats:
		health = minf(health, max_health())
		health_changed.emit(health, max_health())
		stamina_changed.emit(stamina, max_stamina())


const StyleKit := preload("res://game/characters/looks/style_kit.gd")


## Does this character's class wear a hood of its own (the Mystic's habit)?
func has_own_hood() -> bool:
	return stats != null and "hood" in StyleKit.rows(preload("res://assets/equipment/eq_outcast.gd").look_for(stats.class_data.id), net_body == 1)


func own_hood_up() -> bool:
	return int(StyleKit.decode(net_style).hood) == 0


## Raise the class's own hood or lay it back. Kept with the character, and friends see it too.
func toggle_own_hood() -> void:
	var s := StyleKit.decode(net_style)
	s.hood = 1 if int(s.hood) == 0 else 0
	net_style = StyleKit.encode(s)
	_apply_look()
	save_character()


func _finish(slot: String) -> int:
	var item: ItemInstance = inventory.equipped.get(slot)
	return item.rarity if item else 0


func _apply_look() -> void:
	var key := "%s/%s/%s/%d/%d/%s/%s/%s/%s/%s/%s/%s/%s/%s" % [stats.class_data.id, net_face, net_style, net_body, net_color, net_main, net_off, net_head, net_shoulders, net_chest, net_legs, net_hands, net_feet, net_cloak]
	key += str(net_finish)
	if key == _shown_look:
		return
	_shown_look = key
	model.clear_hands()
	model.both_hands = weapon != null and weapon.both_hands_always
	if weapon:
		model.hands_choke = weapon.hands_choke
		model.hands_apart = weapon.hands_apart
	if weapon and weapon.visual_scene:
		model.attach_to_hand(weapon.visual_scene.instantiate(), "r")
	if shield and shield.visual_scene:
		model.attach_to_hand(shield.visual_scene.instantiate(), "l")
	model.guard_style = _guard_style()
	_stow = _stow_places()
	if not model.is_stowed_for_climb():
		model.stow_places = _stow.duplicate()
		model.sheathe(not weapons_out)
	model.set_face(net_face)
	model.set_style(net_style)
	model.set_body(net_body == 1)
	model.set_outfit(true, net_body == 1, preload("res://assets/equipment/eq_outcast.gd").look_for(stats.class_data.id))
	var finishes := {"head": net_finish.x, "chest": net_finish.y, "legs": net_finish.z}
	for pair in [["head", net_head], ["shoulders", net_shoulders], ["chest", net_chest], ["legs", net_legs], ["hands", net_hands], ["feet", net_feet], ["cloak", net_cloak]]:
		var worn := ItemDB.get_item(pair[1]) if pair[1] != &"" else null
		var finish: int = finishes.get(pair[0], 0)
		model.set_armor(pair[0], worn.model_scene if worn else null, finish)
	model.set_tint(Classes.body_color(net_color, net_face))


## How the raised guard looks: with a shield, behind the shield ("", the animation as
## it is); without one, behind the weapon (see game/characters/weapon_guard.gd).
func _guard_style() -> StringName:
	if shield or weapon == null or weapon.visual_scene == null:
		return &""
	var id := String(weapon.id)
	if weapon.light_combo.size() > 0 and weapon.light_combo[0].projectile_speed > 0.0 and id.ends_with("bow"):
		return &"bow"
	if id.ends_with("staff") or id.ends_with("spear"):
		return &"staff"
	if id.ends_with("dagger") or id.ends_with("knife"):
		return &"dagger"
	return &"two_hand" if weapon.two_handed else &"one_hand"


# --- Weapons in hand or put away ------------------------------------------------

## A bow goes across the back, long weapons over the shoulder, the rest on the hip; the shield on the back.
func _stow_places() -> Dictionary:
	var place := "hip"
	if weapon and weapon.visual_scene:
		var id := String(weapon.id)
		if weapon.is_bow():
			place = "bow"
		elif id.ends_with("spear"):
			place = "back_blade" if shield else "back_haft"
		elif weapon.two_handed:
			place = "back_sword" if id.ends_with("sword") else "back_haft"
	# The metal shields are modelled with their point another way than the round, buckler and kite ones.
	var pointed := shield and shield.visual_scene and "/Weapons/Shields/" in shield.visual_scene.resource_path
	return {"r": place, "l": "back_point" if pointed else "back"}


## Something is in your hands: you move at the armed pace (PlayerTuning.armed_speed).
func is_armed() -> bool:
	return weapons_out and (weapon != FISTS or shield != null)


func _toggle_sheathe() -> void:
	if weapon == FISTS and shield == null:
		CombatFx.word(global_position + Vector3.UP * 2.2, "Nothing to draw")
		return
	weapons_out = not weapons_out
	Audio.sfx(&"equip", global_position + Vector3.UP)


## Attacking, guarding or using an ability takes the weapon in hand at once.
func _weapons_ready() -> void:
	weapons_out = true
	model.finish_draw()
	if not model.is_stowed_for_climb():
		model.sheathe(false)


## X: the other weapon set, drawn from its place. An empty set is not worth a fight with bare hands.
func _swap_weapons() -> void:
	if not inventory.other_set_filled():
		CombatFx.word(global_position + Vector3.UP * 2.2, "No second weapon set")
		return
	_stop_blocking()
	weapons_out = false  # the new weapon starts in its place, then is drawn
	inventory.swap_weapon_set()
	weapons_out = true
	var main := inventory.main_hand()
	var held := main if main else inventory.off_hand()
	CombatFx.word(global_position + Vector3.UP * 2.2, held.base.display_name)
	Audio.sfx(&"equip", global_position + Vector3.UP)


## Every machine, every tick: the model follows weapons_out.
func _update_weapons_out() -> void:
	model.idle_anim = &"Sword_Idle" if weapons_out else &"Idle"  # at ease with the weapon away
	if model.is_stowed_for_climb():
		return
	if not weapons_out and state in [State.ATTACK, State.CAST]:
		return
	if weapons_out and model.is_sheathed() and state in [State.ATTACK, State.CAST]:
		model.finish_draw()
		model.sheathe(false)
	elif model.is_drawing():
		if model.is_putting_away() == weapons_out:
			model.finish_draw() if weapons_out else model.sheathe(true)
	elif model.is_sheathed() == weapons_out:
		if model.stow_places != _stow:
			model._restow(_stow, model.is_sheathed())
		model.move_weapon(weapons_out, tuning.draw_time if weapons_out else tuning.sheathe_time)


@rpc("any_peer", "call_remote", "reliable")
func _request_placement() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == get_multiplayer_authority():
		_net_place.rpc_id(get_multiplayer_authority(), _spawn_pos, spawn_yaw)


@rpc("any_peer", "call_remote", "reliable")
func _net_place(where: Vector3, yaw: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	global_position = where
	_spawn = Transform3D(Basis(Vector3.UP, yaw), where)
	_face_spawn_direction()
	_placed = true
	visible = true
	_write_net_state()
	_start_at_last_shrine()


## Someone else's character on this machine: no camera, no input, just mirroring.
func _become_proxy() -> void:
	camera_rig.camera.current = false
	camera_rig.set_process(false)
	camera_rig.set_process_unhandled_input(false)
	targeting.set_physics_process(false)
	targeting.set_process_unhandled_input(false)
	set_process_unhandled_input(false)
	collision_mask = 0
	_name_label = Label3D.new()
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.pixel_size = 0.004
	_name_label.font_size = 48
	_name_label.outline_size = 10
	_name_label.position = Vector3(0, 2.25, 0)
	_name_label.modulate = Color(0.85, 0.9, 1.0)
	add_child(_name_label)
	global_position = net_pos


# --- Public -------------------------------------------------------------------

func max_health() -> float:
	return stats.max_health() if stats else tuning.max_health


func max_stamina() -> float:
	return stats.max_stamina() if stats else tuning.max_stamina


func max_poise() -> float:
	return tuning.poise * (stats.mod_mult("poise_mult") if stats else 1.0) + inventory.stat_total("poise")


func level() -> int:
	return stats.level if stats else 1


func is_invulnerable() -> bool:
	return travelling or _iframe_timer > 0.0 or (state == State.ATTACK and _is_riposte)


func is_dead() -> bool:
	return state == State.DEAD


## Down (co-op) or dead: enemies leave you alone.
func is_out_of_fight() -> bool:
	return state == State.DEAD or state == State.DOWNED


func is_downed() -> bool:
	return state == State.DOWNED


func bleed_time_left() -> float:
	return _bleed if is_multiplayer_authority() else net_bleed


## Revive progress 0..1 (for the HUD), and who you're reviving.
func revive_progress() -> float:
	return _revive_progress / _revive_time() if _revive_target else 0.0


func revive_target() -> Player:
	return _revive_target


func load_tier() -> PlayerTuning.LoadTier:
	return tuning.load_tier(equip_load)


func state_name() -> String:
	return State.keys()[state]


func hit_radius() -> float:
	return 0.35


func armor() -> float:
	return stats.armor() if stats else 0.0


## Is the deflect (parry) window open right now? It opens each time you raise your guard.
func is_parrying() -> bool:
	return is_blocking and _clock - _block_started <= _deflect_window


## Raise your guard. A fresh press opens the full deflect window; pressing again
## in a hurry opens a smaller one each time (so mashing doesn't work, but a calm
## press for every blow of a combo does).
func _begin_guard() -> void:
	_weapons_ready()
	is_blocking = true
	is_crouching = false
	var base := (shield.parry_window if _shield_in_hand() else tuning.deflect_window_weapon) \
			+ (stats.mod_add("parry_window_add") if stats else 0.0)
	if _clock - _last_guard_press < tuning.deflect_spam_time:
		_guard_spam += 1
	else:
		_guard_spam = 0
	_deflect_window = base * pow(tuning.deflect_spam_mult, _guard_spam)
	if tuning.deliberate_combat:
		_deflect_window *= tuning.parry_scale
	_block_started = _clock
	_last_guard_press = _clock
	_try_steady()


## Steady: guarding right as an attack's recovery begins gives back part of its stamina.
func _try_steady() -> void:
	if _tempo_used:
		return
	var late := _guard_pressed_at - _tempo_open_at
	if late < -0.02 or late > tuning.tempo_window:
		return
	_tempo_used = true
	var back := _tempo_spent * tuning.tempo_refund
	if back <= 0.0:
		return
	restore_stamina(back)
	CombatFx.glint(global_position + Vector3.UP * 1.2 + model.forward() * 0.35, Color(0.7, 0.88, 1.0), null, 0.6)
	CombatFx.word(global_position + Vector3.UP * 2.1, "Steady")
	tempo_cue.emit(&"steady")
	Audio.sfx(&"steady", global_position + Vector3.UP)


## Perfect dodge: a blow reached you right at the start of a roll. Rolling *into*
## a red (unblockable) attack is a Step-in: it rocks the attacker's balance too.
func _perfect_dodge(hit: HitInfo) -> void:
	if _evaded_this_roll:
		return
	_evaded_this_roll = true
	_evade_timer = tuning.evade_bonus_time
	restore_stamina(roll_cost())
	var to_attacker := hit.origin - global_position
	to_attacker.y = 0.0
	var step_in := hit.unblockable and not _roll_backward and to_attacker.length() > 0.01 \
			and _roll_dir.dot(to_attacker.normalized()) > 0.3
	var enemy := hit.attacker as Enemy
	if step_in and enemy and is_instance_valid(enemy):
		enemy.shake_balance(enemy.max_poise * tuning.step_in_balance, tuning.step_in_recoil)
		CombatFx.word(global_position + Vector3.UP * 2.1, "Step-in!")
		CombatFx.sparks(global_position + Vector3.UP * 1.2 + to_attacker.normalized() * 0.5, to_attacker, true)
		camera_rig.add_shake(0.25)
	else:
		CombatFx.word(global_position + Vector3.UP * 2.1, "Evaded")
		camera_rig.add_shake(0.1)
	CombatFx.glint(global_position + Vector3.UP * 1.2, Color(0.85, 0.95, 1.0), null, 0.8)
	tempo_cue.emit(&"evaded")
	Audio.sfx(&"steady", global_position + Vector3.UP)


## Is your shield on your arm? (Not while Shield Throw has it in the air.)
func _shield_in_hand() -> bool:
	return shield != null and not effects.any("shield_away")


## Weapon damage after stat bonuses (before the attack's own multiplier).
func weapon_damage() -> float:
	var d := weapon.damage * (1.0 + stats.damage_bonus(weapon)) * effects.product("damage_dealt") * stats.mod_mult("damage_mult")
	if weapon.is_bow():
		return d * stats.mod_mult("bow_damage_mult")
	# Slashing Weapons and Blunt Weapons (the Martial paths); bare hands are neither.
	match BladeTrace.edge_of(weapon.visual_scene.resource_path if weapon.visual_scene else ""):
		BladeTrace.Edge.NONE:
			return d
		BladeTrace.Edge.BLUNT:
			return d * stats.mod_mult("blunt_damage_mult")
	return d * stats.mod_mult("slashing_damage_mult")


## An enemy blow arrives. The player's own game decides what happened
## ("favor the dodger").
func receive_hit(hit: HitInfo) -> HitInfo.Result:
	if state == State.DEAD or state == State.DOWNED:
		return HitInfo.Result.IGNORED
	var chest := global_position + Vector3.UP * 1.3
	if hit.attack and hit.attack.projectile_speed > 0.0 and stats and randf() < stats.mod_add("dodge_ranged_add"):
		CombatFx.word(chest + Vector3.UP * 0.5, "Dodged")
		return HitInfo.Result.DODGED
	if is_invulnerable():
		if state == State.ROLL and _state_time <= tuning.perfect_dodge_time:
			_perfect_dodge(hit)
		return HitInfo.Result.DODGED
	var to_attacker := hit.origin - global_position
	to_attacker.y = 0.0
	var holding_line := effects.any("block_all")
	var in_front := holding_line or rad_to_deg(model.forward().angle_to(to_attacker)) <= tuning.block_arc * 0.5
	var damage := hit.damage * (1.0 - HitInfo.player_armor_reduction(stats.effective_armor() if stats else armor(), hit.attacker_level)) * effects.damage_taken_mult()
	if (is_blocking or holding_line) and in_front and not hit.unblockable:
		if hit.parryable and is_parrying():
			# Deflects in a row ring higher each time: the rhythm you can hear.
			if _clock - _last_deflect_at <= tuning.deflect_chain_time:
				_deflect_chain = mini(_deflect_chain + 1, 5)
			else:
				_deflect_chain = 0
			_last_deflect_at = _clock
			CombatFx.sparks(chest + model.forward() * 0.4, to_attacker, true, 1.0 + tuning.deflect_chain_pitch * _deflect_chain)
			_share_fx(2, chest + model.forward() * 0.4, to_attacker)
			_offer_counter(hit, _clock - _block_started <= tuning.perfect_parry)
			CombatFx.word(chest + Vector3.UP * 0.5, "Perfect!" if _perfect_guard else "Deflect!")
			_impact(to_attacker, 1.35 if _perfect_guard else 0.9)
			freeze(0.115 if _perfect_guard else 0.1)
			camera_rig.add_shake(0.25)
			caster.on_blocked()
			restore_stamina(tuning.deflect_stamina_gain)
			# A clean deflect re-arms you: the next calm press gets the full window again.
			_guard_spam = 0
			_last_guard_press = -99.0
			_guard_react = 0.2
			model.play(&"ual2/Sword_Block", 0.04, 1.6, true)
			_react(-to_attacker, 0.35, &"block")  # a clean deflect barely moves you
			return HitInfo.Result.PARRIED
		_offer_counter(hit, false)
		var held := _shield_in_hand()
		var reduction := shield.block_reduction if held else weapon.block_reduction
		_spend_stamina(_block_hit_cost(hit, held), tuning.block_hit_regen_delay)
		CombatFx.sparks(chest + model.forward() * 0.4, to_attacker)
		_share_fx(1, chest + model.forward() * 0.4, to_attacker)
		_impact(to_attacker, 0.58)
		freeze(hit.hit_stop)
		camera_rig.add_shake(0.2)
		caster.on_blocked()
		# A blocked blow shoves you back (a deflect doesn't).
		var weight := clampf(damage / 25.0, 0.5, 1.6)
		var shove := -to_attacker.normalized() * tuning.block_pushback * weight
		velocity.x += shove.x
		velocity.z += shove.z
		# The guard is driven back into you; harder for a heavy blow or a bare weapon.
		var heavy_blow := hit.hit_stop >= tuning.block_heavy_hit_stop
		_react(-to_attacker, weight * (1.3 if heavy_blow else 1.0) * (1.0 if held else 1.2), &"block")
		var chip := damage * (1.0 - reduction)
		if chip > 0.0:
			_note_foe(hit)
			_apply_damage(chip)
			_hurt_number(chip)
		if state == State.DEAD or state == State.DOWNED:
			return HitInfo.Result.KILLED
		if stamina <= 0.0 and not holding_line:
			_guard_break()
		else:
			CombatFx.word(chest + Vector3.UP * 0.5, "Blocked")
		return HitInfo.Result.BLOCKED

	# Clean hit: the body is knocked away from the blow.
	_react(-to_attacker, clampf(damage / 18.0, 0.45, 1.8), &"flesh")
	var wound := chest
	var spurt := -to_attacker.normalized()
	var foe := hit.attacker as Enemy
	if foe and hit.attack and hit.attack.projectile_speed <= 0.0:
		hit.trace(foe.model, hit.attack, foe._attack.t, model)
		if hit.point.is_finite():
			wound = hit.point
			spurt = (hit.dir * 0.8 + spurt * 0.5).normalized()
	CombatFx.blood(wound, spurt, 1.0, hit.blade, hit.wait)
	_share_fx(0, wound, spurt)
	camera_rig.add_shake(0.45 if damage >= 30.0 else 0.3)
	freeze(hit.hit_stop)
	_knock_back(-to_attacker, damage)
	caster.on_hit_taken()
	caster.on_struck(hit)
	_note_foe(hit)
	_apply_damage(damage)
	_hurt_number(damage)
	if state == State.DEAD or state == State.DOWNED:
		return HitInfo.Result.KILLED
	_apply_status(hit.status, hit.status_amount)
	if state == State.DEAD or state == State.DOWNED:
		return HitInfo.Result.KILLED  # bleed or frost finished you: no stagger to stand up from
	if hit.slow > 0.0:
		effects.add_mod(&"slow", hit.slow_time, {"move": 1.0 - hit.slow})
		CombatFx.word(chest + Vector3.UP * 0.5, "Slowed")
	if effects.any("no_stagger"):  # Red Mist, from rank 5
		return HitInfo.Result.HIT
	var armor_mult := 1.0
	if tuning.deliberate_combat and state == State.ATTACK and weapon.two_handed \
			and weapon.is_heavy(_attack.attack) and _attack.in_hit_window():
		armor_mult = 0.55
	_poise -= hit.poise_damage * effects.product("poise_taken") * armor_mult  # Iron Resolve
	_poise_timer = tuning.poise_regen_delay
	if _poise <= 0.0:
		_poise = max_poise()
		_stagger(tuning.stagger_time)
	elif _caught_winding_up():
		# Swung into their blade: a light attack still winding up is knocked away.
		_stagger(tuning.flinch_time)
		CombatFx.word(chest + Vector3.UP * 0.5, "Interrupted")
	return HitInfo.Result.HIT


## The body gives with a blow (CharacterModel.react), here and on every other screen.
func _offer_counter(hit: HitInfo, perfect: bool) -> void:
	if not tuning.deliberate_combat:
		return
	_counter_source = hit.attacker
	_counter_left = tuning.counter_window
	_perfect_guard = perfect


func _react(push: Vector3, strength: float, kind: StringName) -> void:
	push.y = 0.0
	push = push.normalized() if push.length() > 0.001 else -model.forward()
	model.react(push, strength, kind)
	net_react = Vector4(push.x * strength, push.z * strength, 1.0 if kind == &"block" else 0.0, net_react.w + 1.0)
	_seen_react = net_react.w


## Stamina a blow costs when it lands on your guard: a flat share of max stamina
## (PlayerTuning "Stamina: blocking"), more for heavy blows and a bare-weapon guard,
## less for a sturdy shield. The same attack is never charged twice.
func _block_hit_cost(hit: HitInfo, shield_held: bool) -> float:
	if hit.attacker != null and hit.attacker == _last_block_attacker and hit.attack == _last_block_attack \
			and _clock - _last_block_at < 0.1:
		return 0.0
	_last_block_attacker = hit.attacker
	_last_block_attack = hit.attack
	_last_block_at = _clock
	var cost := max_stamina() * tuning.block_hit_stamina
	if hit.hit_stop >= tuning.block_heavy_hit_stop:
		cost *= tuning.block_heavy_hit_mult
	if shield_held:
		cost *= shield.stamina_per_damage / maxf(tuning.block_shield_reference, 0.01)
	else:
		cost *= tuning.block_weapon_hit_mult
	return cost * stats.mod_mult("block_stamina_mult")


## A light (combo or rolling) attack that hasn't reached its blow yet.
func _caught_winding_up() -> bool:
	if state != State.ATTACK or _is_riposte or _ability_strike or _air_attack:
		return false
	var a := _attack.attack
	if a == null or not (a in weapon.light_combo or a == weapon.rolling_attack):
		return false
	return not _attack.past(a.hit_start)


func _apply_status(status: Effects.Status, amount: float) -> void:
	amount *= 1.0 - clampf(inventory.stat_total("status_resist") + stats.mod_add("status_resist_add"), 0.0, 0.8)
	var triggered := effects.add_buildup(status, amount)
	var head := global_position + Vector3.UP * 2.0
	match triggered:
		Effects.Status.BLEED:
			CombatFx.word(head, "Bleeding!")
			CombatFx.blood(global_position + Vector3.UP * 1.2, Vector3.UP, 2.0)
			_apply_damage(max_health() * Effects.BLEED_BURST)
		Effects.Status.POISON:
			CombatFx.word(head, "Poisoned!")
		Effects.Status.FROST:
			CombatFx.word(head, "Frostbitten!")
			_apply_damage(max_health() * Effects.FROST_BURST)


## Fall damage and other unblockable harm.
func take_damage(amount: float, ignore_iframes := false) -> void:
	if state == State.DEAD or amount <= 0.0:
		return
	if is_invulnerable() and not ignore_iframes:
		return
	_apply_damage(amount)


## Hit-stop: freeze in place for a moment on impact.
func freeze(duration: float) -> void:
	_hitstop = maxf(_hitstop, duration * (tuning.hitstop_scale if tuning.contact_feedback else 1.0))


## A blow that gets through moves you: a short step for a light one, well over half a metre for a
## heavy one (tuning.impact_push), whatever you were doing. Fades quickly; walls stop it.
const KNOCK_FADE := 16.0
var _knock := Vector3.ZERO


func _knock_back(away: Vector3, damage: float) -> void:
	_drop_windup()  # hit while gathering: no jump
	away.y = 0.0
	if not tuning.deliberate_combat or away.length() < 0.05 or state == State.CLIMB:
		return
	_knock = away.normalized() * tuning.impact_push * clampf(damage / 25.0, 0.5, 1.9)
	# Not off a wall or a bridge: only where there is ground to land on.
	var at := global_position + away.normalized() * (_knock.length_squared() / (2.0 * KNOCK_FADE) + 0.4) + Vector3.UP * 1.6
	var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 3.0, 1)
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		_knock *= 0.15
	if damage >= 30.0:
		Audio.sfx(&"hit_thud", global_position + Vector3.UP, 0.0, 0.9)


func _update_knock(delta: float) -> void:
	if _knock == Vector3.ZERO:
		return
	if state == State.ROLL or state == State.CLIMB or state == State.DEAD:
		_knock = Vector3.ZERO
		return
	if move_and_collide(_knock * delta) != null:
		_knock *= 0.5
	_knock = _knock.move_toward(Vector3.ZERO, KNOCK_FADE * delta)


func _impact(direction: Vector3, power: float) -> void:
	if not tuning.contact_feedback:
		return
	camera_rig.kick(direction, power)
	if _using_pad and _pad_id >= 0 and tuning.rumble > 0.0:
		var strength := clampf(power * tuning.rumble, 0.0, 1.0)
		Input.start_joy_vibration(_pad_id, strength, strength * 0.65, 0.045 + power * 0.025)


## Rest at a shrine: full health and flasks, cures statuses, sets your respawn point.
func rest_at(spawn_point: Transform3D, shrine_id := &"") -> void:
	if shrine_id != &"" and world_key() != "":
		exploration.discover_shrine(world_key(), shrine_id)
		exploration.set_last_shrine(world_key(), shrine_id)
	_spawn = spawn_point
	_downs = 0
	health = max_health()
	stamina = max_stamina()
	flasks = tuning.flask_count
	effects.cleanse()
	caster.refill()
	health_changed.emit(health, max_health())
	stamina_changed.emit(stamina, max_stamina())
	flasks_changed.emit(flasks, tuning.flask_count)

	save_character()

func respawn() -> void:
	_drop_windup()
	_died_falling = false
	_jump_left = 0.0
	_counter_left = 0.0
	_off_floor_time = 0.0
	_buffered = &""
	_combo_keep = 0.0
	_evade_timer = 0.0
	_dodge_held = -1.0
	is_sprinting = false
	model.hold(false)
	global_position = _spawn.origin
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	health = max_health()
	stamina = max_stamina()
	flasks = tuning.flask_count
	_poise = max_poise()
	_sprint_locked = false
	_check_exhaustion()
	_since_roll = 99.0
	_sprint_attack_cd = 0.0
	_guard_react = 0.0
	_perfect_guard = false
	_regen_cooldown = 0.0
	_iframe_timer = 0.0
	_hitstop = 0.0
	is_blocking = false
	effects.clear_all()
	caster.refill()
	targeting.clear()
	_face_spawn_direction()
	_set_state(State.MOVE)
	health_changed.emit(health, max_health())
	stamina_changed.emit(stamina, max_stamina())
	flasks_changed.emit(flasks, tuning.flask_count)
	respawned.emit()


## The closest thing you can interact with (shrine, later doors, loot...).
func nearest_interactable() -> Node3D:
	var best: Node3D
	var best_d := INTERACT_RANGE
	for n in get_tree().get_nodes_in_group(&"interactables"):
		var node := n as Node3D
		if node == null:
			continue
		var at: Vector3 = node.call(&"interact_position", self) if node.has_method("interact_position") else node.global_position
		var d := at.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func _face_spawn_direction() -> void:
	_last_safe_pos = global_position
	var facing := -_spawn.basis.z
	model.face_instantly(facing)
	camera_rig.yaw = atan2(-facing.x, -facing.z)
	camera_rig.global_position = global_position + Vector3.UP * camera_rig.pivot_height
	model.reset_physics_interpolation()
	reset_physics_interpolation()


# --- Healing, buffs, XP (these work across the network) ------------------------

## Heal this player. Called on any machine; the owner's game applies it.
func heal_from(amount: float, healer_name: String) -> void:
	if is_multiplayer_authority():
		_receive_heal(amount, healer_name)
	else:
		_net_heal.rpc_id(get_multiplayer_authority(), amount, healer_name)


@rpc("any_peer", "call_remote", "reliable")
func _net_heal(amount: float, healer_name: String) -> void:
	_receive_heal(amount, healer_name)


func _receive_heal(amount: float, _healer_name: String) -> void:
	if state == State.DEAD or state == State.DOWNED or amount <= 0.0:
		return
	var real := minf(amount, max_health() - health)
	if real <= 0.0:
		return
	health += real
	health_changed.emit(health, max_health())
	CombatFx.damage_number(global_position + Vector3.UP * 2.0, real, CombatFx.NumberKind.HEAL)


## Give this player a timed buff or debuff (see Effects.add_mod).
func apply_effect(id: StringName, duration: float, values: Dictionary) -> void:
	if is_multiplayer_authority():
		effects.add_mod(id, duration, values)
	else:
		_net_effect.rpc_id(get_multiplayer_authority(), id, duration, values)


@rpc("any_peer", "call_remote", "reliable")
func _net_effect(id: StringName, duration: float, values: Dictionary) -> void:
	effects.add_mod(id, duration, values)


## Cure bleed/poison/frost (Snuff).
func cleanse_from(_healer_name: String) -> void:
	if is_multiplayer_authority():
		effects.cleanse()
	else:
		_net_cleanse.rpc_id(get_multiplayer_authority())


@rpc("any_peer", "call_remote", "reliable")
func _net_cleanse() -> void:
	effects.cleanse()


func restore_stamina(amount: float) -> void:
	stamina = clampf(stamina + amount, 0.0, max_stamina())
	stamina_changed.emit(stamina, max_stamina())


## Kill XP from the host (shared in full by everyone nearby).
func gain_xp(amount: int) -> void:
	if is_multiplayer_authority():
		_receive_xp(amount)
	else:
		_net_xp.rpc_id(get_multiplayer_authority(), amount)


@rpc("any_peer", "call_remote", "reliable")
func _net_xp(amount: int) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_receive_xp(amount)


func _receive_xp(amount: int) -> void:
	stats.add_xp(amount)
	rewarded.emit(&"xp", amount, null)


func _on_leveled_up(new_level: int) -> void:
	save_character.call_deferred()
	# Keep the same share of health; new maximums apply at once.
	health = minf(max_health(), health + max_health() * 0.25)
	stamina = max_stamina()
	health_changed.emit(health, max_health())
	stamina_changed.emit(stamina, max_stamina())
	CombatFx.burst_visual(&"beacon_column", global_position, 0.8, 1.0)
	Audio.sfx(&"level_up")
	for a in stats.abilities():
		if a.unlock_level == new_level and stats.skill_for(a) == null:
			CombatFx.word(global_position + Vector3.UP * 2.8, "New ability: %s" % a.display_name)
	leveled_up.emit(new_level)


## Take a subclass (the choice screen calls this). Returns "" or why not.
## Everyone else sees it through net_subclass, and it is saved at once.
func choose_subclass(id: StringName) -> String:
	if stats == null or not is_multiplayer_authority():
		return "Not your character"
	var s := Subclasses.by_id(id)
	var why := stats.choose_subclass(s)
	if why != "":
		return why
	net_subclass = s.id
	save_character()
	CombatFx.word(global_position + Vector3.UP * 2.6, "You follow the path of the %s" % s.display_name)
	CombatFx.burst_visual(&"beacon_column", global_position, 0.8, 1.0)
	Audio.sfx(&"level_up")
	return ""


## Give the subclass up (for a future re-pick: a rare item, New Game+...).
func clear_subclass() -> void:
	if stats and is_multiplayer_authority():
		stats.clear_subclass()
		net_subclass = &""
		save_character()


## Debug: jump to a level (PageUp / PageDown).
func set_level(new_level: int) -> void:
	stats.set_level(new_level)
	health = max_health()
	stamina = max_stamina()
	health_changed.emit(health, max_health())
	stamina_changed.emit(stamina, max_stamina())
	leveled_up.emit(stats.level)


## Grab a ladder (from the bottom, or from the top if you're up there).
## From the bottom you step onto the rungs; from the top you walk to the edge, turn
## round and lower yourself onto them. At the top you pull up, step off and walk clear.
func start_climb(l: Ladder) -> void:
	if state != State.MOVE:
		return
	_ladder = l
	var base_y := l.global_position.y
	var from_top := global_position.y > base_y + l.height * 0.5
	_climb_h = l.height if from_top else 0.0
	velocity = Vector3.ZERO
	is_sprinting = false
	_stop_blocking()
	targeting.clear()
	_climb_stage = ClimbStage.MOUNT
	_climb_t = 0.0
	_climb_to = l.climb_point(_climb_h)
	_climb_from = global_position
	_climb_walk = 0.0
	if from_top:
		# walk to the edge from where you stand (at most 2 m of it is shown)
		var away := Vector3(_climb_from.x - _climb_to.x, 0.0, _climb_from.z - _climb_to.z)
		if away.length() > 2.0:
			_climb_from = _climb_to + away.normalized() * 2.0
			global_position = _climb_from
			reset_physics_interpolation()
		_climb_from.y = _climb_to.y
		_climb_walk = maxf(away.length() / CLIMB_WALK_SPEED, 0.2) if away.length() <= 2.0 else 2.0 / CLIMB_WALK_SPEED
	else:
		model.face_instantly(l.facing())
	_set_state(State.CLIMB)


const CLIMB_SPEED := 1.8
const CLIMB_WALK_SPEED := 1.4
## Seconds to turn round and take hold, and to pull up over the top.
const CLIMB_TURN := 0.3
const CLIMB_PULL_UP := 0.4

enum ClimbStage { MOUNT, CLIMB, EXIT }
var _climb_stage := ClimbStage.CLIMB
var _climb_t := 0.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _climb_walk := 0.0
var _climb_exit_dur := 1.0


func _climb_pose(h: float) -> void:
	model.ladder_pose(true, _ladder.global_transform, h, _ladder.rail_top(), Ladder.RUNG_GAP)


func _state_climb(delta: float) -> void:
	if not is_instance_valid(_ladder):
		_set_state(State.MOVE)
		return
	velocity = Vector3.ZERO
	_climb_t += delta
	match _climb_stage:
		ClimbStage.MOUNT:
			_climb_mount(delta)
		ClimbStage.CLIMB:
			_climb_rungs(delta)
		ClimbStage.EXIT:
			_climb_exit(delta)


func _climb_mount(delta: float) -> void:
	if _climb_t < _climb_walk:
		# walking to the edge, facing the way you go
		var k := _climb_t / _climb_walk
		global_position = _climb_from.lerp(_climb_to, k)
		model.turn_smooth(_climb_to - _climb_from, 12.0, 360.0, delta)
		model.update_locomotion(CLIMB_WALK_SPEED, false, true)
		model.ladder_pose(false)
		return
	# turn round and take hold (from the bottom there is no walk: you only step onto it)
	global_position = _climb_to
	var turned := _climb_t - _climb_walk
	model.turn_smooth(_ladder.facing(), 14.0, 540.0, delta)
	model.update_locomotion(0.0, false, false)
	_climb_pose(_climb_h)
	if turned >= CLIMB_TURN:
		model.face_instantly(_ladder.facing())
		_climb_stage = ClimbStage.CLIMB
		_climb_t = 0.0


func _climb_rungs(delta: float) -> void:
	var v := -_move_input().y
	if absf(v) > 0.1:
		_climb_h = clampf(_climb_h + v * CLIMB_SPEED * delta, 0.0, _ladder.height)
	else:
		# stop with both hands and both feet on rungs
		var rest := clampf(roundf(_climb_h / Ladder.RUNG_GAP) * Ladder.RUNG_GAP, 0.0, _ladder.height)
		_climb_h = move_toward(_climb_h, rest, CLIMB_SPEED * 0.5 * delta)
	global_position = _ladder.climb_point(_climb_h)
	model.face_instantly(_ladder.facing())
	model.update_locomotion(0.0, false, false)
	_climb_pose(_climb_h)
	if _consume(&"jump"):
		# Let go.
		global_position += -_ladder.facing() * 0.4
		_enter_air(false)
		return
	if _climb_h >= _ladder.height and v > 0.0:
		_climb_stage = ClimbStage.EXIT
		_climb_t = 0.0
		_climb_from = _ladder.climb_point(_ladder.height)
		_climb_to = _ladder.top_exit_point()
		var flat := Vector2(_climb_to.x - _climb_from.x, _climb_to.z - _climb_from.z).length()
		_climb_exit_dur = CLIMB_PULL_UP + clampf(flat / CLIMB_WALK_SPEED, 0.5, 1.8)
	elif _climb_h <= 0.0 and v < 0.0:
		_set_state(State.MOVE)


## Top of the ladder: one more step up the rungs, a heave, then step off and walk clear.
func _climb_exit(delta: float) -> void:
	var walk_dur := _climb_exit_dur - CLIMB_PULL_UP
	if _climb_t < CLIMB_PULL_UP:
		var k := _climb_t / CLIMB_PULL_UP
		var up := sin(PI * 0.5 * k) * 0.12
		global_position = _climb_from + Vector3(0.0, up, 0.0)
		model.face_instantly(_ladder.facing())
		model.update_locomotion(0.0, false, false)
		# the next hand-over-hand step goes past the top: one rung more
		_climb_pose(_ladder.height + Ladder.RUNG_GAP * k)
		return
	var k2 := clampf((_climb_t - CLIMB_PULL_UP) / walk_dur, 0.0, 1.0)
	var path := _climb_to - _climb_from
	var flat_dir := Vector3(path.x, 0.0, path.z)
	var eased := smoothstep(0.0, 1.0, k2)
	var pos := _climb_from + path * eased
	pos.y = lerpf(_climb_from.y + 0.12, _climb_to.y, eased) + sin(PI * clampf(k2 * 2.0, 0.0, 1.0)) * 0.05
	global_position = pos
	# hands let go early in the walk, the body turns toward where it's going
	if k2 < 0.25:
		_climb_pose(_ladder.height + Ladder.RUNG_GAP)
	else:
		model.ladder_pose(false)
	if flat_dir.length() > 0.05:
		model.turn_smooth(flat_dir, 12.0, 360.0, delta)
	model.update_locomotion(minf(flat_dir.length() / walk_dur, 2.2), false, true)
	if _climb_t >= _climb_exit_dur:
		global_position = _ladder.top_exit_point()
		reset_physics_interpolation()
		_set_state(State.MOVE)


## Wading through the river slows you down.
func _water_mult() -> float:
	_terrain = zone()
	if _terrain == null:
		return 1.0
	var here := _terrain.to_zone(global_position)
	if here.y < _terrain.water_level_at(here.x, here.z) - 0.25 and _terrain.river_distance(here.x, here.z) < 14.0:
		return 0.55
	return 1.0


## Ask the HUD to open a menu ("shrine", "shop"...).
func open_menu(kind: StringName, source: Node) -> void:
	menu_requested.emit(kind, source)

# --- Money, items, saving ---------------------------------------------------------

## Coins and souls from a kill (the host sends these to everyone nearby).
func gain_money(coins_amount: int, souls_amount: int) -> void:
	if is_multiplayer_authority():
		_receive_money(coins_amount, souls_amount)
	else:
		_net_money.rpc_id(get_multiplayer_authority(), coins_amount, souls_amount)


@rpc("any_peer", "call_remote", "reliable")
func _net_money(coins_amount: int, souls_amount: int) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_receive_money(coins_amount, souls_amount)


func _receive_money(coins_amount: int, souls_amount: int) -> void:
	inventory.add_money(coins_amount, souls_amount)
	if coins_amount > 0:
		Audio.sfx(&"coins")
	if souls_amount > 0:
		Audio.sfx(&"souls")
	if coins_amount > 0:
		rewarded.emit(&"coins", coins_amount, null)
	if souls_amount > 0:
		rewarded.emit(&"souls", souls_amount, null)


## Put a found item in the backpack. Returns false if there's no room.
func receive_item(item: ItemInstance) -> bool:
	if not inventory.add_item(item):
		CombatFx.word(global_position + Vector3.UP * 2.0, "Backpack full")
		return false
	rewarded.emit(&"item", item.count if "count" in item else 1, item)
	Audio.sfx(&"pickup")
	return true


## Use a consumable from the backpack (antidote, draught, bandage).
## Seconds to eat or drink a food or potion (you can be hit meanwhile).
const EAT_TIME := 1.5

func use_item(uid: String) -> String:
	var it: ItemInstance = inventory.backpack.items.get(uid)
	if it == null or it.base.use_effect == &"":
		return "Can't be used"
	if state == State.DEAD or state == State.DOWNED:
		return "Not now"
	match it.base.use_effect:
		&"cure_poison":
			effects.poison_left = 0.0
			effects.buildup[Effects.Status.POISON] = 0.0
		&"cure_frost":
			effects.frost_left = 0.0
			effects.buildup[Effects.Status.FROST] = 0.0
		&"heal":
			_receive_heal(it.base.use_amount, player_name)
		&"heal_percent":
			if state != State.MOVE or not is_on_floor():
				return "Not now"
			_start_eat(it.base.use_amount, EAT_TIME)
	it.count -= 1
	if it.count <= 0:
		inventory.remove_item(uid)
	else:
		inventory.changed.emit()
	return ""


## Drop an item from the backpack onto the ground (friends can pick it up).
func drop_item(uid: String) -> void:
	var it := inventory.remove_item(uid)
	if it:
		Loot.drop_item(it, global_position + model.forward() * 1.0)


# --- Exploring: map, shrines, travel -----------------------------------------------

## The zone you're in (null on test maps without one). In the open world several zones are
## loaded side by side: it's the one whose square you stand in.
func zone() -> ZoneTerrain:
	return ZoneTerrain.at(get_tree(), global_position)


## Where your exploration is filed: "<world>/<zone>" ("" without a zone).
func world_key() -> String:
	var z := zone()
	return "%s/%s" % [Net.world_name, z.zone_id] if z else ""


## Every half second: clear the map around you, and notice shrines you come near.
func _explore() -> void:
	var z := zone()
	if z == null or not _placed or state == State.DEAD:
		return
	var key := world_key()
	exploration.reveal(key, z.to_zone(global_position), EXPLORE_RADIUS, z.size)
	for n in get_tree().get_nodes_in_group(&"interactables"):
		var s := n as Shrine
		if s == null or not s.is_active():
			continue
		# Filed under the shrine's own zone (in the open world the next zone is loaded too).
		var sz := ZoneTerrain.at(get_tree(), s.global_position)
		if sz == null:
			continue
		var skey := "%s/%s" % [Net.world_name, sz.zone_id]
		if s.global_position.distance_to(global_position) < SHRINE_FIND_RANGE \
				and exploration.discover_shrine(skey, s.shrine_id):
			shrine_discovered.emit(s.shrine_name)
		# Keep its name and place, so the map can offer it from other zones.
		if exploration.found_shrines(skey).has(String(s.shrine_id)) and exploration.shrine_info(skey, String(s.shrine_id)).is_empty():
			exploration.note_shrine(skey, s.shrine_id, s.shrine_name, sz.to_zone(s.global_position), sz.size)


## The shrines you've found in this zone (nodes), in the order you found them.
func found_shrines() -> Array[Shrine]:
	var out: Array[Shrine] = []
	var key := world_key()
	if key == "":
		return out
	for id in exploration.found_shrines(key):
		var s := Shrine.by_id(get_tree(), StringName(id))
		if s:
			out.append(s)
	return out


## Fast travel to a shrine you've found. Returns "" or why you can't.
func travel_to(shrine: Shrine) -> String:
	if not is_multiplayer_authority():
		return "Not yours"
	if state == State.DEAD or state == State.DOWNED:
		return "You can't travel now"
	var sz := ZoneTerrain.at(get_tree(), shrine.global_position)
	if sz == null or not exploration.found_shrines("%s/%s" % [Net.world_name, sz.zone_id]).has(String(shrine.shrine_id)):
		return "You haven't found that shrine"
	if Shrine.enemies_near(get_tree(), global_position):
		return "Can't travel: enemies nearby"
	_spawn = shrine.spawn_transform()
	global_position = _spawn.origin
	velocity = Vector3.ZERO
	targeting.clear()
	_set_state(State.MOVE)
	_face_spawn_direction()
	_write_net_state()
	return ""



## Fast travel to a shrine you found in another zone: the whole party goes
## (like walking through a zone exit), arriving at that shrine. Returns "" or why not.
func travel_to_zone_shrine(zone_id: String, shrine_id: String) -> String:
	if not is_multiplayer_authority():
		return "Not yours"
	if state == State.DEAD or state == State.DOWNED:
		return "You can't travel now"
	if not Net.ZONES.has(zone_id):
		return "There is no such place"
	if not exploration.found_shrines("%s/%s" % [Net.world_name, zone_id]).has(shrine_id):
		return "You haven't found that shrine"
	if Shrine.enemies_near(get_tree(), global_position):
		return "Can't travel: enemies nearby"
	# In the open world that zone may already be loaded beside this one: just go there.
	var loaded := Shrine.by_id(get_tree(), StringName(shrine_id))
	if loaded:
		return travel_to(loaded)
	# In the open world but not loaded just now (zones are streamed): load it, then go.
	var realm := get_tree().get_first_node_in_group(&"realm")
	if realm and Net.REALM_ZONES.has(zone_id):
		_travel_when_loaded(realm, zone_id, shrine_id)
		return ""
	if not multiplayer.is_server():
		return "Only the host can lead the party to another zone"
	Net.travel(zone_id, Net.SHRINE_ARRIVAL + shrine_id)
	return ""


## Fast travel to a shrine in a zone the open world is still loading (realm.gd ensure).
func _travel_when_loaded(realm: Node, zone_id: String, shrine_id: String) -> void:
	if travelling:
		return
	await Net.wait_for_zone(realm, zone_id)
	if not is_inside_tree():
		Net.end_wait(true)
		return
	var s := Shrine.by_id(get_tree(), StringName(shrine_id))
	if s:
		jump_to(s.spawn_transform())
	Net.end_wait(s == null)


## Step straight to a spot in this same world (Net._net_jump: travel within the open world).
func jump_to(to: Transform3D) -> void:
	if not is_multiplayer_authority():
		return
	_spawn = to
	global_position = to.origin
	velocity = Vector3.ZERO
	targeting.clear()
	_set_state(State.MOVE)
	_face_spawn_direction()
	_write_net_state()


## Coming back into a world: start at the last shrine you rested at there (in the open world,
## the zone the world was saved in, Net.start_zone, though the spawn is in the first zone).
func _start_at_last_shrine() -> void:
	var key := world_key()
	if Net.start_zone != "" and is_multiplayer_authority() and multiplayer.is_server():
		key = "%s/%s" % [Net.world_name, Net.start_zone]
		Net.start_zone = ""
	if key == "":
		return
	var id := exploration.last_shrine(key)
	if Net.arrival.begins_with(Net.SHRINE_ARRIVAL):
		id = Net.arrival.substr(Net.SHRINE_ARRIVAL.length())  # fast travelled here from another zone
	elif Net.arrival != "":
		return  # just walked here from another zone: start at the way in
	var s := Shrine.by_id(get_tree(), StringName(id))
	if s == null:
		return
	_spawn = s.spawn_transform()
	global_position = _spawn.origin
	velocity = Vector3.ZERO
	_face_spawn_direction()
	_write_net_state()


func save_character() -> void:
	if not is_multiplayer_authority() or stats == null or not Net.save_settings_enabled:
		return
	SaveSystem.save_character({
		"name": Net.player_name,
		"class": String(stats.class_data.id),
		"body": net_body,
		"color": net_color,
		"face": net_face,
		"style": net_style,
		"level": stats.level,
		"xp": stats.xp,
		"talents": stats.talents.map(func(t: StringName) -> String: return String(t)),
		"subclass": String(stats.subclass.id) if stats.subclass else "",
		"skills": _skills_to_save(),
		"inventory": inventory.to_dict(),
		"worlds": exploration.to_dict(),
	})


func _skills_to_save() -> Dictionary:
	var out := {}
	for id in stats.skills:
		out[String(id)] = int(stats.skills[id])
	return out


func _load_character(data: Dictionary) -> void:
	net_class = StringName(data.get("class", default_class.id))
	net_body = int(data.get("body", 0))
	net_color = int(data.get("color", 0))
	net_face = str(data.get("face", ""))
	net_style = str(data.get("style", ""))
	inventory.load_dict(data.get("inventory", {}))
	exploration.load_dict(data.get("worlds", {}))
	_set_class(Classes.by_id(net_class))
	stats.level = int(data.get("level", 1))
	stats.xp = int(data.get("xp", 0))
	for t in data.get("talents", []):
		stats.talents.append(StringName(t))
	var saved_sub := Subclasses.by_id(StringName(data.get("subclass", "")))
	if saved_sub and saved_sub.primary_class == stats.class_data.id:
		stats.set_subclass(saved_sub)
		net_subclass = saved_sub.id
		stats.load_skills(data.get("skills", {}))
	_refresh_gear()
	health = max_health()
	stamina = max_stamina()


func _autosave() -> void:
	save_character()
	if is_inside_tree():
		get_tree().create_timer(AUTOSAVE_INTERVAL, false).timeout.connect(_autosave)


func _exit_tree() -> void:
	save_character()


# --- Abilities: used by AbilityCaster -------------------------------------------

func can_start_ability() -> bool:
	return state == State.MOVE and is_on_floor()


## A strike ability (Shield Bash, Hamstring, Behead, Cleave): a weapon swing.
func start_ability_strike(a: AbilityData) -> void:
	a = caster.strike_version(a)
	_strike_hits = 0
	_start_attack(a.attack, _input_direction(), true, -1.0, true)
	_ability_strike = a


## A cast ability: shouts, throws, charges, stances.
func start_cast(a: AbilityData) -> void:
	_weapons_ready()
	_cast = a
	_cast_done = false
	_cast_hits.clear()
	is_sprinting = false
	_stop_blocking()
	_aim_attack(_input_direction())
	_cast_dir = model.forward()
	_cast_from = global_position
	_charge_over = false
	if a.kind == AbilityData.Kind.GHOST_LUNGE:
		_iframe_timer = maxf(_iframe_timer, a.cast_time + 0.05)
	if a.kind == AbilityData.Kind.FEINT:
		var side := _move_input().x
		_cast_dir = model.forward().cross(Vector3.UP) * (-1.0 if side < 0.0 else 1.0)
	if a.kind == AbilityData.Kind.KNIGHTS_CHARGE:
		var foe := forward_target(a.ability_range + 1.0)
		if foe:
			var way := foe.global_position - global_position
			way.y = 0.0
			if way.length() > 0.1:
				model.face_instantly(way)
				_cast_dir = model.forward()
	if a.kind == AbilityData.Kind.LUNGE:
		_iframe_timer = maxf(_iframe_timer, 0.25)
		# Lock-on: lunge straight at the targeted enemy.
		var victim := forward_target(a.ability_range * stats.mod_mult("lunge_distance_mult") + 1.0)
		if victim:
			var to := victim.global_position - global_position
			to.y = 0.0
			if to.length() > 0.1:
				model.face_instantly(to)
				_cast_dir = model.forward()
	_set_state(State.CAST)
	if a.cast_anim != &"":
		model.play(a.cast_anim, 0.08, a.cast_anim_speed, true)
	caster.cast_begun(a)


## A hit built from this player's numbers (for abilities that hit directly).
func make_hit(damage: float, poise: float) -> HitInfo:
	var hit := HitInfo.new()
	hit.attacker = self
	hit.origin = global_position
	hit.damage = damage
	hit.poise_damage = poise
	hit.attacker_level = level()
	hit.threat_mult = stats.mod_mult("threat_mult") + stats.mod_add("threat_mult_add")
	return hit


## The enemy you're locked on to, or the best one ahead of you within range.
func forward_target(max_range: float) -> Node3D:
	if targeting.has_target() and targeting.target.global_position.distance_to(global_position) <= max_range:
		return targeting.target
	var best: Node3D
	var best_angle := 50.0
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Node3D
		if e == null or not e.call(&"can_be_locked"):
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		if to.length() > max_range:
			continue
		var angle := rad_to_deg(model.forward().angle_to(to))
		if angle < best_angle:
			best_angle = angle
			best = e
	return best


## Where the middle of your screen points, at most `max_range` meters away
## (on the ground). Used to throw embers, lanterns and beacons.
func aim_point(max_range: float) -> Vector3:
	var cam := camera_rig.camera
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 80.0, 1 | 4)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var point: Vector3 = hit.position if hit else from + dir * 80.0
	var flat := point - global_position
	flat.y = 0.0
	if flat.length() > max_range:
		point = global_position + flat.normalized() * max_range + Vector3.UP * 2.0
	# Drop it onto the ground.
	var down := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 3.0, point + Vector3.DOWN * 20.0, 1)
	var ground := space.intersect_ray(down)
	return ground.position if ground else Vector3(point.x, global_position.y, point.z)


func _state_cast(delta: float) -> void:
	var a := _cast
	# Arcane Surge: dodging out of the channel cancels it for free (the state change
	# below tells the caster, see _set_state).
	if a.pay_on_release and not _cast_done and _has_buffered(&"roll") and _can_roll():
		_consume(&"roll")
		_cast = null
		_start_roll(_input_direction())
		return
	var h := Vector3.ZERO
	match a.kind:
		AbilityData.Kind.KNIGHTS_CHARGE:
			if _state_time < 0.45:
				if stats.ability_rank(a) >= 5 and _input_direction().length() > 0.2:  # steer it
					_cast_dir = _cast_dir.slerp(_input_direction().normalized(), minf(delta * 6.0, 1.0)).normalized() \
							if _cast_dir.dot(_input_direction().normalized()) > -0.9 else _cast_dir
					model.face_instantly(_cast_dir)
				h = _cast_dir * (a.ability_range / 0.45)
				caster.dash_hit(a, _cast_hits)
				if _something_close_in_front(0.9):
					h = Vector3.ZERO
			elif not _charge_over:
				_charge_over = true
				caster.charge_ended(a, _cast_hits)
		AbilityData.Kind.GHOST_LUNGE:
			var foe: Node3D = caster.ghost.get("foe") if is_instance_valid(caster.ghost.get("foe")) else null
			if not _cast_done:
				global_position = _cast_from.lerp(caster.ghost["to"], clampf(_state_time / a.cast_time, 0.0, 1.0))
				velocity.y = 0.0
			if foe:
				model.face_instantly(foe.global_position - global_position)
		AbilityData.Kind.SHOULDER_CHARGE, AbilityData.Kind.LUNGE:
			var dist := a.ability_range * stats.mod_mult("charge_distance_mult" if a.kind == AbilityData.Kind.SHOULDER_CHARGE else "lunge_distance_mult")
			var dash_time := 0.4
			if _state_time < dash_time:
				h = _cast_dir * (dist / dash_time)
				caster.dash_hit(a, _cast_hits)
				if _something_close_in_front(0.9):
					h = Vector3.ZERO
		AbilityData.Kind.FEINT:
			if _state_time < 0.25:
				h = _cast_dir * 8.0
		AbilityData.Kind.HOLD_THE_LINE:
			is_blocking = true
			caster.hold_line_cover(a)
			model.play(CharacterModel.ANIM_BLOCK, 0.1)
	velocity.x = h.x
	velocity.z = h.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	if not _cast_done and _state_time >= a.cast_time:
		_cast_done = true
		caster.cast_effect(a)
	var end := a.lock_time
	if a.kind == AbilityData.Kind.HOLD_THE_LINE:
		end = a.duration
		if _state_time > 0.5 and _consume(&"roll"):
			end = 0.0
	if _state_time >= end:
		is_blocking = false
		_cast = null
		_set_state(State.MOVE)


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Keyboard runs by default (shift held sprints, caps lock held walks); a gamepad stick keeps its analog walk / run.
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_pad_id = event.device
		_using_pad = true
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_using_pad = false
	if Net.typing or Net.in_menu:
		return
	# Gamepad: hold LT, then A/B/X/Y/RB/RT use abilities 1-6, and D-pad down/right/up/left 7 to 10.
	if Input.is_action_pressed("ability_modifier") and event is InputEventJoypadButton and event.pressed:
		var map := {JOY_BUTTON_A: 0, JOY_BUTTON_B: 1, JOY_BUTTON_X: 2, JOY_BUTTON_Y: 3, JOY_BUTTON_RIGHT_SHOULDER: 4,
				JOY_BUTTON_DPAD_DOWN: 6, JOY_BUTTON_DPAD_RIGHT: 7, JOY_BUTTON_DPAD_UP: 8, JOY_BUTTON_DPAD_LEFT: 9}
		if map.has(event.button_index):
			_buffer(StringName("ability_%d" % map[event.button_index]))
			get_viewport().set_input_as_handled()
			return
	if Input.is_action_pressed("ability_modifier") and event.is_action_pressed("heavy_attack"):
		_buffer(&"ability_5")
		return
	for i in Hotbar.MAX_SLOTS:
		if event.is_action_pressed("ability_%d" % (i + 1)):
			_buffer(StringName("ability_%d" % i))
			return
	if event.is_action_pressed("jump"):
		_buffer(&"jump")
	elif event.is_action_pressed("light_attack"):
		_buffer(&"light")
	elif event.is_action_pressed("heavy_attack"):
		_buffer(&"heavy")
	elif event.is_action_pressed("flask"):
		_buffer(&"flask")
	elif event.is_action_pressed("interact"):
		_buffer(&"interact")
	elif event.is_action_pressed("lock_on"):
		if state != State.DEAD and not targeting.toggle():
			camera_rig.recenter(model.forward())
	elif event.is_action_pressed("swap_weapons"):
		_buffer(&"swap")
	elif event.is_action_pressed("sheathe"):
		_buffer(&"sheathe")
	elif event.is_action_pressed("debug_equip_load"):
		var i := TEST_EXTRA_LOADS.find(_debug_load)
		_debug_load = TEST_EXTRA_LOADS[(i + 1) % TEST_EXTRA_LOADS.size()]
		_refresh_gear()
	elif event.is_action_pressed("debug_reset"):
		respawn()
	elif event.is_action_pressed("debug_level_up"):
		set_level(stats.level + 1)
	elif event.is_action_pressed("debug_level_reset"):
		set_level(1)


## Remember a button press briefly, so pressing it slightly early still works.
func _buffer(action: StringName) -> void:
	if action == &"jump" and tuning.responsive_motion:
		_jump_left = tuning.jump_buffer
		return
	_buffered = action
	_buffer_timer = tuning.input_buffer_time


func _consume(action: StringName) -> bool:
	if _buffered == action and _buffer_timer > 0.0:
		_buffered = &""
		return true
	return false


func _has_buffered(action: StringName) -> bool:
	return _buffered == action and _buffer_timer > 0.0


## Shift / gamepad B: a tap rolls, holding it sprints (for as long as it is held).
func _read_dodge_button(delta: float) -> void:
	# Typing in chat or in a menu: Shift is a capital letter there, not a roll.
	if Net.typing or Net.in_menu or Input.is_action_pressed("ability_modifier"):
		_dodge_held = -1.0
		_sprint_held = false
		return
	if Input.is_action_just_pressed("dodge_sprint"):
		_dodge_held = 0.0
	elif _dodge_held >= 0.0:
		if Input.is_action_pressed("dodge_sprint"):
			_dodge_held += delta
		else:
			if _dodge_held < tuning.dodge_hold_time:
				_buffer(&"roll")
			_dodge_held = -1.0
	_sprint_held = _dodge_held >= tuning.dodge_hold_time


func _move_input() -> Vector2:
	if Net.typing or Net.in_menu:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back",
			tuning.stick_deadzone if tuning.responsive_motion else -1.0)


## Turn stick/WASD input into a world direction, relative to the camera.
func _input_direction() -> Vector3:
	var v := _move_input()
	return camera_rig.flat_basis() * Vector3(v.x, 0.0, v.y)


## Running is the default pace; holding the walk key (caps lock) slows to a walk.
func _wants_run() -> bool:
	return not Input.is_action_pressed("walk")


func _wants_sprint() -> bool:
	return _sprint_held


## Which ability slot is waiting in the input buffer (-1 = none).
func _buffered_ability() -> int:
	if _buffer_timer > 0.0 and String(_buffered).begins_with("ability_"):
		return String(_buffered).trim_prefix("ability_").to_int()
	return -1


# --- Main loop ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_update_lantern(delta)
	if not is_multiplayer_authority():
		_proxy_update(delta)
		return
	if not _placed:
		return
	if travelling:
		velocity = Vector3.ZERO
		_write_net_state()
		return
	model.blend_scale = tuning.blend_scale if tuning.layered_motion else 1.0
	_authority_update(delta)
	_update_weapons_out()
	if _hitstop <= 0.0:
		_pose.update(self, delta)
	_write_net_state()


## Share what this character is doing with everyone else.
func _write_net_state() -> void:
	net_pos = global_position
	net_yaw = model.rotation.y
	net_anim = model.current_anim()
	net_anim_speed = model.get_speed()
	net_anim_count = model.play_count
	net_state = state
	net_stealth = _stealth_code()
	net_health = health
	net_max_health = max_health()
	net_bleed = _bleed
	net_level = level()


## Copy what the owner's machine says this character is doing.
func _proxy_update(delta: float) -> void:
	if net_class != &"" and (stats == null or stats.class_data.id != net_class):
		_set_class(Classes.by_id(net_class))
	if stats and (stats.subclass.id if stats.subclass else &"") != net_subclass:
		stats.set_subclass(Subclasses.by_id(net_subclass))
	_refresh_gear()
	_apply_look()
	if global_position.distance_to(net_pos) > 4.0:
		global_position = net_pos
	else:
		global_position = global_position.lerp(net_pos, 1.0 - exp(-18.0 * delta))
	model.rotation.y = lerp_angle(model.rotation.y, net_yaw, 1.0 - exp(-18.0 * delta))
	model.mirror(net_anim, net_anim_speed, net_anim_count)
	_update_weapons_out()
	if net_react.w != _seen_react:
		var first := _seen_react == 0.0 and net_react.w > 1.0  # just joined: an old blow, not a new one
		_seen_react = net_react.w
		var push := Vector3(net_react.x, 0.0, net_react.y)
		if not first and push.length() > 0.001:
			model.react(push, push.length(), &"block" if net_react.z > 0.5 else &"flesh")
	state = net_state as State
	health = net_health
	if stats and stats.level != net_level:
		stats.level = net_level
	if _name_label:
		_name_label.text = "%s  %d%s" % [player_name, net_level, "  (DOWN)" if state == State.DOWNED else ""]


func _authority_update(delta: float) -> void:
	_clock += delta
	if _hitstop <= 0.0 or not tuning.responsive_motion:
		_buffer_timer = maxf(0.0, _buffer_timer - delta)
		_jump_left = maxf(0.0, _jump_left - delta)
	if Net.in_menu or Net.typing:
		_jump_left = 0.0
		_buffered = &""
	floor_constant_speed = tuning.responsive_motion
	floor_snap_length = tuning.floor_snap if tuning.responsive_motion else 0.5
	floor_max_angle = deg_to_rad(tuning.slope_limit if tuning.responsive_motion else 45.0)
	_read_dodge_button(delta)
	if Input.is_action_just_pressed("block") and not (Net.typing or Net.in_menu):
		_guard_pressed_at = _clock

	# Hit-stop: everything about this character pauses for a moment.
	if _hitstop > 0.0:
		_hitstop -= delta
		model.hold(true)
		return
	model.hold(false)

	_counter_left = maxf(0.0, _counter_left - delta)
	_state_time += delta
	_since_roll += delta
	_iframe_timer = maxf(0.0, _iframe_timer - delta)
	_evade_timer = maxf(0.0, _evade_timer - delta)
	_guard_react = maxf(0.0, _guard_react - delta)
	_cheat_death_cd = maxf(0.0, _cheat_death_cd - delta)
	_poise_timer -= delta
	if _poise_timer <= 0.0:
		_poise = max_poise()
	_tick_effects(delta)

	match state:
		State.MOVE:
			_state_move(delta)
		State.AIR:
			_state_air(delta)
		State.ROLL:
			_state_roll(delta)
		State.LANDING:
			_state_stunned(delta, tuning.hard_landing_time)
		State.ATTACK:
			_state_attack(delta)
		State.DRINK:
			_state_drink(delta)
		State.CAST:
			_state_cast(delta)
		State.CLIMB:
			_state_climb(delta)
		State.STAGGER, State.GUARD_BREAK:
			_state_stunned(delta, _stun_time)
		State.DOWNED:
			_state_downed(delta)
		State.DEAD:
			_state_dead(delta)

	_update_knock(delta)
	if state != State.MOVE and state != State.CAST and is_blocking:
		_stop_blocking()
	if global_position.y < KILL_HEIGHT and state != State.DEAD:
		health = 0.0
		_died_falling = true
		_die()
	# Remember the last solid ground you stood on (for fall deaths).
	if state == State.MOVE and is_on_floor():
		_last_safe_pos = global_position
	_update_stamina(delta)
	if show_debug and is_invulnerable():
		model.set_overlay("iframes", Color(0.4, 0.8, 1.0, 0.35))
	elif model.overlay_kind() == "iframes":
		model.set_overlay("")


func _tick_effects(delta: float) -> void:
	if state == State.DEAD:
		return
	var dot := effects.tick(delta)
	if dot > 0.0 and state != State.DOWNED:
		_apply_damage(max_health() * dot)


func _set_state(new_state: State) -> void:
	if new_state != State.MOVE and new_state != State.AIR:
		_drop_windup()
	if state == State.CLIMB and new_state != State.CLIMB:
		model.ladder_pose(false)
	_end_dive()
	# Leaving a cast by any road (stagger, guard break, roll, down, death...) interrupts
	# a channel that has not released yet. The caster knows whether one is running.
	if state == State.CAST and new_state != State.CAST and caster != null:
		caster.cast_interrupted()
		effects.remove_mod(&"hold_line")  # Hold the Line covers you only while you hold it
	# Leaving MOVE stands you up. A swing from a crouch remembers it, to crouch again if it hits nothing.
	if new_state != State.MOVE:
		var from_crouch := new_state == State.ATTACK and (is_crouching or (state == State.ATTACK and _recrouch))
		if from_crouch and state != State.ATTACK:
			_attack_landed = false
		_recrouch = from_crouch
		is_crouching = false
	elif _recrouch:
		is_crouching = not _attack_landed and _can_crouch()
		_recrouch = false
	# A sprinting attack ending any way at all (finished, rolled out of, knocked out of)
	# starts its cooldown and stamina pause.
	if _sprint_attack and state == State.ATTACK:
		_end_sprint_attack()
	if new_state in [State.ROLL, State.GUARD_BREAK, State.STAGGER, State.DEAD, State.DOWNED]:
		_counter_left = 0.0
		_perfect_guard = false
	if state == State.ATTACK and new_state != State.ATTACK:
		_charging = false
		_counter_strike = false
		_is_riposte = false
		_riposte_victim = null
		_ability_strike = null
		_air_attack = false
		_plunging = false
	state = new_state
	_state_time = 0.0


## Crouching isn't possible while overloaded or wading in the river.
func _can_crouch() -> bool:
	return load_tier() != PlayerTuning.LoadTier.OVERLOADED and _water_mult() >= 1.0


## Vanished (the Assassin): only bosses still see this player. Known on every machine.
func is_hidden() -> bool:
	return (net_stealth if not is_multiplayer_authority() else _stealth_code()) == 5


## Striking gives you away.
func reveal() -> void:
	effects.remove_mod(&"vanished")
	effects.remove_mod(&"shadowed")  # hidden by a friend


## 0 normal, 1 walking or still, 2 crouch moving, 3 crouch still, 4 loud (sprint, attack, roll), 5 vanished.
func _stealth_code() -> int:
	if effects.any("hidden"):
		return 5
	var moving := Vector2(velocity.x, velocity.z).length() > 0.3
	if is_sprinting or state == State.ATTACK or state == State.ROLL:
		return 4
	if is_crouching:
		return 2 if moving else 3
	return 1 if (is_walking or not moving) else 0


## How far enemies can see you, as a share of their sight range (enemies use it from stage 2).
func seen_mult() -> float:
	match net_stealth if not is_multiplayer_authority() else _stealth_code():
		2: return tuning.crouch_seen_mult
		3: return tuning.crouch_still_seen_mult
	return 1.0


## How far enemies can hear you, as a share of their hearing range (enemies use it from stage 2).
## Friends' copies only know "walking or still" (code 1), so they count as walking.
func heard_mult() -> float:
	var code := net_stealth if not is_multiplayer_authority() else _stealth_code()
	match code:
		5: return 0.0
		4: return tuning.loud_heard_mult
		3: return 0.0
		2: return tuning.crouch_heard_mult
		1:
			if is_multiplayer_authority() and not is_walking and Vector2(velocity.x, velocity.z).length() <= 0.3:
				return tuning.still_heard_mult
			return tuning.walk_heard_mult
	return 1.0


func _state_move(delta: float) -> void:
	if _windup >= 0.0:
		_state_gather(delta)
		return
	# Walked off a ledge? A short grace period still lets you jump.
	if is_on_floor():
		_off_floor_time = 0.0
	else:
		_off_floor_time += delta
		if _off_floor_time > tuning.coyote_time:
			_enter_air(false)
			_state_air(delta)
			return

	var dir := _input_direction()
	var amount := minf(dir.length(), 1.0)

	var slot := _buffered_ability()
	if slot >= 0:
		_buffered = &""
		if caster.try_use(slot):
			return
	if _consume(&"roll") and _can_roll():
		_start_roll(dir)
		return
	if (_jump_left > 0.0 or _consume(&"jump")) and _can_jump():
		_jump_left = 0.0
		_start_jump()
		return
	if _has_buffered(&"light") and stamina > 0.0:
		_consume(&"light")
		_start_light_attack(dir)
		return
	if _has_buffered(&"heavy") and stamina > 0.0 and weapon.heavy:
		_consume(&"heavy")
		_start_heavy_attack(dir)
		return
	if _update_revive(delta):
		move_and_slide()
		return
	if _consume(&"swap"):
		_swap_weapons()
	if _consume(&"sheathe") and not is_blocking:
		_toggle_sheathe()
	if _consume(&"flask"):
		_start_drink()
		return
	if _consume(&"interact") and _nearest_downed_friend() == null:
		var thing := nearest_interactable()
		if thing:
			thing.call(&"interact", self)

	# Blocking
	var wants_block := Input.is_action_pressed("block") and not (Net.in_menu or Net.typing)  # LB / right-click work the menus
	if wants_block and not is_blocking:
		# No guard on an empty (exhausted) stamina bar; it comes back as stamina refills.
		if not exhausted and stamina > 0.0:
			_begin_guard()
		elif Input.is_action_just_pressed("block"):
			stamina_refused.emit()
	elif not wants_block and is_blocking:
		_stop_blocking()

	var locked := targeting.has_target()
	var overloaded := load_tier() == PlayerTuning.LoadTier.OVERLOADED
	# Crouch is a toggle on the ground; blocking, sprinting, heavy load and deep water stand you up.
	if Input.is_action_just_pressed("crouch") and not (Net.typing or Net.in_menu) and is_on_floor():
		is_crouching = not is_crouching and not is_blocking and not overloaded and _water_mult() >= 1.0
	# WASD runs; holding shift sprints, holding caps lock walks; a gamepad stick runs at full tilt (walks when gentle).
	var run_wanted := _wants_run() or _wants_sprint()
	if _using_pad:
		is_walking = not run_wanted or (amount > 0.0 and amount < tuning.walk_stick_threshold)
	else:
		is_walking = not run_wanted
	is_sprinting = _wants_sprint() and amount > 0.3 and not overloaded and not _sprint_locked \
			and stamina > 0.0 and not is_blocking and (not exhausted or not tuning.deliberate_combat)
	if is_sprinting:
		_sprinted_at = Engine.get_physics_frames()
	if is_crouching and (is_sprinting or is_blocking or overloaded or _water_mult() < 1.0):
		is_crouching = false

	var armed := is_armed()
	var speed := tuning.armed_speed if armed else tuning.run_speed
	if is_sprinting:
		speed = tuning.sprint_speed
	elif is_blocking:
		speed = tuning.block_speed_reference  # shared out by direction in _block_speed()
	elif is_crouching:
		speed = tuning.crouch_speed * (tuning.crouch_gentle_mult if amount < tuning.walk_stick_threshold else 1.0)
	elif is_walking:
		speed = tuning.walk_speed
	elif locked:
		speed = minf(tuning.lock_on_speed, speed)
	speed *= effects.move_mult() * (1.0 + inventory.stat_total("move_speed")) * _water_mult()

	# Combat stance (locked on, or guard up): the body faces the foe, or where the
	# camera looks, and you sidestep and backpedal around that facing.
	if tuning.responsive_motion and amount < 1.0:
		if is_blocking or is_crouching or locked or is_sprinting:
			speed *= pow(amount, tuning.stick_curve)
		else:
			speed *= GroundMotor.strength(amount, is_walking, tuning)
	var stance := (locked or is_blocking) and not is_sprinting
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var target_velocity := Vector3.ZERO
	if is_sprinting:
		# Sprinting turns in wide arcs: you go where your body points.
		model.turn_smooth(dir, 5.0, tuning.sprint_turn_speed * 0.5, delta)
		target_velocity = model.forward() * speed
	elif stance:
		if locked:
			model.turn_smooth(targeting.target_point() - global_position, 14.0, 180.0, delta)
		else:
			model.turn_smooth(camera_rig.flat_basis() * Vector3.FORWARD, tuning.turn_sharpness, 180.0, delta)
		if amount > 0.0:
			target_velocity = dir.normalized() * (_block_speed(dir, speed) if is_blocking else _stance_speed(dir, speed))
	else:
		if amount > 0.0:
			target_velocity = dir.normalized() * speed
			model.turn_smooth(dir, tuning.turn_sharpness, 180.0, delta)

	if tuning.responsive_motion and is_on_floor():
		target_velocity = GroundMotor.glide(target_velocity, _leaning_on)
	# In stance, changing direction slows through a stop instead of swinging round.
	horizontal = _steer(horizontal, target_velocity, target_velocity.length() if stance else speed,
			amount > 0.0 and not is_sprinting and not stance, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	var before := global_position
	var grounded := is_on_floor()
	move_and_slide()
	_leaning_on = get_wall_normal() if is_on_wall() else Vector3.ZERO
	if grounded and tuning.responsive_motion and is_on_wall() and is_on_floor():
		var travel := global_position - before
		var remaining := maxf(0.0, horizontal.length() * delta - travel.dot(horizontal.normalized()))
		var height := global_position.y
		GroundMotor.step_up(self, horizontal.normalized() * remaining, tuning.step_height, horizontal)
		if global_position.y > height + 0.001:
			_leaning_on = Vector3.ZERO  # up the step, not along it

	if is_sprinting and horizontal.length() > 1.0:
		_spend_stamina(tuning.sprint_stamina_per_second * delta)
		if stamina <= 0.0:
			_sprint_locked = true
	if is_blocking:
		if _guard_react <= 0.0:
			model.play(CharacterModel.ANIM_BLOCK, 0.12)
	else:
		var ground := Vector3(velocity.x, 0.0, velocity.z)
		if is_crouching:
			# Low and slow: the crouch clips, scaled to how fast you creep.
			if ground.length() > 0.15:
				model.play(&"Crouch_Fwd", 0.2, clampf(ground.length() / tuning.crouch_speed, 0.5, 1.2))
			else:
				model.play(&"Crouch_Idle", 0.2)
			return
		var side_stepping := stance and amount > 0.0 and absf(dir.normalized().dot(model.forward())) < 0.5
		if side_stepping:
			# Keep the fighting stance; the model steps the feet out and in (StanceSteps).
			model.play(model.idle_anim, 0.25)
		else:
			var backward := stance and ground.length() > 0.15 and ground.normalized().dot(model.forward()) < -0.5
			# The armed pace is a brisk walk; only a big speed bonus makes it a jog.
			var brisk := armed and ground.length() < tuning.armed_speed * 1.2
			model.update_locomotion(ground.length(), is_sprinting, is_walking or brisk, backward)


## Combat stance speed for a push in `dir`: full `speed` straight at the foe, slower
## backing off, and a slow side-step across. Diagonals lean toward the side-step.
func _stance_speed(dir: Vector3, speed: float) -> float:
	var ahead := dir.normalized().dot(model.forward())
	var straight := speed * (tuning.stance_back_mult if ahead < 0.0 else 1.0)
	var side := minf(speed, tuning.stance_side_speed)
	return lerpf(side, straight, pow(absf(ahead), 4.0))


## Guard up: slow and deliberate. Forward is block_forward_mult of `reference`, backing
## off block_back_mult, and strafing block_side_mult, the slowest. Diagonals lean
## toward the strafe, like the combat-stance side-step.
func _block_speed(dir: Vector3, reference: float) -> float:
	var ahead := dir.normalized().dot(model.forward())
	var straight := reference * (tuning.block_forward_mult if ahead >= 0.0 else tuning.block_back_mult)
	var side := reference * tuning.block_side_mult
	return lerpf(side, straight, pow(absf(ahead), 4.0))


## Move the current velocity toward the wanted one. While walking or running,
## keep your speed through turns instead of slowing to a stop.
func _steer(horizontal: Vector3, target_velocity: Vector3, speed: float, keep_speed: bool, delta: float) -> Vector3:
	if tuning.responsive_motion:
		return GroundMotor.steer(horizontal, target_velocity, tuning, delta)
	if keep_speed and horizontal.length() > 0.1:
		var cur_speed := horizontal.length()
		var cur_dir := horizontal / cur_speed
		var want_dir := target_velocity.normalized()
		var max_turn := deg_to_rad(tuning.direction_change_speed) * delta
		var angle := cur_dir.signed_angle_to(want_dir, Vector3.UP)
		if absf(angle) > PI - 0.05:
			angle = PI  # straight reversal: pick a side
		cur_dir = cur_dir.rotated(Vector3.UP, clampf(angle, -max_turn, max_turn))
		var rate := tuning.acceleration if cur_speed < speed else tuning.deceleration
		return cur_dir * move_toward(cur_speed, speed, rate * delta)
	var rate2 := tuning.acceleration if target_velocity.length() >= horizontal.length() else tuning.deceleration
	return horizontal.move_toward(target_velocity, rate2 * delta)


func _stop_blocking() -> void:
	if is_blocking:
		_regen_cooldown = maxf(_regen_cooldown, tuning.block_release_regen_delay)
	is_blocking = false


# --- Attacks ------------------------------------------------------------------

func _start_light_attack(dir: Vector3) -> void:
	# Riposte a stunned enemy in front of you.
	var victim := _find_riposte_victim()
	if victim and weapon.riposte:
		_is_riposte = true
		_riposte_victim = victim
		model.face_instantly(victim.global_position - global_position)
		victim.call(&"begin_riposte", self)
		_start_attack(weapon.riposte, Vector3.ZERO, false)
		return
	if is_blocking and weapon.move(&"guard_counter"):
		_stop_blocking()
		_start_attack(weapon.move(&"guard_counter"), dir)
	elif _since_roll <= tuning.rolling_attack_window and _roll_backward and weapon.move(&"backstep_attack"):
		_start_attack(weapon.move(&"backstep_attack"), dir)
	elif _has_sprint_momentum() and weapon.move(&"running_light"):
		_try_sprint_attack(weapon.move(&"running_light"), dir, false)
	elif _since_roll <= tuning.rolling_attack_window and weapon.rolling_attack:
		_start_attack(weapon.rolling_attack, dir)
	else:
		# Pressed soon after the last swing ended: the next swing in the combo (back the other way).
		_combo_index = _combo_next if _combo_keep > 0.0 and _combo_next < weapon.light_combo.size() else 0
		_combo_keep = 0.0
		_start_attack(weapon.light_combo[_combo_index], dir)


## Heavy attack on the ground: running, rolling and guard variants, or the charged heavy.
func _start_heavy_attack(dir: Vector3) -> void:
	var variant: AttackData
	if _has_sprint_momentum() and weapon.move(&"running_heavy"):
		_try_sprint_attack(weapon.move(&"running_heavy"), dir, true)
		return
	elif _since_roll <= tuning.rolling_attack_window:
		variant = weapon.move(&"rolling_heavy")
	elif is_blocking:
		variant = weapon.move(&"guard_counter")
		_stop_blocking()
	if variant:
		_start_attack(variant, dir)
		return
	if not _start_attack(weapon.heavy, dir):
		return
	_charging = true
	_charge = 0.0


## Really sprinting: sprint held and already moving at sprint_attack_min_speed_ratio of
## your own top sprint speed, and the last sprinting attack's cooldown is over.
func _has_sprint_momentum() -> bool:
	var ground := Vector3(velocity.x, 0.0, velocity.z).length()
	return is_sprinting and is_on_floor() and _sprint_attack_cd <= 0.0 \
			and ground >= tuning.sprint_attack_min_speed_ratio * sprint_top_speed()


## How fast you sprint right now, flat out (gear, slows and water included).
func sprint_top_speed() -> float:
	return tuning.sprint_speed * effects.move_mult() * (1.0 + inventory.stat_total("move_speed")) * _water_mult()


## Sprinting light (`heavy` false) or heavy attack: costs a share of the weapon's basic
## light / heavy stamina (PlayerTuning "Sprinting attacks") and needs all of it up front.
## Refused for lack of stamina, nothing happens (you keep running).
func _try_sprint_attack(a: AttackData, dir: Vector3, heavy: bool) -> void:
	var base: AttackData = weapon.heavy if heavy else (weapon.light_combo[0] if not weapon.light_combo.is_empty() else a)
	var cost := (base.stamina_cost if base else a.stamina_cost) \
			* (tuning.sprint_heavy_stamina_mult if heavy else tuning.sprint_light_stamina_mult)
	if not tuning.deliberate_combat and not _can_afford(cost * effects.product("stamina_cost")):
		return
	var entry_speed := Vector3(velocity.x, 0.0, velocity.z).length()
	# Strike the way you're running (a locked target or soft target still turns you, as usual).
	if not _start_attack(a, dir if dir.length() > 0.1 else model.forward(), true, cost):
		return
	_sprint_attack = true
	# Slowing evenly from entry_speed to 0 over T covers entry_speed * T / 2 = the lunge distance.
	_sprint_carry = entry_speed
	_sprint_carry_time = 2.0 * (tuning.sprint_heavy_lunge if heavy else tuning.sprint_light_lunge) / maxf(entry_speed, 1.0)
	_sprint_carry_left = _sprint_carry_time


func _end_sprint_attack() -> void:
	_sprint_attack = false
	_sprint_carry = 0.0
	_sprint_attack_cd = tuning.sprint_attack_cooldown
	_regen_cooldown = maxf(_regen_cooldown, tuning.sprint_attack_regen_delay)


## Attack while airborne: a jump attack, or a plunge when you're high above the ground.
func _try_air_attack() -> bool:
	var heavy := _has_buffered(&"heavy")
	if not (heavy or _has_buffered(&"light")) or stamina <= 0.0:
		return false
	_consume(&"heavy" if heavy else &"light")
	var dir := _input_direction()
	var a: AttackData
	var plunge := false
	if _height_above_ground() >= PLUNGE_HEIGHT and velocity.y < 1.0:
		a = weapon.move(&"plunge")
		plunge = a != null
	if a == null:
		a = weapon.move(&"jump_heavy" if heavy else &"jump_light")
	if a == null:
		return false
	if not _start_attack(a, dir, false):
		return false
	_air_attack = true
	_plunging = plunge
	return true


func _height_above_ground() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 60.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return global_position.y - hit.position.y if hit else 60.0


## `cost` overrides the attack's own stamina cost (sprinting attacks set it).
func _start_attack(a: AttackData, dir: Vector3, aim := true, cost := -1.0, ability := false) -> bool:
	if a == null:
		return false
	var price := (a.stamina_cost if cost < 0.0 else cost) * effects.product("stamina_cost")
	if tuning.deliberate_combat and not ability:
		price *= tuning.attack_cost
		if price > 0.0 and not _can_afford(price):
			return false
	_weapons_ready()
	_counter_strike = _counter_left > 0.0 and a == weapon.move(&"guard_counter")
	_counter_left = 0.0
	_strike_heading = Vector3.ZERO
	if _sprint_attack:
		_end_sprint_attack()
	_attack_target = null
	_reach_used = 0.0
	if aim:
		if tuning.deliberate_combat and not ability and a.projectile_speed <= 0.0:
			_strike_heading = dir.normalized() if dir.length() > 0.1 else model.forward()
			_attack_target = targeting.target if targeting.has_target() else targeting.find_soft_target(_strike_heading)
			if is_instance_valid(_attack_target):
				_strike_heading = _attack_target.global_position - global_position
		else:
			_aim_attack(dir)
	_tempo_spent = price
	_tempo_used = false
	_tempo_open_at = -99.0
	_spend_stamina(_tempo_spent)
	_charging = false
	_charge = 0.0
	_ability_strike = null
	_air_attack = false
	_plunging = false
	if a != weapon.riposte:
		_is_riposte = false
	is_sprinting = false
	_arrow_fired = false
	_set_state(State.ATTACK)
	_swing_cued = false
	model.audio.timed_swing = tuning.contact_feedback and not ability and a.projectile_speed <= 0.0
	var clip := &""
	if tuning.layered_motion and not ability and not weapon.two_handed and a.anim == &"ual2/Sword_Heavy_Combo" \
			and (a == weapon.heavy or _counter_strike) and model.has_anim(OverheadChop.HIGH):
		clip = OverheadChop.HIGH
	model.swing_weight(weapon.impact * (1.25 if weapon.two_handed else 1.0), 1.25 if _counter_strike or _is_riposte else 1.0)
	_attack.start(a, model, clip, weapon.is_heavy(a) or _is_riposte)
	model.audio.timed_swing = false
	_attack.sweep = tuning.deliberate_combat and not ability and a.projectile_speed <= 0.0
	# Heavy swings take their time: the raise plays slower, so they hit with weight (and can be read).
	if a == weapon.heavy and a.projectile_speed <= 0.0:
		_attack.windup_scale = tuning.heavy_windup_scale
	return true


## Turn toward the locked target, or the best nearby enemy, or where you push.
func _aim_attack(dir: Vector3) -> void:
	if targeting.has_target():
		_attack_target = targeting.target
		model.face_instantly(targeting.target_point() - global_position)
		return
	var soft := targeting.find_soft_target(dir if dir.length() > 0.1 else model.forward())
	if soft:
		_attack_target = soft
		model.face_instantly(soft.global_position - global_position)
	elif dir.length() > 0.1:
		model.face_instantly(dir)


## Attack reach: during the wind-up of a melee swing aimed at someone just out of reach,
## step in so the blow lands comfortably inside its reach (at most reach_assist extra).
func _reach_speed(a: AttackData) -> float:
	if a.projectile_speed > 0.0 or _attack.past(a.hit_start) or not is_instance_valid(_attack_target):
		return 0.0
	if _attack_target.has_method("can_be_locked") and not _attack_target.call(&"can_be_locked"):
		return 0.0
	var to := _attack_target.global_position - global_position
	to.y = 0.0
	if to.length() < 0.01 or model.forward().dot(to.normalized()) < 0.7:
		return 0.0
	var radius: float = _attack_target.call(&"hit_radius") if _attack_target.has_method("hit_radius") else 0.4
	var gap := to.length() - radius - a.reach * 0.7
	if gap <= 0.05 or gap > tuning.reach_assist + 1.5:
		return 0.0  # already close enough, or too far to pretend
	var left := maxf((a.hit_start - _attack.t) / (a.anim_speed * tuning.attack_speed), 0.08)
	var room := minf(gap, tuning.reach_assist - _reach_used)
	if room <= 0.0:
		return 0.0
	return minf(room / left, tuning.reach_assist_speed)


func _state_attack(delta: float) -> void:
	var a := _attack.attack
	# Heavy attack: holding the button at the wind-up point charges it.
	var mult := 1.0
	if _charging:
		if Input.is_action_pressed("heavy_attack") and _attack.t >= a.windup_until \
				and _charge < weapon.heavy_charge_time:
			_charge = minf(weapon.heavy_charge_time, _charge + delta)
			mult = 0.0 if tuning.deliberate_combat else 0.12
		elif _attack.t >= a.windup_until:
			_charging = false
	if _plunging and _attack.t >= a.hit_start - 0.05:
		mult = 0.0  # hold the raised blade until we land
	var pace := tuning.attack_speed * effects.product("attack_speed")
	if _attack.sweep:
		pace *= weapon.tempo
		if _counter_strike:
			pace *= 1.12
	_attack.step(delta, mult * pace)
	if tuning.deliberate_combat and _charging and _attack.t >= a.windup_until and Input.is_action_pressed("heavy_attack"):
		_attack.t = a.windup_until
		if _attack.previous < a.windup_until:
			model.seek(a.windup_until)
			model.set_speed(0.0)
	# Whirlwind: spin on the spot through the hit window.
	if tuning.contact_feedback and not _swing_cued and not _ability_strike and a.projectile_speed <= 0.0 \
			and mult > 0.0 and _attack.t >= maxf(0.0, a.hit_start - 0.035):
		_swing_cued = true
		var cue := &"swing_heavy" if weapon.is_heavy(a) or _is_riposte else &"swing_light"
		Audio.sfx(cue, global_position + Vector3.UP, 0.0, clampf(1.0 / weapon.impact, 0.85, 1.15))
	if _ability_strike and _ability_strike.kind == AbilityData.Kind.WHIRLWIND \
			and _attack.t >= a.hit_start - 0.1 and _attack.t <= a.hit_end + 0.1 \
			or _ability_strike and a.arc_degrees >= 360.0 and _ability_strike.kind == AbilityData.Kind.CLEAVE \
			and _attack.t >= a.hit_start - 0.1 and _attack.t <= (a.extra_hits[-1].y if a.extra_hits.size() > 0 else a.hit_end):
		model.face_instantly(model.forward().rotated(Vector3.UP, TAU / 0.5 * delta * tuning.attack_speed))

	# Stay locked toward the target during the wind-up.
	if _attack.sweep and not _attack.past(a.hit_start) and not _is_riposte and mult > 0.0:
		if is_instance_valid(_attack_target):
			_strike_heading = _attack_target.global_position - global_position
		model.turn_toward(_strike_heading, deg_to_rad(tuning.attack_turn * weapon.tracking) * delta)
	elif not _attack.sweep and targeting.has_target() and not _attack.past(a.hit_start) and not _is_riposte:
		model.turn_toward(targeting.target_point() - global_position, deg_to_rad(360.0) * delta)

	# Lunge forward (but don't shove through whoever you're hitting).
	var lunge := _attack.lunge_speed() * pace
	if _attack.sweep:
		lunge = _attack.drive(delta) * weapon.drive * tuning.lunge_scale
	if not _air_attack:
		var assist := 0.0 if mult == 0.0 else _reach_speed(a)
		if assist > lunge:
			_reach_used += (assist - lunge) * delta
			lunge = assist
	# Sprinting attacks lunge: the run carries into the strike, slowing evenly to a stop, so
	# it covers PlayerTuning sprint_light_lunge / sprint_heavy_lunge (not a dead stop).
	if _sprint_attack and not _air_attack and _sprint_carry_left > 0.0:
		var k := clampf(_sprint_carry_left / maxf(_sprint_carry_time, 0.01), 0.0, 1.0)
		lunge = maxf(lunge, _sprint_carry * k)
		_sprint_carry_left -= delta
	if lunge > 0.0 and _something_close_in_front(1.1):
		lunge = 0.0
	if _air_attack:
		# Keep your momentum through the air; a plunge dives straight down.
		velocity.x *= 0.4 if _plunging else 1.0
		velocity.z *= 0.4 if _plunging else 1.0
		velocity.y = -24.0 if _plunging else velocity.y - tuning.gravity * delta
		_fall_peak_y = maxf(_fall_peak_y, global_position.y)
	else:
		velocity.x = model.forward().x * lunge
		velocity.z = model.forward().z * lunge
		if not is_on_floor():
			velocity.y -= tuning.gravity * delta
	move_and_slide()
	if _air_attack and is_on_floor() and velocity.y <= 0.0:
		_air_attack_landed()
		if state != State.ATTACK:
			return  # the fall killed you: don't carry on with the swing

	if _plunging:
		pass  # no blows until we land
	elif _attack.in_hit_window():
		if a.projectile_speed > 0.0:
			if not _arrow_fired:
				_arrow_fired = true
				_fire_arrow(a)
		else:
			var struck := _attack.find_new_targets(self, model.forward(), &"hittable")
			if _ability_strike and caster.strike_limit(_ability_strike) < 999:  # only the nearest
				struck.sort_custom(func(x: Node3D, y: Node3D) -> bool:
					return x.global_position.distance_squared_to(global_position) < y.global_position.distance_squared_to(global_position))
				struck.resize(clampi(caster.strike_limit(_ability_strike) - _strike_hits, 0, struck.size()))
				_strike_hits += struck.size()
			for target in struck:
				if not _is_riposte or target == _riposte_victim:
					_land_hit(target)

	# What comes next: chain, cancel or finish.
	var chain_at := a.chain_time + tuning.chain_delay
	if _attack.past(chain_at) and _has_buffered(&"light") and not _is_riposte \
			and a in weapon.light_combo and not _air_attack and stamina > 0.0:
		_consume(&"light")
		_combo_index = (weapon.light_combo.find(a) + 1) % weapon.light_combo.size()
		_start_attack(weapon.light_combo[_combo_index], _input_direction())
		return
	# (Sprinting attacks don't chain: they always play out their recovery.)
	if _attack.past(chain_at) and _has_buffered(&"heavy") and not _is_riposte and not _air_attack \
			and not _sprint_attack and stamina > 0.0:
		_consume(&"heavy")
		if _start_attack(weapon.heavy, _input_direction()):
			_charging = true
		return
	# Steady: the moment the recovery begins, a fresh tap of guard gives stamina back.
	if _attack.past(a.cancel_time) and _tempo_open_at < 0.0 and not _tempo_used:
		if _is_riposte or _air_attack or a.projectile_speed > 0.0 or _ability_strike:
			_tempo_used = true
		else:
			_tempo_open_at = _clock
			tempo_cue.emit(&"window")
			if not Input.is_action_pressed("block"):
				CombatFx.glint(global_position + Vector3.UP * 1.25 + model.forward() * 0.3, Color(0.6, 0.8, 1.0), null, 0.35)
	if _attack.past(a.cancel_time) and not _is_riposte and not _air_attack:
		if _has_buffered(&"roll") and _can_roll():
			_consume(&"roll")
			_start_roll(_input_direction())
			return
		var slot := _buffered_ability()
		if slot >= 0:
			_finish_attack()
			return
	# Guard cuts an attack short at its recovery point; a light attack's follow-through
	# can be cut even sooner, right after the blade passes.
	var guard_from := a.cancel_time
	if a in weapon.light_combo or a == weapon.rolling_attack:
		guard_from = minf(guard_from, a.hit_end + tuning.guard_cancel_after_hit)
	if _attack.past(guard_from) and not _is_riposte and not _air_attack and Input.is_action_pressed("block"):
		_finish_attack()
		return
	if _attack.done():
		# A light combo swing that played out: a quick follow-up press keeps the combo going.
		if a in weapon.light_combo and not _is_riposte and not _air_attack and not _sprint_attack:
			_combo_next = (weapon.light_combo.find(a) + 1) % weapon.light_combo.size()
			_combo_keep = tuning.combo_keep_time
		_finish_attack()


func _finish_attack() -> void:
	_is_riposte = false
	_riposte_victim = null
	_ability_strike = null
	var was_air := _air_attack
	_air_attack = false
	_plunging = false
	if was_air and not is_on_floor():
		_set_state(State.AIR)  # keep falling (the fall height carries over)
		model.play_fall()
	else:
		_set_state(State.MOVE)


## Touched the ground during an air attack: plunges strike now; any fall still hurts (a plunge softens it).
func _air_attack_landed() -> void:
	var height := maxf(0.0, _fall_peak_y - global_position.y)
	last_fall_height = height
	var a := _attack.attack
	if _plunging:
		_plunging = false
		_attack.t = maxf(_attack.t, a.hit_start)
		model.seek(_attack.t)
		camera_rig.add_shake(0.6)
		CombatFx.sparks(global_position + Vector3.UP * 0.2, Vector3.UP)
		height = 0.0
	var damage := tuning.fall_damage_fraction(height) * max_health()
	if damage > 0.0:
		take_damage(damage, true)
	_air_attack = false
	_fall_peak_y = global_position.y


## Bows: shoot an arrow at the locked target, the enemy ahead, or the center dot.
func _fire_arrow(a: AttackData) -> void:
	var from := global_position + Vector3.UP * 1.45 + model.forward() * 0.5
	var aim: Vector3
	var t := forward_target(a.projectile_range)
	if t:
		aim = t.call(&"get_lock_point")
	else:
		var cam := camera_rig.camera
		var q := PhysicsRayQueryParameters3D.create(cam.global_position,
				cam.global_position - cam.global_transform.basis.z * a.projectile_range, 1 | 4)
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		aim = hit.position if hit else cam.global_position - cam.global_transform.basis.z * a.projectile_range
	var dir := (aim - from).normalized()
	model.face_instantly(dir)
	var arrow: Node3D = ARROW_SCRIPT.new()
	arrow.set(&"shooter", self)
	arrow.set(&"attack", a)
	arrow.set(&"charge", _charge)
	arrow.set(&"direction", dir)
	arrow.set(&"speed", a.projectile_speed)
	arrow.set(&"max_range", a.projectile_range)
	var special := _ability_of(a)
	var look := caster.arrow_look(special)
	var pierce := caster.pierces(special)
	var volley := {}  # who Multi Fire has already struck
	arrow.set(&"look", look)
	arrow.set(&"pierce", pierce)
	arrow.set(&"seeks", caster.arrow_seeks(special))
	arrow.set(&"volley", volley)
	CombatFx.world().add_child(arrow)
	arrow.global_position = from
	if Net.is_online():
		_net_arrow.rpc(from, dir, a.projectile_speed, a.projectile_range, look, pierce, caster.arrow_seeks(special))
	# Multi Fire: the others fan out to both sides.
	for i in range(1, caster.arrow_count(special)):
		var way := dir.rotated(Vector3.UP, deg_to_rad(4.0 * ceilf(i / 2.0) * (1.0 if i % 2 else -1.0)))
		var more: Node3D = ARROW_SCRIPT.new()
		for part in [[&"shooter", self], [&"attack", a], [&"direction", way], [&"speed", a.projectile_speed], [&"max_range", a.projectile_range], [&"volley", volley]]:
			more.set(part[0], part[1])
		CombatFx.world().add_child(more)
		more.global_position = from
		if Net.is_online():
			_net_arrow.rpc(from, way, a.projectile_speed, a.projectile_range)
	# Twin Nock (the Ranger's last skill): a light shot looses a second, weaker arrow.
	var twin := stats.mod_add("twin_arrow_damage")
	if twin > 0.0 and _ability_strike == null and not weapon.is_heavy(a):
		var half := a.duplicate() as AttackData
		half.damage_mult *= twin
		half.poise_mult *= twin
		var second: Node3D = ARROW_SCRIPT.new()
		second.set(&"shooter", self)
		second.set(&"attack", half)
		second.set(&"direction", dir)
		second.set(&"speed", a.projectile_speed * 0.92)
		second.set(&"max_range", a.projectile_range)
		CombatFx.world().add_child(second)
		second.global_position = from + dir.cross(Vector3.UP).normalized() * 0.12
		if Net.is_online():
			_net_arrow.rpc(second.global_position, dir, a.projectile_speed * 0.92, a.projectile_range)


@rpc("authority", "call_remote", "unreliable")
func _net_arrow(from: Vector3, dir: Vector3, arrow_speed: float, arrow_range: float, look := 0, pierce := 0, seeks := false) -> void:
	var arrow: Node3D = ARROW_SCRIPT.new()
	arrow.set(&"look", look)
	arrow.set(&"pierce", pierce)
	arrow.set(&"seeks", seeks)
	arrow.set(&"direction", dir)
	arrow.set(&"speed", arrow_speed)
	arrow.set(&"max_range", arrow_range)
	CombatFx.world().add_child(arrow)
	arrow.global_position = from


## An arrow you shot reached something.
func arrow_hit(target: Node3D, a: AttackData, charge: float, at := Vector3.INF, way := Vector3.ZERO, share := 1.0) -> void:
	_arrow_share = share
	_land_hit(target, a, charge, at, way)
	_arrow_share = 1.0


## What the next arrow to land is worth (Multi Fire: a second one in the same enemy does less).
var _arrow_share := 1.0


## An arrow you shot stuck in a wall or the ground.
func arrow_landed(a: AttackData, at: Vector3) -> void:
	caster.arrow_landed(_ability_of(a), at)


## Is this ability's swing on its second pass (Cleave)?
func second_sweep() -> bool:
	return _attack._window() > 0


## Of these, the ones this swing hasn't struck yet; from now on it counts them as struck.
func splash_targets(struck: Node3D, near: Array[Node3D]) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for e in near:
		if e != struck and not _attack.hit_targets.has(e):
			_attack.hit_targets.append(e)
			out.append(e)
	return out


func _land_hit(target: Node3D, a: AttackData = null, charge := -1.0, shot_at := Vector3.INF, shot_way := Vector3.ZERO) -> void:
	_attack_landed = true
	if a == null:
		a = _attack.attack
	if charge < 0.0:
		charge = _charge
	var hit := make_hit(0.0, weapon.poise_damage * a.poise_mult)
	# On-hit status from the weapon (axes bleed) and from gear bonus rolls.
	hit.status = weapon.status
	hit.status_amount = weapon.status_amount
	for kind in [["bleed_on_hit", Effects.Status.BLEED], ["poison_on_hit", Effects.Status.POISON], ["frost_on_hit", Effects.Status.FROST]]:
		var amount := inventory.stat_total(kind[0])
		if amount > 0.0 and (hit.status == Effects.Status.NONE or hit.status == kind[1]):
			hit.status = kind[1]
			hit.status_amount += amount
	hit.attack = a
	hit.is_riposte = _is_riposte
	# Where on the body it lands (for blood, and what a killing blow takes off).
	var body := target.get(&"model") as CharacterModel
	if body and shot_at.is_finite():
		hit.trace_shot(shot_at, shot_way, body)
	elif body and model.current_anim() == OverheadChop.HIGH:
		var contact := target.global_position + Vector3.UP * 1.4
		hit.trace_shot(contact, Vector3.DOWN, body)
		hit.edge = _attack.edge_kind()
	elif body:
		hit.trace(model, a, _attack.t, body)
	var dmg := weapon_damage() * a.damage_mult * _arrow_share
	if weapon.is_heavy(a):
		dmg *= stats.mod_mult("heavy_damage_mult")
	if charge > 0.0:
		dmg *= 1.0 + weapon.heavy_charge_bonus * clampf(charge / weapon.heavy_charge_time, 0.0, 1.0)
	var guaranteed := effects.any("guaranteed_crit")
	var sneak := is_sneak_target(target)
	hit.is_crit = sneak or _is_riposte or guaranteed or randf() < stats.crit_chance(weapon)
	if guaranteed:
		effects.remove_mod(&"feint")
	reveal()
	# A sneak attack is always a crit, but its bonus replaces the crit multiplier.
	if hit.is_crit and not _is_riposte and not sneak:
		dmg *= weapon.crit_multiplier + stats.mod_add("crit_damage_add")
	dmg *= position_bonus(target, hit, sneak)
	dmg *= _skill_damage(target, a)
	# Headsman passive: extra damage to bleeding targets. (A friend's machine doesn't know who
	# bleeds, so it sends the bonus along and the host decides.)
	if not multiplayer.is_server():
		hit.bleeding_mult = stats.mod_mult("bleeding_target_damage_mult")
	elif target.has_method("is_bleeding") and target.call(&"is_bleeding"):
		dmg *= stats.mod_mult("bleeding_target_damage_mult")
	if target.has_method("armor"):
		dmg *= 1.0 - HitInfo.armor_reduction(float(target.call(&"armor")) * (1.0 - minf(weapon.armor_pierce + stats.mod_add("armor_pierce_add"), 0.9)), level())
	# Counter after a perfect dodge: harder, and it shakes their balance.
	if _evade_timer > 0.0 and not _is_riposte:
		dmg *= tuning.evade_damage_mult
		hit.poise_damage *= tuning.evade_balance_mult
		_evade_timer = 0.0
	var from_ability := _ability_of(a)  # (an arrow can land after the ability is over)
	if tuning.deliberate_combat and not _ability_strike and not from_ability:
		dmg *= tuning.strike_damage
		hit.poise_damage *= tuning.strike_poise
		if _counter_strike and target == _counter_source:
			dmg *= tuning.counter_power
			hit.poise_damage *= 1.6 if _perfect_guard else 1.25
	hit.damage = dmg
	hit.hit_stop = 0.15 if hit.is_crit else a.hit_stop
	if tuning.deliberate_combat:
		hit.hit_stop *= weapon.impact
		if model.current_anim() == OverheadChop.HIGH:
			# The legacy limb sampler replays the spinning source animation.
			# The new high cut strikes from above, with no deferred impact.
			hit.dir = (model.forward() * 0.35 + Vector3.DOWN).normalized()
			hit.wait = 0.0
	if from_ability:
		caster.modify_strike_hit(from_ability, hit, target)
	add_skill_status(hit)
	if randf() < stats.mod_add("stun_chance_add"):  # Stunning Strike
		hit.stun = maxf(hit.stun, 1.0)
	var dealt := hit.damage  # (a guard may take some of it off)
	var shook := hit.poise_damage
	var result: HitInfo.Result = target.call(&"receive_hit", hit)
	if result == HitInfo.Result.HIT or result == HitInfo.Result.KILLED:
		last_damage_dealt = hit.damage
		_impact(global_position - target.global_position, weapon.impact * (1.4 if hit.is_crit else 0.85))
		freeze(hit.hit_stop)
		if hit.is_crit or weapon.is_heavy(a):
			Audio.sfx(&"hit_thud", target.global_position + Vector3.UP * 1.2, (weapon.impact - 1.0) * 8.0, 1.0 / weapon.impact)
		camera_rig.add_shake(0.35 if hit.is_crit else (0.25 if weapon.is_heavy(a) else 0.15))
		caster.on_hit_landed(hit, weapon.is_heavy(a))
		if from_ability:
			caster.on_strike_hit(from_ability, target, dealt, shook)
		var steal := effects.total("lifesteal")
		if steal > 0.0:
			_receive_heal(hit.damage * steal, player_name)


## Bleed or poison that a path skill adds to every blow (Savage Edge, Barbed Heads, Envenom),
## on top of whatever the weapon or the ability already does.
func add_skill_status(hit: HitInfo) -> void:
	for grown in [["bleed_per_hit", Effects.Status.BLEED], ["poison_per_hit", Effects.Status.POISON]]:
		var amount := stats.mod_add(grown[0])
		if amount <= 0.0:
			continue
		if hit.status == Effects.Status.NONE or hit.status == grown[1]:
			hit.status = grown[1]
			hit.status_amount += amount
		else:
			hit.skill_status = grown[1]
			hit.skill_status_amount = amount


## Host: an enemy died by this player's hand (a blow, or the bleed or poison it left).
## Only the host knows that for certain, so it tells the killer's own machine.
func killed_one() -> void:
	if is_multiplayer_authority():
		caster.on_kill()
	else:
		_net_killed_one.rpc_id(get_multiplayer_authority())


@rpc("any_peer", "call_remote", "reliable")
func _net_killed_one() -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_multiplayer_authority():
		caster.on_kill()


## The ability this swing or shot belongs to, or null. (An ability's arrow can land
## after its swing is over, so the character's abilities are searched too.)
func _ability_of(a: AttackData) -> AbilityData:
	if _ability_strike and a == _ability_strike.attack:
		return _ability_strike
	for x in stats.abilities():
		if x.attack and x.attack == a:
			return x
	return null


## Extra damage from skills that depend on the moment: a riposte, a nearly dead
## target, your own low health, a long shot, or a blow you just turned aside.
func _skill_damage(target: Node3D, a: AttackData) -> float:
	var m := 1.0
	if _is_riposte:
		m *= stats.mod_mult("riposte_damage_mult")
	if target.has_method("health_ratio") and float(target.call(&"health_ratio")) < 0.35:
		m *= stats.mod_mult("low_health_damage_mult")
	if health < max_health() * 0.4:
		m *= stats.mod_mult("last_stand_damage_mult")
	if a.projectile_speed > 0.0 and target.global_position.distance_to(global_position) > 15.0:
		m *= stats.mod_mult("long_shot_damage_mult")
	if effects.has_mod(&"answer_ready"):
		m *= effects.product("next_hit")
		effects.remove_mod(&"answer_ready")
	return m


## Is this a sneak attack: the target hasn't noticed you (idle or suspicious)?
func is_sneak_target(target: Node3D) -> bool:
	return target.has_method("is_unaware") and bool(target.call(&"is_unaware"))


## The damage bonus for where and how a blow lands: a sneak attack uses the weapon's
## sneak multiplier (named rares are capped), a hit from behind always does a smaller
## flank bonus, and when both apply the larger wins (they don't stack). A sneak attack
## also hits the target's balance harder and shows "Sneak attack". Changes `hit`.
func position_bonus(target: Node3D, hit: HitInfo, sneak: bool) -> float:
	var bonus := 1.0
	if sneak:
		bonus = weapon.sneak_multiplier + stats.mod_add("sneak_damage_add")
		if target.has_method("is_named") and bool(target.call(&"is_named")):
			bonus = minf(bonus, tuning.sneak_named_cap)
		hit.is_crit = true
		hit.poise_damage *= tuning.sneak_poise_mult
		CombatFx.word(target.global_position + Vector3.UP * 2.6, "Sneak attack")
	if target.has_method("is_flanked_by") and bool(target.call(&"is_flanked_by", global_position, tuning.flank_angle)):
		bonus = maxf(bonus, tuning.flank_damage_mult + stats.mod_add("flank_damage_add"))
	return bonus


func _find_riposte_victim() -> Node3D:
	for n in get_tree().get_nodes_in_group(&"hittable"):
		var e := n as Node3D
		if e == null or not e.has_method("can_be_riposted") or not e.call(&"can_be_riposted"):
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		if tuning.deliberate_combat and (absf(e.global_position.y - global_position.y) > 1.5 \
				or model.forward().dot(to.normalized()) < 0.0 or not AttackRunner.clear_path(self, e)):
			continue
		if to.length() <= tuning.riposte_range:
			return e
	return null


func _something_close_in_front(distance: float) -> bool:
	for n in get_tree().get_nodes_in_group(&"hittable"):
		var e := n as Node3D
		if e == null:
			continue
		if e.has_method("can_be_locked") and not e.call(&"can_be_locked"):
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		if to.length() < distance and model.forward().dot(to.normalized()) > 0.5:
			return true
	return false


# --- Flasks -------------------------------------------------------------------

func _start_drink() -> void:
	if flasks <= 0:
		CombatFx.word(global_position + Vector3.UP * 2.0, "No flasks")
		return
	flasks -= 1  # used up at the start, even if you get hit mid-drink
	flasks_changed.emit(flasks, tuning.flask_count)
	_drink_healed = false
	_drink_frac = tuning.flask_heal
	_drink_total = tuning.drink_time
	_drink_heal_at = tuning.drink_heal_at
	is_sprinting = false
	_set_state(State.DRINK)
	model.play_fitted(CharacterModel.ANIM_DRINK, _drink_total)


## Food and potions: the same stance as a flask, but a share of max health and a longer bite.
func _start_eat(share: float, seconds: float) -> void:
	_drink_frac = share
	_drink_total = seconds
	_drink_heal_at = seconds * 0.7
	_drink_healed = false
	is_sprinting = false
	_set_state(State.DRINK)
	model.play_fitted(CharacterModel.ANIM_DRINK, seconds)


func _state_drink(delta: float) -> void:
	var dir := _input_direction()
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(dir.normalized() * tuning.drink_move_speed if dir.length() > 0.1 else Vector3.ZERO,
			tuning.acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	if not _drink_healed and _state_time >= _drink_heal_at:
		_drink_healed = true
		var amount := minf(max_health() * _drink_frac, max_health() - health)
		health += amount
		health_changed.emit(health, max_health())
		CombatFx.damage_number(global_position + Vector3.UP * 2.0, amount, CombatFx.NumberKind.HEAL)
	if _state_time >= _drink_total:
		_set_state(State.MOVE)


# --- Being hit ----------------------------------------------------------------

func _apply_damage(amount: float) -> void:
	is_crouching = false
	_recrouch = false
	health = maxf(0.0, health - amount)
	if health <= 0.0 and effects.any("min_health"):
		health = 1.0  # Unbroken
	elif health <= 0.0 and stats.mod_add("cheat_death") > 0.0 and _cheat_death_cd <= 0.0:
		health = 1.0  # a legendary saved you
		_cheat_death_cd = CHEAT_DEATH_COOLDOWN
		CombatFx.word(global_position + Vector3.UP * 2.2, "Not today")
	health_changed.emit(health, max_health())
	if health <= 0.0:
		if _someone_else_standing():
			_go_down()
		else:
			_die()


func _stagger(duration: float) -> void:
	_stun_time = duration
	_cast = null
	_set_state(State.STAGGER)
	velocity = Vector3(velocity.x * 0.2, velocity.y, velocity.z * 0.2)
	model.play_fitted(CharacterModel.ANIM_HIT, duration * 1.2, 0.05)


func _guard_break() -> void:
	_stun_time = tuning.guard_break_time
	_set_state(State.GUARD_BREAK)
	_react(-model.forward(), 1.8, &"block")  # the guard is battered aside
	CombatFx.word(global_position + Vector3.UP * 2.0, "Guard broken")
	model.play_fitted(CharacterModel.ANIM_GUARD_BREAK, tuning.guard_break_time, 0.05)


## Stunned states: no control until the time is up.
func _state_stunned(delta: float, duration: float) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, tuning.deceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	if _state_time >= duration:
		_set_state(State.MOVE)


# --- Roll ---------------------------------------------------------------------

## A roll needs its full stamina cost (and no exhaustion); a refused roll costs nothing.
func _can_roll() -> bool:
	return load_tier() != PlayerTuning.LoadTier.OVERLOADED and _can_afford(roll_cost())


## Stamina a roll takes (skills can make it cheaper).
func roll_cost() -> float:
	return tuning.roll_stamina * (stats.mod_mult("roll_stamina_mult") if stats else 1.0)


func _start_roll(dir: Vector3) -> void:
	var tier := load_tier()
	_roll_duration = tuning.roll_duration[tier]
	_roll_distance = tuning.roll_distance[tier]
	_iframe_timer = tuning.roll_iframes[tier]
	if tuning.responsive_motion:
		_roll_duration /= tuning.roll_speed_scale
		_roll_distance *= tuning.roll_range_scale
		_iframe_timer = minf(_iframe_timer * tuning.iframe_scale, _roll_duration * 0.75)
	_roll_backward = dir.length() <= 0.1
	_evaded_this_roll = false
	var dive: Dive = null
	var speed := Vector2(velocity.x, velocity.z).length()
	# (sprint and roll are the same button: to roll he let go of the sprint a moment ago)
	if tuning.dive and not _roll_backward and is_on_floor() and speed > 5.0 and Engine.get_physics_frames() - _sprinted_at < 54:
		dive = Dive.find(self, dir, speed, 1.8)
	if _roll_backward:
		# Standing still: roll straight back, still facing forward.
		_roll_dir = -model.forward()
	else:
		_roll_dir = dir.normalized()
		model.face_instantly(_roll_dir)
	_spend_stamina(roll_cost(), tuning.roll_regen_delay)
	is_sprinting = false
	_set_state(State.ROLL)
	if dive:
		_start_dive(dive)
	elif _roll_backward:
		model.play_roll_backward(_roll_duration)
	else:
		model.play_roll(_roll_duration)


# --- Dive: a roll that goes over something low (dive.gd) ---
var _dive: Dive
var _sprinted_at := -999     # physics frame
var _dive_time := 0.0
var _dive_part := 0          # 0 still running, 1 pushing off, 2 in the air
var _dive_shape: Shape3D     # the standing body's, while he flies with a small one
var _dive_shape_at := Vector3.ZERO


func _start_dive(dive: Dive) -> void:
	_dive = dive
	_dive_time = 0.0
	_dive_part = 0
	_state_dive(0.0)


func _state_dive(delta: float) -> void:
	_dive_time += delta
	var was := _dive_part
	if _dive_part == 0:
		# the last steps before it; his invincible time starts with the jump
		_iframe_timer = tuning.roll_iframes[load_tier()] * (tuning.iframe_scale if tuning.responsive_motion else 1.0)
		if _dive_time >= _dive.run_up / _dive.pace:
			_dive_part = 1
			_dive_time -= _dive.run_up / _dive.pace
			model.play(CharacterModel.ANIM_ROLL, 0.06, Dive.PUSH_SPEED, true)
	if _dive_part == 1 and _dive_time >= Dive.FLY_FROM / Dive.PUSH_SPEED:
		_dive_time -= Dive.FLY_FROM / Dive.PUSH_SPEED
		_dive_part = 2
		model.set_speed((Dive.FLY_TO - Dive.FLY_FROM) / _dive.time)
		var shape: CollisionShape3D = $CollisionShape3D
		_dive_shape = shape.shape
		_dive_shape_at = shape.position
		var ball := SphereShape3D.new()
		ball.radius = Dive.BALL - 0.02
		shape.shape = ball
		shape.position = Vector3.UP * Dive.BALL_AT
		collision_mask = 1
		floor_snap_length = 0.0
	if _dive_part < 2:
		velocity.x = _dive.dir.x * _dive.pace
		velocity.z = _dive.dir.z * _dive.pace
		if not is_on_floor():
			velocity.y -= tuning.gravity * delta
		if delta > 0.0:
			move_and_slide()
		return
	if was != 2:  # from where he really left the ground
		_dive.away = global_position
	var u := clampf(_dive_time / _dive.time, 0.0, 1.0)
	var to := _dive.flight(u)
	velocity = (to - global_position) / maxf(delta, 0.001)
	move_and_slide()
	var off := global_position.distance_to(to)
	if off > 0.3:  # something came in the way
		velocity = Vector3(0, minf(velocity.y, 0.0), 0)
		_end_dive()
		_enter_air(false)
		return
	if u >= 1.0:
		_end_dive()
		# the rest is the same as in any roll
		velocity = _dive_out() * _roll_dir
		_state_time = _roll_duration * Dive.FLY_TO / (model.anim_length(CharacterModel.ANIM_ROLL) * model.roll_anim_portion)
		model.set_speed(model.anim_length(CharacterModel.ANIM_ROLL) * model.roll_anim_portion / _roll_duration)
		_off_floor_time = 0.0


func _dive_out() -> float:
	return _roll_distance / _roll_duration


## Back to the standing body (landed, or knocked out of the air).
func _end_dive() -> void:
	if _dive == null:
		return
	_dive = null
	if _dive_shape:
		var shape: CollisionShape3D = $CollisionShape3D
		shape.shape = _dive_shape
		shape.position = _dive_shape_at
		_dive_shape = null
		collision_mask = 5
		floor_snap_length = tuning.floor_snap if tuning.responsive_motion else 0.5


func _state_roll(delta: float) -> void:
	if _dive:
		_state_dive(delta)
		return
	var u := _state_time / _roll_duration
	# Strike out of the roll (a rolling or backstep attack); straight away after a perfect dodge.
	var attack_from := 0.2 if _evade_timer > 0.0 else tuning.roll_attack_from
	if u >= attack_from and is_on_floor() and stamina > 0.0 \
			and (_has_buffered(&"light") or (_has_buffered(&"heavy") and weapon.heavy)):
		var heavy := _has_buffered(&"heavy")
		_consume(&"heavy" if heavy else &"light")
		_since_roll = 0.0
		if heavy:
			_start_heavy_attack(_input_direction())
		else:
			_start_light_attack(_input_direction())
		if state != State.ROLL:
			_iframe_timer = minf(_iframe_timer, 0.05)
			return
	# Guard out of the end of a roll.
	if u >= tuning.roll_guard_from and Input.is_action_pressed("block"):
		var keep := minf(tuning.run_speed, _roll_distance / _roll_duration) * 0.4
		velocity.x = _roll_dir.x * keep
		velocity.z = _roll_dir.z * keep
		_since_roll = 0.0
		_set_state(State.MOVE)
		_state_move(delta)
		return
	# Chain rolls: a roll pressed in the last quarter starts the next one at once.
	if u >= 0.75 and _has_buffered(&"roll") and _can_roll():
		_consume(&"roll")
		_since_roll = 0.0
		_start_roll(_input_direction())
		return
	# Fast at the start, easing down to running speed at the end (so you come out
	# of the roll still moving). Covers exactly the roll distance.
	var average := _roll_distance / _roll_duration
	var end_speed := minf(tuning.run_speed, average) * (0.25 if _roll_backward else 1.0)
	var start_speed := end_speed + 1.5 * (average - end_speed)
	if u >= 1.0:
		# Hand the momentum straight back to normal movement.
		velocity.x = _roll_dir.x * end_speed
		velocity.z = _roll_dir.z * end_speed
		_since_roll = 0.0
		_set_state(State.MOVE)
		_state_move(delta)
		return
	var speed := end_speed + (start_speed - end_speed) * (1.0 - u * u)
	velocity.x = _roll_dir.x * speed
	velocity.z = _roll_dir.z * speed
	if is_on_floor():
		_off_floor_time = 0.0
	else:
		velocity.y -= tuning.gravity * delta
		_off_floor_time += delta
	move_and_slide()
	if _off_floor_time > tuning.coyote_time:
		_enter_air(false)  # rolled off a ledge


# --- Jump, fall, land ---------------------------------------------------------

func _can_jump() -> bool:
	return (is_on_floor() or _off_floor_time <= tuning.coyote_time) and (\
			_can_afford(tuning.jump_stamina) if tuning.responsive_motion else stamina > 0.0)


func _start_jump() -> void:
	_spend_stamina(tuning.jump_stamina)
	if tuning.jump_windup <= 0.0:
		_leave_ground()
		return
	_windup = minf(tuning.jump_windup, 0.12)
	model.gather(_windup)
	if Net.is_online():
		_net_gather.rpc(_windup)


## Gathering for the jump: hips down, still going as fast as before. It comes even if the ground ends now.
var _windup := -1.0

func _state_gather(delta: float) -> void:
	_windup -= delta
	if _windup <= delta * 0.5:
		_leave_ground()
		return
	velocity.y = 0.0 if not is_on_floor() else velocity.y
	move_and_slide()


func _drop_windup() -> void:
	if _windup >= 0.0:
		_windup = -1.0
		model.gather_off()


@rpc("authority", "call_remote", "unreliable")
func _net_gather(seconds: float) -> void:
	model.gather(seconds)


func _leave_ground() -> void:
	_windup = -1.0
	_jump_speed = launch_speed()
	velocity.y = _jump_speed
	if tuning.responsive_motion:
		velocity.y += 0.5 * tuning.gravity * get_physics_process_delta_time()
	_iframe_timer = maxf(_iframe_timer, tuning.jump_iframes)
	_enter_air(true)
	_hangs = tuning.hang_gravity < 1.0
	_jump_from = global_position.y
	model.launch()
	model.play_jump()


# --- Hang time: gravity is weaker around the top of a jump ---
## Full gravity while going up or down faster than this share of the launch speed, all of the weaker one below the other.
const HANG_FROM := 0.60
const HANG_ALL := 0.35
var _hangs := false        # this is a real jump, not yet below where it started
var _jump_speed := 0.0
var _jump_from := 0.0


## Share of gravity at a speed up or down.
func hang(speed: float, launch: float) -> float:
	return lerpf(tuning.hang_gravity, 1.0, smoothstep(HANG_ALL, HANG_FROM, absf(speed) / maxf(launch, 0.01)))


## As fast as it takes to reach jump_height with that gravity, so the jump is no higher for hanging longer.
func launch_speed() -> float:
	var sum := 0.0
	for i in 60:  # height = launch speed² / gravity x the sum of share-of-speed / share-of-gravity
		var s := (i + 0.5) / 60.0
		sum += s / hang(s, 1.0) / 60.0
	return sqrt(tuning.gravity * tuning.jump_height / sum)


func _enter_air(jumped: bool) -> void:
	_jumped = jumped
	_hangs = false
	_fall_peak_y = global_position.y
	is_sprinting = false
	_set_state(State.AIR)
	if not jumped:
		model.play_fall()


func _state_air(delta: float) -> void:
	_fall_peak_y = maxf(_fall_peak_y, global_position.y)
	if _try_air_attack():
		return
	if _hangs and global_position.y < _jump_from:
		_hangs = false
	var pull := hang(velocity.y, _jump_speed) if _hangs else 1.0
	velocity.y -= tuning.gravity * pull * delta
	if _jumped:
		model.set_speed(CharacterModel.JUMP_SPEED * pull)  # the widest pose is held where he hangs

	# A little steering in the air, but you can't stop or turn around.
	var dir := _input_direction()
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var cap := maxf(horizontal.length(), tuning.walk_speed)
	horizontal = horizontal.move_toward(dir.normalized() * cap if dir.length() > 0.1 else horizontal,
			tuning.acceleration * tuning.air_control * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if horizontal.length() > 0.5:
		model.turn_toward(horizontal, deg_to_rad(tuning.turn_speed) * 0.25 * delta)
	move_and_slide()

	if _jumped and velocity.y < -1.0:
		_jumped = false
		model.play_fall()
	if is_on_floor() and velocity.y <= 0.0:
		_land()


func _land() -> void:
	last_fall_height = maxf(0.0, _fall_peak_y - global_position.y)
	if not tuning.soft_landing:
		_pose.land(last_fall_height)
	if tuning.contact_feedback and last_fall_height > 0.9 and _water_mult() >= 1.0:
		CombatFx.dust(global_position, clampf(last_fall_height, 1.1, 2.5))
	_off_floor_time = 0.0
	var damage := tuning.fall_damage_fraction(last_fall_height) * max_health()
	_died_falling = damage >= health
	if damage > 0.0:
		take_damage(damage, true)
		if state == State.DEAD or state == State.DOWNED:
			return
	if last_fall_height >= tuning.hard_landing_height:
		velocity.x *= 0.2
		velocity.z *= 0.2
		_set_state(State.LANDING)
		model.play_land(true)
	else:
		_set_state(State.MOVE)
		if last_fall_height > 0.8:
			model.play_land(false)


# --- Downed and revive (co-op) ------------------------------------------------

func _someone_else_standing() -> bool:
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p and p != self and not p.is_out_of_fight():
			return true
	return false


func _go_down() -> void:
	var times := tuning.downed_bleed_times
	_bleed = times[mini(_downs, times.size() - 1)]
	_downs += 1
	_downed_by = _recent_foe()
	is_sprinting = false
	is_blocking = false
	_cast = null
	targeting.clear()
	_set_state(State.DOWNED)
	model.play(&"Crouch_Idle", 0.2)
	CombatFx.word(global_position + Vector3.UP * 1.8, "Down!")


func _state_downed(delta: float) -> void:
	_bleed -= delta
	if _bleed <= 0.0 or not _someone_else_standing():
		_die()
		return
	var dir := _input_direction()
	var h := Vector3(velocity.x, 0.0, velocity.z).move_toward(
			dir.normalized() * tuning.downed_crawl_speed if dir.length() > 0.1 else Vector3.ZERO, 8.0 * delta)
	velocity.x = h.x
	velocity.z = h.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	if h.length() > 0.1:
		model.turn_toward(h, deg_to_rad(180.0) * delta)
		model.play(&"Crouch_Fwd", 0.2, 0.5)
	else:
		model.play(&"Crouch_Idle", 0.2)


func _revive_time() -> float:
	return tuning.revive_time * (stats.mod_mult("revive_time_mult") if stats else 1.0)


## Holding Interact next to a downed friend revives them (costs one flask).
## Returns true while reviving (you stand still).
func _update_revive(delta: float) -> bool:
	var target := _nearest_downed_friend() if Input.is_action_pressed("interact") and flasks > 0 else null
	if target == null or target != _revive_target:
		_revive_target = target
		_revive_progress = 0.0
		if target == null:
			return false
	_revive_progress += delta
	velocity.x = 0.0
	velocity.z = 0.0
	model.turn_toward(target.global_position - global_position, deg_to_rad(360.0) * delta)
	model.play(&"Interact", 0.15)
	if _revive_progress >= _revive_time():
		flasks -= 1
		flasks_changed.emit(flasks, tuning.flask_count)
		target.revive_by(self)
		_revive_target = null
		_revive_progress = 0.0
	return true


func _nearest_downed_friend() -> Player:
	var best: Player
	var best_d := tuning.revive_range
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p == self or not p.is_downed():
			continue
		var d := p.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Get this (downed) player back on their feet. Works across the network.
func revive_by(reviver: Player) -> void:
	if is_multiplayer_authority():
		_on_revived(reviver.player_name)
	else:
		_net_revive.rpc_id(get_multiplayer_authority(), reviver.player_name)


@rpc("any_peer", "call_remote", "reliable")
func _net_revive(reviver_name: String) -> void:
	_on_revived(reviver_name)


func _on_revived(reviver_name: String) -> void:
	if state != State.DOWNED:
		return
	_downed_by = null
	health = max_health() * tuning.revive_health
	health_changed.emit(health, max_health())
	_set_state(State.MOVE)
	CombatFx.word(global_position + Vector3.UP * 2.0, "Revived by %s" % reviver_name)


# --- Network messages -----------------------------------------------------------

## The host says an enemy's blow reached this player. This player's own game
## decides what really happened (rolled through it? blocked? parried?).
@rpc("any_peer", "call_remote", "reliable")
func _net_enemy_hit(enemy_path: NodePath, attack_index: int, origin: Vector3, dealt := 1.0) -> void:
	if multiplayer.get_remote_sender_id() != 1 or not is_multiplayer_authority():
		return
	var enemy := get_node_or_null(enemy_path) as Enemy
	if enemy == null:
		return
	var hit := enemy.make_hit(attack_index)
	hit.damage *= dealt  # War Cry and Hex are only known on the host
	hit.origin = origin
	# Favor the dodger: if on our screen we're already out of reach, it missed.
	var result := HitInfo.Result.DODGED
	if enemy.reaches(self, attack_index, 0.8):
		result = receive_hit(hit)
	enemy.report_hit_result.rpc_id(1, result)


## Let everyone else see this player's blood / sparks.
## A red number over this player for the damage a blow did (everyone sees it).
func _hurt_number(amount: float) -> void:
	if amount <= 0.0:
		return
	CombatFx.damage_number(global_position + Vector3.UP * 2.0, amount, CombatFx.NumberKind.HURT)
	if Net.is_online():
		_net_hurt_number.rpc(amount)


@rpc("authority", "call_remote", "unreliable")
func _net_hurt_number(amount: float) -> void:
	CombatFx.damage_number(global_position + Vector3.UP * 2.0, amount, CombatFx.NumberKind.HURT)


func _share_fx(kind: int, where: Vector3, dir: Vector3) -> void:
	if Net.is_online():
		_net_fx.rpc(kind, where, dir)


@rpc("authority", "call_remote", "unreliable")
func _net_fx(kind: int, where: Vector3, dir: Vector3) -> void:
	match kind:
		0:
			CombatFx.blood(where, dir)
		1:
			CombatFx.sparks(where, dir)
		2:
			CombatFx.sparks(where, dir, true)


# --- Death --------------------------------------------------------------------

func _die() -> void:
	_set_state(State.DEAD)
	is_sprinting = false
	is_blocking = false
	_cast = null
	targeting.clear()
	model.play_death()
	if is_multiplayer_authority():
		Audio.sfx(&"death_sting")
		_robbed_by(_downed_by if is_instance_valid(_downed_by) else _recent_foe())
		_downed_by = null
		_drop_belongings()
	died.emit()


func _note_foe(hit: HitInfo) -> void:
	if hit.attacker is Enemy:
		_last_foe = hit.attacker
		_last_foe_at = _clock


## Whose doing your death is: the last one to hurt you, a moment ago (you may bleed out, or fall while he hunts you).
func _recent_foe() -> Enemy:
	return _last_foe if is_instance_valid(_last_foe) and _clock - _last_foe_at < 12.0 else null


## A hunter who kills you takes the weapon out of your hand (EnemyData.takes_weapon). It is kept in your own save.
func _robbed_by(foe: Enemy) -> void:
	if foe == null or not foe.data.takes_weapon or foe.health <= 0.0:
		return
	var it := inventory.rob_main_hand()
	if it:
		Net.system_message("%s took your %s. Kill him to get it back." % [foe.data.display_name, it.display_name()])


## Host: the hunter fell, and this player has their weapon back (their own game puts it in their hand).
func give_back_stolen() -> void:
	if is_multiplayer_authority():
		_have_back_stolen()
	else:
		_net_give_back_stolen.rpc_id(get_multiplayer_authority())


@rpc("any_peer", "call_remote", "reliable")
func _net_give_back_stolen() -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_multiplayer_authority():
		_have_back_stolen()


func _have_back_stolen() -> void:
	var back := inventory.take_back_stolen()
	if back.is_empty():
		return
	var it: ItemInstance = back[0]
	if not back[1]:
		Loot.drop_item(it, global_position)
	rewarded.emit(&"item", 1, it)
	CombatFx.word(global_position + Vector3.UP * 2.2, "%s taken back" % it.display_name())
	Audio.sfx(&"pile_recover")
	Net.system_message("You have your %s back." % it.display_name())
	save_character()


## DESIGN.md 10: you keep your 3 most valuable items (equipped ones stay
## equipped). Everything else, plus all coins and souls, drops in a pile.
func _drop_belongings() -> void:
	var all: Array = []  # [item, equipment slot or ""]
	for s in inventory.equipped:
		all.append([inventory.equipped[s], s])
	for uid in inventory.backpack.items:
		all.append([inventory.backpack.items[uid], ""])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0].sell_value() > b[0].sell_value())
	var dropped := []
	for i in range(KEEP_ON_DEATH, all.size()):
		var it: ItemInstance = all[i][0]
		if all[i][1] != "":
			inventory.equipped.erase(all[i][1])
		else:
			inventory.backpack.remove(it.uid)
		dropped.append(it.to_dict())
	var coins := inventory.coins
	var souls := inventory.souls
	inventory.coins = 0
	inventory.souls = 0
	inventory.changed.emit()
	Loot.create_death_pile(Net.player_name, dropped, coins, souls, _pile_position())
	save_character()


## Where your pile ends up: at the boss door if you died in a boss room, at the
## last safe ground if you fell to your death, otherwise where you fell.
func _pile_position() -> Vector3:
	for room in get_tree().get_nodes_in_group(&"boss_rooms"):
		if room.call(&"contains", global_position):
			return room.call(&"pile_point")
	if _died_falling or global_position.y < KILL_HEIGHT or not is_on_floor():
		return _last_safe_pos
	return global_position


func _state_dead(delta: float) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, tuning.deceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	if _state_time >= RESPAWN_DELAY:
		respawn()


# --- Stamina ------------------------------------------------------------------

## Every stamina cost goes through here. `regen_delay` is how long before it starts
## coming back (default: the general stamina_regen_delay); a longer pause already
## running is kept.
func _spend_stamina(amount: float, regen_delay := -1.0) -> void:
	stamina = clampf(stamina - amount, 0.0, max_stamina())
	_regen_cooldown = maxf(_regen_cooldown, tuning.stamina_regen_delay if regen_delay < 0.0 else regen_delay)
	stamina_changed.emit(stamina, max_stamina())
	_check_exhaustion()


## Stamina ran dry: exhausted until it climbs back to exhaustion_recover.
func _check_exhaustion() -> void:
	var now := exhausted
	if stamina <= 0.0:
		now = true
	elif stamina >= max_stamina() * tuning.exhaustion_recover:
		now = false
	if now != exhausted:
		exhausted = now
		exhausted_changed.emit(exhausted)


## Enough stamina for something that costs `cost` (and not exhausted)? If not, tell the HUD.
func _can_afford(cost: float) -> bool:
	if not exhausted and stamina >= cost - 0.001:
		return true
	stamina_refused.emit()
	return false


func _update_stamina(delta: float) -> void:
	# Rests, respawns, level-ups and refunds refill stamina directly; this catches them all.
	_check_exhaustion()
	if state == State.DEAD:
		return
	_sprint_attack_cd = maxf(0.0, _sprint_attack_cd - delta)
	_combo_keep = maxf(0.0, _combo_keep - delta)
	# Holding guard is never free: it drains steadily, and nothing comes back while it's up.
	if is_blocking and not effects.any("block_all"):
		_spend_stamina(max_stamina() * tuning.block_drain_per_second * delta, tuning.block_release_regen_delay)
		if stamina <= 0.0:
			_stop_blocking()
			CombatFx.word(global_position + Vector3.UP * 2.0, "Exhausted")
	if state == State.ATTACK:
		return
	if _regen_cooldown > 0.0:
		_regen_cooldown -= delta
	elif stamina < max_stamina() and not (is_blocking and tuning.block_regen_mult <= 0.0):
		var rate := tuning.stamina_regen * (tuning.block_regen_mult if is_blocking else 1.0) \
				* effects.stamina_regen_mult() * stats.mod_mult("stamina_regen_mult") * (1.0 + inventory.stat_total("stamina_regen"))
		stamina = minf(max_stamina(), stamina + rate * delta)
		stamina_changed.emit(stamina, max_stamina())
		_check_exhaustion()
	if _sprint_locked and stamina >= tuning.sprint_restart_stamina:
		_sprint_locked = false


# --- Belt lantern ------------------------------------------------------------------

var _lantern: OmniLight3D
var _lantern_glow := 0.0
const LANTERN_POWER := 1.5


## A small lantern on your belt that glows at night (everyone sees each other's).
func _make_lantern() -> void:
	_lantern = OmniLight3D.new()
	_lantern.name = "Lantern"
	_lantern.position = Vector3(0.0, 1.1, 0.0)  # fixed on the player, so it never swings or shimmers as you move
	_lantern.light_color = Color(1.0, 0.74, 0.5)
	_lantern.omni_range = 11.0
	_lantern.omni_attenuation = 1.0
	# No glow in the volumetric fog: the fog blends each frame with the last ones (temporal
	# reprojection, on by default), so a light moving fast (sprinting) left smeared, flashing
	# orbs of lit fog around the player at night. The lantern still lights the ground.
	_lantern.light_volumetric_fog_energy = 0.0
	_lantern.light_energy = 0.0
	_lantern.visible = false
	_lantern.shadow_enabled = false
	add_child(_lantern)


func lantern_lit() -> bool:
	return _lantern != null and _lantern.visible


func _update_lantern(delta: float) -> void:
	var want := maxf(smoothstep(0.35, 0.8, DayNight.night), 0.85 * smoothstep(0.2, 0.8, DayNight.cave)) * (0.0 if state == State.DEAD else 1.6)
	_lantern_glow = move_toward(_lantern_glow, want, delta * 1.5)
	_lantern.visible = _lantern_glow > 0.01
	# Steady glow: no flicker (it read as a flashing light while moving at night).
	_lantern.light_energy = _lantern_glow * LANTERN_POWER


## ID of the armor worn in a slot ("head", "chest", "legs", "hands", "feet", "cloak") that has a 3D model, or empty.
func _worn_id(slot: String) -> StringName:
	var it: ItemInstance = inventory.equipped.get(slot)
	return it.base.id if it and it.base.model_scene else &""
