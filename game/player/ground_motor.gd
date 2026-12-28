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


## Leaning on a tree or a wall you are not square to: go along it instead of
## stopping dead (steer brakes sideways speed, so the slide round a trunk died away).
static func glide(goal: Vector3, wall: Vector3) -> Vector3:
	wall.y = 0.0
	if goal.is_zero_approx() or wall.length() < 0.1:
		return goal
	wall = wall.normalized()
	var into := goal.dot(wall)
	if into >= 0.0:
		return goal
	var along := goal - wall * into
	var share := along.length() / goal.length()
	if share < 0.1:
		return goal  # square on: it stops you
	return along.normalized() * goal.length() * minf(1.0, share * 1.6)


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
static func step_up(body: CharacterBody3D, intended: Vector3, height: float, velocity: Vector3) -> void:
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
	# At first contact the rounded capsule rests on the step's corner.
	# Validate the actual tread ahead, not the steep corner normal.
	var lead := pose.origin + intended.normalized() * 0.345
	var ray := PhysicsRayQueryParameters3D.create(lead, lead - lift, 1)
	var tread := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if tread.is_empty() or not tread.collider is StaticBody3D or tread.normal.y < cos(body.floor_max_angle):
		return
	if tread.position.y - body.global_position.y > height:
		return
	var landing := KinematicCollision3D.new()
	if not body.test_move(pose, -lift, landing) or not landing.get_collider() is StaticBody3D:
		return
	var rise := lift.y + landing.get_travel().y
	if rise < 0.001 or rise > height:
		return
	var top := pose.origin + landing.get_travel()
	top.y = maxf(top.y, tread.position.y + 0.001)
	body.global_position = top
	body.velocity = velocity
