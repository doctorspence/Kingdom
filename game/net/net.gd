extends Node
## Multiplayer connection, player names and chat. Runs at start-up (autoload "Net").
##
## "Host-and-play": the host's game is the server. Playing alone is the same
## thing with nobody connected. Friends join by IP address on UDP port 31415.

signal names_changed
signal chat_received(sender: String, text: String, is_system: bool)
signal connection_failed(reason: String)

enum Mode { OFFLINE, HOST, JOIN }

const PORT := 31415
## The port actually used (automated checks use a different one so they never
## touch a game you have running).
var port := PORT
const MAX_PLAYERS := 10
const MENU_SCENE := "res://game/ui/main_menu.tscn"
## The open world: the zones in REALM_ZONES loaded side by side (levels/realm/realm.gd), so you
## walk from the Tithelands' outpost into Highcrown's war camp without a loading screen.
const REALM_SCENE := "res://levels/realm/realm.tscn"
const REALM_ZONES: Array[String] = ["tithelands", "highcrown", "sallow_mire", "witch_hunter"]
const WORLD_SCENE := REALM_SCENE
## The world to load (automated checks use the small arena).
var world_scene := WORLD_SCENE
## The name of the world being played (the host's world save). Explored maps and
## found shrines are kept per world.
var world_name := "World"
const SETTINGS_PATH := "user://settings.cfg"

var mode := Mode.OFFLINE
var player_name := "Wanderer"
var join_address := "127.0.0.1"
## peer id -> display name, kept the same on every machine by the host.
var names := {}
## True while the chat box has the keyboard (the character ignores keys).
var typing := false
## True while a menu (inventory, shop, bank...) is open: the character stands still.
var in_menu := false
## Your character choice from the creator: {"class": id, "body": 0/1, "color": index, "face": face-kit code,
## "style": style-kit code}.
var character := {}


## A heal landed on someone: the host lets enemies fighting them notice the
## healer a little (threat).
func report_heal(healed_peer: int, amount: float) -> void:
	if multiplayer.is_server():
		_apply_heal_threat(healed_peer, multiplayer.get_unique_id(), amount)
	else:
		_net_heal_threat.rpc_id(1, healed_peer, amount)


@rpc("any_peer", "call_remote", "unreliable")
func _net_heal_threat(healed_peer: int, amount: float) -> void:
	if multiplayer.is_server():
		_apply_heal_threat(healed_peer, multiplayer.get_remote_sender_id(), amount)


func _apply_heal_threat(healed_peer: int, healer_peer: int, amount: float) -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.call(&"on_ally_healed", healed_peer, healer_peer, amount)


func _ready() -> void:
	_load_settings()
	_apply_command_line()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


# --- Starting and stopping ----------------------------------------------------

## Host a game (also used for playing alone).
func host_game() -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	names = {1: player_name}
	_save_settings()
	# Carry on in the zone the world was saved in (the checks pick their own arena).
	if world_scene == WORLD_SCENE and save_settings_enabled:
		var saved := SaveSystem.load_world(world_name)
		var z := String(saved.get("zone", ""))
		if ZONES.has(z):
			world_scene = scene_for(z)  # you start at your last shrine there (or its spawn)
			arrival = ""
			start_zone = z
	_load_world_scene()
	return OK


# --- Zones and travel (CASTLE_SWAMP_PLAN.md) ------------------------------------
## Every zone is its own map. The party walks into a ZoneExit together and the
## host moves everyone: friends drop the connection, load the new zone and join
## again (the normal join), while the host keeps the game open and loads it too.

