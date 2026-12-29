extends "res://tests/fort_play.gd"
## Walk from the track, rescue the cutter and return to the same track.
## Disable the guards to isolate path geometry and quest state.
var failures := 0
var quest: Node3D

func run_test() -> void:
	quest = fort.get_node("Rescue")
	fort.get_node("Coven").queue_free()
	var route := OS.get_cmdline_user_args()
	quest.points["rescued"].interact(player)
	quest.points["north"].interact(player)
	if quest.done("rescued") or quest.done("north"):
		failures+=1
	await follow([[0,91],[0,39],[0,32],[0,0],"heard"])
	if route.has("east"):
		await follow([[35,0],[35,-36],"cord",[35,0],[71,0],[71,-4],"pry",[71,0],[71,15],[36,15],[36,0],[11,0],"east"])
	elif route.has("west"):
		await follow([[-35,0],[-35,-36],[-71,-36],[-71,0],[-64,6],"cache",[-62,0],"west"])
	else:
		await follow([[1.65,-26],[1.65,-30],[0,-32],[0,-40],[0,-49],[0,-70.5],[12,-70.5],[12,-51],[0,-51],[0,-43],[-8,-43],"key",[0,-43],[0,-19],"north"])
	await follow([[0,0],"freed",[0,16.7],"south",[0,32]])
	await get_tree().create_timer(6).timeout
	await follow(["hoisted",[15,32],[15,55],[23.5,55],[23.5,32],[-3,32],"escort",[0,39],[0,96]])
	await get_tree().create_timer(12).timeout
	await follow(["rescued",[0,100]])
	if not quest.done("rescued") or absf(fort.to_local(player.global_position).y-27.7)>1.0:
		failures+=1
	if quest.done("alarm") == route.has("east"):
		failures+=1
	print("FORT CHECK problems=",failures)
	get_tree().quit(int(failures>0))

func follow(path:Array) -> void:
	for v in path:
		if failures: return
		if v is String:
			var point:Node3D = quest.points[v]
			point.interact(player)
			await get_tree().physics_frame
			if not quest.done(v):
				print("FAILED ",v," ",quest.hint(v))
				failures+=1
		else:
			await walk(Vector2(v[0],v[1]))

func walk(goal:Vector2) -> void:
	var prev := player.global_position
	Input.action_press("move_forward")
	for i in 1300:
		var p := fort.to_local(player.global_position)
		var d := goal-Vector2(p.x,p.z)
		if d.length()<.25: break
		(player.camera_rig as PlayerCamera).yaw = atan2(-d.x,-d.y)
		await get_tree().physics_frame
		if player.global_position.distance_to(prev)>.45:
			failures+=1
		prev=player.global_position
	Input.action_release("move_forward")
	await get_tree().create_timer(.13).timeout
	var at := fort.to_local(player.global_position)
	print("goal ",goal," reached ",at)
	if goal.distance_to(Vector2(at.x,at.z))>.8:
		failures+=1
