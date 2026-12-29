extends SceneTree
## Builds the zone maps of CASTLE_SWAMP_PLAN.md: levels/highcrown/highcrown.tscn and
## levels/sallow_mire/sallow_mire.tscn, plus their spawn tables (data/spawns/spawn_hc_*.tres,
## spawn_sm_*.tres). Everything the scenes hold comes from the layout and land scripts and
## the lists below, so run this again after changing them:
##   Godot_console --headless --path . --script res://tools/make_zone_scenes.gd [-- highcrown|sallow_mire]
## The scenes reuse the Tithelands' systems (SculptedTerrain, DayNight, GameSession, Hud,
## SpawnDirector, scatter nodes); the walls are built at run time by CastleWorks.

const EN := "res://game/enemies/"
const SP := "res://data/spawns/"
## Metres left off a zone's sides (ZoneTerrain.trim_*) and, where it isn't 5, how far inside the edge its wall stands.
const TRIMS := {"highcrown": {"north": 112.0, "south": 36.0}, "sallow_mire": {"south": 60.0, "east": 68.0}}
const TRIM_WALL := {"sallow_mireeast": 2.0}

var _root: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := Array(OS.get_cmdline_user_args())
	if only.is_empty() or only.has("highcrown"):
		_highcrown()
	if only.is_empty() or only.has("sallow_mire"):
		if ResourceLoader.exists("res://levels/sallow_mire/sallow_mire_land.gd"):
			_sallow_mire()
	print("zone scenes made")
	quit()


# ---- Highcrown ----------------------------------------------------------------------

