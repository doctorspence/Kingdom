extends Node3D
## Blackthorn Vale (working name), zone 4 of the open world (levels/realm/realm.gd): the Sallow Mire's east
## track runs straight on into its south gate, with no loading (owner, 2026-12-26 and 2026-12-28: the valley stands
## turned a quarter clockwise in the realm, Net.ZONE_YAW; "south" and the like below are its own directions). Its people, lore, shrines and
## boss are in ENEMIES_AND_LORE_PLAN.md.
##
## The ground is Terrain3D, made for the zone's one spot in the realm (Net.ZONE_ORIGINS) and kept by the realm
## from the start (vale_ground.tscn). Buildings, trees and props come ready-made from vale_scenery.scn and go in a
## few at a time (stream_parts). Both files are made by tools/build_vale.gd: run it again after changing the
## valley's ground, buildings, plants or dressing, or its origin. The test walk (witch_hunter_walk.tscn) builds
## everything afresh and is a map of its own.
##
## Everything here is made in _init, without the scene tree: the realm keeps a copy that never enters it.
##
## Positions are the zone's map metres (x east, y north, 0-360), the same as layout.json;
## in the zone's own metres that is (x - 180, ground, 180 - y).

const ZONE_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
const WEATHER_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_weather.gd")
const NATURE_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_nature.gd")
const SCENERY := "res://levels/witch_hunter/vale_scenery.scn"
const EDGE := 178.0
## Where a jump from another zone puts you: the quiet end of the west track, by its shrine, out of the gate guards' sight.
const WEST_ARRIVAL := [Vector2(6, 132.5), Vector2(8, 130), Vector2(9, 134.5), Vector2(11, 132)]
## Where the arrivals face (east along the track, towards Marshwatch and the town road).
const WEST_LOOK := Vector2(28, 126)
## The four shrines are in source/layout.json ("shrines": node, title, permanent id (never change),
## map x, y and the map point it faces), so the tree planting keeps clear of them too.
const SHRINE_SCENE := preload("res://game/world/shrine.tscn")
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
	# The south gate, the way in from the Sallow Mire: its men watch the road up from the swamp.
	{"node": "GateGuard", "who": "wh_hunter", "count": Vector2(2, 2), "at": Vector2(180.2, 13.5), "look": Vector2(180, 0), "post": "watch"},
	{"node": "GateWallBow", "who": "wh_crossbowman", "at": Vector2(168.5, 4.5), "up": 6.5, "look": Vector2(171, -12)},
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


func _init() -> void:
	_terrain = ZONE_SCRIPT.new()
	_terrain.name = "Terrain"
	_terrain.zone_name = "Blackthorn Vale"
	add_child(_terrain)
	_add_edges()
	# Friends see every enemy: the same spawner every zone has.
	var enemies := Node3D.new()
	enemies.name = "Enemies"
	add_child(enemies)
	var enemy_spawner := MultiplayerSpawner.new()
	enemy_spawner.name = "EnemySpawner"
	enemy_spawner.spawn_path = ^"../Enemies"
	for f in DirAccess.get_files_at(ENEMY_DIR):
		f = f.trim_suffix(".remap")  # exported builds list "x.tscn.remap"
		if f.ends_with(".tscn"):
			enemy_spawner.add_spawnable_scene(ENEMY_DIR + f)
	add_child(enemy_spawner)
	# Where a jump from another zone puts you: the end of the west track.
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
		m.transform = _facing(WEST_ARRIVAL[i], WEST_LOOK, 0.1, true)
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
		shrine.transform = _facing(Vector2(s.x, s.y), Vector2(s.face[0], s.face[1]), 0.0)
	_scenery = NATURE_SCRIPT.new()
	_scenery.name = "Scenery"
	_scenery.set(&"prebuilt", true)
	add_child(_scenery)
	var weather := WEATHER_SCRIPT.new()
	weather.name = "Weather"
	weather.set(&"zone", _terrain)
	add_child(weather)
	_add_grass()
	_add_enemies(enemies)


## The scenery, piece by piece, for the realm to add under "Scenery" over many frames.
func stream_parts() -> Array:
	var whole := (load(SCENERY) as PackedScene).instantiate()
	ZONE_SCRIPT.no_grass = whole.get_meta(&"no_grass", [])
	_scenery.call(&"adopt", whole)
	var parts := []
	var children := whole.get_children()
	children.reverse()  # taken off from the end: from the front, every removal renumbers the rest
	for c in children:
		whole.remove_child(c)
		c.owner = null
		c.set_meta(&"stream_parent", ^"Scenery")
		parts.append(c)
	whole.free()
	parts.reverse()
	return parts


## Walls along the four sides; the realm opens them where a zone next door is loaded.
func _add_edges() -> void:
	for side: Array in [["EdgeN", Vector3(0, 0, -1)], ["EdgeS", Vector3(0, 0, 1)], ["EdgeW", Vector3(-1, 0, 0)], ["EdgeE", Vector3(1, 0, 0)]]:
		var wall := StaticBody3D.new()
		wall.name = side[0]
		wall.position = (side[1] as Vector3) * EDGE + Vector3.UP * 30.0
		wall.add_to_group(&"see_through")
		var shape := CollisionShape3D.new()
		shape.name = "Shape"
		var box := BoxShape3D.new()
		box.size = Vector3(360, 80, 1) if side[1].z != 0.0 else Vector3(1, 80, 360)
		shape.shape = box
		wall.add_child(shape)
		add_child(wall)


