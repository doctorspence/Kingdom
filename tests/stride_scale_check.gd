extends Node
## Plays the walk through StrideScale at a few stride settings and measures, after
## the modifier, how far the foot swings, how fast the planted foot moves (= the
## ground speed with no sliding at 1x) and how high the feet lift / sink.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- stride_scale_check

var _skel: Skeleton3D
var _samples := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var model := CharacterModel.new()
	model.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(model)
	model.set_physics_process(false)
	await get_tree().process_frame
	var anim: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	_skel = model.find_children("*", "Skeleton3D", true, false)[0]
	var stride: StrideScale = _skel.get_node_or_null("StrideScale")
	if stride == null:
		push_error("no StrideScale on the model")
		get_tree().quit(1)
		return
	_skel.skeleton_updated.connect(_on_updated)
	var a := anim.get_animation(CharacterModel.ANIM_WALK)
	anim.play(CharacterModel.ANIM_WALK, 0.0)
	anim.speed_scale = 0.0
	for setting in [[1.0, 0.0], [1.0, 1.0], [1.6, 1.0], [1.65, 1.0], [1.8, 1.0]]:
		var mult: float = setting[0]
		stride.amount = mult
		stride.relax = setting[1]
		var steps := 120
		var feet := {"foot_l": [], "foot_r": []}
		for i in steps + 1:
			anim.seek(a.length * i / steps, true)
			_samples.clear()
			await get_tree().process_frame
			for f in feet:
				feet[f].append(_samples.get(f, Vector3.ZERO))
		var speeds: Array[float] = []
		var swing := 0.0
		var lows: Array[float] = []
		var lift := 0.0
		for f in feet:
			var s: Array = feet[f]
			var low := INF
			var lo := INF
			var hi := -INF
			var top := -INF
			for p: Vector3 in s:
				low = minf(low, p.y)
				top = maxf(top, p.y)
				lo = minf(lo, p.dot(model.forward()))
				hi = maxf(hi, p.dot(model.forward()))
			swing = maxf(swing, hi - lo)
			lows.append(low)
			lift = maxf(lift, top - low)
			var planted: Array[float] = []
			var dt := a.length / steps
			for i in steps:
				var p0: Vector3 = s[i]
				var p1: Vector3 = s[i + 1]
				var v := -(p1 - p0).dot(model.forward()) / dt
				if p0.y < low + 0.05 and p1.y < low + 0.05 and s[i + 1].y < low + 0.05 and v > 0.0:
					planted.append(v)
			planted.sort()
			if not planted.is_empty():
				speeds.append(planted[planted.size() / 2])
		var speed := (speeds[0] + speeds[1]) * 0.5
		print("stride x%.2f relax %.0f: swing %.2f m, foot lifts %.2f m, planted foot %.2f m/s (cycle %.2f m), lowest foot y %.3f / %.3f" % [
			mult, setting[1], swing, lift, speed, speed * a.length, lows[0], lows[1]])
	get_tree().quit()


func _on_updated() -> void:
	for f in ["foot_l", "foot_r"]:
		var b := _skel.find_bone(f)
		_samples[f] = _skel.global_transform * _skel.get_bone_global_pose(b).origin