func _highcrown() -> void:
	# Every position comes from the layout (layout v3): shrines, arrivals, exits, bosses, doors,
	# chests and the enemy packs ("Encounter design" in HIGHCROWN_FORTRESS_PLAN.md).
	var L: Script = load("res://levels/highcrown/highcrown_layout.gd")
	var tables := {
		"spawn_hc_odo": [["hc_odo_vane", 1.0, 1, 1]],
		"spawn_hc_aldous": [["hc_aldous_grey", 1.0, 1, 1]],
		"spawn_hc_aubrecht": [["hc_aubrecht", 1.0, 1, 1]],
		"spawn_hc_vigil_knight": [["hc_vigil_knight", 1.0, 1, 1]],
	}
	# One table per kind and count ("spawn_hc_<kind>_<n>"): a pack is several spawn points
	# side by side, one per kind, so its make-up is always the same.
	for p: Array in L.PACKS:
		for m: Array in p[4]:
			var key := "spawn_hc_%s_%d" % [m[0], m[1]]
			if not tables.has(key) and not String(m[0]).begins_with("hc_"):
				tables[key] = [[m[0], 1.0, m[1], m[1]]]
	_tables(tables)
	var r := _begin("Highcrown", "highcrown", "Highcrown", 460.0, "res://levels/highcrown/highcrown_land.gd")
	var places: Node3D = r.places
	var castle := Node3D.new()
	castle.name = "Castle"
	castle.set_script(load("res://game/world/castle_works.gd"))
	castle.set(&"layout", L)
	castle.set(&"terrain", r.terrain)
	_add(_root, castle)
	# The furniture, torches and glow stones of the castle (the environment agent's file): it
	# reads the same layout and builds after CastleWorks (it asks it where the stairwells are).
	var dressing := Node3D.new()
	dressing.name = "Dressing"
	dressing.set_script(load("res://game/world/castle_dressing.gd"))
	dressing.set(&"layout", L)
	dressing.set(&"terrain", r.terrain)
	dressing.set(&"works", castle)
	_add(_root, dressing)
	# The open yards between the buildings, and the painted ground they stand on.
	var yards := Node3D.new()
	yards.name = "Yards"
	yards.set_script(load("res://levels/highcrown/highcrown_yards.gd"))
	yards.set(&"layout", L)
	yards.set(&"terrain", r.terrain)
	yards.set(&"works", castle)
	_add(_root, yards)
	# The war camp in front of the walls.
	var camp := Node3D.new()
	camp.name = "SiegeCamp"
	camp.set_script(load("res://levels/highcrown/highcrown_siege.gd"))
	camp.set(&"layout", L)
	camp.set(&"terrain", r.terrain)
	camp.set(&"works", castle)
	_add(_root, camp)
	r.terrain.set(&"material", load("res://levels/highcrown/highcrown_ground.tres"))

	# Shrines (the depths' one is underground, so not snapped to the ground).
	for s: Array in L.SHRINES:
		if is_nan(float(s[6])):
			_shrine(places, s[0], s[1], s[2], Vector3(s[3], 0, s[4]), s[5])
		else:
			var deep := _instance("res://game/world/shrine.tscn", _root, s[0], Vector3(s[3], s[6], s[4]), s[5])
			deep.set(&"shrine_name", s[1])
			deep.set(&"shrine_id", s[2])

	var arrive: Array = []
	for p: Vector2 in L.ARRIVE_TITHELANDS:
		arrive.append(Vector3(p.x, 0, p.y))
	_markers(r.spawn_points, "Spawn", arrive, L.ARRIVE_TITHELANDS_YAW)
	var arrivals := _arrivals()
	_markers(_arrival(arrivals, "from_tithelands", r.terrain), "A", arrive, L.ARRIVE_TITHELANDS_YAW)
	var mire: Array = []
	for p: Vector2 in L.ARRIVE_MIRE:
		mire.append(Vector3(p.x, 0, p.y))
	_markers(_arrival(arrivals, "from_sallow_mire", r.terrain), "A", mire, 0.0)
	for e: Array in L.EXITS:
		_exit(e[0], e[1], e[2], e[3], Vector3(e[4], 0, e[5]), e[6], r.terrain)

	# Bosses: arena, fog gate (its -Z side is the arena), gates that open when a boss dies.
	for b: Array in L.BOSS_ROOMS:
		_boss_room(b[0], b[1], b[2], b[3])
	for f: Array in L.FOG_GATES:
		_fog_gate(f[0], f[1], f[2], f[3], f[4], float(f[5]) if f.size() > 5 else 0.0)
	# Shortcuts opened by hand from their far side (-Z): the Rule Gate from the inner castle,
	# the hidden passage's door into the bailey from the passage.
	for g: Array in L.GATE_DOORS:
		_gate_door(g[0], g[1], g[2], g[3], g[4], g[5], float(g[6]) if g.size() > 6 else 0.0)
	# Levers (K11): they set a world flag.
	for lv: Array in L.get(&"LEVERS"):
		var lever := Node3D.new()
		lever.name = lv[0]
		lever.set_script(load("res://game/world/world_lever.gd"))
		lever.set(&"flag", lv[3])
		lever.set(&"prompt", lv[4])
		lever.position = lv[1]
		lever.rotation.y = deg_to_rad(float(lv[2]))
		_add(_root, lever)
	# Secret walls: pushed open by hand. Item 0 is the noble wing's, turned to span its doorway.
	for s: Array in L.SECRET_WALLS:
		_secret_wall(s[0], s[1], s[2], s[3], s[4], float(s[5]))

	# Treasure.
	var loot := {"named": load("res://data/loot/loot_zone_named.tres"), "elite": load("res://data/loot/loot_highcrown_elite.tres"),
		"censor": load("res://data/loot/loot_hc_censor.tres"), "ossuary": load("res://data/loot/loot_hc_ossuary.tres"), "gaol": load("res://data/loot/loot_hc_gaol.tres")}
	for c: Array in L.CHESTS:
		var ch := Node3D.new()
		ch.name = c[0]
		ch.set_script(load("res://game/world/loot_chest.gd"))
		ch.set(&"table", loot[c[2]])
		ch.set(&"chest_name", c[3])
		ch.position = c[1]
		ch.rotation.y = deg_to_rad(c[4])
		_add(_root, ch)

	# Enemies: the packs of the layout. [name, x, z, options, members [kind, count, dx, dz]].
	# Options for the whole pack: "y" (a fixed height: walls, the depths), "perch" (never
	# moves: crossbowmen on walls and towers), "post"/"yaw" (keeps watch that way), "patrol"
	# (points relative to the pack), "radius", "named"/"named_chance" (a rare that can replace
	# the pack's first member), "min_players". A member can override "y"/"perch"/"yaw".
	var list: Array = []
	for p: Array in L.PACKS:
		var o: Dictionary = p[3]
		var members: Array = p[4]
		for i in members.size():
			var m: Array = members[i]
			var mo: Dictionary = o.duplicate()
			if m.size() > 4:
				mo.merge(m[4], true)
			if i > 0:
				mo.erase("named")
			if mo.has("named"):
				mo.named = load(EN + String(mo.named) + ".tscn")
			if mo.has("patrol"):
				var pts := PackedVector3Array()
				for q: Vector2 in mo.patrol:
					pts.append(Vector3(q.x - float(m[2]), 0, q.y - float(m[3])))
				mo.patrol = pts
			var table := ("spawn_" + String(m[0])) if String(m[0]).begins_with("hc_") else "spawn_hc_%s_%d" % [m[0], m[1]]
			if String(m[0]) == "hc_odo_vane":
				table = "spawn_hc_odo"
			elif String(m[0]) == "hc_aldous_grey":
				table = "spawn_hc_aldous"
			elif String(m[0]) == "hc_aubrecht":
				table = "spawn_hc_aubrecht"
			if not mo.has("radius"):
				mo.radius = 0.5 if m[1] == 1 else 1.6
			list.append(["%s%s" % [p[0], "" if i == 0 else "_%d" % i], float(p[1]) + float(m[2]), float(p[2]) + float(m[3]), table, mo])
	_spawns(r.spawns, list)
	_save_scene("res://levels/highcrown/highcrown.tscn")


