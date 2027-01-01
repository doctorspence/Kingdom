extends Node
## Films the real player's feet for before / after videos (FootLock). Not a pass/fail check. The same
## path, cameras and timing every time:
##   Godot_console.exe --path . --resolution 1280x720 --write-movie F:/x/after.avi --fixed-fps 60 --script res://tests/run.gd -- visual_foot_lock [old] [shot ...]
## "old" = without it; "stiff" = without CounterTwist (the hips turning against the shoulders).

## name: [start, way, pace, seconds before the shot, seconds of it, camera beside him, look height, camera stands still at]
const SHOTS := {
	"walk": [Vector3(60, 0.05, 70), Vector3.FORWARD, "walk", 1.0, 2.6, Vector3(3.0, -0.05, 0), 0.4, null],
	"run": [Vector3(60, 0.05, 70), Vector3.FORWARD, "run", 1.0, 2.4, Vector3(5.2, 0.25, 0), 0.95, null],
	"run_feet": [Vector3(60, 0.05, 70), Vector3.FORWARD, "run", 1.0, 1.4, Vector3(3.6, 0.2, 0), 0.3, Vector3(0, 0, -10.4)],
	"sprint_feet": [Vector3(60, 0.05, 70), Vector3.FORWARD, "sprint", 1.2, 1.1, Vector3(3.6, 0.2, 0), 0.3, Vector3(0, 0, -13.5)],
	"slope_up": [Vector3(8, 0.05, 4), Vector3.RIGHT, "walk", 1.2, 2.6, Vector3(0, 0.1, 3.6), 0.6, null],
	"slope_down": [Vector3(19.0, 3.05, 4), Vector3.LEFT, "walk", 1.0, 2.6, Vector3(0, 0.1, 3.6), 0.6, null],
	"slope_run": [Vector3(5, 0.05, 4), Vector3.RIGHT, "run", 0.9, 1.3, Vector3(0, 0.1, 4.6), 0.8, null],
	"stairs_up": [Vector3(-7.5, 0.05, 16), Vector3.RIGHT, "walk", 0.9, 2.3, Vector3(0, 0.3, 4.0), 0.6, null],
	"stairs_down": [Vector3(0, 3.05, 16), Vector3.LEFT, "walk", 0.8, 2.3, Vector3(0, 0.3, 4.0), 0.6, null],
	"above_run": [Vector3(60, 0.05, 70), Vector3.FORWARD, "run", 1.0, 2.4, Vector3(0, 6.6, 0.6), 0.9, null],
	"above_sprint": [Vector3(60, 0.05, 70), Vector3.FORWARD, "sprint", 1.2, 2.0, Vector3(0, 6.6, 0.6), 0.9, null],
	"above_walk": [Vector3(60, 0.05, 70), Vector3.FORWARD, "walk", 1.0, 2.6, Vector3(0, 5.6, 0.6), 0.9, null],
	"front_run": [Vector3(60, 0.05, 70), Vector3.FORWARD, "run", 1.0, 2.4, Vector3(0.6, 0.15, -4.6), 0.95, null],
	"back_run": [Vector3(60, 0.05, 70), Vector3.FORWARD, "run", 1.0, 2.4, Vector3(-0.8, 0.5, 4.6), 0.95, null],
	"back_walk": [Vector3(60, 0.05, 70), Vector3.FORWARD, "walk", 1.0, 2.6, Vector3(-0.8, 0.4, 4.2), 0.95, null],
	"side_run": [Vector3(60, 0.05, 70), Vector3.FORWARD, "run", 1.0, 2.4, Vector3(4.6, 0.25, 0), 0.95, null],
	"side_sprint": [Vector3(60, 0.05, 70), Vector3.FORWARD, "sprint", 1.2, 2.0, Vector3(4.8, 0.25, 0), 0.95, null],
	"slope_stand": [Vector3(14, 1.6, 4), Vector3.BACK, "", 0.8, 1.6, Vector3(0.6, 0.0, 3.4), 0.6, null],
}

var player: Player
var cam: Camera3D
var _shot: Array = []
var _bars: Array[MeshInstance3D] = []
var _above := false


