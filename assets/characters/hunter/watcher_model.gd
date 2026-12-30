class_name WatcherModel
extends CharacterModel
## The Watcher: the man who hunts you. The player's own high-detail body in his hood, torn cloak and mail (watcher_look.gd),
## with a tall bow on his back. Everything else (animation, weapons in hand, hits, blood) is the normal CharacterModel, so an
## enemy can wear him like any other model.
##
## show_taken() hangs a weapon he took from somebody across his back.

## The bow he carries. Null = none.
@export var bow: PackedScene = preload("res://assets/equipment/Weapons/Bows/hunting_bow.scn")

## [where the item's middle goes on the resting body, which way its +Y points, which way its +Z points]
const BOW_SPOT := [Vector3(-0.07, 1.27, -0.285), Vector3(-0.28, 0.95, -0.13), Vector3(0.0, 0.0, -1.0)]
const SWORD_SPOT := [Vector3(0.23, 0.77, -0.12), Vector3(0.18, -0.75, -0.62), Vector3(1.0, 0.0, 0.0)]
## The Sootsteel dagger at his belt, and where the hooked knife hangs while the bow is in his hands.
const DAGGER := preload("res://assets/equipment/Weapons/Daggers/sootsteel_dagger.scn")
const DAGGER_SPOT := [Vector3(0.175, 0.925, 0.160), Vector3(0.30, -0.93, -0.20), Vector3(0.758, 0.0, 0.652)]
const KNIFE_SPOT := [Vector3(-0.228, 0.83, 0.055), Vector3(-0.10, -1.0, -0.12), Vector3(-1.0, 0.0, 0.0)]
const TAKEN_SPOT := [Vector3(0.04, 1.20, -0.325), Vector3(0.62, -0.78, 0.10), Vector3(0.0, 0.0, -1.0)]

var _on_back := {}


func _ready() -> void:
	super._ready()
	if _skeleton == null:
		return
	set_body(false)
	set_outfit(true, false, "watcher")
	stow_places = {"r": "hip", "l": "hip_right"}
	show_bow(true)
	_sling("dagger", DAGGER.instantiate(), DAGGER_SPOT, "pelvis")


## The bow across his back (not while it is in his hands).
func show_bow(on: bool) -> void:
	if on != _on_back.has("bow"):
		_sling("bow", bow.instantiate() if on and bow else null, BOW_SPOT)


## His sword at the hip while the bow is in his hands. Null = none there.
func show_sword(sword: PackedScene) -> void:
	_sling("sword", sword.instantiate() if sword else null, SWORD_SPOT, "pelvis")


func show_knife(knife: PackedScene) -> void:
	_sling("knife", knife.instantiate() if knife else null, KNIFE_SPOT, "pelvis")


## The weapon of somebody he killed, worn on his back for all to see. Null takes it off again.
func show_taken(weapon: PackedScene) -> void:
	_sling("taken", weapon.instantiate() if weapon else null, TAKEN_SPOT)


func has_taken() -> bool:
	return _on_back.has("taken")


func _sling(place: String, item: Node3D, spot: Array, bone_name := "spine_03") -> void:
	if _on_back.has(place):
		_on_back[place].queue_free()
		_on_back.erase(place)
	if item == null or _skeleton == null:
		return
	var bone := _skeleton.find_bone(bone_name)
	var holder := BoneAttachment3D.new()
	holder.name = "Back_" + place
	holder.bone_name = bone_name
	_skeleton.add_child(holder)
	holder.add_child(item)
	var up := (spot[1] as Vector3).normalized()
	var fwd: Vector3 = spot[2]
	fwd = (fwd - up * up.dot(fwd)).normalized()
	var basis_ := Basis(up.cross(fwd), up, fwd)
	item.transform = _skeleton.get_bone_global_rest(bone).affine_inverse() * Transform3D(basis_, (spot[0] as Vector3) - basis_ * _middle_of(item))
	_on_back[place] = holder