func _boss_room(name_: String, center: Vector3, size: Vector3, door: Vector3) -> void:
	var b := Node3D.new()
	b.name = name_
	b.set_script(load("res://game/world/boss_room.gd"))
	b.set(&"size", size)
	b.position = center
	_add(_root, b)
	var m := Marker3D.new()
	m.name = "Door"
	m.position = door - center
	_add(b, m)


func _fog_gate(name_: String, boss_id: StringName, pos: Vector3, width: float, height: float, yaw := 0.0) -> void:
	var f := StaticBody3D.new()
	f.name = name_
	f.set_script(load("res://game/world/fog_gate.gd"))
	f.set(&"boss_id", boss_id)
	f.set(&"width", width)
	f.set(&"gate_height", height)
	f.position = pos
	f.rotation.y = deg_to_rad(yaw)
	_add(_root, f)


## A ShortcutGate: opens by hand from its -Z side, or (with a flag) when that flag turns on.
func _gate_door(name_: String, pos: Vector3, width: float, height: float, id: StringName, flag: StringName, yaw := 0.0) -> void:
	var g := StaticBody3D.new()
	g.name = name_
	g.set_script(load("res://game/world/shortcut_gate.gd"))
	g.set(&"gate_id", id)
	g.set(&"width", width)
	g.set(&"gate_height", height)
	if flag != &"":
		g.set(&"open_flag", flag)
	g.position = pos
	g.rotation.y = deg_to_rad(yaw)
	_add(_root, g)


## A SecretWall: its slab spans `width` along local z at yaw 0, so yaw 90 spans x.
func _secret_wall(name_: String, id: StringName, pos: Vector3, width: float, height: float, yaw: float) -> void:
	var sw := StaticBody3D.new()
	sw.name = name_
	sw.set_script(load("res://game/world/secret_wall.gd"))
	sw.set(&"wall_id", id)
	sw.set(&"width", width)
	sw.set(&"wall_height", height)
	sw.position = pos
	sw.rotation.y = deg_to_rad(yaw)
	_add(_root, sw)


# ---- the Sallow Mire ------------------------------------------------------------------

