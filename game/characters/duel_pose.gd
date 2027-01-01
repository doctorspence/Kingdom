extends RefCounted
## Additive channels in body space. The skeleton modifier owns foot and hand IK.
## The physics clock drives every phase, so charging or hitstop holds the pose.
var rotation := Vector3.ZERO # pitch, roll, twist in radians
var dip := 0.0
var raise := 0.0
var shift := Vector2.ZERO
var _velocity := Vector3.ZERO
var _forward := Vector3.ZERO
var _landing := 0.0


func update(player: Player, dt: float) -> void:
	var t := player.tuning
	var f := player.model.forward()
	var right := f.cross(Vector3.UP)
	var v := player.velocity * Vector3(1, 0, 1)
	var accel := ((v - _velocity) / maxf(dt, 0.001)).limit_length(42.0)
	var turn := _forward.signed_angle_to(f, Vector3.UP) / dt if not _forward.is_zero_approx() else 0.0
	_forward = f
	_velocity = v
	var angles := Vector3.ZERO
	var bend := 0.0
	var arm := 0.0
	var hips := Vector2.ZERO
	_landing = maxf(0.0, _landing - dt)
	if player.state == Player.State.MOVE and not player.is_blocking and not player.is_crouching:
		angles.x = -0.22 * accel.dot(f) - (4.0 if player.is_sprinting and not t.run_stride else 0.0)
		if not t.turn_lean:  # BodyMotion leans the whole body
			angles.y = clampf(-turn * v.length() * 0.19, -9.0, 9.0)
		angles.z = clampf(turn * 0.9, -7.0, 7.0)
		if v.length() < 0.1 and player.targeting.has_target():
			bend = 0.03 + 0.006 * sin(player._clock * 3.6)
			angles.x -= 4.0
			angles.z += 5.0
	elif player.state == Player.State.ATTACK and player._attack.sweep and not player._air_attack:
		var a := player._attack.attack
		var clock := player._attack.t
		var mass := player.weapon.impact
		var heavy := player.weapon.is_heavy(a) or player._is_riposte
		var sign_side := -1.0 if String(a.anim).ends_with("_B") else 1.0
		var coil := smoothstep(0.0, a.hit_start * 0.72, clock)
		var release := smoothstep(a.hit_start * 0.72, a.hit_end, clock)
		var recover := 1.0 - smoothstep(a.hit_end, maxf(a.hit_end + 0.05, a.end_time), clock)
		var load := coil * (1.0 - release)
		var through := release * recover
		var size := mass * (1.25 if heavy else 0.86)
		var bias := 1.35 if player._counter_strike or player._is_riposte else 1.0
		angles.y = sign_side * (load * 3.0 - through * 4.0)
		if not t.kinetic_chain:  # KineticChain turns each part in its own time
			angles.z = sign_side * (through * 12.0 - load * 9.0) * size
			angles.x = (load * 4.0 - through * 9.0 * bias) * size
			bend = (0.035 * load + 0.055 * through) * size
			hips = Vector2(sign_side * 0.024 * (load - through), 0.065 * through - 0.035 * load) * size
		if not player.weapon.two_handed:
			arm = (11.0 if heavy else 6.0) * load - 4.0 * through
	elif player.state == Player.State.MOVE and player._guard_react > 0.0 and player._perfect_guard:
		angles.z = -12.0 * player._guard_react / 0.2
		bend = 0.04
	if _landing > 0.0:
		bend += _landing * 0.37
		angles.x -= _landing * 48.0
	var weight := t.weight_shift if t.layered_motion else 0.0
	var ease := 1.0 - exp(-dt * 26.0)
	rotation = rotation.lerp(angles * (PI / 180.0) * weight, ease)
	shift = shift.lerp(hips * weight, ease)
	raise = lerpf(raise, deg_to_rad(arm) * weight, ease)
	dip = lerpf(dip, bend * weight, ease)


func land(height: float) -> void:
	_landing = clampf(height * 0.095, 0.0, 0.24)