## Zone id -> its map. The id is also `ZoneTerrain.zone_id` and is saved: never change one.
const ZONES := {
	"tithelands": "res://levels/tithelands/tithelands.tscn",
	"highcrown": "res://levels/highcrown/highcrown.tscn",
	"sallow_mire": "res://levels/sallow_mire/sallow_mire.tscn",
	## Blackthorn Vale (working name), zone 4: the Mire's east track runs straight on into it.
	"witch_hunter": "res://levels/witch_hunter/vale.tscn",
}
## Where each zone sits in the one world (realm metres: x east, y up, z south), so the zones
## join up: the Tithelands' village road runs straight on into Highcrown's war camp, and
## Highcrown's North Postern opens straight onto
## the Mire's edge: the Mire sits at y 37, level with the ground under the castle's back wall.
## The zones touch: bare land is trimmed off their sides (ZoneTerrain.trim_*), so change an origin and a trim together.
## A point in a zone is at ZONE_ORIGINS[zone] + its local position.
const ZONE_ORIGINS := {
	"tithelands": Vector3(0, 0, 0),
	"highcrown": Vector3(0, 15, -376),
	"sallow_mire": Vector3(38, 37, -634),
	"witch_hunter": Vector3(350, 35, -675),  # its ground is made for this spot: tools/build_vale.gd
}
## Zones that stand turned (radians, a whole number of quarter turns). Blackthorn Vale is turned a quarter clockwise
## (owner, 2026-12-28): its own south side, with the gatehouse, faces west onto the Mire. Everything inside it keeps
## its own metres; use zone_place to go between those and the world.
const ZONE_YAW := {"witch_hunter": -PI / 2.0}
## Where players appear in the zone being loaded: the name of a node under the
## zone's "Arrivals" node (its Marker3D children are used in turn). "" = the normal spawn.
var arrival := ""
## An `arrival` that starts with this names a shrine instead: fast travel from
## another zone's map puts the party at that shrine ("shrine:<shrine_id>").
const SHRINE_ARRIVAL := "shrine:"
## True from the moment a friend leaves for the next zone until they have joined again.
var _traveling := false
var _retries := 0
signal travel_started(zone_id: String)


## Where the host's game starts (the zone saved with the world): Player starts at your last
## shrine in it, even when the open world puts its spawn in another zone.
var start_zone := ""


## A zone's own metres -> realm metres.
static func zone_place(id: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(ZONE_YAW.get(id, 0.0))), ZONE_ORIGINS.get(id, Vector3.ZERO))


## The id of a zone map ("" for test arenas). The open world counts as its first zone.
static func zone_of(scene_path: String) -> String:
	if scene_path == REALM_SCENE:
		return REALM_ZONES[0]
	for z in ZONES:
		if ZONES[z] == scene_path:
			return z
	return ""


## The scene a zone is played in: the open world for the joined zones, else its own map.
static func scene_for(zone_id: String) -> String:
	return REALM_SCENE if REALM_ZONES.has(zone_id) else String(ZONES.get(zone_id, ""))


## Host: move the whole party to another zone, arriving at `arrival_name`.
func travel(zone_id: String, arrival_name: String) -> void:
	if not multiplayer.is_server() or not ZONES.has(zone_id):
		return
	# Already loaded beside us in the open world: everyone just goes there, no loading.
	if scene_for(zone_id) == world_scene:
		_net_jump.rpc(zone_id, arrival_name)
		return
	travel_started.emit(zone_id)
	for id in multiplayer.get_peers():
		_net_travel.rpc_id(id, zone_id, arrival_name)
	# Friends leave first, so none of them is sent the new zone's characters while
	# still standing in the old one (at most 3 s).
	var waited := 0.0
	while not multiplayer.get_peers().is_empty() and waited < 3.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	var session := get_tree().get_first_node_in_group(&"game_session")
	world_scene = scene_for(zone_id)
	arrival = arrival_name
	start_zone = zone_id  # the open world loads that zone first (its zones are streamed)
	if session:
		session.call(&"save_world")  # remembers the new zone (GameSession.world_data)
	_load_world_scene()


@rpc("authority", "call_remote", "reliable")
func _net_travel(zone_id: String, arrival_name: String) -> void:
	if not ZONES.has(zone_id):
		return
	travel_started.emit(zone_id)
	start_zone = zone_id
	_go_join(scene_for(zone_id), arrival_name)