func _sallow_mire() -> void:
	var land: Script = load("res://levels/sallow_mire/sallow_mire_land.gd")
	_tables({
		"spawn_sm_drowned": [["drowned", 1.0, 2, 3]],
		"spawn_sm_hounds": [["mire_hound", 1.0, 2, 3]],
		"spawn_sm_witch": [["mire_witch", 1.0, 1, 2]],
		"spawn_sm_brute": [["bog_brute", 1.0, 1, 1]],
		"spawn_sm_mixed": [["drowned", 0.5, 1, 2], ["mire_witch", 0.3, 1, 1], ["mire_hound", 0.2, 2, 2]],
		"spawn_sm_lantern": [["bog_lantern", 1.0, 1, 1]],
		# A Dark Ages war band camped in the mire: tier 1 Raiders and Shamans.
		"spawn_sm_raiders": [["da_raider", 0.6, 2, 3], ["da_shaman", 0.4, 1, 2]],
		"spawn_sm_warband": [["da_raider", 0.5, 2, 2], ["da_shaman", 0.25, 1, 1], ["mire_hound", 0.25, 2, 2]],
	})
	var t2 := func(id: String) -> PackedScene: return load(EN + id + ".tscn")
	# A murkier, greener copy of the Tithelands' air.
	var env: Environment = load("res://levels/common/tithelands_env.tres").duplicate()
	env.fog_light_color = Color(0.17, 0.21, 0.18)
	env.fog_density *= 1.6
	env.volumetric_fog_density *= 1.7
	env.volumetric_fog_albedo = Color(0.55, 0.62, 0.52)
	DirAccess.make_dir_recursive_absolute("res://levels/sallow_mire")
	ResourceSaver.save(env, "res://levels/sallow_mire/mire_env.tres")
	_plant_layers = [
		["Shrubs", "undergrowth", ["shrub_02", "shrub_03"], 3.5, 317, false],
		["Ferns", "ferns", ["fern_02"], 2.5, 41, false],
		["Weeds", "weeds", ["nettle_plant", "weed_plant_02"], 3.0, 91, false],
		["Deadwood", "deadwood", ["tree_stump_01", "tree_stump_02", "dead_tree_trunk", "dry_branches_medium_01"], 6.0, 13, false],
		["Fungi", "fungi", ["plant:fungi"], 3.0, 160, false],
	]
	var r := _begin("SallowMire", "sallow_mire", "The Sallow Mire", 400.0, "res://levels/sallow_mire/sallow_mire_land.gd",
			"res://levels/sallow_mire/mire_env.tres")
	var woods := _root.get_node(^"Woods")
	woods.set(&"spacing", 5.0)
	woods.set(&"max_slope", 1.2)
	var places: Node3D = r.places
	var house_scenes := {
		"burned": "res://levels/tithelands/props/burned_cottage.tscn",
		"cottage": "res://levels/tithelands/props/cottage.tscn",
	}
	var i := 0
	for hs: Array in land.HOUSES:
		var n := _instance(house_scenes[hs[0]], places, "House%d" % i, Vector3(hs[1], 0, hs[2]), hs[3])
		n.set_meta("y_offset", -float(hs[4]))  # sunk into the mire
		n.rotation.x = deg_to_rad(sin(i * 2.3) * 3.0)
		n.rotation.z = deg_to_rad(cos(i * 1.7) * 3.0)
		i += 1
	for pc: Array in land.PIECES:
		var n := _instance(pc[0], places, String(pc[0]).get_file().get_basename().to_pascal_case(), Vector3(pc[1], 0, pc[2]), pc[3])
		n.set_meta("y_offset", -float(pc[4]))
	_shrine(places, "StairfootShrine", "Stairfoot Shrine", &"sm_stairfoot", Vector3(8, 0, 96), 180.0)
	_shrine(places, "HamletShrine", "Drowned Hamlet Shrine", &"sm_hamlet", Vector3(-80, 0, 44), 90.0)
	_shrine(places, "ChapelShrine", "Chapel Shrine", &"sm_chapel", Vector3(-6, 0, -94), 200.0)
	# The standing water: one sheet over the whole basin; the pools are where the ground dips under it.
	var water := MeshInstance3D.new()
	water.name = "Pools"
	var pm := PlaneMesh.new()
	pm.size = Vector2(332, 340)  # the playable ground (the zone's south and east sides are trimmed)
	pm.subdivide_width = 40
	pm.subdivide_depth = 40
	water.mesh = pm
	water.material_override = load("res://levels/common/materials/water.tres")
	water.position = Vector3(-34, land.WATER, -30)
	_add(_root, water)

	_markers(r.spawn_points, "Spawn", [Vector3(0, 0, 136), Vector3(-3, 0, 134), Vector3(3, 0, 134), Vector3(0, 0, 132)], 0.0)
	var arrivals := _arrivals()
	_markers(_arrival(arrivals, "from_highcrown", r.terrain), "A", [Vector3(0, 0, 136), Vector3(-3, 0, 134), Vector3(3, 0, 134), Vector3(0, 0, 132)], 0.0)
	_exit("ToHighcrown", "highcrown", "from_sallow_mire", "Highcrown (the back slope)", Vector3(0, 0, 133), Vector3(8, 5, 4), r.terrain)  # at the south edge
	# Blackthorn Vale (zone 4) lies east: the east track climbs out through a cut in the rim (owner, 2026-12-20).
	_markers(_arrival(arrivals, "from_witch_hunter", r.terrain), "A", [Vector3(126, 0, -40.5), Vector3(124, 0, -38), Vector3(123, 0, -40), Vector3(121, 0, -35)], 90.0)
	_exit("ToBlackthornVale", "witch_hunter", "from_sallow_mire", "Blackthorn Vale", Vector3(129, 0, -41), Vector3(4, 5, 10), r.terrain)  # at the east edge
	_root.get_node(^"Exits/ToBlackthornVale").set(&"gather_time", 1.0)
	var marks := Node3D.new()
	marks.name = "ValeWaymarks"
	marks.set_script(load("res://levels/sallow_mire/vale_waymarks.gd"))
	marks.set(&"terrain", r.terrain)
	_add(_root, marks)
	var weir := Node3D.new()
	weir.name = "Wickweir"
	weir.set_script(load("res://levels/sallow_mire/wickweir/weir.gd"))
	_add(_root, weir)

	var fort := Node3D.new()
	fort.name = "BuriedFort"
	fort.set_script(load("res://levels/sallow_mire/fort/fort.gd"))
	_add(_root, fort)

	_spawns(r.spawns, [
		["Causeway", 3.0, 116.0, "spawn_sm_drowned", {}],
		["CausewayHounds", -20.0, 116.0, "spawn_sm_hounds", {}],
		["Hamlet", -100.0, 62.0, "spawn_sm_drowned", {}],
		["HamletWitch", -112.0, 46.0, "spawn_sm_witch", {}],
		["HamletWest", -128.0, 30.0, "spawn_sm_drowned", {}],
		["Cuttings", 96.0, 96.0, "spawn_sm_brute", {"named": t2.call("da_plague_brute"), "named_chance": 0.12}],
		["CuttingsCrew", 84.0, 84.0, "spawn_sm_drowned", {}],
		["CuttingsNorth", 110.0, 58.0, "spawn_sm_hounds", {}],
		["WarCamp", 110.0, 30.0, "spawn_sm_raiders", {"named": t2.call("da_blackguard"), "named_chance": 0.12}],
		["WarCampFire", 114.0, 44.0, "spawn_sm_warband", {"named": t2.call("da_blood_cultist"), "named_chance": 0.12}],
		["WitchHut", 100.0, -36.0, "spawn_sm_witch", {}],
		["RiverCrossing", -54.0, -44.0, "spawn_sm_drowned", {}],
		["MidEast", 40.0, 30.0, "spawn_sm_raiders", {"named": t2.call("da_berserker"), "named_chance": 0.12}],
		["MidWest", -70.0, -8.0, "spawn_sm_brute", {}],
		["WestRaiders", -110.0, -20.0, "spawn_sm_warband", {"named": t2.call("da_berserker"), "named_chance": 0.12}],
		["ChapelApproach", -34.0, -80.0, "spawn_sm_mixed", {}],
		["Chapel", -24.0, -108.0, "spawn_sm_lantern", {}],
		["Barrow", 60.0, -116.0, "spawn_sm_brute", {}],
		["BarrowHounds", 76.0, -100.0, "spawn_sm_hounds", {}],
		["East", 120.0, -8.0, "spawn_sm_hounds", {}],
		["West", -140.0, -60.0, "spawn_sm_drowned", {}],
	])
	_save_scene("res://levels/sallow_mire/sallow_mire.tscn")


