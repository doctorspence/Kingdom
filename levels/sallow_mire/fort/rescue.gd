extends Node3D
## All interaction points are fort-local. Clients send only a point name.
const FLOOR := Vector3(0,-8,0)
const LIFT := Vector3(-3,-8,32)
const TOP := Vector3(-3,0,32)
const EXIT := Vector3(0,27.7,96)
const BRASS := "e0a146"
const IRON := "383436"
const TIMBER := "69412a"
const PROMPTS := {
	"heard":"Listen through the grate",
	"key":"Steal the elder’s cell key",
	"pry":"Take the iron pry bar",
	"north":"Unlock the north grille",
	"east":"Force the rusted gate",
	"west":"Clear loose bricks in the flue",
	"south":"Draw the inside bolt",
	"cord":"Cut the bell cord",
	"freed":"Pull the cutter’s chain pin",
	"hoisted":"Wind the cage up to Dig camp",
	"escort":"Lead the cutter up the entry ramp",
	"rescued":"Help the cutter over the lip",
	"cache":"Search the loose flue stone",
	"brake":"Release the counterweight brake"
}
const EVENTS := {
	"heard":"“The elder has the key. There’s a bar in the east vault. I feel a draught from the west.”",
	"key":"The key fits the north grille, south of the shrine.",
	"pry":"Follow the west passage from the vault to pry the cell gate open.",
	"brake":"The counterweight takes the strain. The cage will rise twice as fast.",
	"cord":"The alarm bells fall silent.",
	"freed":"“Draw the south bolt. I can make the cage if you work the winch.”",
	"hoisted":"Take the first right after the east arch. Meet the cutter at the top of the cage.",
	"escort":"“Stay with me. One more climb.”",
	"rescued":"The cutter is safe. His crew pays each nearby rescuer 60 coins.",
	"cache":"15 coins and a note. East wall of the pit. Loose bricks lead to the cells.",
	"alarm":"Iron bells ring in the shaft!"
}

class Point extends Node3D:
	var id: String
	var quest: Node3D
	func get_interact_text() -> String:
		return quest.hint(id)
	func interact(player: Node3D) -> void:
		quest.use_point(id, player)

var points := {}
var objects := {}
var paints := {}
var cutter := Node3D.new()
var torso := Node3D.new()
var limbs: Array[Node3D] = []
var cage := Node3D.new()
var crank := Node3D.new()
var elapsed := 0.0
var notice: Label
var timeout := 0.0

func done(id:String) -> bool:
	return WorldState.get_flag(StringName("fort_"+id),false)

func _point(id:String, at:Vector3) -> Node3D:
	var p := Point.new()
	p.id = id
	p.quest = self
	p.position = at
	add_child(p)
	points[id] = p
	var prop := Node3D.new()
	p.add_child(prop)
	objects[id] = prop
	return prop

func _ready() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	notice = Label.new()
	overlay.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	notice.offset_top = 96
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size",19)
	notice.add_theme_color_override("font_color",Color("ffe2ae"))
	notice.add_theme_constant_override("outline_size",6)
	_point("heard",Vector3.ZERO)
	_gate("north",Vector3(0,-8,-18))
	_gate("south",Vector3(0,-8,17.7))
	_gate("east",Vector3(10,-8,0))
	_gate("west",Vector3(-61,-8,0))
	_props()
	_figure()
	_lift()
	_point("escort",TOP)
	_point("rescued",EXIT)
	_refresh()
	_snap()
	WorldState.flag_changed.connect(_changed)

func _changed(key:StringName, _value:Variant) -> void:
	if String(key).begins_with("fort_"):
		_refresh()
		# A world snapshot may arrive with multiple stages already complete.
		if (done("escort") and cage.position.y < -.01) or done("rescued"):
			_snap()

func _refresh() -> void:
	for id:String in points:
		var active := not done(id)
		match id:
			"key": active = active and not done("elder_dead")
			"heard": active = active and not done("freed")
			"cord": active = active and not done("alarm")
			"brake": active = active and not done("hoisted")
			"escort": active = active and done("hoisted")
			"rescued": active = active and done("escort")
		var p:Point = points[id]
		if active and not p.is_in_group(&"interactables"):
			p.add_to_group(&"interactables")
		elif not active and p.is_in_group(&"interactables"):
			p.remove_from_group(&"interactables")
		if not active and objects.has(id):
			objects[id].queue_free()
			objects.erase(id)

