extends "res://levels/witch_hunter/witch_hunter_walk.gd"
## Blackthorn Vale (working name), zone 4, as a real zone: the same ground, buildings and
## weather as the test walk, but in Net.ZONES, saved like any zone, and reached on foot.
## You leave the Sallow Mire on its east side and come in here on the valley's west edge
## (owner, 2026-12-20; levels/witch_hunter/ENEMIES_AND_LORE_PLAN.md).
##
## The test walk (witch_hunter_walk.tscn, the debug menu button) is unchanged: nothing
## saved, whole map shown, Page Up / Page Down landmark jumps.
##
## Positions are the zone's map metres (x east, y north, 0-360), the same as layout.json;
## world = (x - 180, ground, 180 - y).

## The way in from the Sallow Mire: the end of the west track, on the valley's west edge.
const WEST_ARRIVAL := [Vector2(6, 132.5), Vector2(8, 130), Vector2(9, 134.5), Vector2(11, 132)]
## Where the arrivals face (east along the track, towards Marshwatch and the town road).
const WEST_LOOK := Vector2(28, 126)
## The way back: a box across the track's end at the west edge.
const WEST_EXIT := Vector2(2.2, 133)
## The four shrines are in source/layout.json ("shrines": node, title, permanent id (never change),
## map x, y and the map point it faces), so the tree planting keeps clear of them too.
const SHRINE_SCENE := preload("res://game/world/shrine.tscn")
const EXIT_SCRIPT := preload("res://game/world/zone_exit.gd")
## Every enemy the game has (joining friends need the list).
const ENEMY_DIR := "res://game/enemies/"
## Who stands where (ENEMIES_AND_LORE_PLAN.md section 4). Map metres; "look" is the map point they
## face. up: metres over the ground, for a man posted on a wall, gallery or stair (he stays there).
## patrol: map points walked in turn. chance: how often anyone is there at all (rares; rolled again at each rest). Nobody can see the arrival or a shrine from his post.
## The Abbey church is the Witchfinder's arena (map metres: centre, size).
const ARENA := [Vector2(210.0, 273.0), Vector2(49.0, 24.0)]
## Its four ways in, shut by mist while he fights: map x, y, width, height, the way in (map direction).
const ARENA_GATES := [
	[187.5, 273.0, 3.4, 6.1, Vector2(1, 0)], [214.0, 278.1, 2.6, 4.9, Vector2(0, -1)],
	[203.25, 264.0, 2.2, 4.4, Vector2(0, 1)], [223.5, 262.9, 2.4, 4.8, Vector2(0, 1)],
]
## The sealed way down to the undercroft, before the high altar; his death opens it.
const UNDERCROFT := Vector2(229.4, 273.0)

