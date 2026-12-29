extends Enemy
## Host chooses and freezes every trap's footprint at the start of the windup.
## Each peer draws those exact footprints, including a friend who joins mid-cast.

const Veil = preload("res://levels/sallow_mire/wickweir/veil.gd")
const Snare = preload("res://levels/sallow_mire/wickweir/snare.gd")
enum Cast { ROOTS, NIGHTSHADE, ECLIPSE }

# Keep the framework's +Z facing and hit reactions with a procedural rig.
class WitchModel extends CharacterModel:
	func _ready() -> void:
		_overlay = StandardMaterial3D.new()

var net_retired := false
var net_cast := 0
var net_clock := 0.0
var net_circles := PackedVector3Array() # world X, world Z, radius
var _room: Rect2
var _veil := Veil.new()
var _marks: Array[Snare] = []
var _turn := 0
var _warning := false
var _sinking := 0.0
var _last_position := Vector3.ZERO
var _stride := 0.0
var _recoil_angle := 0.0
var _seen_health := 0.0


func setup(mother: bool, room: Rect2) -> void:
	_room = room
	data = EnemyData.new()
	data.id = &"coven_matriarch" if mother else &"swamp_witch"
	data.display_name = "Coven Matriarch" if mother else "Swamp Witch"
	data.boss = mother
	data.named = mother
	data.level = 20 if mother else 17
	data.max_health = 2380 if mother else 345
	data.poise = 190 if mother else 54
	data.armor = 28 if mother else 18
	data.xp = 5350 if mother else 480
	data.run_speed = 3.4 if mother else 2.9
	data.calm_style = "none"
	data.guard_after_hits = 0
	data.scale = 1.0
	data.lock_height = 1.65 if mother else 1.2
	data.bar_height = 2.95 if mother else 2.2
	data.phase2_at = 0.5 if mother else 0.0
	data.phase2_text = "The roots drink deep!"
	data.phase2_speed_mult = 1.12
	data.attacks.append(_blow("Briar grasp", 0.78, 46 if mother else 31, true))
	data.attacks.append(_blow("Nightshade bloom", 1.32, 46 if mother else 32, false))
	data.attacks[Cast.ROOTS].slow = 0.45
	data.attacks[Cast.ROOTS].slow_time = 1.1
	data.attacks[Cast.NIGHTSHADE].status = Effects.Status.POISON
	data.attacks[Cast.NIGHTSHADE].status_amount = 82.0 if mother else 73.0
	if mother:
		data.attacks.append(_blow("Eclipse", 1.63, 68, false))
	data.loot_table = LootTable.new()
	var loot_table := data.loot_table
	loot_table.item_level = Vector2i(18, 20) if mother else Vector2i(16, 18)
	loot_table.drop_chance = 1.0 if mother else 0.48
	loot_table.coins = Vector2i(220, 345) if mother else Vector2i(25, 48)
	loot_table.souls = Vector2i(355, 465) if mother else Vector2i(35, 70)
	if mother:
		loot_table.item_count = Vector2i(2, 3)
		loot_table.guaranteed_min_rarity = 2

	collision_layer = 4
	collision_mask = 7
	floor_snap_length = 0.45
	var shape := CapsuleShape3D.new()
	shape.height = 2.55 if mother else 1.85
	shape.radius = hit_radius()
	var body := CollisionShape3D.new()
	body.shape = shape
	body.position.y = shape.height * 0.5
	add_child(body)
	var visual := WitchModel.new()
	visual.name = "Visual"
	add_child(visual)
	visual.add_child(_veil)
	_veil.setup(mother)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var config := SceneReplicationConfig.new()
	for field in ["net_pos", "net_yaw", "net_state", "net_balance", "net_engaged",
			"net_phase", "net_retired", "health", "max_health", "net_cast", "net_clock", "net_circles"]:
		var path := NodePath(".:" + field)
		config.add_property(path)
		config.property_set_spawn(path, true)
		var continuous: bool = field in ["net_pos", "net_yaw", "net_clock"]
		config.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS
				if continuous else SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.replication_config = config
	add_child(sync)