# ---- shared pieces ----------------------------------------------------------------------

## The parts every zone has. Returns {terrain, places, spawn_points, spawns}.
func _begin(root_name: String, zone_id: String, zone_name: String, size: float, land: String, env_path := "res://levels/common/tithelands_env.tres") -> Dictionary:
	_root = Node3D.new()
	_root.name = root_name
	var env := WorldEnvironment.new()
	env.name = "WorldEnvironment"
	env.environment = load(env_path)
	_add(_root, env)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis(Vector3(0.81915206, 0, -0.57357645), Vector3(-0.43938506, 0.64278764, -0.62750685), Vector3(0.36868784, 0.76604444, 0.5265408)), Vector3.ZERO)
	sun.light_color = Color(0.76, 0.81, 0.84)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_add(_root, sun)
	var dn := Node.new()
	dn.name = "DayNight"
	dn.set_script(load("res://game/world/day_night.gd"))
	dn.set(&"environment", env)
	dn.set(&"sun", sun)
	_add(_root, dn)
	var places := Node3D.new()  # (added after the terrain so pads exist when it bakes)
	places.name = "Places"
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	terrain.set_script(load("res://game/world/sculpted_terrain.gd"))
	terrain.set(&"land_script", load(land))
	terrain.set(&"zone_id", StringName(zone_id))
	terrain.set(&"zone_name", zone_name)
	terrain.set(&"size", size)
	terrain.set(&"cell", 1.0)
	terrain.set(&"water_material", load("res://levels/common/materials/water.tres"))
	terrain.set(&"material", load("res://levels/common/materials/terrain_pbr.tres"))
	_add(_root, terrain)
	terrain.set(&"pad_root", NodePath("../Places"))
	places.set_script(load("res://game/world/ground_snap.gd"))
	places.set(&"terrain", terrain)
	_add(_root, places)
	var players := Node3D.new()
	players.name = "Players"
	_add(_root, players)
	var ps := MultiplayerSpawner.new()
	ps.name = "PlayerSpawner"
	ps.add_spawnable_scene("res://game/player/player.tscn")
	_add(_root, ps)
	ps.spawn_path = NodePath("../Players")
	var spawn_points := Node3D.new()
	spawn_points.name = "SpawnPoints"
	spawn_points.set_script(load("res://game/world/ground_snap.gd"))
	spawn_points.set(&"terrain", terrain)
	_add(_root, spawn_points)
	_arrivals()  # before GameSession, so the arrival markers are on the ground first
	var session := Node.new()
	session.name = "GameSession"
	session.set_script(load("res://game/net/game_session.gd"))
	session.set(&"spawn_points", spawn_points)
	session.set(&"players_root", players)
	_add(_root, session)
	var hud: Node = (load("res://game/ui/hud.tscn") as PackedScene).instantiate()
	hud.name = "Hud"
	_add(_root, hud)
	var enemies := Node3D.new()
	enemies.name = "Enemies"
	_add(_root, enemies)
	var es := MultiplayerSpawner.new()
	es.name = "EnemySpawner"
	for f in DirAccess.get_files_at(EN):
		if f.ends_with(".tscn") and f != "torch_offhand.tscn":
			es.add_spawnable_scene(EN + f)
	_add(_root, es)
	es.spawn_path = NodePath("../Enemies")
	var director := Node.new()
	director.name = "SpawnDirector"
	director.set_script(load("res://game/enemies/spawn_director.gd"))
	director.set(&"enemies_root", enemies)
	director.set(&"terrain", terrain)
	_add(_root, director)
	var spawns := Node3D.new()
	spawns.name = "EnemySpawns"
	_add(_root, spawns)
	# Invisible zone edges (walk-proof, see-through), just inside the playable square.
	# TRIMS: sides left off so the zones touch in the open world; the wall stands closer to a trimmed edge.
	var half := size * 0.5
	var t: Dictionary = TRIMS.get(zone_id, {})
	for side: String in t:
		terrain.set("trim_" + side, t[side])
	var at := func(side: String) -> float: return half - float(t[side]) - float(TRIM_WALL.get(zone_id + side, 5.0)) if t.has(side) else half - 8.0
	for e: Array in [["EdgeN", Vector3(0, 20, -at.call("north")), Vector3(size, 60, 1)], ["EdgeS", Vector3(0, 20, at.call("south")), Vector3(size, 60, 1)],
			["EdgeW", Vector3(-at.call("west"), 20, 0), Vector3(1, 60, size)], ["EdgeE", Vector3(at.call("east"), 20, 0), Vector3(1, 60, size)]]:
		var body := StaticBody3D.new()
		body.name = e[0]
		body.position = e[1]
		body.add_to_group(&"see_through", true)
		_add(_root, body)
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		var box := BoxShape3D.new()
		box.size = e[2]
		cs.shape = box
		_add(body, cs)
	_scatter(terrain)
	var vig := CanvasLayer.new()
	vig.name = "Vignette"
	vig.layer = 0
	_add(_root, vig)
	var rect := ColorRect.new()
	rect.name = "Rect"
	rect.material = load("res://levels/common/materials/vignette.tres")
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(vig, rect)
	for n: Array in [["DistanceCull", "res://game/world/distance_cull.gd"], ["ShadowBudget", "res://game/world/shadow_budget.gd"],
			["EnemySleep", "res://game/world/enemy_sleep.gd"]]:
		var node := Node.new()
		node.name = n[0]
		node.set_script(load(n[1]))
		_add(_root, node)
	_root.get_node(^"DistanceCull").set(&"roots", [NodePath("../Places")])
	var mist := Node3D.new()
	mist.name = "Mist"
	mist.set_script(load("res://game/world/mist.gd"))
	mist.set(&"terrain", terrain)
	_add(_root, mist)
	return {"terrain": terrain, "places": places, "spawn_points": spawn_points, "spawns": spawns}


