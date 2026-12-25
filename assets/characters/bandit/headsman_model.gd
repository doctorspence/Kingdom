extends "res://assets/characters/bandit/bandit_model.gd"
## The Town Headsman: a bandit_model with one extra. While he stands calm on his post his axe
## is planted head-down beside him and both hands rest on the end of the haft (concept A).

const Rest := preload("res://assets/characters/bandit/headsman_rest.gd")


func _ready() -> void:
	super._ready()
	if _skeleton == null:
		return
	var rest := Rest.new()
	rest.name = "AxeRest"
	rest.model = self
	_skeleton.add_child(rest)


## The axe as it is being carried (null before it is handed to him).
func carried_axe() -> Node3D:
	var item: Variant = _hand_items.get("r")
	return item if is_instance_valid(item) else null
