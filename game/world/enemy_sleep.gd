class_name EnemySleep
extends Node
## Lets far-off idle enemies sleep. An enemy standing idle with no player within
## sleep_range (height counted 1.5x) stops thinking and animating; it
## wakes the moment a player comes within range or anything changes its state
## (a hit, an ally's call, a raid). Saves several ms per frame with ~50 enemies
## in the zone. Enemies drawn beyond fade_range dither out (tiny and in the fog
## by then). Runs on the host / single player; friends' machines copy the host.

## No player within this (meters) and idle: the enemy sleeps. Longest sight range is 45 m.
## Height counts 1.5x (see vertical_weight), so stacked floors (Highcrown's keep, halls and
## depths) don't keep every floor awake; anything within 45 m in a straight line is still
## within 1.5 x 45 = 67.5 < 70 and stays awake.
@export var sleep_range := 70.0
## How much a height difference counts toward sleep_range.
@export var vertical_weight := 1.5
## Enemy models fade out beyond this distance from the camera.
@export var fade_range := 130.0
## How often enemies are checked (seconds).
@export var interval := 0.25

var _timer := 0.0
var _culled: Array[Enemy] = []
const VISUAL_RANGE := 20.0

## Extra places that keep enemies awake, as if a player stood there: the intro cinematic's camera
## (game/cinematic/intro_cinematic.gd) flies far from every player, and the enemies it shows must
## move and animate. Empty in normal play.
static var wake_points: Array[Vector3] = []


func _process(delta: float) -> void:
	# Recheck hidden poses every frame so a camera turn or combat interrupts
	# the visual optimisation immediately, independent of the AI sleep timer.
	var camera := get_viewport().get_camera_3d() if wake_points.is_empty() and DisplayServer.get_name() != "headless" else null
	for i in range(_culled.size() - 1, -1, -1):
		var enemy := _culled[i]
		if not is_instance_valid(enemy):
			_culled.remove_at(i)
		elif not _hidden_idle(enemy, camera):
			enemy.model.set_idle_culled(false)
			_culled.remove_at(i)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval
	var players: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group(&"player"):
		players.append((n as Node3D).global_position)
	players.append_array(wake_points)
	var host := not multiplayer.has_multiplayer_peer() or multiplayer.is_server()
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null:
			continue
		if not e.has_meta(&"sleep_fade"):
			_set_fade(e)
		var asleep: bool = e.get_meta(&"asleep", false)
		# Raiders walk to the camp while "idle", whoever is watching: never put them to sleep.
		var want := host and e.state == Enemy.State.IDLE and not players.is_empty() and not e.is_in_group(&"raiders")
		if want:
			var ep := e.global_position
			for p in players:
				var d := p - ep
				d.y *= vertical_weight
				if d.length_squared() < sleep_range * sleep_range:
					want = false
					break
		if want and not asleep:
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.set_meta(&"asleep", true)
		elif not want and asleep:
			e.process_mode = Node.PROCESS_MODE_INHERIT
			e.set_meta(&"asleep", false)
		if not want and _hidden_idle(e, camera) and not _culled.has(e):
			e.model.set_idle_culled(true)
			_culled.append(e)


func _hidden_idle(e: Enemy, camera: Camera3D) -> bool:
	if not camera or not e.is_inside_tree() or e.state != Enemy.State.IDLE or not e.can_process():
		return false
	if e.data.boss or e.rival or e.is_in_group(&"raiders") or not e.model.can_cull_idle():
		return false
	var chest := e.global_position + Vector3.UP
	# Project a little farther down the view to leave room for the whole
	# body and its shadow at the edges of the screen.
	return chest.distance_squared_to(camera.global_position) > VISUAL_RANGE * VISUAL_RANGE \
		and not camera.is_position_in_frustum(chest - camera.global_basis.z * 6.0)


func _exit_tree() -> void:
	for enemy in _culled:
		if is_instance_valid(enemy) and is_instance_valid(enemy.model):
			enemy.model.set_idle_culled(false)
	_culled.clear()


## Every mesh of the enemy fades out beyond fade_range (set once per enemy).
func _set_fade(e: Node) -> void:
	e.set_meta(&"sleep_fade", true)
	for g in e.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visibility_range_end <= 0.0:
			gi.visibility_range_end = fade_range
			gi.visibility_range_end_margin = 10.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