## Plant and rubble layers: [node, land layer, models, spacing, seed, collide]. Zones set their own.
var _plant_layers: Array = [
	["Shrubs", "undergrowth", ["shrub_02"], 4.0, 317, false],
	["Weeds", "weeds", ["nettle_plant", "weed_plant_02", "shrub_03"], 3.0, 91, false],
	["Boulders", "rocks", ["rock_moss_set_01", "rock_moss_set_02"], 7.0, 613, true],
	["Rubble", "clutter", ["kit:rubble", "kit:slab", "kit:block_broken"], 5.0, 77, false],
]


func _scatter(terrain: Node) -> void:
	var woods := Node3D.new()
	woods.name = "Woods"
	woods.set_script(load("res://game/world/forest_scatter.gd"))
	woods.set(&"terrain", terrain)
	woods.set(&"scenes", [load("res://levels/tithelands/props/tree_oak.tscn")] as Array[PackedScene])
	woods.set(&"layer", "woodland")
	woods.set(&"spacing", 6.0)
	woods.set(&"scatter_seed", 21)
	woods.set(&"keep_off_roads", 5.0)
	woods.set(&"scale_range", Vector2(0.85, 1.15))
	woods.set(&"max_slope", 0.8)
	woods.set(&"beyond_edge", 30.0)
	woods.set(&"per_tree_lod", true)
	woods.set(&"near_until", 40.0)
	woods.set(&"species_from_land", true)
	_add(_root, woods)
	var rocks := Node3D.new()
	rocks.name = "Rocks"
	rocks.set_script(load("res://game/world/forest_scatter.gd"))
	rocks.set(&"terrain", terrain)
	rocks.set(&"scenes", [load("res://levels/tithelands/props/rock.tscn")] as Array[PackedScene])
	rocks.set(&"layer", "rocks")
	rocks.set(&"spacing", 7.0)
	rocks.set(&"scatter_seed", 9)
	rocks.set(&"keep_off_roads", 4.0)
	rocks.set(&"scale_range", Vector2(0.5, 1.6))
	rocks.set(&"density", 0.45)
	rocks.set(&"max_slope", 2.0)
	rocks.set(&"sink", 0.35)
	_add(_root, rocks)
	for p: Array in _plant_layers:
		var s := Node3D.new()
		s.name = p[0]
		s.set_script(load("res://game/world/plant_scatter.gd"))
		s.set(&"terrain", terrain)
		s.set(&"models", PackedStringArray(p[2]))
		s.set(&"layer", p[1])
		s.set(&"spacing", p[3])
		s.set(&"scatter_seed", p[4])
		s.set(&"collide", p[5])
		if p[1] == "rocks" or p[1] == "clutter" or p[1] == "scree":
			s.set(&"bed_low", true)  # stones bed into banks instead of hanging over drops
		_add(_root, s)


