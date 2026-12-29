extends RefCounted
## How a night raid finds its way to the camp (host only; one for each raid, see CampRaids).
##
## The game has no navmesh, and a straight line from 80 m out runs into field walls, houses and the
## woods. So the raid shares one map of the ground: it grows outward from the hearth, a few places a
## frame, toward the raiders who have no way yet, and every place on it knows the next one nearer the
## camp. A raider follows that round whatever is in its way. Until the map has reached it, it walks
## straight on, stepping aside from what it runs into. Where one gets held up all the same, the map
## is made again with that place as a last resort, for all of them.

## Grid spacing (metres). Under twice a body's radius, so no thin wall fits between two free places.
const CELL := 0.9
## New places tried in one physics frame (about 0.03 ms each).
const TRIES_PER_FRAME := 28
## The map never grows further from the hearth than this.
const REACH := 120.0
## Highest step they can walk over, and the deepest drop they will walk off (as EnemyRoute).
const STEP_UP := 0.15
const DROP := 1.0
## Steeper than this (degrees) they slide back down: never uphill there.
const CLIMB := 38.0
## Going up or down a slope counts as further than the flat: at 30 degrees 1.4 times, at 40 degrees 1.7.
const SLOPE_COST := 3.0
## Wading deeper than this counts as this many times the distance: a ford or a bridge if there is one.
const WADE := 0.8
const WADE_COST := 5.0
## This close to the hearth they have arrived, and walk up and down.
const PACE := 4.5
## A raider is given this many places of its way at a time.
const AHEAD := 40
## Held up: this long to one side, then on again.
const ASIDE := 0.8
## A place where one got held up counts as this much further (metres) from then on.
const SHUN := 12.0

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var camp: Node3D
var terrain: ZoneTerrain

# The map: cell -> [where to stand, length to the camp, next cell nearer the camp, done, slope (normal.y)]
var _ground := {}
var _edge := {}          # rough total length -> cells whose surroundings are still to be looked at
var _lowest := 0
var _no_room := {}       # [cell, height] -> true: nothing can stand there
var _shun := {}          # Vector2i cell -> metres more
var _again := 0.0        # game time the map may next be made again
var _for: Enemy          # the raider it is growing toward
var _made := 0           # how many times the map has been made again
var _frame := -1
var _tries := 0          # left this frame
var _given := -1         # the frame a raider was last given its way: one a frame, for an even load
var _walkers := {}       # raider's instance id -> how its march goes (see walk)
var _shape: CapsuleShape3D
var _query: PhysicsShapeQueryParameters3D


func _init(to: Node3D, ground: ZoneTerrain) -> void:
	camp = to
	terrain = ground
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.47
	_shape.height = 1.9
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = _shape
	_query.collision_mask = 1


## Each physics frame while a raider is calm: on toward the camp, then up and down by the hearth.
func walk(e: Enemy, delta: float) -> void:
	_grow()
	var me: Dictionary = _walkers.get_or_add(e.get_instance_id(), {"aside": 0.0, "dir": Vector3.ZERO, "side": 1.0,
			"ask": _walkers.size() * 0.05})
	var speed := e.data.walk_speed
	var goal := e.patrol_points[e._patrol_i]
	var to := _flat(goal - e.global_position)
	var dir := to.normalized()
	if _flat(e.global_position - camp.global_position).length() <= PACE:
		# There. Something in the way of its walk (the fire, a crate): it turns round.
		if to.length() < 1.0 or e._is_held_up(dir, speed, delta):
			e._patrol_i = (e._patrol_i + 1) % e.patrol_points.size()
	elif me.aside > 0.0:
		me.aside -= delta
		dir = me.dir
	else:
		me.ask -= delta
		var next := e.route.step(camp.global_position, false) if e.route.leads_to(camp.global_position) else Vector3.INF
		if next == Vector3.INF and me.ask <= 0.0 and _given != _frame:
			_given = _frame
			me.ask = 0.25
			var way := _way_from(e)
			if way.is_empty():
				if not _wants(_for):
					# (Grown out to it once already, and still nothing: wait before growing further.)
					if me.get("mapped") == _made:
						me.ask = 5.0
					me.mapped = _made
					_look_for(e)
			else:
				if _for == e:
					_for = null
				e.route.follow(way, camp.global_position)
				next = e.route.step(camp.global_position, false)
		if next != Vector3.INF:
			dir = _flat(next - e.global_position).normalized()
		if e._is_held_up(dir, speed, delta):
			if next != Vector3.INF and not _by_a_friend(e):
				_avoid(next)
			e.route.clear()
			me.side = -me.side
			me.dir = dir.rotated(Vector3.UP, me.side * deg_to_rad(80.0))
			me.aside = ASIDE
	e.model.turn_toward(dir, deg_to_rad(e.data.turn_speed) * 0.5 * delta)
	e._move(dir * speed, delta)
	e.model.update_locomotion(Vector3(e.velocity.x, 0, e.velocity.z).length(), false, true)