## Friend: load `scene_path` and join the host there (when travelling, and when
## we joined while the host was in another zone).
func _go_join(scene_path: String, arrival_name: String) -> void:
	_traveling = true
	_retries = 0
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.JOIN
	world_scene = scene_path
	arrival = arrival_name
	_load_world_scene()


## Host -> a friend who just connected: the zone we're in. If they loaded
## another one, they go and join again in the right one.
@rpc("authority", "call_remote", "reliable")
func _net_zone(zone_id: String, arrival_name: String) -> void:
	_traveling = false
	var here := zone_of(world_scene)
	if ZONES.has(zone_id) and scene_for(zone_id) != scene_for(here) and here != "":
		_go_join(scene_for(zone_id), arrival_name)


## Everyone: go to a zone that is loaded in this same open world (no loading): your own
## character steps to that zone's arrival point or shrine ("shrine:<id>").
@rpc("authority", "call_local", "reliable")
func _net_jump(zone_id: String, arrival_name: String) -> void:
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if me == null:
		return
	# Zones are streamed: load that one first if it isn't loaded.
	var realm := get_tree().get_first_node_in_group(&"realm")
	var waited: bool = realm != null and not realm.call(&"is_loaded", zone_id)
	if waited:
		await wait_for_zone(realm, zone_id)
		if not is_instance_valid(me):
			end_wait(true)
			return
	var to := Transform3D.IDENTITY
	var found := false
	if arrival_name.begins_with(SHRINE_ARRIVAL):
		var s := Shrine.by_id(get_tree(), StringName(arrival_name.substr(SHRINE_ARRIVAL.length())))
		if s:
			to = s.spawn_transform()
			found = true
	if not found:
		for t in get_tree().get_nodes_in_group(&"zone_terrain"):
			if String((t as ZoneTerrain).zone_id) != zone_id:
				continue
			var root := (t as Node).get_parent()
			var marks := root.get_node_or_null(NodePath("Arrivals/" + arrival_name)) if arrival_name != "" else null
			if marks == null:
				var all := root.get_node_or_null(^"Arrivals")
				marks = all.get_child(0) if all and all.get_child_count() > 0 else null
			if marks and marks.get_child_count() > 0:
				to = (marks.get_child(0) as Node3D).global_transform
				to.origin.y = (t as ZoneTerrain).ground_y(to.origin) + 0.1
				found = true
			break
	if found:
		me.call(&"jump_to", to)
	if waited:
		end_wait(not found)


## Host: tell a friend who just connected which zone this is.
func tell_zone(peer_id: int) -> void:
	var z := zone_of(world_scene)
	if z != "":
		_net_zone.rpc_id(peer_id, z, arrival)


## Join a friend's game. The world loads first, then we connect (see start_connection).
func join_game(address: String) -> void:
	join_address = address.strip_edges()
	mode = Mode.JOIN
	_save_settings()
	_load_world_scene()


## Called by the world once it has loaded, when joining.
func start_connection() -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(join_address, port)
	if err != OK:
		_fail("Could not start connecting (%s)." % error_string(err))
		return
	multiplayer.multiplayer_peer = peer


## Leave the game and go back to the main menu.
func leave(reason := "") -> void:
	# Save the host's world first: once the scene is torn down its zones, sky and player are gone,
	# and the mode and zone below are reset. (Guests and checks never write a world: save_world.)
	var session := get_tree().get_first_node_in_group(&"game_session")
	if session:
		session.call(&"save_world")
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.OFFLINE
	names = {}
	_traveling = false
	# A real zone was being played: the next game starts from the saved zone again.
	if zone_of(world_scene) != "":
		world_scene = WORLD_SCENE
		arrival = ""
	get_tree().change_scene_to_file(MENU_SCENE)
	if reason != "":
		connection_failed.emit.call_deferred(reason)


func is_online() -> bool:
	return mode != Mode.OFFLINE


func name_of(peer_id: int) -> String:
	return names.get(peer_id, "Player %d" % peer_id)


## Addresses of this computer that friends could use to join.
func local_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.contains(".") and not a.begins_with("127.") and not a.begins_with("169.254"):
			result.append(a)
	return result