func _locked(id:String, player:Node3D) -> String:
	match id:
		"north":
			if not (done("key") or done("elder_dead")):
				return "Locked • Key at the Shrine of ashes"
		"east":
			if not done("pry"): return "Jammed • Find a pry bar in the Tool vault"
		"south":
			if to_local(player.global_position).z >= 18: return "Bolted from the cells"
		"hoisted":
			if not done("freed"): return "The cutter is still chained beneath the hall"
			if not done("south"): return "Draw the bolt inside the cells"
			if cutter.position.distance_to(LIFT) > .1: return "Wait for the cutter to board"
		"escort":
			if not done("hoisted") or cage.position.y < -.01: return "Wait for the cage"
		"rescued":
			if not done("escort") or cutter.position.distance_to(EXIT)> .1: return "Wait for the cutter"
	return ""

func hint(id:String) -> String:
	var player := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if not player: return ""
	var reason := _locked(id, player)
	if reason != "": return reason
	if id in ["east","freed"] and not done("cord") and not done("alarm"):
		return PROMPTS[id] + " • Bell cord in Watch room"
	return PROMPTS[id]

func use_point(id:String, player:Node3D) -> void:
	if multiplayer.is_server():
		_accept(id, player)
	else:
		_request.rpc_id(1,id)

@rpc("any_peer","call_remote","reliable")
func _request(id:String) -> void:
	if not multiplayer.is_server(): return
	var sender := multiplayer.get_remote_sender_id()
	for player in get_tree().get_nodes_in_group(&"player"):
		if player.get_multiplayer_authority() == sender:
			_accept(id,player)
			return

func _accept(id:String, player:Node3D) -> void:
	if not points.has(id) or done(id) or not player is Player or player.is_dead(): return
	var p:Point = points[id]
	if not p.is_in_group(&"interactables") or p.global_position.distance_to(player.global_position)>2.5: return
	if _locked(id,player) != "": return
	if id in ["east","freed"] and not done("cord") and not done("alarm"):
		WorldState.set_flag(&"fort_alarm",true)
		_announce.rpc("alarm")
	WorldState.set_flag(StringName("fort_"+id),true)
	if id in ["rescued","cache"]:
		for ally in get_tree().get_nodes_in_group(&"player"):
			if ally.global_position.distance_to(p.global_position)<16 and not ally.is_dead():
				ally.gain_money(60 if id=="rescued" else 15,0)
	if EVENTS.has(id): _announce.rpc(id)

@rpc("authority","call_local","reliable")
func _announce(id:String) -> void:
	var player := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if not player: return
	if id != "alarm" and player.global_position.distance_to(points[id].global_position)>24: return
	if id == "alarm":
		Audio.sfx(&"horn",global_position+FLOOR)
		Net.system_message(EVENTS[id])
	else:
		notice.text = EVENTS[id]
		timeout = 6

func _snap() -> void:
	cage.position = TOP if done("hoisted") else LIFT
	cutter.position = FLOOR
	if done("freed"): cutter.position = LIFT if done("south") else Vector3(0,-8,16)
	if done("hoisted"): cutter.position = TOP
	if done("rescued"): cutter.position = EXIT

func _process(dt:float) -> void:
	elapsed += dt
	timeout -= dt
	notice.visible = timeout>0
	var walking := false
	if not done("freed"):
		torso.rotation.x = .32 + .035*sin(elapsed*2)
	elif not done("hoisted"):
		var target := Vector3(0,-8,16)
		if done("south"):
			target = Vector3(0,-8,26) if cutter.position.z<26 else LIFT
		walking = _walk(target,dt)
	elif not done("escort"):
		cage.position = cage.position.move_toward(TOP,dt*(3 if done("brake") else 1.5))
		crank.rotation.z = cage.position.y*3
		cutter.position = cage.position
	elif done("rescued"):
		cutter.position = EXIT
		cutter.rotation.y = PI
	else:
		var target := Vector3(0,0,39) if cutter.position.z<39 else EXIT
		walking = _walk(target,dt)
	if done("freed"): torso.rotation.x = .1
	torso.position.y = .88 + (.045*absf(sin(elapsed*8)) if walking else .009*sin(elapsed*3))
	for i in limbs.size():
		limbs[i].rotation.x = (1 if i in [0,3] else -1)*(.5*sin(elapsed*8) if walking else .04)

