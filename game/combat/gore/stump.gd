extends Node3D
## The end left on the body: spurts with the heart for a few seconds, weaker each beat, then
## drips. Sits on the cut bone; -Z points out of the wound.

const SECONDS := 5.5
const BEAT := 0.62

var fx: Node3D
var width := 0.06

var _t := 0.0
var _drop := 0.0
var _stream: GPUParticles3D
var _pooled := false


func _ready() -> void:
	_stream = fx.stream(150)
	add_child(_stream)
	_stream.emitting = true


func _process(delta: float) -> void:
	_t += delta
	var left := clampf(1.0 - _t / SECONDS, 0.0, 1.0)
	var beat := pow(maxf(0.0, sin(_t / BEAT * TAU)) , 1.5) if _t > 0.25 else 1.0
	var flow := left * lerpf(0.22, 1.0, beat)
	_stream.amount_ratio = clampf(flow, 0.02, 1.0)
	_stream.basis = Basis.from_scale(Vector3.ONE * (0.22 + 0.5 * flow))
	_drop -= delta
	if _drop <= 0.0 and _t < SECONDS:
		_drop = 0.05 if beat > 0.4 else 0.16
		var out := -global_basis.z.normalized()
		var v := out * (0.4 + 3.0 * flow * randf_range(0.5, 1.0)) + Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5) * 0.7
		var hit: Dictionary = fx.land(global_position, v)
		if hit:
			fx.mark(hit, randf_range(0.02, 0.06))
	if not _pooled and _t > 2.6:  # down by now
		_pooled = true
		fx.pool(global_position, clampf(width * 14.0, 0.7, 1.3), 14.0)
	if _t > SECONDS:
		_stream.emitting = false
	if _t > SECONDS + 1.2:
		_stream.queue_free()
		set_process(false)
