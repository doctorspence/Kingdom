extends RefCounted
## The way round a building for an enemy that is held up (host only). The game has no
## navmesh, so this searches a grid of places its body fits, from where it stands to its
## target, a few cells a frame. Enemy._steer_round asks for one when a single hop to the
## side isn't enough; an enemy with a clear way never uses it.

## Grid spacing (metres). Smaller than a body, so no thin wall fits between two free cells.
const CELL := 0.75
## Cells all enemies together may look at in one physics frame (about 0.035 ms each).
const CELLS_PER_FRAME := 20
## A search gives up after this many: too far, or no way there.
const MAX_CELLS := 3000
## No way found: this long (seconds) before it looks again.
const RETRY := 2.0
## A place it got stuck going to is left out of its searches for this long (seconds).
const BAD_TIME := 12.0
## Highest step it can simply walk over, and the deepest drop it will walk off.
const STEP_UP := 0.15
const DROP := 1.0
## It looks this many places ahead for one it can walk straight to.
const LOOK_AHEAD := 10
## The target has moved this far from where the way leads: look again.
const MOVED := 3.0

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

static var _budget_frame := -1
static var _budget := 0

var enemy: Enemy

var _path := PackedVector3Array()
var _i := 0
var _end := Vector3.ZERO  # where the target was when the way was found
var _bad := {}            # Vector2i cell -> time it may be tried again
var _wait_until := 0.0

# The search under way.
var _searching := false
var _goal := Vector3.ZERO
var _buckets := {}        # rough total length -> cells to look at
var _lowest := 0
var _seen := {}           # cell -> [where to stand, length so far, came from, done]
var _spots := {}          # [cell, from-height] -> where to stand there, or null
var _count := 0

var _shape: CapsuleShape3D
var _query: PhysicsShapeQueryParameters3D


func _init(e: Enemy) -> void:
	enemy = e


func active() -> bool:
	return _i < _path.size()


func clear() -> void:
	_path.clear()
	_i = 0
	_stop_search()


func _stop_search() -> void:
	_searching = false
	_buckets.clear()
	_seen.clear()
	_spots.clear()


## Is it on a way that ends at `goal`?
func leads_to(goal: Vector3) -> bool:
	return active() and _end.is_equal_approx(goal)


## Take a way that is already known (a raid's: RaidMarch) instead of searching for one.
func follow(way: PackedVector3Array, goal: Vector3) -> void:
	clear()
	_make_shape()
	_path = way
	_end = goal
	if active():
		_skip_ahead()


## Start looking for a way to `goal` (unless it is already looking, or has just failed).
func search(goal: Vector3) -> void:
	if _searching or EnemyTactics.now() < _wait_until:
		return
	_make_shape()
	_stop_search()
	_searching = true
	_goal = goal
	_count = 0
	_lowest = 0
	var here := enemy.global_position
	var start := _cell_of(here)
	_seen[start] = [here, 0.0, start, false]
	_push(start, here, 0.0)


## Each frame of the chase: search on, and return where to walk now (INF: no way known).
func step(goal: Vector3, knows: bool) -> Vector3:
	if _searching:
		_search_on()
	if not active():
		return Vector3.INF
	if knows and goal.distance_to(_end) > MOVED:
		search(goal)  # walks on the old way meanwhile
	var g := _path[_i] - enemy.global_position
	g.y = 0.0
	if g.length() <= 0.35:
		_i += 1
		if not active():
			return Vector3.INF
		_skip_ahead()
	return _path[_i]


## It isn't getting to the next place: leave that one out and look for another way.
func stuck() -> void:
	if active():
		var c := _cell_of(_path[_i])
		_bad[Vector2i(c.x, c.y)] = EnemyTactics.now() + BAD_TIME
	clear()
	_wait_until = 0.0


## Could its whole body walk straight from where it is to `to`, on a floor all the way?
func straight_to(to: Vector3) -> bool:
	_make_shape()
	var from := enemy.global_position
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var dist := flat.length()
	if dist < 0.1:
		return true
	_query.transform.origin = _body_at(from, 1.0)
	_query.motion = flat
	var space := enemy.get_world_3d().direct_space_state
	var free := space.cast_motion(_query)
	_query.motion = Vector3.ZERO
	if free.is_empty() or free[0] < 1.0:
		return false
	var at := from
	for k in range(1, int(dist / CELL) + 1):
		var p := from + flat * (k * CELL / dist)
		var hit := _floor(at, p)
		if hit.is_empty() or not _walkable(at, hit):
			return false
		at = hit.position
	return true


## Of the next few places, go for the furthest it can walk straight to (no zigzags).
func _skip_ahead() -> void:
	for k in range(mini(_i + LOOK_AHEAD, _path.size() - 1), _i, -1):
		if straight_to(_path[k]):
			_i = k
			return


# --- The search ---------------------------------------------------------------------