func _walk(target:Vector3, dt:float) -> bool:
	var dir := target-cutter.position
	if dir.length()<.001:
		cutter.position = target
		return false
	cutter.rotation.y = atan2(dir.x,dir.z)
	cutter.position = cutter.position.move_toward(target,dt*3.5)
	return true

func _part(parent:Node3D, at:Vector3, size:Vector3, tint:String, ball:=false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if ball:
		var shape := SphereMesh.new()
		shape.radial_segments = 12
		shape.rings = 7
		m.mesh = shape
	else:
		m.mesh = BoxMesh.new()
	if not paints.has(tint):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(tint)
		paint.roughness = .79
		if tint == BRASS:
			paint.emission_enabled = true
			paint.emission = Color("995217")
		paints[tint] = paint
	m.material_override = paints[tint]
	m.position = at
	m.scale = size
	parent.add_child(m)
	return m

func _lamp(parent:Node3D, at:Vector3, radius:=3.) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.omni_range = radius
	light.light_color = Color("ffc487")
	light.light_energy = 2.2
	light.light_volumetric_fog_energy = .18
	parent.add_child(light)

func _gate(id:String, at:Vector3) -> void:
	var gate := _point(id,at)
	if id in ["east","west"]: gate.rotation.y = PI/2
	var body := StaticBody3D.new()
	gate.add_child(body)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5,5,.28)
	col.shape = box
	col.position.y = 2.5
	body.add_child(col)
	if id=="west":
		for i in 8:
			for j in 6:
				var pos := Vector3((j-2.5)*.85+(i%2)*.24,.31+i*.62,.11*sin(i+j))
				_part(gate,pos,Vector3(.84,.61,.55),"51473b").rotation.z = .045*sin(i*5+j)
		return
	for i in 19:
		_part(gate,Vector3((i-9)*.27,2.5,0),Vector3(.095,5,.095),IRON)
	for y:float in [.2,1.15,3.4,4.75]:
		_part(gate,Vector3(0,y,0),Vector3(5,.17,.16),TIMBER)
		for side in [-1,1]:
			for x in [-2,-1,0,1,2]:
				_part(gate,Vector3(x,y,side*.09),Vector3.ONE*.085,"867561",true)
	_part(gate,Vector3(0,1.15,0),Vector3(.48,.5,.24),IRON)
	if id=="south":
		_part(gate,Vector3(0,1.15,-.18),Vector3(1.35,.1,.13),BRASS)
	else:
		_part(gate,Vector3(0,1.15,0),Vector3(.26,.27,.26),BRASS)
		_part(gate,Vector3(0,1.13,0),Vector3(.05,.11,.28),IRON)
	_lamp(gate,Vector3(0,1.9,0))

