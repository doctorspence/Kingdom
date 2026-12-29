extends Node3D
## One permanent part of the Mire. Local origin is the lip of the trap, +Z down the ramp.
const Fishery := preload("res://levels/sallow_mire/wickweir/fishery.gd")
const Mouth := preload("res://levels/sallow_mire/wickweir/mouth.gd")
const Witch := preload("res://levels/sallow_mire/wickweir/witch.gd")
const Plan := preload("layout.gd")
const Dressing := preload("dressing.gd")
const Cache := preload("cache.gd")
const WEST := &"wickweir_ebb"
const EAST := &"wickweir_flood"
const MOTHER := &"wickweir_matriarch"
const SEALS := [WEST, EAST]
const SENTRY := &"wickweir_sentry"
const WATCH := [[&"wickweir_herbalist", &"wickweir_miller"], [&"wickweir_chapel", &"wickweir_loom", &"wickweir_thorn"]]

class Trap extends Node3D:
	var wing: int
	var flame: Node3D
	func _ready() -> void:
		add_to_group(&"interactables")
	func get_interact_text() -> String:
		if not get_parent().clear_wing(wing):
			return "Defeat the witches guarding this breath"
		return "Unstop the Ebb" if wing == 0 else "Unstop the Flood"
	func interact(player: Node3D) -> void:
		get_parent().release(wing, player)

var gate: StaticBody3D
var _shelter: Array = []
var traps: Array[Trap] = []
var lamps: Array[Node3D] = []
var shortcuts: Array[StaticBody3D] = []
var _opened := false
var _last_area := ""
var _tick := 0.0
var _wood := StandardMaterial3D.new()
var _brass := StandardMaterial3D.new()

func _ready() -> void:
	position = Plan.ORIGIN
	gate = StaticBody3D.new()
	for box: Rect2 in Plan.ROOMS + Plan.PATHS:
		if box == Plan.YARD:
			continue
		var corner := global_position + Vector3(box.position.x, -.4, box.position.y)
		_shelter.append([AABB(corner,Vector3(box.size.x, 12.5, box.size.y)),1.0])
	_register_roofs()
	_wood.albedo_color = Color("5e4030")
	_brass.albedo_color = Color("c59252")
	_brass.metallic = .55
	_brass.roughness = .42
	var fishery := Fishery.new()
	fishery.name = "Fishery"
	add_child(fishery)
	var mouth := Mouth.new()
	mouth.name = "Mouth"
	add_child(mouth)
	var dressing := Dressing.new()
	dressing.name = "Rites"
	add_child(dressing)
	_sluice()
	for i in 2:
		_breath(i)
		var c := Cache.new()
		c.name = "WestCache" if i==0 else "EastCache"
		c.position = Vector3(-28,0,-12) if i==0 else Vector3(42,0,-67)
		c.rotation.y = -PI*.5
		c.setup(&"wickweir_west_cache" if i==0 else &"wickweir_east_cache")
		add_child(c)
	_guard(SENTRY,Vector3(0,0,-12),Plan.ENTRY)
	_guard(WATCH[0][0],Vector3(-27,0,-26),Plan.YARD,Vector3.RIGHT)
	_guard(WATCH[0][1],Vector3(-40,0,-49),Plan.MILL)
	_guard(WATCH[1][0],Vector3(26,0,-53),Plan.CHAPEL)
	_guard(WATCH[1][1],Vector3(42,0,-31),Plan.LOOMS,Vector3.FORWARD)
	_guard(WATCH[1][2],Vector3(28,0,-13),Plan.FLOOD,Vector3.RIGHT)
	_guard(MOTHER,Vector3(0,0,-65),Plan.SANCTUM)
	WorldState.flag_changed.connect(_changed)
	_refresh(false)

