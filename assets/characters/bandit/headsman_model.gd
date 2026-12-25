extends "res://assets/characters/bandit/bandit_model.gd"
## The Town Headsman: a bandit_model that handles a long axe in both hands. While he stands calm
## the axe is planted head-down beside him, his hands on the end of the haft (concept A); once he
## stirs, the right hand carries it and the left holds the haft below (headsman_hold.gd).

const Hold := preload("res://assets/characters/bandit/headsman_hold.gd")
## The right hand takes the haft this far up from the axe's own grip point, leaving room below.
const RIGHT_HAND_UP := 0.12

var _hold: Hold


func _ready() -> void:
	super._ready()
	if _skeleton == null:
		return
	_hold = Hold.new()
	_hold.name = "AxeHold"
	_hold.model = self
	_skeleton.add_child(_hold)   # after GripPose, which closes the fingers round the haft


## The axe as it is being carried (null before it is handed to him).
func carried_axe() -> Node3D:
	var item: Variant = _hand_items.get("r")
	return item if is_instance_valid(item) else null


func _place_in_hand(item: Node3D) -> void:
	super._place_in_hand(item)
	if _is_axe(item):
		item.position -= item.basis.y.normalized() * RIGHT_HAND_UP


## Both hands close while the hold has them on the haft (the planted axe isn't a "held item").
func is_gripping(side: String) -> bool:
	if _hold and _hold.has_hand(side):
		return true
	return super.is_gripping(side)