func _search_on() -> void:
	var frame := Engine.get_physics_frames()
	if frame != _budget_frame:
		_budget_frame = frame
		_budget = CELLS_PER_FRAME
	while _budget > 0:
		var cell: Variant = _pop()
		if cell == null or _count >= MAX_CELLS:
			_stop_search()
			_wait_until = EnemyTactics.now() + RETRY
			return
		var node: Array = _seen[cell]
		if node[3]:
			continue
		node[3] = true
		if _arrives(node[0]):
			_finish(cell)
			return
		_look_round(cell, node)


func _look_round(cell: Vector3i, node: Array) -> void:
	var at: Vector3 = node[0]
	var open := {}
	for s in SIDES:
		# Diagonally only between two open sides, never through a corner.
		if s.x != 0 and s.y != 0 and not (open.has(Vector2i(s.x, 0)) and open.has(Vector2i(0, s.y))):
			continue
		var spot: Variant = _spot(Vector2i(cell.x + s.x, cell.y + s.y), at)
		if spot == null:
			continue
		open[s] = true
		var p: Vector3 = spot
		var next := _cell_of(p)
		var length: float = node[1] + at.distance_to(p)
		var known: Variant = _seen.get(next)
		if known == null or (not known[3] and length < known[1] - 0.01):
			_seen[next] = [p, length, cell, false]
			_push(next, p, length)


## Where it would stand in that cell coming from `at`, or null (a wall, a ledge, no room).
func _spot(cell: Vector2i, at: Vector3) -> Variant:
	var key := Vector3i(cell.x, cell.y, roundi(at.y * 4.0))
	if _spots.has(key):
		return _spots[key]
	_spots[key] = null
	_count += 1
	_budget -= 1
	if _bad.has(cell):
		if EnemyTactics.now() < _bad[cell]:
			return null
		_bad.erase(cell)
	var hit := _floor(at, Vector3(cell.x * CELL, at.y, cell.y * CELL))
	if hit.is_empty() or not _walkable(at, hit):
		return null
	_query.transform.origin = _body_at(hit.position, hit.normal.y)
	if not enemy.get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty():
		return null
	_spots[key] = hit.position
	return hit.position


func _floor(at: Vector3, p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, at.y + 1.0, p.z), Vector3(p.x, at.y - DROP - 0.2, p.z), 1)
	return enemy.get_world_3d().direct_space_state.intersect_ray(q)


## From `at` onto that floor: not too steep, no higher than a slope or a small step takes it.
func _walkable(at: Vector3, hit: Dictionary) -> bool:
	var n: Vector3 = hit.normal
	if n.y < cos(enemy.floor_max_angle) - 0.01:
		return false
	var rise: float = hit.position.y - at.y
	if rise <= STEP_UP:
		return rise >= -DROP
	var flat := Vector2(hit.position.x - at.x, hit.position.z - at.z).length()
	return rise <= STEP_UP + flat * sqrt(1.0 - n.y * n.y) / n.y * 1.2


func _arrives(p: Vector3) -> bool:
	var flat := Vector2(_goal.x - p.x, _goal.z - p.z).length()
	return flat <= maxf(enemy.data.attack_range * 0.8, 1.2) and absf(_goal.y - p.y) < 1.2 and enemy._line_clear(p, _goal)


func _finish(cell: Vector3i) -> void:
	var back := PackedVector3Array()
	while true:
		var node: Array = _seen[cell]
		if node[2] == cell:
			break
		back.append(node[0])
		cell = node[2]
	back.reverse()
	_path = back
	_i = 0
	_end = _goal
	_stop_search()
	if active():
		_skip_ahead()


func _cell_of(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / CELL), roundi(p.z / CELL), roundi(p.y / 2.5))


func _push(cell: Vector3i, p: Vector3, length: float) -> void:
	var b := int((length + p.distance_to(_goal) * 1.2) / 0.5)
	if not _buckets.has(b):
		_buckets[b] = []
	(_buckets[b] as Array).append(cell)
	_lowest = b if _buckets.size() == 1 else mini(_lowest, b)


func _pop() -> Variant:
	while not _buckets.is_empty():
		if _buckets.has(_lowest):
			var list: Array = _buckets[_lowest]
			var cell: Vector3i = list.pop_back()
			if list.is_empty():
				_buckets.erase(_lowest)
			return cell
		_lowest += 1
	return null


# --- Its body -----------------------------------------------------------------------

func _make_shape() -> void:
	if _shape:
		return
	var radius := 0.42
	var height := 2.0
	var c := enemy.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if c and c.shape is CapsuleShape3D:
		radius = (c.shape as CapsuleShape3D).radius * c.global_basis.get_scale().x
		height = (c.shape as CapsuleShape3D).height * c.global_basis.get_scale().y
	_shape = CapsuleShape3D.new()
	_shape.radius = radius + 0.03
	_shape.height = maxf(height - 0.12, _shape.radius * 2.0)
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = _shape
	_query.collision_mask = 1


## Middle of its body standing at `p`, clear of the floor (more so on a slope).
func _body_at(p: Vector3, normal_y: float) -> Vector3:
	return p + Vector3.UP * (_shape.height * 0.5 + 0.12 + _shape.radius * (1.0 / maxf(normal_y, 0.5) - 1.0) * 1.2)