func _guard(key: StringName, at: Vector3, room: Rect2, facing := Vector3.BACK) -> void:
	var w := Witch.new()
	w.name = key
	w.position = at
	w.basis = Basis.looking_at(facing)
	w.setup(key == MOTHER, room.grow(-.4))
	add_child(w)
	if multiplayer.is_server():
		w.set_party_size(maxi(1,get_tree().get_node_count_in_group(&"player")))
		if WorldState.get_flag(key):
			w.retire()
		else:
			w.died.connect(_slain.bind(key),CONNECT_ONE_SHOT)

func _slain(key: StringName) -> void:
	WorldState.set_flag(key,true)

func clear_wing(i: int) -> bool:
	for key in WATCH[i]:
		if not WorldState.get_flag(key):
			return false
	return WorldState.get_flag(SENTRY)

func release(i: int, player: Node3D) -> void:
	if not WorldState.get_flag(SENTRY):
		_say("Defeat the witch at the entrance first")
	elif not clear_wing(i):
		_say("Defeat the remaining witches in this wing")
	elif multiplayer.is_server():
		_try_release(i,player)
	else:
		_request.rpc_id(1,i)

@rpc("any_peer","call_remote","reliable")
func _request(i: int) -> void:
	if multiplayer.is_server():
		for p: Node in get_tree().get_nodes_in_group(&"player"):
			if p.get_multiplayer_authority() == multiplayer.get_remote_sender_id():
				_try_release(i,p)
				return

func _try_release(i: int, player: Node3D) -> void:
	if i < 0 or i > 1 or not clear_wing(i) or WorldState.get_flag(SEALS[i]):
		return
	if player.is_in_group(&"player") and not player.is_out_of_fight() and player.global_position.distance_to(traps[i].global_position) < 2.65:
		WorldState.set_flag(SEALS[i],true)

func _changed(key: StringName, value: Variant) -> void:
	if not value:
		return
	if key in SEALS:
		_refresh(true)
		_say("The sluice rises" if _opened else "A shortcut to the bell tower opens")
	elif key == MOTHER:
		_say("The Coven Matriarch has fallen\nThe Wickweir falls silent")
	elif key == SENTRY:
		_say("Free both breaths to break the coven’s seal")
	elif (key in WATCH[0] and clear_wing(0)) or (key in WATCH[1] and clear_wing(1)):
		_say("Break the seal on the glowing breath trap")