func _arrivals() -> Node3D:
	var a := _root.get_node_or_null(^"Arrivals") as Node3D
	if a == null:
		a = Node3D.new()
		a.name = "Arrivals"
		_add(_root, a)
	return a


func _arrival(arrivals: Node3D, name_: String, terrain: Node) -> Node3D:
	var g := Node3D.new()
	g.name = name_
	g.set_script(load("res://game/world/ground_snap.gd"))
	g.set(&"terrain", terrain)
	_add(arrivals, g)
	return g


func _markers(parent: Node3D, prefix: String, points: Array, yaw_deg: float) -> void:
	var i := 0
	for p: Vector3 in points:
		var m := Marker3D.new()
		m.name = "%s%d" % [prefix, i]
		m.position = p
		m.rotation.y = deg_to_rad(yaw_deg)
		m.set_meta("y_offset", 0.1)
		_add(parent, m)
		i += 1


func _exit(name_: String, to_zone: String, arrival: String, place: String, pos: Vector3, size: Vector3, terrain: Node) -> void:
	var holder := _root.get_node_or_null(^"Exits") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Exits"
		holder.set_script(load("res://game/world/ground_snap.gd"))
		holder.set(&"terrain", terrain)
		_add(_root, holder)
	var e := Node3D.new()
	e.name = name_
	e.set_script(load("res://game/world/zone_exit.gd"))
	e.set(&"to_zone", to_zone)
	e.set(&"arrival", arrival)
	e.set(&"place_name", place)
	e.set(&"size", size)
	e.position = pos
	_add(holder, e)