# --- Chat ---------------------------------------------------------------------

func send_chat(text: String) -> void:
	text = text.strip_edges().left(200)
	if text == "":
		return
	_chat.rpc(text)


@rpc("any_peer", "call_local", "reliable")
func _chat(text: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	chat_received.emit(name_of(sender), text, false)


func system_message(text: String) -> void:
	chat_received.emit("", text, true)


# --- Names --------------------------------------------------------------------

func _on_connected() -> void:
	_register_name.rpc_id(1, player_name)


@rpc("any_peer", "call_remote", "reliable")
func _register_name(display_name: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	names[id] = display_name.strip_edges().left(20) if display_name.strip_edges() != "" else "Player %d" % id
	_sync_names.rpc(names)
	_announce.rpc("%s joined." % names[id])


@rpc("authority", "call_local", "reliable")
func _sync_names(all_names: Dictionary) -> void:
	names = all_names
	names_changed.emit()


@rpc("authority", "call_local", "reliable")
func _announce(text: String) -> void:
	system_message(text)


func _on_peer_connected(_id: int) -> void:
	pass  # the new player introduces themselves with _register_name


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server():
		var who := name_of(id)
		names.erase(id)
		_sync_names.rpc(names)
		_announce.rpc("%s left." % who)


func _on_connection_failed() -> void:
	# Travelling: the host may still be loading the new zone. Try again for a while.
	if _traveling and _retries < 8:
		_retries += 1
		await get_tree().create_timer(1.5).timeout
		start_connection()
		return
	_fail("Could not reach %s. Check the address, and that the host's port %d (UDP) is open." % [join_address, port])


func _on_server_disconnected() -> void:
	if _traveling:
		return
	leave("The host closed the game or the connection dropped.")


func _fail(reason: String) -> void:
	leave(reason)


# --- Settings -----------------------------------------------------------------

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		player_name = cfg.get_value("player", "name", player_name)
		join_address = cfg.get_value("network", "last_address", join_address)
		world_name = cfg.get_value("network", "world_name", world_name)
		character = cfg.get_value("player", "character", character)


## Automated checks turn this off so they don't overwrite your name and address.
var save_settings_enabled := true
## Checks that need real saving point this at a throw-away file.
var settings_path := SETTINGS_PATH


func _save_settings() -> void:
	if not save_settings_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "character", character)
	cfg.set_value("network", "last_address", join_address)
	cfg.set_value("network", "world_name", world_name)
	cfg.save(settings_path)


## Testing helpers: "--host" / "--join=ADDRESS" / "--name=NAME" / "--port=NUMBER" after "--".
func _apply_command_line() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			player_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--port="):  # a copy can be tested while another one is hosting
			var n := arg.trim_prefix("--port=").to_int()
			if n >= 1024 and n <= 65535:
				port = n


# --- Loading screen ------------------------------------------------------------------
## Loading a zone takes several seconds (its ground, walls and trees are built when it
## starts), and the window can't draw meanwhile. So a "Travelling..." screen goes up first,
## stays over the new zone while it builds, and goes away once your character is there.

var _loading_layer: CanvasLayer


func _load_world_scene() -> void:
	_show_loading(world_scene)
	# Two frames so the screen is drawn before the load blocks the window.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(world_scene)
	var t := 0.0
	while t < 120.0:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
		var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
		if p and p.is_inside_tree() and p.visible:
			break
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == MENU_SCENE:
			break
	loading_step(1.0, "")
	await get_tree().create_timer(0.4).timeout
	_hide_loading()


func _hide_loading() -> void:
	if _loading_layer:
		_loading_layer.queue_free()
	_loading_layer = null
	_loading_fill = null


## What the travel and loading screens call the zones.
const ZONE_TITLES := {
	"tithelands": "the Tithelands", "highcrown": "Highcrown", "sallow_mire": "the Sallow Mire", "witch_hunter": "Blackthorn Vale",
}
const BAR_WIDTH := 520.0


func _show_loading(scene_path: String, zone_id := "") -> void:
	if _loading_layer:
		return
	var z := zone_id if zone_id != "" else (start_zone if start_zone != "" else zone_of(scene_path))
	_loading_share = 0.0
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 100
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.035)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading_layer.add_child(bg)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_layer.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	centre.add_child(box)
	var label := Label.new()
	label.text = ("Travelling to %s" % ZONE_TITLES[z]) if ZONE_TITLES.has(z) else "Loading"
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.68))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var track := ColorRect.new()
	track.color = Color(0.16, 0.15, 0.13)
	track.custom_minimum_size = Vector2(BAR_WIDTH, 8)
	box.add_child(track)
	_loading_fill = ColorRect.new()
	_loading_fill.color = Color(0.85, 0.65, 0.3)
	_loading_fill.size = Vector2(BAR_WIDTH, 8)
	_loading_fill.scale.x = 0.0
	track.add_child(_loading_fill)
	_loading_note = Label.new()
	_loading_note.add_theme_font_size_override("font_size", 18)
	_loading_note.add_theme_color_override("font_color", Color(0.6, 0.57, 0.5))
	_loading_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_note.text = " "
	box.add_child(_loading_note)
	get_tree().root.add_child(_loading_layer)


