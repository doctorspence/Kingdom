@tool
class_name Ladder
extends Node3D
## A ladder. Interact to grab it, then W / S (or the stick) to climb.
## Jump (or Space) lets go. At the top you step off onto `top_exit`.
## The ladder goes up along this node's +Y; you stand on its +Z side.

@export var height := 6.0:
	set(v):
		height = maxf(v, 1.0)
		_build()
## Where you step off at the top, relative to the ladder's base.
@export var top_exit := Vector3(0, 0, -0.9):
	set(v):
		top_exit = v
		_build()
## If set, the height is measured from the ground here (relative to the base) instead.
@export var terrain: ZoneTerrain
@export var top_ground_point := Vector3.ZERO

var _visual: Node3D


func _ready() -> void:
	add_to_group(&"interactables")
	if terrain:
		_fit_to_terrain.call_deferred()
	else:
		_build()


func _fit_to_terrain() -> void:
	var p := global_transform * top_ground_point
	height = terrain.ground_y(p) - terrain.ground_y(global_position)
	top_exit = Vector3(top_ground_point.x, height, top_ground_point.z)


## Rungs are this far apart (m). The climbing pose steps hands and feet rung by rung.
const RUNG_GAP := 0.35
const RAIL_X := 0.3
## How far the rails reach below the foot (into the ground) and above the top (to hold on to).
const SINK := 0.15
const ABOVE := 1.0
## How far in front of the rungs (+Z) the climber's feet origin hangs.
const STAND_Z := 0.3


func _build() -> void:
	if not is_inside_tree():
		return
	if _visual:
		_visual.queue_free()
	_visual = Node3D.new()
	var wood := load("res://levels/common/materials/wood.tres") as Material
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.36, 0.28, 0.17)
	rope.roughness = 1.0
	var surface := maxf(top_exit.y, height)
	var rail_top := surface + ABOVE
	for side in [-RAIL_X, RAIL_X]:
		_box(Vector3(0.07, rail_top + SINK, 0.07), Vector3(side, (rail_top - SINK) * 0.5, 0), wood)
	# rungs every RUNG_GAP from the ground (rung k is at k * RUNG_GAP: the climbing pose relies on it)
	for k in range(1, int((height - 0.05) / RUNG_GAP) + 1):
		_box(Vector3(0.6, 0.05, 0.05), Vector3(0, k * RUNG_GAP, 0), wood)
	# Foot: a sill board lies on the ground across the rails, with a stake driven in at each side.
	_box(Vector3(0.84, 0.07, 0.2), Vector3(0, 0.0, 0.1), wood)
	for side in [-RAIL_X, RAIL_X]:
		_box(Vector3(0.06, 0.45, 0.06), Vector3(side, -0.1, 0.2), wood)
		_box(Vector3(0.1, 0.1, 0.1), Vector3(side, 0.08, 0.0), rope)
	# Head: two beams run from the rails over the landing (the side you step off to) and rest on
	# it, tied together by a cross board, and the rails are lashed to them. Nothing hangs in the air.
	var dir := -1.0 if top_exit.z == 0.0 else signf(top_exit.z)
	var reach := 0.7
	var by := surface - 0.09
	for side in [-RAIL_X, RAIL_X]:
		_box(Vector3(0.09, 0.2, reach + 0.1), Vector3(side, by, dir * reach * 0.5), wood)
		_box(Vector3(0.12, 0.16, 0.12), Vector3(side, surface + 0.02, 0.0), rope)
		_box(Vector3(0.12, 0.12, 0.12), Vector3(side, surface - 0.28, 0.0), rope)
	_box(Vector3(0.8, 0.07, 0.14), Vector3(0, by + 0.1, dir * reach), wood)
	add_child(_visual)


func _box(size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	mi.mesh = m
	mi.position = at
	_visual.add_child(mi)


## Where a climber's feet go at a given height (0..height).
func climb_point(h: float) -> Vector3:
	return global_transform * Vector3(0, h, STAND_Z)


## Highest point of the rails (ladder space).
func rail_top() -> float:
	return maxf(top_exit.y, height) + ABOVE


func top_exit_point() -> Vector3:
	return global_transform * top_exit


func facing() -> Vector3:
	return -global_transform.basis.z


func get_interact_text() -> String:
	return "Climb the ladder"


func interact(player: Node3D) -> void:
	player.call(&"start_climb", self)


## You can grab it at the bottom or at the top.
func interact_position(player: Node3D) -> Vector3:
	if player.global_position.y > global_position.y + height * 0.5:
		return top_exit_point()
	return climb_point(0.0)
