extends Node3D
## Walk-around test of the witch-hunter terrain: your character, the HUD and nothing else.
## Open witch_hunter_walk.tscn in Godot and press F6.
## Page Up / Page Down jump between the twelve landmarks. M opens the map: the whole
## zone, no fog, with the landmarks numbered as on the planning map. F8 rain on/off,
## F10 night / dusk / day.
##
## Nothing is saved: saving is switched off while this scene runs, so your real
## character and world are left alone. This is not a playable zone yet (it is not
## in Net.ZONES, so the game never travels here).

const TERRAIN_SCENE := preload("res://levels/witch_hunter/witch_hunter.tscn")
const HUD_SCENE := preload("res://game/ui/hud.tscn")
const ZONE_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
const WEATHER_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_weather.gd")
const SPAWN := Vector3(0, 11.4, 168)  # just inside the south gate
const EDGE := 178.0

var _marks: Array[Marker3D] = []
var _mark := -1
var _players: Node3D
var _was_saving := true
var _was_scene := ""
var _was_character := {}
var _camera_given := false
var _map_revealed := false
var _map: MapPanel


func _enter_tree() -> void:
	_was_saving = Net.save_settings_enabled
	_was_scene = Net.world_scene
	_was_character = Net.character
	# Borrow the look of your saved character (read only), then stop all saving.
	var saved := SaveSystem.load_character(Net.player_name)
	var choice := Net.character.duplicate()
	for key in ["class", "body", "color", "face", "style"]:
		if saved.has(key):
			choice[key] = StringName(saved[key]) if key == "class" else (str(saved[key]) if key in ["face", "style"] else int(saved[key]))
	Net.character = choice
	Net.save_settings_enabled = false
	Net.world_scene = scene_file_path


func _exit_tree() -> void:
	# Children have already left (and tried to save) by now.
	Net.save_settings_enabled = _was_saving
	Net.world_scene = _was_scene
	Net.character = _was_character


func _ready() -> void:
	var land: Node3D = TERRAIN_SCENE.instantiate()
	add_child(land)
	for child in land.get_children():
		if child is Marker3D:
			_marks.append(child)
	_add_edges()
	var weather := Node3D.new()
	weather.set_script(WEATHER_SCRIPT)
	weather.name = "Weather"
	add_child(weather)
	var zone: Node3D = ZONE_SCRIPT.new()
	zone.name = "Zone"
	add_child(zone)
	_add_grass(zone)

	_players = Node3D.new()
	_players.name = "Players"
	add_child(_players)
	_add_zone_nodes(zone)
	var points := Node3D.new()
	points.name = "SpawnPoints"
	add_child(points)
	var spawn := Marker3D.new()
	spawn.position = _spawn_at()
	points.add_child(spawn)
	var session := GameSession.new()
	session.name = "GameSession"
	session.spawn_points = points
	session.players_root = _players
	add_child(session)
	var hud := HUD_SCENE.instantiate()
	hud.name = "Hud"
	add_child(hud)
	# Landmark numbers and names, drawn on top of the game's own map.
	_map = hud.get("_map_panel")
	(_map.get("_drawing") as Control).draw.connect(_draw_landmarks)


## Where a fresh start puts you (the real zone uses its west way-in).
func _spawn_at() -> Vector3:
	return SPAWN


## The real zone (vale.gd) adds its spawners, arrivals, exits and shrines here,
## before the GameSession starts. The test walk has none.
func _add_zone_nodes(_zone: ZoneTerrain) -> void:
	pass


## True for this test walk (nothing saved, whole map shown, Page Up/Down landmark jumps).
func _is_test() -> bool:
	return true


## The game's own grass, in moonlit colours.
func _add_grass(zone: ZoneTerrain) -> void:
	var material: ShaderMaterial = load("res://levels/common/materials/grass.tres").duplicate()
	material.set_shader_parameter("base_color", Color(0.055, 0.09, 0.09))
	material.set_shader_parameter("mid_color", Color(0.12, 0.20, 0.21))
	material.set_shader_parameter("tip_color", Color(0.30, 0.40, 0.42))
	material.set_shader_parameter("dry_color", Color(0.24, 0.20, 0.30))
	var grass := GrassField.new()
	grass.name = "Grass"
	grass.terrain = zone
	grass.material = material
	grass.tufts_per_chunk = 200
	grass.view_chunks = 3
	grass.patchiness = 0.6
	add_child(grass)


func _draw_landmarks() -> void:
	if _map.view != "witch_hunter":
		return
	var canvas: Control = _map.get("_drawing")
	var font := ThemeDB.fallback_font
	for i in _marks.size():
		var at: Vector2 = _map.call("_to_map", _marks[i].global_position)
		canvas.draw_circle(at, 9.0, Color(0, 0, 0, 0.85))
		canvas.draw_string(font, at + Vector2(-9, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 18, 11, Color(1.0, 0.82, 0.35))
		var title := String(_marks[i].name).capitalize()
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var text_at := at + Vector2(clampf(-width / 2.0, 4.0 - at.x, 596.0 - at.x - width), -14 if at.y > 570.0 else 22)
		canvas.draw_string_outline(font, text_at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		canvas.draw_string(font, text_at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.96, 0.9, 0.74))


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and not _camera_given:
		get_node("WitchHunter/Terrain").set_camera(camera)
		_camera_given = true
	var player := _player()
	if player and not _map_revealed and _is_test():
		# A test walk: show the whole map straight away (nothing is saved).
		(player as Player).exploration.reveal((player as Player).world_key(), Vector3.ZERO, 600.0, 360.0)
		_map_revealed = true
	if player and player.global_position.y < -20.0:
		_put(player, _spawn_at())


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo or _marks.is_empty() or not _is_test():
		return
	var step := 1 if key.keycode == KEY_PAGEUP else (-1 if key.keycode == KEY_PAGEDOWN else 0)
	var player := _player()
	if step == 0 or not player:
		return
	_mark = posmod(_mark + step, _marks.size())
	_put(player, _marks[_mark].global_position + Vector3.UP * 0.3)
	Net.system_message(String(_marks[_mark].name).capitalize())


func _player() -> CharacterBody3D:
	return get_tree().get_first_node_in_group(&"local_player") as CharacterBody3D


func _put(player: CharacterBody3D, at: Vector3) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = at


func _add_edges() -> void:
	for side in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]:
		var wall := StaticBody3D.new()
		wall.position = side * EDGE + Vector3.UP * 30.0
		wall.add_to_group(&"see_through")
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(360, 80, 1) if side.z != 0.0 else Vector3(1, 80, 360)
		shape.shape = box
		wall.add_child(shape)
		add_child(wall)