func _shrine(parent: Node3D, name_: String, title: String, id: StringName, pos: Vector3, yaw: float) -> void:
	var s := _instance("res://game/world/shrine.tscn", parent, name_, pos, yaw)
	s.set(&"shrine_name", title)
	s.set(&"shrine_id", id)
	s.set_meta("pad", Vector2(3, 3))
	s.set_meta("pad_blend", 2.0)


func _tables(tables: Dictionary) -> void:
	for t: String in tables:
		var tab := SpawnTable.new()
		var scenes: Array[PackedScene] = []
		var weights := PackedFloat32Array()
		var counts := PackedVector2Array()
		for e: Array in tables[t]:
			scenes.append(load(EN + String(e[0]) + ".tscn"))
			weights.append(e[1])
			counts.append(Vector2(e[2], e[3]))
		tab.scenes = scenes
		tab.weights = weights
		tab.counts = counts
		ResourceSaver.save(tab, SP + t + ".tres")


func _spawns(parent: Node3D, list: Array) -> void:
	for s: Array in list:
		var m := Marker3D.new()
		m.name = s[0]
		m.set_script(load("res://game/enemies/spawn_point.gd"))
		m.position = Vector3(s[1], 0, s[2])
		var o: Dictionary = s[4]
		m.rotation.y = deg_to_rad(o.get("yaw", 0.0))
		m.set(&"table", load(SP + String(s[3]) + ".tres"))
		m.set(&"radius", o.get("radius", 3.0))
		if o.has("patrol"):
			m.set(&"patrol", o.patrol)
		if o.has("post"):
			m.set(&"post", o.post)
		if o.has("named"):
			m.set(&"named_scene", o.named)
			m.set(&"named_chance", o.get("named_chance", 0.1))
		if o.has("y"):  # a wall top or underground: keep this height
			m.position.y = o.y
			m.set(&"snap_to_terrain", false)
		if o.get("perch", false):
			m.set(&"perch", true)
			m.set(&"radius", 0.3)
		_add(parent, m)


func _instance(path: String, parent: Node, name_: String, pos: Vector3, yaw_deg: float) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.name = name_
	n.position = pos
	n.rotation.y = deg_to_rad(yaw_deg)
	parent.add_child(n)
	n.owner = _root
	return n


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = _root


func _save_scene(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var ps := PackedScene.new()
	var err := ps.pack(_root)
	if err == OK:
		err = ResourceSaver.save(ps, path)
	print("  ", path, " ", error_string(err))
	_root.free()
