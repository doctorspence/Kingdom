class_name SpawnDirector
extends Node
## Host only: fills the zone's spawn points with enemies, and rerolls them when
## anyone rests — except points where a fight is going on or a player is close.
## Enemies go under `enemies_root`, which a MultiplayerSpawner shares with
## everyone.

@export var enemies_root: Node3D
@export var terrain: ZoneTerrain
## Don't reroll points with a player closer than this (meters).
@export var safe_distance := 30.0

## Fill the zone over many frames the first time (the open world, loading it as you walk up).
var spread := false

var _rng := RandomNumberGenerator.new()
var _counter := 0
var _patrols := 0

## The Watcher (watcher.gd): one hunter at most, who comes for a player some minutes after they set out, never in sight.
## (Automated checks run without him: they start the game through a script of their own.)
const HUNTER := "res://game/enemies/watcher.tscn"
const HUNTER_FIRST := Vector2(300.0, 540.0)     # seconds in this zone before the first
const HUNTER_AGAIN := Vector2(1500.0, 2400.0)   # ... and after one has died
const HUNTER_ROBBED := 180.0                    # ... at most, while he has a weapon of yours (whatever your level)
const HUNTER_LEVEL := 4                         # leaves beginners alone
var _hunter_in := 0.0
var _hunter: Node


func _ready() -> void:
	add_to_group(&"spawn_directors")
	_rng.randomize()
	for n in get_parent().get_children():   # friends' games must know him too
		if n is MultiplayerSpawner and enemies_root and n.get_node_or_null(n.spawn_path) == enemies_root:
			(n as MultiplayerSpawner).add_spawnable_scene(HUNTER)
	_hunter_in = _rng.randf_range(HUNTER_FIRST.x, HUNTER_FIRST.y)
	set_process(get_tree().get_script() == null)
	if multiplayer.is_server():
		if spread:
			_populate_spread.call_deferred()
		else:
			populate.call_deferred(true)


## The first filling, one spawn point a frame, those nearest the player first.
func _populate_spread() -> void:
	var near := get_tree().get_first_node_in_group(&"player") as Node3D
	var list := get_tree().get_nodes_in_group(&"spawn_points").filter(func(n: Node) -> bool: return get_parent().is_ancestor_of(n))
	if near:
		var at := near.global_position
		list.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for sp in list:
		if not is_inside_tree():
			return
		if is_instance_valid(sp) and (sp as SpawnPoint).spawned.is_empty():
			populate(true, sp)
			await get_tree().process_frame


## (Re)fill spawn points. `everything` ignores the "fight / nearby" exceptions; `only` = just this one.
func populate(everything := false, only: SpawnPoint = null) -> void:
	if not multiplayer.is_server():
		return
	var players := get_tree().get_nodes_in_group(&"player")
	for n in get_tree().get_nodes_in_group(&"spawn_points"):
		var sp := n as SpawnPoint
		if sp == null or sp.table == null or (only != null and sp != only):
			continue
		# Only this zone's own spawn points (the open world has several zones loaded side by side,
		# each with its own director and Enemies node).
		if not get_parent().is_ancestor_of(sp):
			continue
		var alive: Array[Node] = []
		for e in sp.spawned:
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				alive.append(e)
		sp.spawned = alive
		if not everything and not _can_reset(sp, players):
			continue
		for e in sp.spawned:
			e.queue_free()
		sp.spawned.clear()
		if players.size() < sp.min_players and not everything:
			continue
		if sp.min_players > maxi(players.size(), 1):
			continue
		if sp.night_only and DayNight.night_at(sp.global_position) < 0.5:
			continue
		var scene: PackedScene = null
		var count := 0
		if sp.named_scene and _rng.randf() < sp.named_chance:
			scene = sp.named_scene
			count = 1
		else:
			var r := sp.table.roll(_rng)
			scene = r[0]
			count = r[1]
		if scene == null:
			continue
		for i in count:
			_spawn(sp, scene, i, count)


func _can_reset(sp: SpawnPoint, players: Array) -> bool:
	for e in sp.spawned:
		if is_instance_valid(e) and (e as Enemy).is_fighting():
			return false
	for p in players:
		var limit := sp.reset_distance if sp.reset_distance >= 0.0 else safe_distance
		if (p as Node3D).global_position.distance_to(sp.global_position) < limit:
			return false
	return true


