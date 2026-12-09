extends Node
## Pictures of the ladder climb: getting on at the bottom, climbing up, pulling up over the
## top and stepping off, and going back down from the top. Not a pass/fail check, except that
## it reports whether each stage was reached. Run WITHOUT --headless:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_ladder [tag]
## Pictures go to user://shots/ladder_<tag>.png: one row per case, one column per moment (side view).

const CELL := Vector2i(260, 340)
const COLS := 7

var player: Player
var cam: Camera3D
var ladder: Ladder
var sheet: Image
var tag := "now"
var _row := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		tag = args[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	for n in get_tree().root.find_children("*", "Hud", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	scene.add_child(cam)
	cam.fov = 40.0
	var lamp := DirectionalLight3D.new()
	cam.add_child(lamp)
	lamp.light_energy = 1.1

	# a 4 m deck with the ladder up to it
	var deck := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 0.4, 4)
	shape.shape = box
	deck.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	deck.add_child(mesh)
	deck.position = Vector3(0, 3.8, 10.4)
	scene.add_child(deck)
	ladder = Ladder.new()
	ladder.height = 4.0
	ladder.top_exit = Vector3(0, 4.0, -0.9)
	ladder.position = Vector3(0, 0, 12)
	scene.add_child(ladder)
	await _physics(10)

	_begin(4)
	# 1. on at the bottom and up
	player.global_position = ladder.climb_point(0.0) + Vector3(0, 0.05, 0.5)
	player.velocity = Vector3.ZERO
	await _physics(20)
	player.start_climb(ladder)
	Input.action_press("move_forward")
	await _moments([0.1, 0.3, 0.6, 1.0, 1.4, 1.8, 2.2], Vector3(3.0, 1.2, 0.0), Vector3(0, 1.1, 0))
	# 2. the top: wait until the pull-up begins, then pictures every 0.2 s
	while player.state == Player.State.CLIMB and player._climb_stage != Player.ClimbStage.EXIT:
		await get_tree().physics_frame
	print("reached the top, stage EXIT: ", player._climb_stage == Player.ClimbStage.EXIT)
	_row += 1
	await _moments([0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.3], Vector3(3.0, 1.2, 0.0), Vector3(0, 1.1, 0))
	Input.action_release("move_forward")
	await _physics(30)
	print("stepped off onto the deck: state=%d y=%.2f z=%.2f" % [player.state, player.global_position.y, player.global_position.z])
	# 3. back down from the top
	_row += 1
	player.global_position = ladder.top_exit_point() + Vector3(0, 0.05, 0)
	await _physics(10)
	player.start_climb(ladder)
	Input.action_press("move_back")
	await _moments([0.2, 0.7, 1.1, 1.5, 2.0, 2.5, 3.0], Vector3(3.0, 1.2, 0.0), Vector3(0, 1.1, 0))
	Input.action_release("move_back")
	# 4. the ladder itself: foot and head, from the side and the climber's side
	_row += 1
	player.global_position = Vector3(30, 0, 30)
	await _physics(5)
	var views := [[Vector3(0, 0.6, 12), Vector3(1.8, 1.2, 1.4)], [Vector3(0, 0.6, 12), Vector3(-1.8, 1.2, 1.4)],
			[Vector3(0, 3.8, 11.6), Vector3(1.8, 1.4, 1.6)], [Vector3(0, 3.8, 11.6), Vector3(0.0, 1.8, 2.0)],
			[Vector3(0, 3.8, 11.6), Vector3(-1.6, 1.2, -2.2)]]
	for c in views.size():
		cam.global_position = views[c][0] + views[c][1]
		cam.look_at(views[c][0] + Vector3(0, 0.3, -0.3))
		cam.make_current()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var cw := img.get_height() * CELL.x / CELL.y
		var crop := img.get_region(Rect2i((img.get_width() - cw) / 2, 0, cw, img.get_height()))
		crop.resize(CELL.x, CELL.y)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, _row * CELL.y))
	sheet.save_png("user://shots/ladder_%s.png" % tag)
	print("saved ", ProjectSettings.globalize_path("user://shots/ladder_%s.png" % tag))
	get_tree().quit()


func _begin(rows: int) -> void:
	sheet = Image.create(CELL.x * COLS, CELL.y * rows, false, Image.FORMAT_RGB8)


## One picture at each of `times` (seconds from now).
func _moments(times: Array, view: Vector3, look: Vector3) -> void:
	var waited := 0.0
	for c in times.size():
		while waited < float(times[c]) - 0.001:
			await get_tree().physics_frame
			waited += 1.0 / Engine.physics_ticks_per_second
		var at := player.global_position
		cam.global_position = Vector3(ladder.global_position.x, at.y, at.z) + view
		cam.look_at(Vector3(ladder.global_position.x, at.y, at.z) + look)
		cam.make_current()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var cw := img.get_height() * CELL.x / CELL.y
		var crop := img.get_region(Rect2i((img.get_width() - cw) / 2, 0, cw, img.get_height()))
		crop.resize(CELL.x, CELL.y)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, _row * CELL.y))


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
