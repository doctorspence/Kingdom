class_name GameSession
extends Node
## Lives in each playable world. Creates a character for every player who
## joins (on the host), removes it when they leave, and tells the enemies how
## big the party is so they can scale.
##
## Playing alone (or running a map straight from the editor) counts as hosting
## with nobody connected.

const PLAYER_SCENE := preload("res://game/player/player.tscn")

## Where players appear. Children of this node (Marker3D) are used in turn.
@export var spawn_points: Node3D
@export var players_root: Node3D

## The world (time, weather, opened shortcuts, death piles) is saved this often, and when you leave.
const AUTOSAVE_INTERVAL := 300.0


func _ready() -> void:
	add_to_group(&"game_session")
	_this_zone()
	if Net.mode == Net.Mode.JOIN:
		Net.start_connection()
		return
	_load_world()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	var autosave := Timer.new()
	autosave.wait_time = AUTOSAVE_INTERVAL
	autosave.autostart = true
	autosave.timeout.connect(save_world)
	add_child(autosave)
	_spawn_player.call_deferred(1)
	# The opening cinematic, once per character (game/cinematic/intro_cinematic.gd; never in the checks).
	preload("res://game/cinematic/intro_cinematic.gd").maybe_play(self)


func _on_peer_connected(id: int) -> void:
	_net_world_name.rpc_id(id, Net.world_name)
	Net.tell_zone(id)
	_spawn_player(id)


func _on_peer_disconnected(id: int) -> void:
	var p := players_root.get_node_or_null(str(id))
	if p:
		p.queue_free()
	_update_party_size.call_deferred()


func _spawn_player(id: int) -> void:
	if players_root.has_node(str(id)):
		return
	var p := PLAYER_SCENE.instantiate()
	p.name = str(id)  # the name is the owner's network id; see Player._enter_tree
	var points := spawn_points.get_children() if spawn_points else []
	# Just came from another zone: appear at the way in from there.
	var arrivals := _arrivals(Net.arrival) if Net.arrival != "" else null
	if arrivals and arrivals.get_child_count() > 0:
		points = arrivals.get_children()
	var index := players_root.get_child_count()
	var where: Node3D = points[index % points.size()] if not points.is_empty() else null
	if where:
		# Sent to the new player's machine along with the character.
		var pos := where.global_position
		var terrain := ZoneTerrain.at(get_tree(), pos)
		if terrain:
			pos.y = terrain.ground_y(pos) + 0.1  # on the ground (the open world's spawn points aren't snapped: they live in its Core)
		p.set(&"net_pos", pos)
		p.set(&"spawn_yaw", where.global_rotation.y)
	players_root.add_child(p, true)
	_update_party_size.call_deferred()


## The arrival markers called `name_`: this zone's own, or (in the open world, where several
## zones are loaded side by side) any loaded zone's.
func _arrivals(name_: String) -> Node:
	var own := get_parent().get_node_or_null(NodePath("Arrivals/" + name_))
	if own:
		return own
	for holder in get_tree().current_scene.find_children("Arrivals", "", true, false):
		var n := holder.get_node_or_null(NodePath(name_))
		if n:
			return n
	return null


func _update_party_size() -> void:
	var count := 0
	for c in players_root.get_children():
		if not c.is_queued_for_deletion():
			count += 1
	get_tree().call_group(&"enemies", &"set_party_size", maxi(count, 1))


# --- The world save (host) ------------------------------------------------------------

## Joiners learn which world this is (their explored map and shrines are kept per world).
@rpc("authority", "call_remote", "reliable")
func _net_world_name(world_name: String) -> void:
	Net.world_name = world_name


## What keeps this map's time (to_dict / load_dict): DayNight, or Blackthorn Vale's own mostly-night clock
## (witch_hunter_weather.gd). Both count the same 0..1 day, so the time carries over between zones.
func _clock() -> Node:
	var dn := get_tree().get_first_node_in_group(&"day_night")
	return dn if dn else get_tree().get_first_node_in_group(&"zone_clock")


## Start of play: bring back the saved world, or start a fresh one.
func _load_world() -> void:
	WorldState.reset()
	var data := SaveSystem.load_world(Net.world_name) if _saves_world() else {}
	apply_world(data)


