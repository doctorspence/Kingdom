extends Node
## Lists gaps a sprinting jump crosses only since it hangs longer at the top (PlayerTuning.hang_gravity): wider than the
## old longest jump, not wider than the new one, and deep enough to matter. A list to look at, not a pass/fail check.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- gap_scan <level.tscn> [step in metres]

const OLD := 5.05     # longest level sprint jump before (m), edge to edge
const NEW := 5.8
const DEEP := 3.0     # a shallower dip can be walked through

var _space: PhysicsDirectSpaceState3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var level: Node = load(args[1]).instantiate()
	var step := float(args[2]) if args.size() > 2 else 1.5
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	for i in 30:
		await get_tree().physics_frame
	_space = (level as Node3D).get_world_3d().direct_space_state
	var box := AABB()
	var first := true
	for n in level.find_children("*", "CollisionShape3D", true, false):
		var at := (n as Node3D).global_position
		if absf(at.x) > 3000.0 or absf(at.z) > 3000.0:
			continue
		box = AABB(at, Vector3.ZERO) if first else box.expand(at)
		first = false
	print("SCAN %s: %s" % [args[1], box])
	var began := Time.get_ticks_msec()
	var found: Array = []
	var floors := 0
	var edges := 0
	var x := box.position.x - 4.0
	while x < box.end.x + 4.0:
		var z := box.position.z - 4.0
		while z < box.end.z + 4.0:
			var top := box.end.y + 30.0
			for layer in 3:  # roofs, then what is under them
				var hit := _ray(Vector3(x, top, z), Vector3(x, box.position.y - 20.0, z))
				if hit.is_empty():
					break
				top = hit.position.y - 2.2
				if hit.normal.y < 0.75:
					continue
				floors += 1
				for d in 16:
					var way := Vector3.FORWARD.rotated(Vector3.UP, d * TAU / 16.0)
					var gap := _gap(hit.position, way)
					if gap.x > 0.0:
						edges += 1
						if not found.any(func(f: Array) -> bool: return (f[0] as Vector3).distance_to(hit.position) < 5.0):
							found.append([hit.position, way, gap])
			z += step
		x += step
		if Time.get_ticks_msec() - began > 85000:
			print("STOPPED at x %.0f of %.0f" % [x, box.end.x])
			break
	print("%d floors looked at, %d jumps, %d places (%.0f s)" % [floors, edges, found.size(), (Time.get_ticks_msec() - began) / 1000.0])
	for f: Array in found:
		print("GAP %s toward %s: %.1f m wide, %.1f m deep, lands %.1f m higher" % [(f[0] as Vector3).snappedf(0.1), (f[1] as Vector3).snappedf(0.1), f[2].x, f[2].y, f[2].z])
	get_tree().quit()


## [width edge to edge, depth, height of the far side] of a gap that only the new jump crosses; zero width: none.
func _gap(from: Vector3, way: Vector3) -> Vector3:
	# the edge has to be right here
	if _floor(from, way, 1.0) > -DEEP:
		return Vector3.ZERO
	var edge := 0.1
	while _floor(from, way, edge) > -0.5:
		edge += 0.1
	var deep := 0.0
	var d := edge + 0.3
	while d < edge + OLD:
		var y := _floor(from, way, d)
		if y > -DEEP:
			return Vector3.ZERO  # the old jump got there, or it is no deep gap
		deep = minf(deep, y)
		d += 0.3
	while _floor(from, way, d) < -1.0:
		d += 0.1
		if d > edge + NEW:
			return Vector3.ZERO
	var far := _floor(from, way, d + 0.3)
	if d < edge + OLD or far < -1.0 or far > 0.9:
		return Vector3.ZERO
	# and nothing in the way
	for h in [0.6, 1.5, 2.6]:
		if not _ray(from + Vector3.UP * h, from + Vector3.UP * h + way * (d + 0.5)).is_empty():
			return Vector3.ZERO
	return Vector3(d - edge, -deep, far)


func _floor(from: Vector3, way: Vector3, d: float) -> float:
	var hit := _ray(from + way * d + Vector3.UP * 1.2, from + way * d + Vector3.DOWN * 12.0)
	return hit.position.y - from.y if not hit.is_empty() else -12.0


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
