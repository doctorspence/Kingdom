extends RefCounted
## Horizontal velocity stays in world space. Braking through zero avoids the
## forced half-circle when reversing. Perpendicular momentum decays first.
static func steer(current: Vector3, goal: Vector3, tuning: PlayerTuning, dt: float) -> Vector3:
	if goal.is_zero_approx():
		return current.move_toward(Vector3.ZERO, tuning.deceleration * dt)
	var heading := goal.normalized()
	var along := current.dot(heading)
	var drift := current - heading * along
	var brake := tuning.deceleration
	var rate := brake if along < 0.0 or along > goal.length() else tuning.acceleration
	var lateral := drift.move_toward(Vector3.ZERO, brake * 1.2 * dt)
	var drive := move_toward(along, goal.length(), rate * dt)
	return (heading * drive + lateral).limit_length(maxf(current.length(), goal.length()))


static func strength(amount: float, walking: bool, t: PlayerTuning) -> float:
	if amount >= 0.999:
		return 1.0
	var threshold := t.walk_stick_threshold
	if walking:
		return pow(minf(1.0, amount / threshold), t.stick_curve)
	var start := t.walk_speed / t.run_speed
	return lerpf(start, 1.0, pow(inverse_lerp(threshold, 1.0, maxf(amount, threshold)), t.stick_curve))


## Retry a blocked step only after real wall contact. Check the full capsule
## above, across and down. Never mantle an actor, steep face or low ceiling.
static func step_up(body: CharacterBody3D, intended: Vector3, height: float) -> void:
	if height <= 0.0 or not body.is_on_wall() or intended.is_zero_approx():
		return
	var wall := body.get_wall_normal()
	if wall.dot(intended.normalized()) > -0.25:
		return
	var obstacle := false
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		if hit.get_collider() is StaticBody3D and hit.get_position().y <= body.global_position.y + height:
			obstacle = true
			break
	if not obstacle:
		return
	var lift := Vector3.UP * (height + 0.015)
	var pose := body.global_transform
	if body.test_move(pose, lift):
		return
	pose.origin += lift
	if body.test_move(pose, intended):
		return
	pose.origin += intended
	var landing := KinematicCollision3D.new()
	if not body.test_move(pose, -lift, landing) or not landing.get_collider() is StaticBody3D:
		return
	var rise := lift.y + landing.get_travel().y
	if rise < 0.008 or rise > height or landing.get_normal().y < cos(body.floor_max_angle):
		return
	body.global_position = pose.origin + landing.get_travel()
	body.apply_floor_snap()
