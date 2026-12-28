extends SubViewport
## Takes the small portraits on the character creation screen: one model on a dark backdrop, re-dressed for every
## picture. Pictures are taken one at a time, a few frames apart, so the screen stays smooth, and kept until the game closes.

signal taken(key: String)

const MANNEQUIN := preload("res://assets/characters/mannequin/UAL1_Standard.glb")
const Outcast := preload("res://assets/equipment/eq_outcast.gd")
const SIDE := 288

static var _pictures := {}

var _queue: Array = []
var _model: CharacterModel
var _cam: Camera3D
var _busy := false


func _ready() -> void:
	size = Vector2i(SIDE, SIDE)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.060, 0.050, 0.042)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.40, 0.42)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for l: Array in [[Color(1.0, 0.84, 0.66), 1.7, Vector3(-32, 38, 0)], [Color(0.50, 0.60, 0.85), 0.9, Vector3(-18, 205, 0)]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = l[0]
		sun.light_energy = l[1]
		sun.rotation_degrees = l[2]
		add_child(sun)
	_cam = Camera3D.new()
	add_child(_cam)


static func key_of(class_id: StringName, body: int, face: String, style: String, bust: bool) -> String:
	return "%s/%d/%s/%s/%s" % [Outcast.look_for(class_id), body, face, style, bust]


static func picture(key: String) -> Texture2D:
	return _pictures.get(key)


## Ask for a portrait. bust = down to the belt, else the face. `taken` tells when it is there.
func want(class_id: StringName, body: int, face: String, style: String, bust: bool) -> void:
	var key := key_of(class_id, body, face, style, bust)
	if _pictures.has(key) or _queue.any(func(q: Array) -> bool: return q[0] == key):
		return
	_queue.append([key, class_id, body, face, style, bust])


## Forget what is waiting (another class was picked).
func clear() -> void:
	_queue.clear()


func _process(_delta: float) -> void:
	if not _busy and not _queue.is_empty():
		_take(_queue.pop_front())


func _take(q: Array) -> void:
	_busy = true
	if _model == null:
		_model = CharacterModel.new()
		_model.idle_anim = &"Idle"
		var body := MANNEQUIN.instantiate()
		body.name = "Model"
		_model.add_child(body)
		add_child(_model)
	_model.set_face(q[3])
	_model.set_body(q[2] == 1)
	_model.set_style(q[4])
	_model.set_outfit(true, q[2] == 1, Outcast.look_for(q[1]))
	_model.set_tint(Classes.body_color(0, q[3]))
	_model.play(&"Idle", 0.0)
	var at := Vector3(0.0, 1.40, 0.0) if q[5] else Vector3(0.0, 1.675, 0.02)
	_cam.fov = 27.0 if q[5] else 19.0
	_cam.look_at_from_position(at + Vector3(0.52, 0.06, 2.1 if q[5] else 1.35), at)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var img := get_texture().get_image()
	if img:   # none without a screen (the checks)
		img.generate_mipmaps()
		_pictures[q[0]] = ImageTexture.create_from_image(img)
		taken.emit(q[0])
	_busy = false
