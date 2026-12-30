extends Node
## Films the real player running and sprinting, for before / after videos. Not a pass/fail check.
## Always the same path, cameras and timing, so two recordings can be put side by side:
##   Godot_console.exe --path . --resolution 1280x720 --write-movie F:/x/before.avi --fixed-fps 60 --script res://tests/run.gd -- visual_gait [old]
## "old" films the library's jog and sprint (PlayerTuning.real_gait off).
## gear=item_a,item_b wears other things (a sword if left out); slender = the other body.
## Name shots after it (run_side sprint_front ...) to film only those.
## Shots of SHOT seconds each: run from the side, run from behind, sprint from the side, sprint
## from the front quarter, run past a camera that stands still (shows sliding feet).

const SHOT := 4.0
const START := Vector3(60, 0.05, 70)

var player: Player
var cam: Camera3D
var _offset := Vector3.ZERO
var _look := Vector3.UP
var _still := false


func _ready() -> void:
	process_priority = 1000  # after the player has moved
	_run.call_deferred()


func _run() -> void:
	Net.character = {"class": "class_headsman", "body": 1 if OS.get_cmdline_user_args().has("slender") else 0}
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	# a line across the ground every metre
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.62, 0.60, 0.55)
	for i in 100:
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(3.0, 0.004, 0.10 if i % 5 == 0 else 0.03)
		line.mesh = box
		line.material_override = paint
		scene.add_child(line)
		line.position = Vector3(START.x, 0.002, START.z - i)
	player = get_tree().get_first_node_in_group(&"player") as Player
	if OS.get_cmdline_user_args().has("old") and &"real_gait" in player.tuning:
		player.tuning.set(&"real_gait", false)
		player.model.set(&"real_gait", false)
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 34.0
	add_child(cam)
	cam.make_current()
	var lamp := DirectionalLight3D.new()  # fills the shadow side, so the legs read
	lamp.light_energy = 1.3
	cam.add_child(lamp)
	await get_tree().physics_frame
	# a sword in one hand, so the arms are free to swing
	player.inventory.load_dict({})
	var gear := PackedStringArray(["item_rusty_sword"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gear="):
			gear = a.trim_prefix("gear=").split(",")
	for id in gear:
		var it := ItemInstance.make(ItemDB.get_item(StringName(id)), 1, ItemInstance.Rarity.COMMON)
		player.inventory.backpack.add(it)
		player.inventory.equip(it.uid)
	player._refresh_gear()
	player._apply_look()
	await get_tree().physics_frame
	var shots := {
		"run_side": [false, Vector3(5.2, 0.25, 0), Vector3(0, 0.95, 0), false],
		"run_behind": [false, Vector3(0.5, 0.9, 5.2), Vector3(0, 1.0, 0), false],
		"sprint_side": [true, Vector3(5.2, 0.25, 0), Vector3(0, 0.95, 0), false],
		"sprint_front": [true, Vector3(3.2, 0.5, -4.4), Vector3(0, 0.95, 0), false],
		"run_past": [false, Vector3(4.2, -0.35, -12.5), Vector3(0, 0.6, 0), true],
	}
	var wanted := Array(OS.get_cmdline_user_args().slice(1)).filter(func(n: String) -> bool: return n in shots)
	for title: String in (wanted if not wanted.is_empty() else shots.keys()):
		var s: Array = shots[title]
		await _shot(title, s[0], s[1], s[2], s[3])
	get_tree().quit()


## Runs up to speed off camera first (a black-free cut: the shot starts at speed).
func _shot(title: String, sprint: bool, offset: Vector3, look: Vector3, still := false) -> void:
	player.global_position = START
	player.velocity = Vector3.ZERO
	player.model.face_instantly(Vector3.FORWARD)
	player.reset_physics_interpolation()
	player.camera_rig.set(&"yaw", 0.0)
	player.stamina = player.tuning.max_stamina
	_offset = offset
	_look = look
	_still = still
	if still:
		cam.global_position = START + Vector3(0, 0.95, 0) + offset
		cam.look_at(START + Vector3(0, 0.35, offset.z))
	Input.action_press("move_forward")
	if sprint:
		Input.action_press("dodge_sprint")
	print("SHOT %s from frame %d" % [title, Engine.get_process_frames()])
	await get_tree().create_timer(SHOT).timeout
	print("  %s: %.2f m/s, clip %s x%.2f" % [title, Vector2(player.velocity.x, player.velocity.z).length(), player.model.current_anim(), player.model.get_speed()])
	Input.action_release("dodge_sprint")
	Input.action_release("move_forward")


func _process(_delta: float) -> void:
	if player == null or cam == null or _still or _offset == Vector3.ZERO:
		return
	var at := player.get_global_transform_interpolated().origin
	cam.global_position = at + _look + _offset
	cam.look_at(at + _look)