## Pressed against another enemy, not against the world?
func _by_a_friend(e: Enemy) -> bool:
	for i in e.get_slide_collision_count():
		if e.get_slide_collision(i).get_collider() is Enemy:
			return true
	return false


# --- The way for one raider ----------------------------------------------------------------

## Does this raider still march without a way?
func _wants(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.state == Enemy.State.IDLE and not e.route.leads_to(camp.global_position)


## The next places from where it stands to the camp (empty: the map hasn't reached it).
func _way_from(e: Enemy) -> PackedVector3Array:
	var at := e.global_position
	var c := _cell_of(at)
	var near: Array = []
	for x in range(-2, 3):
		for z in range(-2, 3):
			for y in [0, -1, 1]:
				var cell := Vector3i(c.x + x, c.y + z, c.z + y)
				if _ground.has(cell) and absf(_ground[cell][0].y - at.y) < 1.5:
					near.append([_ground[cell][1] + at.distance_to(_ground[cell][0]) * 1.5, cell])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(near.size(), 6):
		if not _free_to(at, _ground[near[k][1]][0]):
			continue
		var way := PackedVector3Array()
		var cell: Vector3i = near[k][1]
		while way.size() < AHEAD:
			var place: Array = _ground[cell]
			way.append(place[0])
			if place[2] == cell:
				break
			cell = place[2]
		return way
	return PackedVector3Array()


## Nothing solid between a raider and a place close by (measured along the slope of the ground).
func _free_to(from: Vector3, to: Vector3) -> bool:
	_query.transform.origin = from + Vector3.UP * (_shape.height * 0.5 + 0.35)
	_query.motion = to - from
	var free := camp.get_world_3d().direct_space_state.cast_motion(_query)
	_query.motion = Vector3.ZERO
	return not free.is_empty() and free[0] >= 1.0


# --- The map -------------------------------------------------------------------------------

## A raider got held up going to `place`: from now on the way there is a last resort.
func _avoid(place: Vector3) -> void:
	var c := Vector2i(roundi(place.x / CELL), roundi(place.z / CELL))
	_shun[c] = _shun.get(c, 0.0) + SHUN
	if EnemyTactics.now() < _again:
		return
	_again = EnemyTactics.now() + 3.0
	_made += 1
	_for = null
	_ground.clear()
	_edge.clear()


## Grow toward this raider from now on.
func _look_for(e: Enemy) -> void:
	_for = e
	if _ground.is_empty():
		# It starts from the open places round the fire.
		for k in 12:
			var p := camp.global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 12.0) * 3.0
			var spot := _stand(p.x, p.z, camp.global_position.y)
			if spot.is_empty():
				continue
			var cell := _cell_of(spot[0])
			_ground[cell] = [spot[0], 0.0, cell, false, spot[1]]
	_edge.clear()
	for cell in _ground:
		if not _ground[cell][3]:
			_push(cell)


func _grow() -> void:
	var now := Engine.get_physics_frames()
	if now == _frame:
		return
	_frame = now
	if not _wants(_for):
		return
	_tries = TRIES_PER_FRAME
	while _tries > 0:
		var cell: Variant = _pop()
		if cell == null:
			_for = null  # no way there from the camp
			return
		var place: Array = _ground[cell]
		if place[3]:
			continue
		place[3] = true
		_look_round(cell, place)
		var off: Vector3 = place[0] - _for.global_position
		if _flat(off).length() < CELL * 1.2 and absf(off.y) < 1.5:
			_for = null  # it is on the map
			return