func _ready() -> void:
	process_priority = 1000
	_run.call_deferred()


func _run() -> void:
	Net.character = {"class": "class_headsman", "body": 0}
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.62, 0.60, 0.55)
	for i in 140:  # a line every half metre
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(3.0, 0.004, 0.06 if i % 2 == 0 else 0.02)
		line.mesh = box
		line.material_override = paint
		scene.add_child(line)
		line.position = Vector3(60, 0.002, 70 - i * 0.5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	player.model.foot_lock = not OS.get_cmdline_user_args().has("old")
	player.model.counter_twist = not OS.get_cmdline_user_args().has("stiff")
	for color: Color in [Color(1.0, 0.45, 0.1), Color(0.2, 0.6, 1.0)]:  # hips and shoulders, for the shots from above
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		(bar.mesh as BoxMesh).size = Vector3(0.9, 0.02, 0.035)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = color
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.no_depth_test = true
		bar.material_override = glow
		bar.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(bar)
		_bars.append(bar)
	player.model._skeleton.skeleton_updated.connect(_show_bars)
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	for n in scene.find_children("*", "Label3D", true, false):
		(n as Node3D).visible = false
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 34.0
	add_child(cam)
	cam.make_current()
	var lamp := DirectionalLight3D.new()
	lamp.light_energy = 1.3
	cam.add_child(lamp)
	await get_tree().physics_frame
	player.inventory.load_dict({})
	var it := ItemInstance.make(ItemDB.get_item(&"item_rusty_sword"), 1, ItemInstance.Rarity.COMMON)
	player.inventory.backpack.add(it)
	player.inventory.equip(it.uid)
	player._refresh_gear()
	player._apply_look()
	await get_tree().physics_frame
	var wanted := Array(OS.get_cmdline_user_args().slice(1)).filter(func(n: String) -> bool: return SHOTS.has(n))
	for title: String in (wanted if not wanted.is_empty() else SHOTS.keys()):
		_shot = SHOTS[title]
		_above = title.begins_with("above")
		player.global_position = _shot[0]
		player.velocity = Vector3.ZERO
		player.model.face_instantly(_shot[1])
		player.reset_physics_interpolation()
		player.camera_rig.set(&"yaw", atan2(-_shot[1].x, -_shot[1].z))
		player.stamina = player.tuning.max_stamina
		player.weapons_out = _shot[2] in ["walk", "armed", ""]
		if _shot[2] != "":
			Input.action_press("move_forward")
		if _shot[2] == "walk":
			Input.action_press("walk")
		elif _shot[2] == "sprint":
			Input.action_press("dodge_sprint")
		await get_tree().create_timer(_shot[3]).timeout
		print("SHOT %s frame %d for %d" % [title, Engine.get_process_frames(), int(_shot[4] * 60)])
		await get_tree().create_timer(_shot[4]).timeout
		for a in ["move_forward", "walk", "dodge_sprint"]:
			Input.action_release(a)
		await get_tree().create_timer(0.1).timeout
	get_tree().quit()


func _show_bars() -> void:
	var skel := player.model._skeleton
	var x := skel.get_global_transform_interpolated()
	for i in 2:
		var ends: Array = [["thigh_l", "thigh_r"], ["upperarm_l", "upperarm_r"]][i]
		var a := x * skel.get_bone_global_pose(skel.find_bone(ends[0])).origin
		var b := x * skel.get_bone_global_pose(skel.find_bone(ends[1])).origin
		_bars[i].visible = _above
		_bars[i].global_position = Vector3((a.x + b.x) * 0.5, 1.9, (a.z + b.z) * 0.5)
		_bars[i].rotation.y = atan2(-(b.z - a.z), b.x - a.x)


func _process(_delta: float) -> void:
	if _shot.is_empty():
		return
	var at: Vector3 = player.get_global_transform_interpolated().origin if _shot[7] == null else _shot[0] + _shot[7]
	cam.global_position = at + Vector3.UP * _shot[6] + _shot[5]
	cam.look_at(at + Vector3.UP * _shot[6], Vector3.FORWARD if _above else Vector3.UP)