func apply_world(data: Dictionary) -> void:
	WorldState.reset()
	for key in data.get("flags", {}):
		WorldState.flags[StringName(key)] = data.flags[key]
		WorldState.flag_changed.emit(StringName(key), data.flags[key])
	var dn := _clock()
	if dn and data.has("time"):
		dn.load_dict(data.time)
	# Death piles belong to one zone (older saves: all in the Tithelands). Only
	# this zone's are put back; the others are kept for the save.
	var here: Array = []
	_other_piles = []
	for pile in data.get("piles", []):
		if _loaded_zones().has(String(pile.get("zone", "tithelands"))):
			here.append(_placed_pile(pile))
		else:
			_other_piles.append(pile)
	Loot.restore_piles.call_deferred(here)


## A saved death pile, where its zone lies now. Saves from before 2026-12-26 have no "at": Blackthorn Vale was
## then a map of its own (its own metres), and the Mire lay 20 m farther north.
func _placed_pile(pile: Dictionary) -> Dictionary:
	if Net.world_scene != Net.REALM_SCENE:
		return pile
	var place := Net.zone_place(String(pile.get("zone", "tithelands")))
	var w: Array = pile.get("where", [])
	var at: Array = pile.get("at", [])
	var move := Transform3D.IDENTITY
	if at.size() == 3:
		w = at
		move = place
	elif pile.get("zone") == "witch_hunter":
		move = place
	elif pile.get("zone") == "sallow_mire":
		move.origin.z = 20.0
	if w.size() == 3:
		pile = pile.duplicate()
		var to := move * Vector3(w[0], w[1], w[2])
		pile["where"] = [to.x, to.y, to.z]
	return pile


## Death piles saved in other zones (kept as they were).
var _other_piles: Array = []
var _zone := ""


## The zones loaded here: the open world's (levels/realm/realm.gd) or this map's own.
func _loaded_zones() -> Array[String]:
	if Net.world_scene == Net.REALM_SCENE:
		return Net.REALM_ZONES
	var own: Array[String] = [_this_zone()]
	return own


## Where the party is, for the save: in the open world, the zone the host stands in.
func _party_zone() -> String:
	if Net.world_scene == Net.REALM_SCENE:
		var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
		var z := ZoneTerrain.at(get_tree(), me.global_position) if me else null
		if z:
			return String(z.zone_id)
	return Net.zone_of(Net.world_scene)


## The zone this map is (fixed when it loads, even while the party travels on).
func _this_zone() -> String:
	if _zone == "":
		_zone = Net.zone_of(Net.world_scene)
		if _zone == "":
			_zone = "tithelands"
	return _zone


func world_data() -> Dictionary:
	var dn := _clock()
	var flags := {}
	for key in WorldState.flags:
		flags[String(key)] = WorldState.flags[key]
	var piles: Array = []
	for pile in Loot.save_piles():
		pile["zone"] = _this_zone()
		var w: Array = pile.get("where", [])
		if w.size() == 3:
			var z := ZoneTerrain.at(get_tree(), Vector3(w[0], w[1], w[2]))
			if z:
				pile["zone"] = String(z.zone_id)  # the open world: the zone it lies in
			if Net.world_scene == Net.REALM_SCENE:  # and where in that zone, should the zone ever move
				var own := Net.zone_place(pile.zone).affine_inverse() * Vector3(w[0], w[1], w[2])
				pile["at"] = [own.x, own.y, own.z]
		piles.append(pile)
	piles.append_array(_other_piles)
	return {
		"name": Net.world_name,
		"zone": _party_zone(),  # where the party is (or is going)
		"flags": flags,
		"time": dn.to_dict() if dn else {},
		"piles": piles,
	}


## Only real zones are saved (not the test arenas), and never by automated checks.
func _saves_world() -> bool:
	return Net.save_settings_enabled and get_tree().get_first_node_in_group(&"zone_terrain") != null


func save_world() -> void:
	if not multiplayer.is_server() or Net.mode == Net.Mode.JOIN or not _saves_world():
		return
	# While the world is being taken down the sky and the host's player may already be gone: a save
	# now would write an empty time and a wrong zone over the good one. Skip it.
	if _day_night() == null or get_tree().get_first_node_in_group(&"local_player") == null:
		return
	SaveSystem.save_world(world_data())


## The window is being closed: save while everything is still in the tree.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_world()


func _exit_tree() -> void:
	save_world()
	Loot.clear_piles()


## Test key (editor and debug builds only): F9 takes the whole party to the next zone,
## Tithelands -> Highcrown -> the Sallow Mire -> Blackthorn Vale -> back to the Tithelands.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("debug_zone") or not multiplayer.is_server():
		return
	var order := ["tithelands", "highcrown", "sallow_mire", "witch_hunter"]
	var here := order.find(_party_zone())
	var next: String = order[(here + 1) % order.size()]
	Net.system_message("Travelling to %s (F9 test key)." % next)
	Net.travel(next, "")