const POSTS := [
	# Southern Exit: the far gate, held from the inside.
	{"node": "GateGuard", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(180.2, 13.5), "look": Vector2(178, 30), "post": "watch"},
	{"node": "GateWallBow", "who": "wh_crossbowman", "at": Vector2(168.5, 4.5), "up": 6.5, "look": Vector2(174, 30)},
	# Marshwatch: the watch over the west track and the mire road.
	{"node": "MarshYard", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(36.5, 100.5), "look": Vector2(46, 94)},
	{"node": "MarshRoad", "who": "wh_hunter", "at": Vector2(47.5, 95.5), "look": Vector2(56, 90), "post": "watch"},
	{"node": "MarshBowTrack", "who": "wh_crossbowman", "at": Vector2(31.0, 110.6), "up": 3.2, "look": Vector2(50, 114)},
	{"node": "MarshBowRoad", "who": "wh_crossbowman", "at": Vector2(25.6, 104.2), "up": 3.2, "look": Vector2(40, 88)},
	# The hunters' town.
	{"node": "TownGate", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(110.8, 143), "look": Vector2(112, 125), "post": "watch"},
	{"node": "TownPyre", "who": "wh_hunter", "count": Vector2(1, 2), "at": Vector2(97, 184), "look": Vector2(93, 188.5)},
	# The mini boss: the town's Headsman, leaning on his axe by the pyre where the track comes in.
	{"node": "TownHeadsman", "who": "headsman", "at": Vector2(101, 183.5), "look": Vector2(105, 172), "post": "watch"},
	{"node": "TownHall", "who": "wh_hunter", "count": Vector2(1, 2), "at": Vector2(116, 185.6), "look": Vector2(112, 172), "post": "watch"},
	{"node": "TownPatrol", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(108, 171), "look": Vector2(110, 167),
			"patrol": [Vector2(108, 171), Vector2(113, 164), Vector2(118, 158), Vector2(127, 154), Vector2(135, 156)]},
	{"node": "TownStairBow", "who": "wh_crossbowman", "at": Vector2(136, 164.3), "up": 3.95, "look": Vector2(126, 156)},
	{"node": "TownSquareBow", "who": "wh_crossbowman", "at": Vector2(108.3, 184), "look": Vector2(105, 172), "post": "watch"},
	# The chapter's other men: feeding the pyre, by the Hall's bell, out with the hounds.
	{"node": "TownKeepers", "who": "wh_pyre_keeper", "count": Vector2(2, 2), "at": Vector2(91.2, 185.2), "look": Vector2(93, 188.5), "post": "watch"},
	{"node": "TownBell", "who": "wh_bellringer", "at": Vector2(119.5, 183.4), "look": Vector2(112, 172), "post": "watch"},
	{"node": "MarshHandler", "who": "wh_handler", "at": Vector2(49.5, 103.4), "look": Vector2(62, 100), "post": "watch"},
	{"node": "MarshHounds", "who": "wh_hound", "count": Vector2(2, 2), "at": Vector2(52, 105.5), "look": Vector2(62, 102), "post": "watch"},
	# The Drowned Mire: the dead lie in the pools until you are 7 m away; the coven's fire on the far bank.
	{"node": "MireBoardwalk", "who": "vale_drowned", "count": Vector2(1, 2), "at": Vector2(44, 203.4), "look": Vector2(46, 208)},
	{"node": "MirePool", "who": "vale_drowned", "count": Vector2(1, 2), "at": Vector2(42.5, 183), "look": Vector2(52, 186)},
	{"node": "MireBoat", "who": "vale_drowned", "at": Vector2(51, 174), "look": Vector2(58, 178)},
	{"node": "MireNorthPool", "who": "vale_drowned", "at": Vector2(18, 203.5), "look": Vector2(26, 200)},
	{"node": "MireCoven", "who": "vale_witch", "count": Vector2(2, 3), "at": Vector2(12.5, 197), "look": Vector2(26, 196), "post": "watch"},
	{"node": "MireBrute", "who": "vale_brute", "chance": 0.12, "at": Vector2(24, 180), "look": Vector2(34, 186)},
	# The Blackwood: witches in the moonlight, their hounds running between.
	{"node": "WoodCircle", "who": "vale_witch", "count": Vector2(2, 3), "at": Vector2(326.5, 208.5), "look": Vector2(314, 212), "post": "watch"},
	{"node": "WoodClearing", "who": "vale_witch", "count": Vector2(2, 2), "at": Vector2(293, 246), "look": Vector2(300, 238), "post": "watch"},
	{"node": "WoodPack", "who": "vale_hound", "count": Vector2(2, 3), "at": Vector2(299, 226), "look": Vector2(307, 222),
			"patrol": [Vector2(299, 226), Vector2(308, 220), Vector2(318, 227), Vector2(313, 236), Vector2(302, 233)]},
	{"node": "WoodDeepPack", "who": "vale_hound", "count": Vector2(2, 3), "at": Vector2(322, 254), "look": Vector2(312, 250)},
	# The deepest clearing: the Coven Mother, always there. She calls hounds at half health.
	{"node": "CovenMother", "who": "vale_mother", "at": Vector2(307, 262), "look": Vector2(300, 250), "post": "watch"},
	# The Hollow: hounds at the water.
	{"node": "HollowPack", "who": "vale_hound", "count": Vector2(3, 3), "at": Vector2(205, 110), "look": Vector2(208, 104), "post": "watch"},
	# The Witchfinder, under the bell tower, between the nave and the sealed way down.
	{"node": "Witchfinder", "who": "wh_witchfinder", "at": Vector2(224.5, 273), "look": Vector2(200, 273), "lift": 0.25, "post": "watch"},
	# The rare lords: 12% each time the zone fills.
	{"node": "HallInquisitor", "who": "wh_inquisitor", "chance": 0.12, "at": Vector2(113.0, 182.5), "look": Vector2(110, 172), "post": "watch"},
	{"node": "KeepTemplar", "who": "wh_templar", "chance": 0.12, "at": Vector2(306, 316), "look": Vector2(296, 306), "post": "watch"},
	# The Old Keep: the "scholars" among what the hunters seized, and two hunters who make sure nobody asks.
	{"node": "KeepReaders", "who": "wh_acolyte", "count": Vector2(3, 3), "at": Vector2(309, 320), "look": Vector2(303, 314)},
	{"node": "KeepGuard", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(299, 312), "look": Vector2(290, 300), "post": "watch"},
	# Cemetery Hill: burying the burned in the unmarked corner.
	{"node": "GraveDiggers", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(168.5, 227.5), "look": Vector2(165.5, 228)},
	{"node": "GraveKeeper", "who": "wh_pyre_keeper", "at": Vector2(173.5, 226.5), "look": Vector2(168, 228), "post": "watch"},
	# The ridge: the hunters' war camp, and the tower that watches the valley.
	{"node": "CampFire", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(45.5, 277), "look": Vector2(43.5, 275)},
	{"node": "CampFireEast", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(65.5, 275.5), "look": Vector2(67.5, 273)},
	{"node": "CampPlatformBow", "who": "wh_crossbowman", "at": Vector2(34.5, 271), "up": 5.5, "look": Vector2(40, 255)},
	{"node": "RidgeBow", "who": "wh_crossbowman", "at": Vector2(90, 322), "look": Vector2(95, 305), "post": "watch"},
	{"node": "RidgeHandler", "who": "wh_handler", "at": Vector2(80, 319), "look": Vector2(80, 305), "post": "watch"},
	{"node": "RidgeHounds", "who": "wh_hound", "count": Vector2(2, 2), "at": Vector2(83, 316), "look": Vector2(84, 304), "post": "watch"},
	# The Forgotten Monastery: raiders come for whatever the monks left.
	# At night the bell tower's last monk walks at its foot (vale_lore.gd rings the bell).
	{"node": "LastBrother", "who": "vale_brother", "at": Vector2(289.5, 95.2), "look": Vector2(290, 86), "night": true},
	{"node": "MonkRaiders", "who": "vale_raider", "count": Vector2(2, 3), "at": Vector2(299.2, 105), "look": Vector2(303, 105)},
	# Blackthorn Abbey: the hunters on its walls and in its forecourt.
	{"node": "AbbeyGate", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(225.5, 248.5), "look": Vector2(222, 238), "post": "watch"},
	{"node": "AbbeyYard", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(206, 256), "look": Vector2(204, 244), "post": "watch"},
]


