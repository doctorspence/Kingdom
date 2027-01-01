class_name Dive
extends RefCounted
## A roll out of a sprint at something low becomes a dive over it: a rail, a wall, a crate, 0.35 to 1.05 m high and up
## to 0.85 m deep. find() looks at what is in front of him and works out a path that fits it, or says no (then it
## is a normal roll). It says no without head room, clear space and safe ground behind.
##
## The Roll clip begins as a dive already. Its push-off and its roll on the ground play as made; only the part where
## nothing touches the ground (FLY_FROM to FLY_TO) is stretched, in time, length and height. player.gd moves the
## real body along at(), with collisions. Same button, stamina and invincibility as a roll.
## Check: tests/dive_check.gd.

const LOW := 0.35
const HIGH := 1.05
const DEEP := 0.85
## In the Roll clip (seconds): the last foot leaves the ground, the first hand comes down on it.
const FLY_FROM := 0.10
const FLY_TO := 0.40
## How fast the push-off plays, and where he would like to push off (m before the obstacle).
const PUSH_SPEED := 1.35
const FROM := 1.8
const FROM_LEAST := 0.75
## He keeps sprinting this far at most until he is close enough (m).
const RUN_UP := 0.9
## The hands come down this far behind it (m): the first of these that does not need a high leap (over something
## tall he has to go further, or his feet would still be over it). They are REACH ahead of him then.
const HANDS := [1.0, 1.15, 1.3, 1.45, 1.6, 1.8, 2.0]
const EASY := 0.5
const REACH := 0.35
const CLEAR := 0.10       # over the obstacle (m)
const MOST_RISE := 0.80
const TIME := [0.40, 0.62]
## His size in flight: a ball this big, this high over where his feet would be.
const BALL := 0.30
const BALL_AT := 1.02
## Ground behind may be this much lower or higher (m).
const DROP := 0.6
const STEP := 0.22
## Where his body is in the flight, from the clip: time -> [ahead, height, thickness] ...
const BODY := [
	[0.12, [[0.46, 1.34, 0.12], [0.78, 1.19, 0.06], [0.67, 1.23, 0.06], [-0.06, 0.95, 0.15], [-0.24, 0.62, 0.07], [-0.50, 0.28, 0.06], [-0.55, 0.12, 0.05]]],
	[0.16, [[0.49, 1.35, 0.12], [0.86, 1.31, 0.06], [0.66, 1.15, 0.06], [-0.07, 1.04, 0.15], [-0.30, 0.73, 0.07], [-0.61, 0.44, 0.06], [-0.67, 0.27, 0.05]]],
	[0.20, [[0.52, 1.32, 0.12], [0.91, 1.29, 0.06], [0.58, 1.04, 0.06], [-0.08, 1.09, 0.15], [-0.37, 0.83, 0.07], [-0.73, 0.61, 0.06], [-0.83, 0.47, 0.05]]],
	[0.24, [[0.53, 1.25, 0.12], [0.93, 1.14, 0.06], [0.45, 0.93, 0.06], [-0.10, 1.12, 0.15], [-0.43, 0.94, 0.07], [-0.84, 0.81, 0.06], [-0.97, 0.70, 0.05]]],
	[0.28, [[0.53, 1.15, 0.12], [0.91, 0.95, 0.06], [0.34, 0.86, 0.06], [-0.11, 1.14, 0.15], [-0.45, 0.96, 0.07], [-0.88, 0.96, 0.06], [-1.04, 0.89, 0.05]]],
	[0.32, [[0.52, 1.00, 0.12], [0.82, 0.69, 0.06], [0.25, 0.78, 0.06], [-0.10, 1.13, 0.15], [-0.46, 0.95, 0.07], [-0.88, 0.99, 0.06], [-1.05, 0.93, 0.05]]],
	[0.36, [[0.48, 0.75, 0.12], [0.59, 0.36, 0.06], [0.17, 0.63, 0.06], [-0.07, 1.05, 0.15], [-0.45, 0.93, 0.07], [-0.88, 0.96, 0.06], [-1.04, 0.90, 0.05]]],
	[0.40, [[0.38, 0.46, 0.12], [0.35, 0.14, 0.06], [0.06, 0.47, 0.06], [-0.02, 0.92, 0.15], [-0.42, 0.88, 0.07], [-0.84, 0.91, 0.06], [-1.01, 0.85, 0.05]]],
]
## ... and his feet just after he is down: [how far he has come since (m), ahead, height, thickness]
const AFTER := [[0.0, -0.84, 0.91, 0.06], [0.0, -1.01, 0.85, 0.05], [0.15, -0.80, 0.84, 0.06], [0.15, -0.97, 0.79, 0.05], [0.30, -0.73, 0.82, 0.06], [0.30, -0.89, 0.77, 0.05]]