func _blow(title: String, delay: float, damage: float, physical: bool) -> AttackData:
	var a := AttackData.new()
	a.display_name = title
	a.hit_start = delay
	a.hit_end = delay + 0.1
	a.end_time = delay + 0.76
	a.base_damage = damage
	a.base_poise_damage = damage * 0.52
	a.parryable = physical
	a.unblockable = not physical
	a.reach = 3.3 if physical else 18.0
	a.lunge_distance = 0.0
	return a


func _ready() -> void:
	super()
	remove_from_group(&"respawn_on_rest")
	_last_position = global_position


func hit_radius() -> float:
	return 0.57 if data.boss else 0.4


func is_dead() -> bool:
	return state == State.DEAD


# Restore a completed encounter without triggering the death rewards again.
func retire() -> void:
	health = 0
	collision_layer = 0
	_set_state(State.DEAD)
	net_retired = true
	_sinking = 1.0
	_write_net_state()
	hide()


func _inside(p: Node3D) -> bool:
	var q := get_parent_node_3d().to_local(p.global_position)
	return absf(q.y) < 3.0 and _room.has_point(Vector2(q.x, q.z))


func _guests() -> Array[Player]:
	var guests: Array[Player] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		var p := node as Player
		if p and not p.is_out_of_fight() and _inside(p) \
				and (p.is_multiplayer_authority() or multiplayer.get_peers().has(p.get_multiplayer_authority())):
			guests.append(p)
	return guests


func _arena_count() -> int:
	return maxi(_guests().size(), 1)


func _apply_hit(hit: HitInfo) -> HitInfo.Result:
	if hit.attacker is Player and not _inside(hit.attacker):
		return HitInfo.Result.IGNORED
	return super(hit)


func reset_from_rest() -> void:
	if not _is_host() or is_dead() or net_retired:
		return
	_turn = 0
	_roaring = false
	net_clock = 0.0
	net_circles = PackedVector3Array()
	super()


func _state_idle(_delta: float) -> void:
	for p in _guests():
		if _can_see_cached(p):
			_aggro(p, false)
			_cooldown = 0.45 + randf() * 0.65
			return


func _state_chase(delta: float) -> void:
	var guests := _guests()
	if guests.is_empty():
		reset_from_rest()
		return
	if data.boss:
		_boss_retarget()
	if not guests.has(target):
		target = guests[0]
	var offset := target.global_position - global_position
	offset.y = 0
	model.turn_toward(offset, delta * 5.5)
	var dist := offset.length()
	var closing := dist > 2.25 and (_turn % 2 == 1 or data.boss) and _cooldown > 0
	if dist > 10.0 or closing or not _can_see_cached(target):
		_move(offset.normalized() * data.run_speed, delta)
		return
	_move(Vector3.ZERO, delta, true)
	if _cooldown > 0 or (dist > 0.1 and model.forward().dot(offset.normalized()) < 0.92):
		return
	var kind := Cast.NIGHTSHADE
	if data.boss and _turn % 3 == 2 and dist < 5.0:
		kind = Cast.ECLIPSE
	elif _turn % 2 == 1 and dist <= 2.55:
		kind = Cast.ROOTS
	_turn += 1
	_cast(kind, guests)


func _move(v: Vector3, delta: float, instant := false) -> void:
	if state == State.DEAD:
		return
	super(v, delta, instant)
	var bounds := _room.grow(-hit_radius())
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)
	if position.y < -0.25:
		position.y = 0.0
		velocity.y = 0.0