func _refresh(animate: bool) -> void:
	for i in 2:
		if WorldState.get_flag(SEALS[i]):
			lamps[i].show()
			_lift(shortcuts[i],animate)
			if traps[i].is_in_group(&"interactables"):
				traps[i].remove_from_group(&"interactables")
			var spirit := traps[i].flame
			if animate and spirit.visible and not spirit.has_meta(&"freeing"):
				spirit.set_meta(&"freeing",true)
				var tw := create_tween()
				tw.tween_property(spirit,"position:y",5.4,1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(spirit.hide)
			else:
				spirit.hide()
	if _opened or not (WorldState.get_flag(WEST) and WorldState.get_flag(EAST)):
		return
	_opened = true
	_lift(gate,animate)

func _lift(door: StaticBody3D, animate: bool) -> void:
	if door.has_meta(&"raised"):
		return
	door.set_meta(&"raised",true)
	if animate:
		var lift := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		lift.tween_property(door,"position:y",5.16,2.1).set_trans(Tween.TRANS_SINE)
		lift.tween_callback(door.hide)
	else:
		door.position.y = 5.16
		door.hide()

# Highcrown supplies its own list when that zone streams in or out.
func _register_roofs() -> void:
	if not DayNight.indoor_boxes.has(_shelter[0]):
		DayNight.indoor_boxes.append_array(_shelter)

func _exit_tree() -> void:
	for roof in _shelter:
		DayNight.indoor_boxes.erase(roof)

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0:
		return
	_tick = .25
	_register_roofs()
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if not me:
		return
	var p := to_local(me.global_position)
	var area := ""
	if absf(p.x)<3 and p.z<7 and p.z> -2:
		area = "The Wickweir"
	elif absf(p.x)<5 and p.z< -40 and p.z> -47 and not _opened:
		area = "Unstop the Ebb and the Flood"
	elif absf(p.x)<3 and p.z< -51 and p.z> -56 and not WorldState.get_flag(MOTHER):
		area = "The Coven Matriarch"
	if area != "" and area != _last_area:
		_say(area)
	_last_area = area

func _say(line: String) -> void:
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	var session := get_tree().get_first_node_in_group(&"game_session")
	if not me or not session:
		return
	var p := to_local(me.global_position)
	if p.z > 9 or p.z < -78 or absf(p.x)>50:
		return
	var hud := session.get_node_or_null("../Hud") as Hud
	if hud:
		hud.show_banner(line,2.7)

func _slat(parent: Node3D, p: Vector3, size: Vector3, mat: Material, roll := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = p
	part.rotation.z = roll
	part.visibility_range_end = 65
	parent.add_child(part)

func _sluice() -> void:
	_bar(gate,"Sluice",Vector3(0,0,-50))
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		for d in [-1,1]:
			_slat(gate,Vector3(x*d*1.15,2.3+x*.67,.25),Vector3(.12,2.82,.16),_brass,d*1.04)
		var lamp := _spirit(self,Vector3(x*2.62,2.4,-49.4))
		lamp.hide()
		lamps.append(lamp)
		var shortcut := StaticBody3D.new()
		_bar(shortcut,"Drain" if i==0 else "ChainWalk",Vector3(-14,0,-46) if i==0 else Vector3(14,0,-28))
		shortcuts.append(shortcut)

func _bar(door: StaticBody3D, label: String, at: Vector3) -> void:
	door.name = label
	door.position = at
	add_child(door)
	var body := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.08,5.1,.54)
	body.shape = box
	body.position.y = 2.5
	door.add_child(body)
	for j in range(-10,11):
		_slat(door,Vector3(j*.29,2.5,0),Vector3(.24,5,.23),_wood)
	for y in [.45,2.3,4.56]:
		_slat(door,Vector3(0,y,0),Vector3(6,.15,.38),_brass)

func _breath(i: int) -> void:
	var t := Trap.new()
	t.name = "Ebb" if i == 0 else "Flood"
	t.wing = i
	t.position = Vector3(-24,0,-68) if i==0 else Vector3(22,0,-13)
	add_child(t)
	traps.append(t)
	for j in 12:
		var a := TAU*j/12
		var slat := Node3D.new()
		slat.rotation.y = a
		t.add_child(slat)
		_slat(slat,Vector3(.64,1,0),Vector3(.08,2.12,.08),_wood,.34)
		for y in [.16,.45,1.78]:
			_slat(slat,Vector3(.64+.36*(1-y),y,0),Vector3(.08,.08,(1.03-.36*y)*.54),_brass)
	t.flame = _spirit(t,Vector3.UP*1.25)
	var base := StaticBody3D.new()
	t.add_child(base)
	var shape := CollisionShape3D.new()
	var cone := CylinderShape3D.new()
	cone.radius = .8
	cone.height = 1.95
	shape.position.y = .97
	shape.shape = cone
	base.add_child(shape)

func _spirit(parent: Node3D, at: Vector3) -> Node3D:
	var light := OmniLight3D.new()
	light.light_color = Fishery.WISP
	light.light_energy = 5.4
	light.omni_range = 6.4
	light.position = at
	parent.add_child(light)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Fishery.WISP
	glow.emission_energy_multiplier = 4.0
	var bead := SphereMesh.new()
	bead.material = glow
	bead.radius = .16
	bead.height = .52
	var jewel := MeshInstance3D.new()
	jewel.mesh = bead
	light.add_child(jewel)
	var motes := CPUParticles3D.new()
	motes.mesh = bead
	motes.amount = 22
	motes.lifetime = 2.45
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = .34
	motes.gravity = Vector3(0,.66,0)
	motes.scale_amount_min = .05
	motes.scale_amount_max = .19
	motes.visibility_range_end = 40
	light.add_child(motes)
	return light