func _enter_tree() -> void:
	pass  # a real zone: saving stays on and Net.world_scene is already this map


func _exit_tree() -> void:
	DayNight.night = 0.0


func _is_test() -> bool:
	return false


func _spawn_at() -> Vector3:
	return _world(WEST_ARRIVAL[0], 0.1)


func _add_zone_nodes(zone: ZoneTerrain) -> void:
	zone.zone_name = "Blackthorn Vale"
	_terrain = zone
	# Friends see every character and enemy: the same spawners every zone has.
	var players := MultiplayerSpawner.new()
	players.name = "PlayerSpawner"
	add_child(players)
	players.spawn_path = players.get_path_to(_players)
	players.add_spawnable_scene("res://game/player/player.tscn")
	var enemies := Node3D.new()
	enemies.name = "Enemies"
	add_child(enemies)
	var enemy_spawner := MultiplayerSpawner.new()
	enemy_spawner.name = "EnemySpawner"
	add_child(enemy_spawner)
	enemy_spawner.spawn_path = enemy_spawner.get_path_to(enemies)
	for f in DirAccess.get_files_at(ENEMY_DIR):
		f = f.trim_suffix(".remap")  # exported builds list "x.tscn.remap"
		if f.ends_with(".tscn"):
			enemy_spawner.add_spawnable_scene(ENEMY_DIR + f)
	# Arriving from the Sallow Mire.
	var arrivals := Node3D.new()
	arrivals.name = "Arrivals"
	add_child(arrivals)
	var from_mire := Node3D.new()
	from_mire.name = "from_sallow_mire"
	arrivals.add_child(from_mire)
	for i in WEST_ARRIVAL.size():
		var m := Marker3D.new()
		m.name = "A%d" % i
		from_mire.add_child(m)
		m.global_transform = _facing(WEST_ARRIVAL[i], WEST_LOOK, 0.1, true)
	# The way back west.
	var exits := Node3D.new()
	exits.name = "Exits"
	add_child(exits)
	var back := Node3D.new()
	back.name = "ToSallowMire"
	back.set_script(EXIT_SCRIPT)
	back.set(&"to_zone", "sallow_mire")
	back.set(&"arrival", "from_witch_hunter")
	back.set(&"place_name", "The Sallow Mire")
	back.set(&"size", Vector3(4, 5, 10))
	back.set(&"gather_time", 1.0)
	exits.add_child(back)
	back.global_position = _world(WEST_EXIT, 0.0)
	# The shrines.
	var places := Node3D.new()
	places.name = "Places"
	add_child(places)
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ZONE_SCRIPT.DIR + "layout.json"))
	for s: Dictionary in layout.get("shrines", []):
		var shrine := SHRINE_SCENE.instantiate()
		shrine.name = s.node
		shrine.set(&"shrine_name", s.title)
		shrine.set(&"shrine_id", StringName(s.id))
		places.add_child(shrine)
		shrine.global_transform = _facing(Vector2(s.x, s.y), Vector2(s.face[0], s.face[1]), 0.0)
	_add_enemies(enemies)


