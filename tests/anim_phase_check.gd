extends Node
## Enemies that start walking together must not step in lockstep: each one starts its
## looping clips (idle, walk, run...) at its own point, picked from its name, so every
## machine sees the same. Also checks a remote copy (mirror) starts at the same point.
##   ... --headless --script res://tests/run.gd -- anim_phase_check

const KINDS := ["hound", "marauder", "zealot", "bandit_sword"]

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	for kind: String in KINDS:
		var group: Array[Enemy] = []
		for i in 4:
			var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
			e.name = "Spawn_%s_%d" % [kind, i]
			e.position = Vector3(60 + i * 3, 0, 60 + KINDS.find(kind) * 4)
			scene.get_node("Enemies").add_child(e)
			group.append(e)
			e.set_physics_process(false)  # no AI: only the clip we play
		await _frames(5)
		# All start walking on the same frame.
		for e in group:
			e.model.play(CharacterModel.ANIM_WALK, 0.0)
		await _frames(2)
		var times: Array[float] = []
		var anim_name := group[0].model.current_anim()
		for e in group:
			var ap: AnimationPlayer = e.model.find_children("*", "AnimationPlayer", true, false)[0]
			times.append(ap.current_animation_position)
		var length := group[0].model.anim_length(anim_name)
		var spread := 0.0
		for i in times.size():
			for j in range(i + 1, times.size()):
				var d := absf(times[i] - times[j])
				spread = maxf(spread, minf(d, length - d))
		_check("%s: 4 walking together are out of step (%s, loop %.2f s)" % [kind, _fmt(times), length],
				spread > length * 0.15)
		# A remote copy of the same enemy (same name) steps in time with it.
		var twin := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
		scene.get_node("Enemies").add_child(twin)
		twin.set_physics_process(false)
		await _frames(2)
		var keep := twin.name
		twin.model.loop_phase = group[0].model.loop_phase
		twin.model.mirror(CharacterModel.ANIM_WALK, 0.0, 999)
		group[0].model.play(CharacterModel.ANIM_IDLE, 0.0)
		group[0].model.play(CharacterModel.ANIM_WALK, 0.0)
		group[0].model.set_speed(0.0)
		await _frames(1)
		var a0: AnimationPlayer = group[0].model.find_children("*", "AnimationPlayer", true, false)[0]
		var a1: AnimationPlayer = twin.model.find_children("*", "AnimationPlayer", true, false)[0]
		_check("%s: a remote copy starts the walk at the same point (%.2f / %.2f)" % [kind, a0.current_animation_position, a1.current_animation_position],
				absf(a0.current_animation_position - a1.current_animation_position) < 0.05)
		_check("%s: the point comes from the name" % kind, keep != group[0].name)
		for e in group:
			e.queue_free()
		twin.queue_free()
		await _frames(3)
	print("PASS: 0 problem(s)" if failures == 0 else "FAIL: %d problem(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _fmt(times: Array[float]) -> String:
	return ", ".join(times.map(func(t: float) -> String: return "%.2f" % t))


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
