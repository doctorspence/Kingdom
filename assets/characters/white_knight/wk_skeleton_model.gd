extends CharacterModel
## The Hollow Templar's body: the mannequin's skeleton and animations, wearing WK_skeleton.scn
## (wk_skeleton.gd). The mannequin's own body is hidden.

const OUTFIT := preload("res://assets/characters/white_knight/WK_skeleton.scn")


func _ready() -> void:
	super._ready()
	for m in find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visible = false
	set_armor("white_knight", OUTFIT)