var dir := Vector3.FORWARD
var start := Vector3.ZERO      # where he was when the button went down
var run_up := 0.0              # m he still sprints
var pace := 8.0                # m/s until he leaves the ground
var away := Vector3.ZERO       # where he leaves the ground
var land := Vector3.ZERO       # where his hands-first landing is over (the feet's place)
var rise := 0.4                # how much higher than the clip (m)
var time := 0.45               # seconds in the air
var top := 0.0                 # of the obstacle, over the ground he runs on
var depth := 0.0
var front := 0.0               # how far the obstacle was from `start`


## A dive that fits what is ahead, or null.
static func find(body: CharacterBody3D, way: Vector3, speed: float, tall: float) -> Dive:
	var space := body.get_world_3d().direct_space_state
	var feet := body.global_position
	way = Vector3(way.x, 0.0, way.z).normalized()
	var side := way.cross(Vector3.UP)
	var skip: Array[RID] = [body.get_rid()]
	var push := (FLY_FROM / PUSH_SPEED) * speed
	# the nearest thing at shin height
	var near := INF
	for x: float in [-0.25, 0.0, 0.25]:
		var hit := _ray(space, feet + side * x + Vector3.UP * (LOW - 0.05), way * (FROM + push + RUN_UP + 0.4), skip)
		if not hit.is_empty():
			if (hit.normal as Vector3).dot(way) > -0.5 or (hit.normal as Vector3).y > 0.5:
				return null  # a slope, or too much from the side
			near = minf(near, (hit.position - feet).dot(way))
	if near == INF or near - push < FROM_LEAST:
		return null
	# its height and depth, seen from above
	var high := 0.0
	var back := near
	for x: float in [-0.3, 0.0, 0.3]:
		var s := near - 0.06
		var there := false
		var gap := 0
		while s < near + DEEP + 0.5:
			s += 0.05
			var hit := _ray(space, feet + way * s + side * x + Vector3.UP * (HIGH + 0.9), Vector3.DOWN * (HIGH + 0.9 - LOW + 0.1), skip)
			if hit.is_empty():
				gap += 1
				if there and gap > 4:
					break
				continue
			gap = 0
			there = true
			high = maxf(high, hit.position.y - feet.y)
			back = maxf(back, s)
	var d := Dive.new()
	d.dir = way
	d.start = feet
	d.pace = speed
	d.top = high
	d.front = near
	d.depth = back - near
	if high < LOW or high > HIGH or d.depth > DEEP:
		return null
	d.run_up = clampf(near - push - FROM, 0.0, RUN_UP)
	var left := near - push - d.run_up   # from the last foot to the obstacle
	# the ground before it is flat enough, and there is ground behind it
	d.away = feet + way * (near - left)
	for s: float in [(near - left) * 0.5, near - left]:
		var hit := _ray(space, feet + way * s + Vector3.UP * 0.5, Vector3.DOWN * 0.9, skip)
		if hit.is_empty() or absf(hit.position.y - feet.y) > STEP:
			return null
		d.away.y = hit.position.y
	var first := INF
	for s: float in [0.45, 0.8, 1.2, 1.7, 2.2, 2.8]:
		for x: float in [-0.25, 0.25]:
			var hit := _ray(space, feet + way * (back + s) + side * x + Vector3.UP * (HIGH + 0.5), Vector3.DOWN * (HIGH + 0.5 + DROP), skip)
			if hit.is_empty() or hit.normal.y < 0.75 or hit.position.y - feet.y > STEP:
				return null
			if first == INF:
				first = hit.position.y
			if absf(hit.position.y - first) > 0.35:
				return null
	var least := INF
	var best := Vector3.ZERO
	for hands: float in HANDS:
		var land_ := feet + way * (back + hands - REACH)
		land_.y = first
		d.land = land_
		var need := d._needed(left)
		if need < least - 0.02:
			least = need
			d.rise = need
			best = land_
		if least <= EASY:
			break
	if least > MOST_RISE:
		return null
	d.land = best
	var under := _ray(space, d.land + Vector3.UP * 0.8, Vector3.DOWN * (1.0 + DROP), skip)
	if under.is_empty():
		return null
	d.land.y = under.position.y
	var far := Vector2(d.land.x - d.away.x, d.land.z - d.away.z).length()
	d.time = clampf(far / maxf(speed * 0.96, 5.0), TIME[0], TIME[1])
	# room for him all the way, standing room where he gets up
	var ball := PhysicsShapeQueryParameters3D.new()
	var round := SphereShape3D.new()
	round.radius = BALL
	ball.shape = round
	ball.collision_mask = 1
	ball.exclude = skip
	for i in 15:
		var u := i / 14.0
		ball.transform.origin = d.flight(u) + Vector3.UP * BALL_AT
		if not space.intersect_shape(ball, 1).is_empty():
			return null
		var head := d.flight(u) + way * 0.42 + Vector3.UP * lerpf(1.45, 0.9, u)
		ball.transform.origin = head
		if not space.intersect_shape(ball, 1).is_empty() and u < 0.9:
			return null
	var stand := CapsuleShape3D.new()
	stand.radius = 0.33
	stand.height = tall
	ball.shape = stand
	ball.collision_mask = body.collision_mask
	for s: float in [0.0, 0.8, 1.5]:
		ball.transform.origin = d.land + way * s + Vector3.UP * (tall * 0.5 + 0.25)
		if not space.intersect_shape(ball, 1).is_empty():
			return null
	return d


