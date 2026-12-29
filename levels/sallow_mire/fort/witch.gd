extends Enemy
const Dress = preload("witch_dress.gd")
const Moves = preload("res://data/enemies/enemy_acolyte.tres")
var room: Vector3
var half: Vector2
var reserve := false
var role: int
var fallen: StringName

func configure(kind:int) -> void:
	role = kind
	fallen = StringName("fort_"+String(name).to_snake_case()+"_dead")
	data = EnemyData.new()
	data.id = [&"fort_reaper",&"fort_thorn",&"fort_elder"][kind]
	data.display_name = ["Mire Reaper","Thorn Sister","Elder of the Ashes"][kind]
	data.max_health = [340,285,1740][kind]
	data.poise = [40,29,104][kind]
	data.level = [16,16,19][kind]
	data.xp = [335,335,3100][kind]
	data.armor = [14,9,23][kind]
	data.scale = [1.02,.98,1.13][kind]
	data.run_speed = [3.4,4.1,3.8][kind]
	data.loot_table = Moves.loot_table
	data.calm_style = "none"
	data.leash_range = 20
	data.sight_range = 16
	data.sight_angle = 158
	data.attack_range = 2.05 if kind!=2 else 2.55
	data.combo_chance = [.15,.28,.4][kind]
	data.delay_chance = .32 if kind==2 else .12
	for i in 2:
		var move := Moves.attacks[i].duplicate() as AttackData
		move.base_damage = [54,37,68][kind] + 6*i
		move.reach = data.attack_range - .25 + .2*i
		move.weight = 3 if i==kind else 1
		move.status = Effects.Status.POISON if kind==1 or (kind==2 and i==1) else Effects.Status.BLEED
		move.status_amount = 53 if move.status==Effects.Status.POISON else 28
		data.attacks.append(move)
	if kind==2:
		data.boss = true
		data.kill_flag = fallen
		data.phase2_at = .48
		data.phase2_text = "The elder quickens"
		data.phase2_speed_mult = 1.32
		var sync := get_node("Sync") as MultiplayerSynchronizer
		var cfg := sync.replication_config.duplicate() as SceneReplicationConfig
		for path in [^".:net_phase",^".:net_engaged"]:
			cfg.add_property(path)
			cfg.property_set_replication_mode(path,SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
		sync.replication_config = cfg

func _ready() -> void:
	super()
	remove_from_group(&"respawn_on_rest")
	Dress.new().fit(self, role)
	if not data.boss:
		died.connect(func(): WorldState.set_flag(fallen,true))
	WorldState.flag_changed.connect(_changed)
	if WorldState.get_flag(fallen) or (reserve and not WorldState.get_flag(&"fort_alarm")):
		_absent()

func _absent() -> void:
	hide()
	collision_layer = 0
	collision_mask = 0
	state = State.DEAD
	net_state = State.DEAD
	health = 0
	set_physics_process(false)

func _changed(key:StringName, value:Variant) -> void:
	if not value:
		return
	if key==fallen and state!=State.DEAD:
		# A late join receives the flag before or after its first state snapshot.
		if not _is_host():
			_absent()
	elif key==&"fort_alarm" and reserve and not visible and not WorldState.get_flag(fallen):
		show()
		collision_mask = 7
		_reset()
		net_state = State.IDLE
		set_physics_process(true)

func _in_arena(p:Node3D) -> bool:
	var d := p.global_position-room
	return absf(d.y)<2 and absf(d.x)<half.x+1 and absf(d.z)<half.y+1

func _can_see(p:Node3D) -> bool:
	return _in_arena(p) and super(p)

func _state_chase(delta:float) -> void:
	if is_instance_valid(target) and not _in_arena(target):
		target = _find_player()
		if not target:
			_set_state(State.RETURN)
			return
	super(delta)

func _move(motion:Vector3, delta:float, instant:=false) -> void:
	super(motion,delta,instant)
	global_position.x = clampf(global_position.x, room.x-half.x, room.x+half.x)
	global_position.z = clampf(global_position.z, room.z-half.y, room.z+half.y)

func reaches(p:Node3D, index:int, margin:float) -> bool:
	return super(p,index,margin) and _can_see(p)

# The common boss tint replaces vertex colours. Keep the elder's woven mantle
# visible when the second phase begins, including on joining clients.
func _finish_roar() -> void:
	super()
	model._meshes.back().material_override = null

func _mirror(delta:float) -> void:
	var change := net_phase==2 and not _tinted
	super(delta)
	if change:
		model._meshes.back().material_override = null

func reset_from_rest() -> void:
	if visible and not WorldState.get_flag(fallen):
		super()