func _cast(kind: int, guests: Array[Player]) -> void:
	net_cast = kind
	net_clock = 0.0
	net_circles = PackedVector3Array()
	match kind:
		Cast.ROOTS:
			_mark(global_position + model.forward() * 1.45, 1.65)
		Cast.NIGHTSHADE:
			_mark(target.global_position, 1.8 if data.boss else 1.45)
			if _phase == 2:
				for p in guests:
					if p != target and _can_see_cached(p):
						_mark(p.global_position, 1.8)
		Cast.ECLIPSE:
			# In phase one the eye of the curse is safe. In phase two leave the ring.
			for i in 8:
				_mark(global_position + model.forward().rotated(Vector3.UP, TAU * i / 8) * 3.6, 1.65)
			if _phase == 2:
				_mark(global_position, 2.65)
	start_attack(kind)


func _mark(at: Vector3, radius: float) -> void:
	net_circles.append(Vector3(at.x, at.z, radius))


func reaches(p: Node3D, _index: int, margin: float) -> bool:
	if not _inside(p):
		return false
	var pos := Vector2(p.global_position.x, p.global_position.z)
	for c in net_circles:
		if pos.distance_to(Vector2(c.x, c.y)) <= c.z + minf(margin, 0.15):
			return true
	return false


func _state_attack(delta: float) -> void:
	_attack.step(delta)
	net_clock = _attack.t
	if not _shot and _attack.past(_attack.attack.hit_start):
		_shot = true
		for p in _guests():
			if not reaches(p, net_cast, 0) or not _can_see(p):
				continue
			if p.is_multiplayer_authority():
				_on_hit_result(p.receive_hit(make_hit(net_cast)))
			else:
				p._net_enemy_hit.rpc_id(p.get_multiplayer_authority(), get_path(), net_cast, global_position)
			if state != State.ATTACK:
				return
	if _attack.done():
		_cooldown = 0.48 if _phase == 2 else 0.93
		_set_state(State.CHASE)


func _process(delta: float) -> void:
	if state == State.IDLE and _marks.is_empty():
		var camera := get_viewport().get_camera_3d()
		if camera and camera.global_position.distance_squared_to(global_position) > 3600:
			return
	var attacking := state == State.ATTACK and net_cast < data.attacks.size()
	var delay := data.attacks[net_cast].hit_start if attacking else 1.0
	var elapsed := net_clock - delay
	var windup := net_clock / delay if attacking and elapsed < 0 else 0.0
	var strike := maxf(0, 1.0 - elapsed * 2.6) if attacking and elapsed >= 0 else 0.0
	if windup > 0 and not _warning and net_cast != Cast.ROOTS:
		_danger_sound()
	elif strike > 0 and _warning:
		Audio.sfx(&"swing_heavy" if net_cast == Cast.ROOTS else &"fire", global_position, -4.0)
	_warning = windup > 0
	var count := net_circles.size() if attacking and elapsed < 0.38 else 0
	while _marks.size() < count:
		var snare := Snare.new()
		add_child(snare)
		_marks.append(snare)
	for i in _marks.size():
		var mark := _marks[i]
		mark.visible = i < count
		if mark.visible:
			mark.draw_trap(net_circles[i], _spawn.origin.y, windup, strike, net_cast)
	if is_dead():
		_sinking = minf(1, _sinking + delta * 0.85)
		model.position.y = -3.15 * _sinking * _sinking
		if _sinking >= 1 or net_retired:
			if _is_host():
				net_retired = true
			hide()
			set_process(false)
		return
	var speed := global_position.distance_to(_last_position) / maxf(delta * data.run_speed, 0.001)
	_last_position = global_position
	var down := state == State.PARRIED or state == State.RIPOSTED
	if health < _seen_health:
		_recoil_angle = clampf((_seen_health - health) / 750.0, .045, .16)
	_seen_health = health
	_recoil_angle = move_toward(_recoil_angle, 0.0, delta * .85)
	var lean := 0.76 if down else (-.18 if state == State.STAGGER else -_recoil_angle)
	model.rotation.x = move_toward(model.rotation.x, lean, delta * 4)
	_stride = lerpf(_stride, minf(speed, 1.0), 1.0 - exp(-14 * delta))
	_veil.animate(_stride, 1.0 if state == State.CALL else windup, strike, delta, net_phase == 2)