## The spawn points, and the director that fills them (on the host, and again when someone rests).
func _add_enemies(enemies: Node3D) -> void:
	var points := Node3D.new()
	points.name = "EnemyPosts"
	add_child(points)
	for d: Dictionary in POSTS:
		var sp := SpawnPoint.new()
		sp.name = d.node
		var table := SpawnTable.new()
		table.scenes = [load(ENEMY_DIR + String(d.who) + ".tscn")] as Array[PackedScene]
		table.weights = PackedFloat32Array([1.0])
		table.counts = PackedVector2Array([d.get("count", Vector2(1, 1))])
		if d.has("chance"):
			table.scenes.append(null)
			table.weights = PackedFloat32Array([d.chance, 1.0 - d.chance])
		sp.table = table
		sp.radius = 2.0
		sp.night_only = d.get("night", false)
		sp.post = d.get("post", "auto")
		var up: float = d.get("up", 0.0)
		if up > 0.0 or d.has("lift"):  # "lift": on a built floor, a little above the land
			sp.perch = up > 0.0
			sp.snap_to_terrain = false
		points.add_child(sp)
		sp.global_transform = _facing(d.at, d.look, up + d.get("lift", 0.0) + 0.1, true)
		var route := PackedVector3Array()
		for q: Vector2 in d.get("patrol", []):
			route.append(sp.global_transform.affine_inverse() * _world(q, 0.05))
		sp.patrol = route
	_add_arena()
	_lore = LORE_SCRIPT.new()
	_lore.name = "Lore"
	_lore.set(&"place", _world)
	_lore.set(&"enemies", enemies)
	add_child(_lore)
	_lore.call(&"build")
	_follow_time()
	var director := SpawnDirector.new()
	director.name = "SpawnDirector"
	director.enemies_root = enemies
	director.terrain = _terrain
	add_child(director)
	var sleep := EnemySleep.new()
	sleep.name = "EnemySleep"
	add_child(sleep)