func _spawn(sp: SpawnPoint, scene: PackedScene, index: int, count: int) -> void:
	var e := scene.instantiate() as Enemy
	_counter += 1
	e.name = "%s_%d" % [sp.name, _counter]
	var a := TAU * index / maxf(count, 1)
	var r := sp.radius
	if sp.patrol.is_empty():
		# A group on its post stands close together, a little untidy (it turns to
		# face its middle: EnemyPost). Patrols keep their spacing.
		r = minf(sp.radius, 0.75 + 0.3 * count) * _rng.randf_range(0.85, 1.15)
		a += _rng.randf_range(-0.35, 0.35)
	var turned := enemies_root.global_basis.orthonormalized().inverse() if enemies_root.is_inside_tree() else Basis.IDENTITY  # (a zone may stand turned)
	var off := turned.inverse() * Vector3(cos(a), 0, sin(a)) * (r if count > 1 else 0.0)
	if sp.post.ends_with("watch"):
		# Watchers stand in a line across the way they look, 1.6 m apart.
		var across := (-sp.global_basis.z).cross(Vector3.UP)
		across.y = 0.0
		off = across.normalized() * (index - (count - 1) * 0.5) * 1.6
	var p := sp.global_position + off
	if terrain and sp.snap_to_terrain:
		p.y = terrain.ground_y(p) + 0.05
	e.position = enemies_root.to_local(p) if enemies_root.is_inside_tree() else p
	e.basis = turned * sp.global_basis.orthonormalized()
	if not sp.patrol.is_empty():
		var route := PackedVector3Array()
		for q in sp.patrol:
			route.append(sp.global_transform * q)
		e.patrol_points = route
		if count > 1 and route.size() >= 2:
			# A patrol of several walks the route abreast, about 1.4 m apart, starting
			# side by side at its first point and facing down the road (EnemyPost.patrol).
			if index == 0:
				_patrols += 1
			e.patrol_group = StringName("%s/%d" % [sp.name, _patrols])
			e.patrol_side = (index - (count - 1) * 0.5) * 1.4
			var dir := route[1] - route[0]
			dir.y = 0.0
			if dir.length() > 0.1:
				dir = dir.normalized()
				var q := route[0] + dir.cross(Vector3.UP) * e.patrol_side
				if terrain and sp.snap_to_terrain:
					q.y = terrain.ground_y(q) + 0.05
				e.position = enemies_root.to_local(q) if enemies_root.is_inside_tree() else q
				e.basis = turned * Basis.looking_at(dir, Vector3.UP)
	if sp.post != "auto":
		e.set_meta(&"post_kind", sp.post)
	if sp.post.ends_with("watch"):
		e.set_meta(&"watch_dir", -sp.global_basis.z)
		e.set_meta(&"watch_rail", sp.watch_rail)
	if sp.perch:
		e.set_meta(&"perched", true)
	if sp.wait_for_player > 0.0 and not sp.patrol.is_empty():
		e.set_meta(&"wait_for_player", sp.wait_for_player)
	e.remove_from_group(&"respawn_on_rest")
	enemies_root.add_child(e, true)
	e.remove_from_group(&"respawn_on_rest")  # the director handles these
	e.set_party_size(maxi(get_tree().get_nodes_in_group(&"player").size(), 1))
	sp.spawned.append(e)


## Someone rested: bring the zone back to life.
func on_rest() -> void:
	populate(false)


func _process(delta: float) -> void:
	if not multiplayer.is_server() or enemies_root == null or terrain == null:
		return
	var prey := _hunted()
	if prey == null:
		return
	if is_instance_valid(_hunter):
		if (_hunter as Enemy).state != Enemy.State.DEAD:
			return
		_hunter = null
		_hunter_in = _rng.randf_range(HUNTER_AGAIN.x, HUNTER_AGAIN.y)
	if prey.net_stolen != &"":
		_hunter_in = minf(_hunter_in, HUNTER_ROBBED)
	_hunter_in -= delta
	if _hunter_in <= 0.0:
		_hunter_in = 5.0   # nowhere to put him just now: tries again
		send_hunter(prey)


## Test key (editor and debug builds only): F8 sends him now, whatever your level, and he won't watch for long.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("debug_hunter") or not multiplayer.is_server() or enemies_root == null or terrain == null:
		return
	var prey := _hunted(1)
	if prey:
		var w := send_hunter(prey)
		if w:
			w._patience = 20.0
			Net.system_message("The Watcher has your trail (F8 test key).")


## A player in this zone who is far enough along.
func _hunted(from_level := HUNTER_LEVEL) -> Player:
	var found: Player
	for n in get_tree().get_nodes_in_group(&"player"):
		var p := n as Player
		if p == null or p.is_out_of_fight() or (maxi(p.level(), p.net_level) < from_level and p.net_stolen == &""):
			continue
		var at := terrain.to_zone(p.global_position)
		if terrain.outside(at.x, at.z) < 0.0 and absf(at.y - terrain.height_at(at.x, at.z)) < 12.0:
			if p.net_stolen != &"":
				return p   # he has your weapon: you first
			if found == null:
				found = p   # (not one down in a cave)
	return found


## Host: the Watcher takes up your trail, somewhere out of your sight. Null if there is no such place, or he is about already.
func send_hunter(prey: Player) -> Watcher:
	for n in get_tree().get_nodes_in_group(&"hunters"):
		if (n as Enemy).state != Enemy.State.DEAD:
			return null
	var w := (load(HUNTER) as PackedScene).instantiate() as Watcher
	_counter += 1
	w.name = "Watcher_%d" % _counter
	w.position = enemies_root.to_local(prey.global_position + Vector3.UP * 0.5)
	enemies_root.add_child(w, true)
	w.remove_from_group(&"respawn_on_rest")
	w.set_party_size(maxi(get_tree().get_nodes_in_group(&"player").size(), 1))
	if not w.arrive(prey):
		w.queue_free()
		return null
	_hunter = w
	return w