var _loading_fill: ColorRect
var _loading_note: Label
var _loading_share := 0.0


## How far the bar on the loading screen is (0..1; 0 when there is none).
func loading_share() -> float:
	return _loading_share if _loading_layer else 0.0


## Move the loading bar on (never back). While a zone is built in one go no frames are drawn, so the bar is moved
## and the picture drawn right here.
func loading_step(share: float, note: String, draw_now := true) -> void:
	if _loading_fill == null or not is_instance_valid(_loading_fill):
		return
	if OS.has_environment("KINGDOM_LOAD_TIMES"):
		print("loading %3d%%  %6.1f s  %s" % [roundi(share * 100.0), Time.get_ticks_msec() / 1000.0, note])
	_loading_share = clampf(maxf(_loading_share, share), 0.0, 1.0)
	_loading_fill.scale.x = _loading_share
	if note != "":
		_loading_note.text = note
	if draw_now and DisplayServer.get_name() != "headless":
		# (Straight to the renderer: a Control only passes its place on at the end of the frame.)
		RenderingServer.canvas_item_set_transform(_loading_fill.get_canvas_item(), Transform2D(0.0, Vector2(_loading_share, 1.0), 0.0, Vector2.ZERO))
		RenderingServer.force_draw()


## Fast travel within the open world to a zone that isn't up: the travel screen, and its bar, until it is.
## The one who waits keeps still and can't be hurt (Player.travelling). True once the zone is there.
func wait_for_zone(realm: Node, zone_id: String) -> bool:
	if realm.call(&"is_loaded", zone_id):
		return true
	var me := get_tree().get_first_node_in_group(&"local_player") as Player
	if me:
		me.travelling = true
	_show_loading("", zone_id)
	# Two frames so the screen is up before the work starts.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(realm):
		realm.call(&"rush", zone_id)
		realm.call(&"ensure", zone_id, 60.0)
	var from := Time.get_ticks_msec()
	while is_instance_valid(realm) and not realm.call(&"is_loaded", zone_id) and Time.get_ticks_msec() - from < 60000:
		loading_step(float(realm.call(&"load_share", zone_id)), "", false)
		await get_tree().process_frame
	if is_instance_valid(realm):
		realm.call(&"rush", "")
	return is_instance_valid(realm) and bool(realm.call(&"is_loaded", zone_id))


## You stand where you were going: lift the travel screen, a moment later so the first pictures are drawn behind it.
func end_wait(fell_short := false) -> void:
	loading_step(1.0, "", false)
	await get_tree().create_timer(0.05 if fell_short else 0.35).timeout
	_hide_loading()
	var me := get_tree().get_first_node_in_group(&"local_player") as Player
	if me:
		me.travelling = false