## The valley's own time of day (witch_hunter_weather.gd) is what the rest of the game reads as night:
## hunters on watch hold up torches, the ridge camp sleeps by its fire, the coven hits harder. The other
## zones' night also halves how far enemies see; not here: these men hunt in the dark.
func _follow_time() -> void:
	var sky := get_node_or_null(^"Weather")
	var night: float = sky.get(&"night_amount") if sky else 1.0
	if is_equal_approx(night, DayNight.night):
		return
	DayNight.night = night
	var director := get_node_or_null(^"SpawnDirector") as SpawnDirector
	if director == null or not multiplayer.is_server():
		return
	for sp: SpawnPoint in get_node(^"EnemyPosts").get_children():
		if not sp.night_only:
			continue
		sp.spawned = sp.spawned.filter(func(e) -> bool: return is_instance_valid(e) and not e.is_queued_for_deletion())
		if night >= 0.5 and sp.spawned.is_empty():
			director._spawn(sp, sp.table.scenes[0], 0, 1)
		elif night < 0.5:
			for e: Enemy in sp.spawned:
				if not e.is_fighting():
					e.queue_free()


func _process(delta: float) -> void:
	super(delta)
	if _terrain:
		_follow_time()


## The Abbey: the boss's room, the mist in its doorways, and the sealed undercroft.
func _add_arena() -> void:
	var room := BossRoom.new()
	room.name = "AbbeyArena"
	room.size = Vector3(ARENA[1].x, 24.0, ARENA[1].y)
	add_child(room)
	room.global_position = _world(ARENA[0], 6.0)
	var door := Marker3D.new()  # a death pile waits outside the west door
	door.name = "Door"
	room.add_child(door)
	door.global_position = _world(Vector2(183.0, 272.6), 0.2)
	for i in ARENA_GATES.size():
		var g: Array = ARENA_GATES[i]
		var fog := FogGate.new()
		fog.name = "AbbeyMist%d" % (i + 1)
		fog.boss_id = &"enemy_wh_witchfinder"
		fog.width = g[2]
		fog.gate_height = g[3]
		add_child(fog)
		var at := Vector2(g[0], g[1])
		fog.global_transform = _facing(at, at + (g[4] as Vector2), 0.0, true)
	var seal := StaticBody3D.new()
	seal.name = "SealedUndercroft"
	seal.set_script(preload("res://levels/witch_hunter/sealed_undercroft.gd"))
	add_child(seal)
	seal.global_position = _world(UNDERCROFT, 0.2)


const LORE_SCRIPT := preload("res://levels/witch_hunter/vale_lore.gd")
var _lore: Node3D
var _terrain: ZoneTerrain


## A map point (map metres) as a world position on the ground, `lift` metres up.
func _world(p: Vector2, lift: float) -> Vector3:
	var x := p.x - 180.0
	var z := 180.0 - p.y
	return Vector3(x, _terrain.height_at(x, z) + lift, z)


## Standing at `p`, facing `look`: its +Z towards it (a shrine's front), or its -Z when
## `forward` (a character's, so an arrival marker faces where you'll walk).
func _facing(p: Vector2, look: Vector2, lift: float, forward := false) -> Transform3D:
	var at := _world(p, lift)
	var to := _world(look, lift)
	var yaw := atan2(to.x - at.x, to.z - at.z) + (PI if forward else 0.0)
	return Transform3D(Basis(Vector3.UP, yaw), at)