func _props() -> void:
	var key := _point("key",Vector3(-8,-8,-43))
	_part(key,Vector3(0,.45,0),Vector3(.65,.9,.64),TIMBER)
	_part(key,Vector3(0,.94,0),Vector3(.47,.06,.06),BRASS)
	_part(key,Vector3(.2,.94,0),Vector3(.06,.06,.17),BRASS)
	_part(key,Vector3(-.23,.95,0),Vector3(.19,.06,.19),BRASS,true)
	_lamp(key,Vector3.UP*1.6)
	var pry := _point("pry",Vector3(71,-8,-4))
	_part(pry,Vector3(0,.4,0),Vector3(1.75,.8,.58),TIMBER)
	for x:float in [-.69,.69]:
		_part(pry,Vector3(x,.4,0),Vector3(.08,.84,.61),IRON)
	_part(pry,Vector3(0,.89,0),Vector3(1.45,.1,.1),"acab92")
	_part(pry,Vector3(.72,.98,0),Vector3(.09,.25,.12),BRASS).rotation.z = -.4
	_lamp(pry,Vector3.UP*1.7)
	var cord := _point("cord",Vector3(35,0,-36))
	_part(cord,Vector3(0,2.8,0),Vector3(.045,4.4,.045),"ba3b24")
	for i in 3:
		_part(cord,Vector3(0,1.8+i*.24,0),Vector3(.31,.22,.31),BRASS,true)
	_lamp(cord,Vector3.UP*1.3)
	var cache := _point("cache",Vector3(-64,-8,6))
	_part(cache,Vector3(0,.35,0),Vector3(1.2,.7,.6),"695945")
	_part(cache,Vector3(0,.72,0),Vector3(.2,.04,.2),BRASS,true)
	# A cold draft has blown a fan of ash and brick fragments into the pit.
	for i in 17:
		var offset := Vector3(-62.1-.19*i,.055,sin(i*6.93)*(.28+i*.079))
		_part(self,offset+FLOOR,Vector3(.32,.1,.2),"806656" if i%3==0 else "89867b").rotation.y = i*.7
	_lamp(self,Vector3(-62.4,-6.9,.14),4)
	for i in 4:
		_part(self,Vector3(-61.45,-6.5+i*.049,.23*i),Vector3(.04,.29,.033),"d4c59a").rotation.x = .2
	var brake := _point("brake",Vector3(71,-8,-36))
	_part(brake,Vector3(0,.55,0),Vector3(.4,1.1,.4),TIMBER)
	_part(brake,Vector3(0,1.21,0),Vector3(.09,1,.1),IRON).rotation.z = .65
	_part(brake,Vector3(-.3,1.6,0),Vector3.ONE*.23,BRASS,true)
	_lamp(brake,Vector3.UP*2)
	var chain := _point("freed",FLOOR)
	for i in 12:
		_part(chain,Vector3(.12+i*.094,.1+.007*i,0),Vector3(.14,.068,.09),IRON,true).rotation.x = i*PI*.5
	_part(chain,Vector3(1.2,.16,0),Vector3(.48,.32,.48),"605548")
	_part(chain,Vector3(1.2,.38,0),Vector3(.09,.4,.09),BRASS)
	_part(chain,Vector3(1.2,.56,0),Vector3(.4,.09,.09),BRASS)
	_lamp(self,FLOOR+Vector3(.5,3,1),6)

func _lift() -> void:
	add_child(cage)
	_part(cage,Vector3.ZERO,Vector3(2.2,.12,2.2),TIMBER)
	for side in [-1,1]:
		for end in [-1,1]:
			_part(cage,Vector3(side,1.18,end),Vector3(.085,2.36,.085),IRON)
		_part(cage,Vector3(side,1,0),Vector3(.1,.15,2.1),TIMBER)
		_part(cage,Vector3(side,2.35,0),Vector3(.12,.12,2.1),IRON)
		_part(self,TOP+Vector3(side,-2.2,0),Vector3(.06,11.6,.06),"9a7646")
	_part(cage,Vector3(0,2.35,0),Vector3(2.1,.12,.12),IRON)
	_lamp(cage,Vector3.UP*2)
	_point("hoisted",Vector3(0,-8,32))
	add_child(crank)
	crank.position = Vector3(0,-7,32)
	_part(self,Vector3(0,-7.5,31.8),Vector3(.41,1,.4),TIMBER)
	for i in 4:
		_part(crank,Vector3.ZERO,Vector3(.09,1.47,.09),TIMBER).rotation.z = i*PI/4
	_part(crank,Vector3(0,.69,.22),Vector3(.12,.12,.5),BRASS)
	_part(crank,Vector3.ZERO,Vector3(.34,.34,.31),BRASS,true)
	_lamp(self,Vector3(0,-6.2,33))

func _figure() -> void:
	add_child(cutter)
	cutter.add_child(torso)
	preload("res://levels/sallow_mire/fort/cutter_model.gd").new().build(cutter,torso,limbs)
