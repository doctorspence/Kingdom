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
	for n in _skeleton.get_children():
		if n is GripPose:
			n.grip_radius = 0.018   # fingers pressed hard round the haft, thumb locked over it
			n.thumb_path = [Vector3(0.050, 0.062, 0.040), Vector3(0.076, 0.092, 0.040), Vector3(0.082, 0.132, 0.034)]
			n.setup(_skeleton, self)
	_hold = Hold.new()
	_hold.name = "AxeHold"
	_hold.model = self
	add_hold(_hold)


## The axe as it is being carried (null before it is handed to him).
func carried_axe() -> Node3D:
	var item: Variant = _hand_items.get("r")
	return item if is_instance_valid(item) else null


func _place_in_hand(item: Node3D) -> void:
	super._place_in_hand(item)
	if _is_axe(item):
		item.position -= item.basis.y.normalized() * RIGHT_HAND_UP
		item.set_meta(&"in_hand", item.transform)


func off_hand_on_haft() -> Vector2:
	return Vector2(1.0, -Hold.FIGHT_LEFT) if _hold and _hold.swinging else super.off_hand_on_haft()


## Standing calm his hands are on the planted axe, and the one he will swing is out of sight.
func in_hand(side: String) -> Node3D:
	return null if _hold and _hold.has_hand("l") and not _hold.swinging else super.in_hand(side)


## Both hands close while the hold has them on the haft (the planted axe isn't a "held item").
func is_gripping(side: String) -> bool:
	if _hold and _hold.has_hand(side):
		return true
	return super.is_gripping(side)