## Where his feet would be at u (0-1) of the flight.
func flight(u: float) -> Vector3:
	return away.lerp(land, u) + Vector3.UP * rise * 4.0 * u * (1.0 - u)


## The least rise that takes every part of him over it.
func _needed(left: float) -> float:
	var far := Vector2(land.x - away.x, land.z - away.z).length()
	var most := 0.05
	for a: Array in AFTER:
		var at: float = far + a[0] + a[1] - left
		if at < depth + a[3] and top + 0.03 > land.y - start.y + a[2] - a[3]:
			return INF  # his feet would come down on it
	for i in 41:
		var u := i / 40.0
		var t := lerpf(FLY_FROM, FLY_TO, u)
		var k := clampi(int((t - 0.12) / 0.04), 0, BODY.size() - 2)
		var w := clampf((t - BODY[k][0]) / 0.04, 0.0, 1.0)
		var ground := lerpf(away.y, land.y, u) - start.y
		var curve := 4.0 * u * (1.0 - u)
		for p in (BODY[0][1] as Array).size():
			var a: Array = BODY[k][1][p]
			var b: Array = BODY[k + 1][1][p]
			var at: float = far * u + lerpf(a[0], b[0], w) - left
			if at < -a[2] or at > depth + a[2]:
				continue
			var need: float = top + CLEAR - (ground + lerpf(a[1], b[1], w) - a[2])
			if need > 0.0:
				most = maxf(most, need / maxf(curve, 0.02))
		var ball_at := far * u - left
		if ball_at > -BALL and ball_at < depth + BALL:
			most = maxf(most, (top + 0.03 - (ground + BALL_AT - BALL)) / maxf(curve, 0.02))
	return most


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, skip: Array[RID]) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, from + way, 1, skip)
	return space.intersect_ray(ray)