## The game's own grass, in moonlit colours (as on the test walk).
func _add_grass() -> void:
	var material: ShaderMaterial = load("res://levels/common/materials/grass.tres").duplicate()
	material.set_shader_parameter("base_color", Color(0.055, 0.09, 0.09))
	material.set_shader_parameter("mid_color", Color(0.12, 0.20, 0.21))
	material.set_shader_parameter("tip_color", Color(0.30, 0.40, 0.42))
	material.set_shader_parameter("dry_color", Color(0.24, 0.20, 0.30))
	var grass := GrassField.new()
	grass.name = "Grass"
	grass.terrain = _terrain
	grass.material = material
	grass.tufts_per_chunk = 200
	grass.view_chunks = 3
	grass.per_update = 1
	grass.patchiness = 0.6
	grass.fine_blades = true
	add_child(grass)
	# The filler grass between the tufts, as in the Tithelands (owner, 2026-12-27), in the same moonlit colours.
	var turf := TurfField.new()
	turf.name = "Turf"
	turf.terrain = _terrain
	turf.leaves = 0
	turf.stones = 0
	turf.grass_look = {&"tip_tint": Color(0.25, 0.35, 0.37), &"dry_tint": Vector3(1.25, 0.95, 1.2)}
	add_child(turf)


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
		sp.transform = _facing(d.at, d.look, up + d.get("lift", 0.0) + 0.1, true)
		var route := PackedVector3Array()
		for q: Vector2 in d.get("patrol", []):
			route.append(sp.transform.affine_inverse() * _world(q, 0.05))
		sp.patrol = route
	_add_arena()
	_lore = LORE_SCRIPT.new()  # (builds itself when it enters the world)
	_lore.name = "Lore"
	_lore.set(&"place", _world)
	_lore.set(&"enemies", enemies)
	add_child(_lore)
	var director := SpawnDirector.new()
	director.name = "SpawnDirector"
	director.enemies_root = enemies
	director.terrain = _terrain
	add_child(director)


## Those who come only at night (the Last Brother) come and go with the valley's own long night.
func _follow_night() -> void:
	var night := DayNight.night_at(global_position)
	var director := get_node_or_null(^"SpawnDirector") as SpawnDirector
	if director == null or not multiplayer.is_server():
		return
	for sp: SpawnPoint in get_node(^"EnemyPosts").get_children():
		if not sp.night_only:
			continue
		sp.spawned = sp.spawned.filter(func(e) -> bool: return is_instance_valid(e) and not e.is_queued_for_deletion())
		if not sp.spawned.is_empty():
			_night_came = true
		if night >= 0.5 and sp.spawned.is_empty():
			if not _night_came:
				director._spawn(sp, sp.table.scenes[0], 0, 1)
				_night_came = true  # once a night, so he stays dead until someone rests
		elif night < 0.5:
			for e: Enemy in sp.spawned:
				if not e.is_fighting():
					e.queue_free()
	if night < 0.5:
		_night_came = false


func _process(delta: float) -> void:
	_night_timer -= delta
	if _night_timer <= 0.0:
		_night_timer = 1.0
		_follow_night()


## The Abbey: the boss's room, the mist in its doorways, and the sealed undercroft.
func _add_arena() -> void:
	var room := BossRoom.new()
	room.name = "AbbeyArena"
	room.size = Vector3(ARENA[1].x, 24.0, ARENA[1].y)
	add_child(room)
	room.position = _world(ARENA[0], 6.0)
	var door := Marker3D.new()  # a death pile waits outside the west door
	door.name = "Door"
	room.add_child(door)
	door.position = _world(Vector2(183.0, 272.6), 0.2) - room.position
	for i in ARENA_GATES.size():
		var g: Array = ARENA_GATES[i]
		var fog := FogGate.new()
		fog.name = "AbbeyMist%d" % (i + 1)
		fog.boss_id = &"enemy_wh_witchfinder"
		fog.width = g[2]
		fog.gate_height = g[3]
		add_child(fog)
		var at := Vector2(g[0], g[1])
		fog.transform = _facing(at, at + (g[4] as Vector2), 0.0, true)
	var seal := StaticBody3D.new()
	seal.name = "SealedUndercroft"
	seal.set_script(preload("res://levels/witch_hunter/sealed_undercroft.gd"))
	add_child(seal)
	seal.position = _world(UNDERCROFT, 0.2)


const LORE_SCRIPT := preload("res://levels/witch_hunter/vale_lore.gd")
var _lore: Node3D
var _terrain: ZoneTerrain
var _scenery: Node3D
var _night_timer := 3.0
var _night_came := false


## A map point (map metres) as a position on the ground in the zone's own metres, `lift` metres up.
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
