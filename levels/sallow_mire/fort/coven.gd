extends Node3D
## The same named bodies exist on every peer, including sleepers behind the alarm.
const Guard = preload("witch.gd")
const Rig = preload("res://game/enemies/acolyte.tscn")

func _ready() -> void:
	_pair("Barracks", Vector3(-35,0,0))
	_post("Bath", Vector3(-35,0,-36), Vector2(-2,-1), 1)
	_pair("Grain", Vector3(35,0,0))
	_post("Watch", Vector3(35,0,-36), Vector2(3,-2), 0)
	_pair("Furnace", Vector3(-71,-8,-36))
	_post("Bones", Vector3(-71,-8,0), Vector2(-2,3), 1)
	_pair("Tools", Vector3(71,-8,0))
	_post("Winch", Vector3(71,-8,-36), Vector2(2,-2), 0)
	_post("Elder", Vector3(0,-8,-36), Vector2(2,1), 2)
	_post("BellWest", Vector3(0,-8,32), Vector2(-4,-2), 0, true)
	_post("BellEast", Vector3(0,-8,32), Vector2(4,2), 1, true)

func _pair(label:String, center:Vector3) -> void:
	_post(label+"Hook", center, Vector2(-3,2), 0)
	_post(label+"Thorn", center, Vector2(3,-3), 1)

func _post(label:String, center:Vector3, offset:Vector2, kind:int, reserve:=false) -> void:
	var body := Rig.instantiate()
	body.set_script(Guard)
	var e := body as Guard
	e.name = label
	e.position = center + Vector3(offset.x,.09,offset.y)
	e.basis = Basis.looking_at(Vector3(-offset.x,0,-offset.y))
	e.room = to_global(center)
	e.reserve = reserve
	e.half = Vector2(7,6) if reserve else Vector2(11 if kind==2 else 8,9)
	e.configure(kind)
	add_child(e)
