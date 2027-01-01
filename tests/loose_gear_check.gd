extends Node
## Checks what hangs loose (LooseGear) and the cloak's streaming: they trail in a run, swing on after a stop, come
## to rest, never do the same twice, take no harm from a teleport and stay out of the legs.
##   Godot_console.exe --headless --fixed-fps 120 --path . --script res://tests/run.gd -- loose_gear_check

const CAPE := preload("res://game/characters/cape_sim.gd")

var model: CharacterModel
var gear: LooseGear
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for look: String in ["martial", "vanguard", "mystic"]:
		await _look(look)
	print("%s (%d failed)" % ["ALL LOOSE GEAR CHECKS PASSED" if failures == 0 else "LOOSE GEAR CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _look(look: String) -> void:
	model = CharacterModel.new()
	model.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(model)
	model.loose_gear = true
	model.set_body(false)
	model.set_outfit(true, false, look)
	gear = model._loose
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if look == "martial":
		var sword := Node3D.new()
		var blade := MeshInstance3D.new()
		blade.mesh = BoxMesh.new()
		(blade.mesh as BoxMesh).size = Vector3(0.05, 1.0, 0.02)
		sword.add_child(blade)
		model.attach_to_hand(sword, "r")
		model.sheathe(true)
	_check("%s: %s hang loose" % [look, ", ".join(gear.parts.map(func(p: Variant) -> String: return p.name) + gear.stowed.keys())], not gear.parts.is_empty())
	for piece: String in model._outfit:
		for n: Node in model._outfit[piece]:
			var m := n as MeshInstance3D
			if m and LooseGear._made.has(m.mesh):
				var bad := 0
				for s in m.mesh.get_surface_count():
					var a := m.mesh.surface_get_arrays(s)
					var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
					var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
					var per := w.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					for i in range(0, w.size(), per):
						var total := 0.0
						for j in per:
							total += w[i + j]
							if b[i + j] >= m.skin.get_bind_count():
								bad += 1
						if absf(total - 1.0) > 0.01:
							bad += 1
				_check("%s %s: every vertex hangs on its bones" % [look, piece], bad == 0)
	model.play(&"Idle", 0.0)
	await _go(Vector3.ZERO, 2.5)
	var still := await _go(Vector3.ZERO, 1.0)
	_check("%s: standing, nothing trembles (%.2f mm a picture)" % [look, still.jitter * 1000.0], still.jitter < 0.0007)
	model.play(&"Sprint", 0.0)
	await _go(Vector3(0, 0, 8.6), 0.8)
	var one := await _go(Vector3(0, 0, 8.6), 0.7)
	var two := await _go(Vector3(0, 0, 8.6), 0.7)
	_check("%s: sprinting, the ends trail %.1f cm behind (%.0f degrees at most)" % [look, one.back * 100.0, one.angle], one.back > 0.015 and one.angle < 72.0)
	_check("%s: never in a leg (%.1f mm)" % [look, one.leg * 1000.0], one.leg < 0.012)
	_check("%s: not the same twice (%.1f mm apart)" % [look, absf(one.sum - two.sum) * 1000.0], absf(one.sum - two.sum) > 0.0003)
	model.play(&"Idle", 0.0)
	var stop := await _go(Vector3.ZERO, 0.35)
	_check("%s: a stop swings them on %.1f cm ahead" % [look, stop.ahead * 100.0], stop.ahead > 0.01)
	await _go(Vector3.ZERO, 1.9)
	var rest := await _go(Vector3.ZERO, 0.3)
	_check("%s: two seconds later they hang still (%.2f mm a picture)" % [look, rest.jitter * 1000.0], rest.jitter < 0.0012)
	model.position += Vector3(0, 0, 40)
	var jump := await _go(Vector3.ZERO, 0.3)
	_check("%s: a teleport does not throw them (%.1f cm)" % [look, jump.far * 100.0], jump.far < 0.07)
	model.play(&"Roll", 0.05)
	var roll := await _go(Vector3(0, 0, 4.5), 1.0)
	_check("%s: a roll: %.0f degrees at most" % [look, roll.angle], roll.angle < 75.0)
	var t := Time.get_ticks_usec()
	for i in 200:
		gear._process_modification_with_delta(0.008)
	print("      %s: %.3f ms a picture" % [look, (Time.get_ticks_usec() - t) / 200000.0])
	var cape := model._skeleton.get_children().filter(func(n: Node) -> bool: return n is CAPE)
	if not cape.is_empty():
		await _cloak(cape[0])
	model.queue_free()


func _cloak(cape: CAPE) -> void:
	model.play(&"Idle", 0.0)
	await _go(Vector3.ZERO, 2.0)
	var stood := _hem(cape).x
	model.play(&"Sprint", 0.0)
	await _go(Vector3(0, 0, 8.6), 1.0)
	var hem := _hem(cape)
	_check("the cloak streams in a sprint: the hem %.0f cm behind the shoulders, standing %.0f" % [hem.x * 100.0, stood * 100.0], hem.x > stood + 0.25)
	_check("and keeps %.0f%% of its width" % (hem.y * 100.0), hem.y > 0.78)
	model.play(&"Idle", 0.0)
	var out := 0.0
	var back := 9.0
	await _go(Vector3.ZERO, 0.1)
	for i in 30:
		await _go(Vector3.ZERO, 0.05)
		var h := _hem(cape).x
		if i < 20:
			back = minf(back, h)
		out = h
	_check("after a stop it swings in (%.0f cm) and settles (%.0f cm)" % [back * 100.0, out * 100.0], absf(out - stood) < 0.06)
	await _go(Vector3.ZERO, 2.0)
	var was: PackedVector3Array = cape._x.duplicate()
	var most := 0.0
	for i in 60:
		await get_tree().process_frame
		for k in was.size():
			most = maxf(most, was[k].distance_to(cape._x[k]) / get_process_delta_time() / 120.0)
		was = cape._x.duplicate()
	_check("standing, the cloak breathes and does not tremble (%.2f mm a picture)" % (most * 1000.0), most < 0.0016)


## [how far the hem is behind where it hangs, how wide it still is]
func _hem(cape: CAPE) -> Vector2:
	var back := 0.0
	for c: int in cape._cols:
		var i: int = (cape._rows - 1) * cape._cols + c
		back += (cape._x[c] - cape._x[i]).z / cape._cols
	var a: int = (cape._rows - 1) * cape._cols
	return Vector2(back, cape._x[a].distance_to(cape._x[a + cape._cols - 1]) / cape._goal[a].distance_to(cape._goal[a + cape._cols - 1]))


func _go(speed: Vector3, time: float) -> Dictionary:
	var out := {"jitter": 0.0, "back": 0.0, "angle": 0.0, "ahead": 0.0, "sum": 0.0, "far": 0.0, "leg": 0.0}
	var was := {}
	var t := 0.0
	var n := 0
	while t < time:
		await get_tree().process_frame
		t += get_process_delta_time()
		n += 1
		model.position += speed * get_process_delta_time()
		for p: Variant in gear.parts + gear.stowed.values():
			if p.off.is_empty():
				continue
			var o: Vector3 = p.off[-1]
			if was.has(p):
				out.jitter = maxf(out.jitter, o.distance_to(was[p]) / get_process_delta_time() / 120.0)
				if OS.get_cmdline_user_args().has("trace") and n % 12 == 0:
					print("   . %s %s off %s going %s" % [p.name, model.current_anim(), o.snappedf(0.001), p.going[-1].snappedf(0.01)])
			was[p] = o
			out.far = maxf(out.far, o.length())
			out.sum += o.length()
			if p.bones.size() == 2:
				out.back -= o.z
				out.ahead = maxf(out.ahead, o.z)
				out.angle = maxf(out.angle, rad_to_deg(o.length() / p.points[-1].distance_to(p.root)))
				for l: Array in gear._thighs:
					var a: Vector3 = l[0]
					var b: Vector3 = l[1]
					var at: Vector3 = p.goal[-1] + o
					var near := Geometry3D.get_closest_point_to_segment(at, a, b)
					var g: Vector3 = p.goal[-1]
					out.leg = maxf(out.leg, minf(0.062, g.distance_to(Geometry3D.get_closest_point_to_segment(g, a, b))) - at.distance_to(near))
	out.back /= n
	out.sum /= n
	return out


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1