func _look_round(cell: Vector3i, place: Array) -> void:
	var at: Vector3 = place[0]
	var open := {}
	var space := camp.get_world_3d().direct_space_state
	for s in SIDES:
		# Diagonally only between two open sides, never through a corner.
		if s.x != 0 and s.y != 0 and not (open.has(Vector2i(s.x, 0)) and open.has(Vector2i(0, s.y))):
			continue
		var key := Vector3i(cell.x + s.x, cell.y + s.y, roundi(at.y * 2.0))
		if _no_room.has(key):
			continue
		_tries -= 1
		var spot := _stand((cell.x + s.x) * CELL, (cell.y + s.y) * CELL, at.y)
		if spot.is_empty():
			_no_room[key] = true
			continue
		var p: Vector3 = spot[0]
		if not _can_step(p, at, minf(spot[1], place[4]), space) or _flat(p - camp.global_position).length() > REACH:
			continue
		open[s] = true
		var next := _cell_of(p)
		var step: float = p.distance_to(at) * (1.0 + SLOPE_COST * (1.0 - spot[1])) * (WADE_COST if _deep(p) else 1.0)
		var length: float = place[1] + step + _shun.get(Vector2i(next.x, next.y), 0.0)
		var known: Variant = _ground.get(next)
		if known == null or (not known[3] and length < known[1] - 0.01):
			_ground[next] = [p, length, cell, false, spot[1]]
			_push(next)


## Room for a body at x, z, on ground near height `y`: [where it stands, slope], or nothing.
func _stand(x: float, z: float, y: float) -> Array:
	var space := camp.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 1.8, z), Vector3(x, y - 1.8, z), 1))
	if hit.is_empty() or hit.normal.y < cos(deg_to_rad(45.0)):
		return []
	var up: float = _shape.height * 0.5 + 0.12 + _shape.radius * (1.0 / maxf(hit.normal.y, 0.5) - 1.0) * 1.2
	_query.transform.origin = hit.position + Vector3.UP * up
	if not space.intersect_shape(_query, 1).is_empty():
		return []
	return [hit.position, hit.normal.y]


## Can a raider walk from `from` to `to` (the next place nearer the camp)? `slope`: the steeper of the two.
func _can_step(from: Vector3, to: Vector3, slope: float, space: PhysicsDirectSpaceState3D) -> bool:
	var rise := to.y - from.y
	var flat := _flat(to - from).length()
	if rise <= STEP_UP:
		return rise >= -DROP or -rise <= flat
	if slope < cos(deg_to_rad(CLIMB)) or rise > STEP_UP + flat * tan(deg_to_rad(CLIMB)):
		return false
	# Uphill: no steep edge between the two (a rock's side, a kerb).
	var last := from.y
	for k in [0.33, 0.67, 1.0]:
		var p := from.lerp(to, k)
		if k < 1.0:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 1.2, 1))
			if hit.is_empty() or hit.normal.y < cos(deg_to_rad(CLIMB + 4.0)):
				return false
			p = hit.position
		if p.y - last > STEP_UP + flat * 0.33 * tan(deg_to_rad(CLIMB)):
			return false
		last = p.y
	return true


func _deep(p: Vector3) -> bool:
	if terrain == null:
		return false
	var l := terrain.to_zone(p)
	return l.y < terrain.water_level_at(l.x, l.z) - WADE


func _cell_of(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / CELL), roundi(p.z / CELL), roundi(p.y / 2.5))


func _push(cell: Vector3i) -> void:
	var place: Array = _ground[cell]
	var b := int((place[1] + place[0].distance_to(_for.global_position) * 1.2) / 0.5)
	if _edge.is_empty() or b < _lowest:
		_lowest = b
	(_edge.get_or_add(b, []) as Array).append(cell)


func _pop() -> Variant:
	while not _edge.is_empty():
		if _edge.has(_lowest):
			var list: Array = _edge[_lowest]
			var cell: Vector3i = list.pop_back()
			if list.is_empty():
				_edge.erase(_lowest)
			return cell
		_lowest += 1
	return null


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
