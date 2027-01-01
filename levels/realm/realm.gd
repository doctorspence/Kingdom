extends Node3D
## The open world: the zones in Net.REALM_ZONES, each at its place in the realm (Net.ZONE_ORIGINS),
## walked between without a loading screen (docs/approach/approach_plan.png). Zones are streamed:
## the one you start in loads at once; another loads in the background as anyone comes within
## LOAD_DIST of it, and is let go again once everyone is past UNLOAD_DIST. Fast travel to a zone
## that isn't loaded loads it first (ensure), then moves you.
##
## - The parts there is only one of in a world (the player and their spawner, the session, the
##   HUD, the sky, sun, day and night, enemy sleep and the shadow budget) live in Core, taken
##   from the first zone's scene once; every zone is loaded without them.
## - Each zone also has an "oracle": a copy of its scene that never enters the tree, whose ground
##   answers heights while the zone itself isn't loaded (the seams need the neighbour's edge).
## - Loading a zone: instance it, leave out the shared parts and the ways and stand-ins between
##   zones, give its ground its neighbours and seams, put its ground and building pads in, then
##   add its parts a few at a time, frame by frame (builders read their saved copies, BakeScene).
## - Where two loaded zones meet their edge walls open (KEEP_CLOSED stretches stay walled);
##   while a neighbour isn't loaded the walls stay, so nobody walks off into nothing. The
##   Tithelands' painted castle on the skyline shows only while Highcrown isn't loaded.
## - Co-op: the host decides what is loaded (every player counts). A friend's game loads every
##   zone before joining, so whatever the host loads, its enemy spawners already exist there.

## Only one of these per world: kept in Core, left out of every zone.
const SHARED := ["WorldEnvironment", "Sun", "DayNight", "Players", "PlayerSpawner", "SpawnPoints",
	"GameSession", "Hud", "Vignette", "ShadowBudget", "EnemySleep"]
## Ways out between zones that are walked between here: [zone, node path]. (Arrival points stay:
## a zone run on its own hands you into the open world at the right spot, and Net._net_jump uses them.)
const JOINED_OUT := [
	["tithelands", "Exits/ToHighcrown"],
	["highcrown", "Exits/ToTithelands"],
	["highcrown", "Exits/ToSallowMire"],
	["sallow_mire", "Exits/ToHighcrown"],
	["sallow_mire", "Exits/ToBlackthornVale"],
]
## Skyline stand-ins: [zone it stands in, node, zone it stands for] (shown while that zone isn't loaded).
const STAND_INS := [["tithelands", "Highcrown", "highcrown"]]
## Stretches of a shared edge that stay walled: "earlier zone|later zone" -> x ranges in the
## earlier zone's metres. Highcrown's river gorge (x 95 and east) and its North Ravine (x -88 and west)
## end in steep banks under the Mire: open, you could walk round the castle to the North Postern
## without facing Aubrecht. The ground still meets there (no gap); only the walking is stopped.
## The Mire opens onto Blackthorn Vale (z along its east edge) only at the valley's gatehouse; on both sides of it the
## valley's banks stand over the swamp. The Vale's corner behind Highcrown is cliff and gorge: all closed.
const KEEP_CLOSED := {
	"highcrown|sallow_mire": [Vector2(-1000.0, -88.0), Vector2(95.0, 1000.0)],
	"sallow_mire|witch_hunter": [Vector2(-1000.0, -60.0), Vector2(-22.0, 1000.0)],
	"highcrown|witch_hunter": [Vector2(-1000.0, 1000.0)],
}
## Ground that can't blend itself to its neighbour (Blackthorn Vale's Terrain3D): the zone named first blends to it instead.
const SEAM_TO_LATER := {"sallow_mire": "witch_hunter"}
## Ground kept from the start, drawn only near its zone: making Blackthorn Vale's takes a third of a second, too long while you walk.
const KEPT_GROUND := {"witch_hunter": "res://levels/witch_hunter/vale_ground.tscn"}
## Files read once while the game loads and kept, so that a zone's parts don't stop the game later.
const KEEP_READ := ["res://levels/witch_hunter/vale_scenery.scn", "res://levels/witch_hunter/vale_turf.res"]
## How far the ground blends to the neighbour's along a shared edge (metres).
const SEAM_BAND := 25.0
## A zone loads when anyone is within this of its square, and goes once everyone is past UNLOAD_DIST.
const LOAD_DIST := 160.0
const UNLOAD_DIST := 260.0
## Time spent adding a loading zone's parts each frame (ms; at least one part a frame).
const ADD_BUDGET_MS := 6
## The same while you wait behind the travel screen for a zone (rush): nothing to keep smooth, so it goes up as fast
## as it can, with a new picture (and a step on the bar) this often.
const RUSH_BUDGET_MS := 120

signal zone_loaded(id: String)

var core: Node3D
var zones := {}    # zone id -> its root (loading or loaded)
var _state := {}   # zone id -> "fetching" / "adding" / "loaded"
var _parts := {}   # zone id -> parts still to add
var _oracle := {}  # zone id -> a never-added copy of its scene (heights, sizes)
var _pinned := {}  # zone id -> seconds it stays wanted (fast travel)
var _rush := ""    # the zone someone on this machine is waiting for behind the travel screen
var _total := {}   # zone id -> how many parts it has in all, while it loads
var _emptied := {}  # zone id (not loaded) -> its chests opened since anyone last rested (paths in the zone)
var _streaming := true
var _decide_timer := 0.0
var _held: Node = null
var _grounds := {}  # zone id -> its kept ground
var _kept_files: Array[Resource] = []
var time_parts := false  # tests/castle_stream_check.gd: note how long each part takes to add
var part_times := []     # [part, ms]


func _ready() -> void:
	add_to_group(&"realm")
	var ids: Array[String] = Net.REALM_ZONES
	Net.loading_step(0.06, "Unrolling the maps")
	for id: String in SEAM_TO_LATER.values():
		_oracle[id] = _instance(id)  # first: an earlier zone's ground needs its heights
	for id in ids:
		if not _oracle.has(id):
			_oracle[id] = _instance(id)
			Net.loading_step(0.06 + 0.14 * _oracle.size() / ids.size(), "Unrolling the maps")
	_build_core()
	for f: String in KEEP_READ:
		_kept_files.append(load(f))
	Net.loading_step(0.25, "Laying the ground")
	for id: String in KEPT_GROUND:
		_grounds[id] = (load(KEPT_GROUND[id]) as PackedScene).instantiate()
		add_child(_grounds[id])
	_streaming = Net.mode != Net.Mode.JOIN
	if not _streaming:
		for i in ids.size():
			Net.loading_step(0.3 + 0.6 * i / ids.size(), "Raising %s" % Net.ZONE_TITLES.get(ids[i], "the land"))
			_load_now(ids[i])  # a friend: everything, before connecting (see the top)
		Net.loading_step(0.92, "Joining your friends")
		return
	var start := Net.start_zone if ids.has(Net.start_zone) else ids[0]
	_read_ahead()
	Net.loading_step(0.65, "Raising %s" % Net.ZONE_TITLES.get(start, "the land"))
	_load_now(start)
	Net.loading_step(0.92, "Lighting the fires")
	if start != ids[0]:
		_spawn_in(start)


## Read ahead, at the loading screen: every zone's ground, woods and plants and the big castles' saved copies (BakeScene, "in pieces"),
## and carve the castle gates' doors, so that a zone coming in as you walk reads and builds nothing. A castle changed
## since it was last saved is built here once, which saves it. (An exported game keeps no copies: built as you come near.)
func _read_ahead() -> void:
	if BakeCache.key([(get_script() as Script).resource_path]) == "":
		return
	BakeScene.keeping = true
	var done := 0
	for id: String in _oracle:
		if KEPT_GROUND.has(id):
			continue
		Net.loading_step(0.3 + 0.35 * done / maxi(_oracle.size() - KEPT_GROUND.size(), 1), "Reading of %s" % Net.ZONE_TITLES.get(id, "the land"))
		done += 1
		# For a moment, a copy of the zone with only its ground, its places and its castle: what the saved copies go
		# by is only right in the world, with the shrines set on the ground. The castle stays in pieces, never put up.
		var root := _instance(id)
		var castle: Array[Node] = []
		var plants: Array[Node] = []
		for c in root.get_children():
			if c.has_method(&"stream_steps"):
				root.remove_child(c)
				castle.append(c)
			elif c.has_method(&"scene_key") and c.name != &"Terrain":
				root.remove_child(c)
				plants.append(c)
			elif c.name != &"Terrain" and c.name != &"Places":
				root.remove_child(c)
				c.free()
		add_child(root)
		if root.has_node(^"Places"):
			root.get_node(^"Places").call(&"snap")
		for c in plants:
			BakeScene.keep(c.call(&"scene_kind"), c.call(&"scene_key"))
			c.free()
		if not castle.is_empty():
			for g in (_oracle[id] as Node).find_children("*", "StaticBody3D", true, false):
				if g is ShortcutGate:
					(g as ShortcutGate).make_ready()
		for c in castle:
			c.set(&"streamed", true)
			root.add_child(c)
		remove_child(root)
		root.free()
	BakeScene.keeping = false
	var swept: int = preload("res://game/world/cache_sweep.gd").sweep()
	if swept > 0:
		print("CacheSweep: removed %d old copies" % swept)


## Leaving the world (quitting, travelling to another map) while a zone is still loading: free what is
## not in the tree. Parts waiting to be added, a zone not yet added, and the never-added copies would
## otherwise stay in memory as detached scene trees for the rest of the session.
func _exit_tree() -> void:
	for id: String in _parts:
		for part in _parts[id]:
			if is_instance_valid(part) and (part as Node).get_parent() == null:
				(part as Node).free()
	_parts.clear()
	for id: String in zones:
		var z: Node = zones[id]
		if is_instance_valid(z) and z.get_parent() == null:
			z.free()
	zones.clear()
	_state.clear()
	for id: String in _oracle:
		var o: Node = _oracle[id]
		if is_instance_valid(o) and o.get_parent() == null:
			o.free()
	_oracle.clear()


func _instance(id: String) -> Node3D:
	var root: Node3D = (load(Net.ZONES[id]) as PackedScene).instantiate()
	root.transform = Net.zone_place(id)
	for n: String in SHARED:
		_drop(root, n)
	for j: Array in JOINED_OUT:
		if j[0] == id:
			_drop(root, j[1])
	_setup_ground(id, root)
	return root


## Core: the first zone's one-per-world parts, taken from a fresh copy of its scene.
func _build_core() -> void:
	core = Node3D.new()
	core.name = "Core"
	var src: Node = (load(Net.ZONES[Net.REALM_ZONES[0]]) as PackedScene).instantiate()
	for n: String in SHARED:
		var part := src.get_node_or_null(NodePath(n))
		if part:
			src.remove_child(part)
			core.add_child(part)
	src.free()
	add_child(core)


## Starting in another zone than the first: the spawn points stand at its way in.
func _spawn_in(id: String) -> void:
	var arrivals := (zones[id] as Node).get_node_or_null(^"Arrivals")
	var marks: Node = arrivals.get_child(0) if arrivals and arrivals.get_child_count() > 0 else null
	var points := core.get_node_or_null(^"SpawnPoints")
	if marks == null or points == null:
		return
	var i := 0
	for p in points.get_children():
		var m := marks.get_child(i % marks.get_child_count()) as Node3D
		(p as Node3D).global_transform = m.global_transform
		i += 1


func _drop(root: Node, path: String) -> void:
	var n := root.get_node_or_null(NodePath(path))
	if n:
		n.get_parent().remove_child(n)
		n.free()


func _terrain(root: Node) -> ZoneTerrain:
	return root.get_node_or_null(^"Terrain") as ZoneTerrain


# ---- where zones meet ---------------------------------------------------------------

## The square of a zone, in realm metres.
func _square(id: String) -> Rect2:
	var o: Vector3 = Net.ZONE_ORIGINS[id]
	var r := (_terrain(_oracle[id]) as ZoneTerrain).rect()
	return Rect2(r.position + Vector2(o.x, o.z), r.size)


## A point given from a zone's middle in the realm's directions, in the zone's own metres (they differ for a turned zone).
func _own(id: String, x: float, z: float) -> Vector2:
	var p := Vector3(x, 0, z).rotated(Vector3.UP, -float(Net.ZONE_YAW.get(id, 0.0)))
	return Vector2(p.x, p.z)


## The realm's `edge` of a zone, by the zone's own name for it, and the open stretches along it in its own metres.
func _own_edge(id: String, edge: String, opens: Array[Vector2]) -> Array:
	if not Net.ZONE_YAW.has(id):
		return [edge, opens]
	var out: Vector2 = {"EdgeN": Vector2(0, -1), "EdgeS": Vector2(0, 1), "EdgeE": Vector2(1, 0), "EdgeW": Vector2(-1, 0)}[edge]
	var side := out.x != 0.0
	var own := _own(id, out.x, out.y)
	var own_side := absf(own.x) > 0.5
	var turned: Array[Vector2] = []
	for o in opens:
		var a := _own(id, 0.0, o.x) if side else _own(id, o.x, 0.0)
		var b := _own(id, 0.0, o.y) if side else _own(id, o.y, 0.0)
		var from := a.y if own_side else a.x
		var to := b.y if own_side else b.x
		turned.append(Vector2(minf(from, to), maxf(from, to)))
	return [("EdgeE" if own.x > 0.0 else "EdgeW") if own_side else ("EdgeS" if own.y > 0.0 else "EdgeN"), turned]


## How a pair of zones meets: {} if their squares don't touch, else the earlier zone's edge ("EdgeN"...), the
## later's, the open stretches in each one's metres (x along a north or south edge, z along an east or west one), and the seam.
func _meeting(a_id: String, b_id: String) -> Dictionary:
	var ta := _terrain(_oracle[a_id]) as ZoneTerrain
	var tb := _terrain(_oracle[b_id]) as ZoneTerrain
	var off: Vector3 = Net.ZONE_ORIGINS[b_id] - Net.ZONE_ORIGINS[a_id]
	var ra := ta.rect()
	var rb := tb.rect()
	var north: bool = absf((off.z + rb.end.y) - ra.position.y) < 1.0
	var south: bool = absf((off.z + rb.position.y) - ra.end.y) < 1.0
	var east: bool = absf((off.x + rb.position.x) - ra.end.x) < 1.0
	var west: bool = absf((off.x + rb.end.x) - ra.position.x) < 1.0
	var side := east or west
	if not north and not south and not side:
		return {}
	var x0 := maxf(ra.position.x, off.x + rb.position.x)
	var x1 := minf(ra.end.x, off.x + rb.end.x)
	if side:
		x0 = maxf(ra.position.y, off.z + rb.position.y)
		x1 = minf(ra.end.y, off.z + rb.end.y)
	if x1 <= x0:
		return {}
	var opens: Array[Vector2] = [Vector2(x0, x1)]
	for closed: Vector2 in KEEP_CLOSED.get("%s|%s" % [a_id, b_id], []):
		var next: Array[Vector2] = []
		for o in opens:
			if closed.y <= o.x or closed.x >= o.y:
				next.append(o)
				continue
			if closed.x > o.x:
				next.append(Vector2(o.x, closed.x))
			if closed.y < o.y:
				next.append(Vector2(closed.y, o.y))
		opens = next
	var opens_b: Array[Vector2] = []
	for o in opens:
		opens_b.append(o - Vector2(off.z, off.z) if side else o - Vector2(off.x, off.x))
	var of_a := _own_edge(a_id, ("EdgeE" if east else "EdgeW") if side else ("EdgeN" if north else "EdgeS"), opens)
	var of_b := _own_edge(b_id, ("EdgeW" if east else "EdgeE") if side else ("EdgeS" if north else "EdgeN"), opens_b)
	var meets := {"edge_a": of_a[0], "edge_b": of_b[0], "opens_a": of_a[1], "opens_b": of_b[1], "off": off, "x0": x0, "x1": x1}
	meets["east" if side else "north"] = east if side else north
	return meets


## A zone's ground: every other zone's square (its backdrop gives way) and, from each earlier zone
## it meets, a seam along that edge (heights from the earlier zone's oracle, so they are the same
## whether or not that zone is loaded).
func _setup_ground(id: String, root: Node3D) -> void:
	var t := _terrain(root)
	if t == null:
		return
	var ids: Array[String] = Net.REALM_ZONES
	var me: int = ids.find(id)
	if "neighbours" in t:
		var list: Array[Rect2] = []
		for other in ids:
			if other == id:
				continue
			var o: Vector3 = Net.ZONE_ORIGINS[other] - Net.ZONE_ORIGINS[id]
			var r := (_terrain(_oracle[other]) as ZoneTerrain).rect() if _oracle.has(other) else _rect_of(other)
			list.append(Rect2(r.position + Vector2(o.x, o.z), r.size))
		t.set("neighbours", list)
	if not ("seams" in t):
		return
	var seams: Array[Dictionary] = []
	for k in me:
		var a_id: String = ids[k]
		if not _oracle.has(a_id):
			continue
		var m := _meeting(a_id, id) if _oracle.has(id) else _meeting_early(a_id, id, t)
		if m.is_empty() or not m.has("north"):
			continue
		var ta := _terrain(_oracle[a_id]) as ZoneTerrain
		var off: Vector3 = m.off
		var edge_z_in_a := ta.rect().position.y if m.north else ta.rect().end.y
		seams.append({"side": "south" if m.north else "north", "x0": float(m.x0) - off.x, "x1": float(m.x1) - off.x,
			"band": SEAM_BAND, "height": func(xb: float) -> float: return ta.height_at(xb + off.x, edge_z_in_a) - off.y})
	if SEAM_TO_LATER.has(id):
		var b: String = SEAM_TO_LATER[id]
		var m := _meeting(id, b) if _oracle.has(id) else _meeting_early(id, b, t, true)
		if not m.is_empty() and m.has("east"):
			var tb := _terrain(_oracle[b]) as ZoneTerrain
			var off: Vector3 = m.off
			var edge_x := tb.rect().position.x if m.east else tb.rect().end.x
			seams.append({"side": "east" if m.east else "west", "x0": m.x0, "x1": m.x1, "band": SEAM_BAND,
				"height": func(z: float) -> float:
					var p := _own(b, edge_x, z - off.z)
					return tb.height_at(p.x, p.y) + off.y})
	t.set("seams", seams)


## _meeting for a zone whose oracle is being made right now (its own ground is `t`).
func _meeting_early(a_id: String, b_id: String, t: ZoneTerrain, is_a := false) -> Dictionary:
	var own := a_id if is_a else b_id
	_oracle[own] = t.get_parent()
	var m := _meeting(a_id, b_id)
	_oracle.erase(own)
	return m


func _rect_of(id: String) -> Rect2:
	var root: Node = (load(Net.ZONES[id]) as PackedScene).instantiate()
	var r := (_terrain(root) as ZoneTerrain).rect()
	root.free()
	return r


## Edge walls of a loaded zone: open where a loaded neighbour meets it, closed everywhere else.
func _refresh_edges(id: String) -> void:
	var root: Node3D = zones.get(id)
	if root == null or not _state.get(id, "") == "loaded":
		return
	var opens := {}  # edge name -> open stretches
	for other: String in Net.REALM_ZONES:
		if other == id or _state.get(other, "") != "loaded":
			continue
		var ids: Array[String] = Net.REALM_ZONES
		var earlier := ids.find(other) < ids.find(id)
		var m := _meeting(other, id) if earlier else _meeting(id, other)
		if m.is_empty():
			continue
		var edge: String = m.edge_b if earlier else m.edge_a
		var list: Array = opens.get(edge, [])
		list.append_array(m.opens_b if earlier else m.opens_a)
		opens[edge] = list
	var specs: Dictionary = root.get_meta(&"edge_specs", {})
	for edge: String in specs:
		for c in root.get_children():
			if String(c.name) == edge or String(c.name).begins_with(edge + "Keep"):
				root.remove_child(c)
				c.free()
		_build_edge(root, edge, specs[edge], opens.get(edge, []))


## Note a zone's edge walls (before it enters the tree), so they can be rebuilt as neighbours come and go.
func _note_edges(root: Node3D) -> void:
	var specs := {}
	for edge in ["EdgeN", "EdgeS", "EdgeE", "EdgeW"]:
		var e := root.get_node_or_null(NodePath(edge)) as StaticBody3D
		var cs := e.get_node_or_null(^"Shape") as CollisionShape3D if e else null
		var box := cs.shape as BoxShape3D if cs else null
		if box:
			specs[edge] = {"pos": e.position, "size": box.size, "groups": e.get_groups()}
	root.set_meta(&"edge_specs", specs)


func _build_edge(root: Node3D, edge: String, spec: Dictionary, opens: Array) -> void:
	var pos: Vector3 = spec.pos
	var size: Vector3 = spec.size
	var side := edge == "EdgeE" or edge == "EdgeW"  # runs north to south
	var mid := pos.z if side else pos.x
	var length := size.z if side else size.x
	var pieces: Array[Vector2] = [Vector2(mid - length * 0.5, mid + length * 0.5)]
	for o: Vector2 in opens:
		var next: Array[Vector2] = []
		for pc in pieces:
			if o.y + 0.5 <= pc.x or o.x - 0.5 >= pc.y:
				next.append(pc)
				continue
			if o.x - 0.5 > pc.x:
				next.append(Vector2(pc.x, o.x - 0.5))
			if o.y + 0.5 < pc.y:
				next.append(Vector2(o.y + 0.5, pc.y))
		pieces = next
	for i in pieces.size():
		var piece := StaticBody3D.new()
		piece.name = edge if pieces.size() == 1 and opens.is_empty() else "%sKeep%d" % [edge, i]
		for g in spec.groups:
			piece.add_to_group(g)
		var at := (pieces[i].x + pieces[i].y) * 0.5
		piece.position = Vector3(pos.x, pos.y, at) if side else Vector3(at, pos.y, pos.z)
		var pcs := CollisionShape3D.new()
		pcs.name = "Shape"
		var pb := BoxShape3D.new()
		var run := pieces[i].y - pieces[i].x
		pb.size = Vector3(size.x, size.y, run) if side else Vector3(run, size.y, size.z)
		pcs.shape = pb
		piece.add_child(pcs)
		root.add_child(piece)


func _refresh_stand_ins() -> void:
	for s: Array in STAND_INS:
		var host: Node = zones.get(s[0])
		var n := host.get_node_or_null(NodePath(s[1])) as Node3D if host else null
		if n:
			n.visible = _state.get(s[2], "") != "loaded"


# ---- loading and letting go -----------------------------------------------------------

## Load a zone completely, now (the start, or a friend's game before joining).
func _load_now(id: String) -> void:
	var root := _instance(id)
	_note_edges(root)
	zones[id] = root
	add_child(root)
	if root.has_method(&"stream_parts"):
		for p: Node in root.call(&"stream_parts"):
			_add_part(root, p)
	_state[id] = "loaded"
	_after_load(id)


## Start loading a zone in the background (nothing happens if it is loaded or loading).
func _begin(id: String) -> void:
	if zones.has(id):
		return
	var root := _instance(id)
	_note_edges(root)
	zones[id] = root
	_state[id] = "fetching"
	# The builders read their own saved copies (BakeScene.load_holder) as they are added. Don't start reading
	# them early on worker threads (BakeScene.prefetch): with the castle's copies that crashed the game about
	# one time in three (2026-12-04: 4 of 12 loads, 0 of 24 without), and loading was no faster.
	# Its parts are added a few a frame; the root goes in first, with only its ground and Places, so the
	# ground finds the building pads (SculptedTerrain.pad_root) as it does when a zone is loaded whole.
	var parts: Array = root.get_children().filter(func(p: Node) -> bool: return p.name != &"Terrain" and p.name != &"Places")
	for p in parts:
		root.remove_child(p)
	if root.has_method(&"stream_parts"):
		parts.append_array(root.call(&"stream_parts"))
	# The enemy spawner last: it fills the zone's spawn points the frame it arrives, so they must all be there.
	var spawners := parts.filter(func(p: Node) -> bool: return p is SpawnDirector)
	for sp: SpawnDirector in spawners:
		parts.erase(sp)
		sp.spread = true  # a few enemies a frame, not the whole zone at once
	parts.append_array(spawners)
	_parts[id] = parts
	_total[id] = parts.size()


func _let_go(id: String) -> void:
	var root: Node = zones.get(id)
	if root and root.is_inside_tree():
		_emptied[id] = _open_chests(root)
	zones.erase(id)
	_state.erase(id)
	_parts.erase(id)
	_total.erase(id)
	if root:
		if root.is_inside_tree():
			root.queue_free()
		else:
			root.free()
	for other in zones:
		_refresh_edges(other)
	_refresh_stand_ins()


## The chests in a zone that have been opened and not filled again by a rest.
func _open_chests(root: Node) -> Array[NodePath]:
	var out: Array[NodePath] = []
	for n in get_tree().get_nodes_in_group(&"respawn_on_rest"):
		if n is LootChest and (n as LootChest).opened and root.is_ancestor_of(n):
			out.append(root.get_path_to(n))
	return out


## Someone rested (Shrine): the chests of zones that aren't loaded are full again too.
func on_rest() -> void:
	_emptied.clear()


func _after_load(id: String) -> void:
	for path: NodePath in _emptied.get(id, []):
		var chest := (zones[id] as Node).get_node_or_null(path) as LootChest
		if chest:
			chest.leave_open()
	_emptied.erase(id)
	for other in zones:
		_refresh_edges(other)
	_refresh_stand_ins()
	zone_loaded.emit(id)


func is_loaded(id: String) -> bool:
	return _state.get(id, "") == "loaded"


## How much of a zone is up (0..1).
func load_share(id: String) -> float:
	if is_loaded(id):
		return 1.0
	if not _parts.has(id):
		return 0.0
	return 1.0 - float((_parts[id] as Array).size()) / maxf(float(_total.get(id, 1)), 1.0)


## Someone here waits behind the travel screen for this zone ("" = no longer): it goes up before any other, and fast.
func rush(id: String) -> void:
	_rush = id


## Make sure a zone is (or will be) loaded, and keep it for a while (fast travel); await zone_loaded.
func ensure(id: String, keep_s := 20.0) -> void:
	if not Net.REALM_ZONES.has(id):
		return
	_pinned[id] = maxf(float(_pinned.get(id, 0.0)), keep_s)
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_net_ensure.rpc_id(1, id)
	elif not zones.has(id):
		_begin(id)


@rpc("any_peer", "call_remote", "reliable")
func _net_ensure(id: String) -> void:
	if multiplayer.is_server():
		ensure(id)


func _process(delta: float) -> void:
	for id in _pinned.keys():
		_pinned[id] = float(_pinned[id]) - delta
		if float(_pinned[id]) <= 0.0:
			_pinned.erase(id)
	_step_loading()
	_show_grounds()
	_hold_unplaced(delta)
	if not _streaming:
		return
	_decide_timer -= delta
	if _decide_timer <= 0.0:
		_decide_timer = 0.5
		_decide()


## Which zones are wanted: within LOAD_DIST of anyone (kept to UNLOAD_DIST once loaded), or pinned.
func _decide() -> void:
	var where: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group(&"player"):
		where.append((n as Node3D).global_position)
	for id: String in Net.REALM_ZONES:
		var sq := _square(id)
		var best := INF
		for p in where:
			best = minf(best, maxf(maxf(sq.position.x - p.x, p.x - sq.end.x), maxf(sq.position.y - p.z, p.z - sq.end.y)))
		var keep := LOAD_DIST if not zones.has(id) else UNLOAD_DIST
		var wanted := best < keep or _pinned.has(id)
		if wanted and not zones.has(id):
			_begin(id)
		elif not wanted and zones.has(id) and _state.get(id, "") == "loaded" and not where.is_empty():
			_let_go(id)


func _step_loading() -> void:
	var order: Array = _parts.keys()
	if order.has(_rush):
		order = [_rush]
	for id: String in order:
		var root: Node3D = zones.get(id)
		if root == null:
			continue
		if _state[id] == "fetching":
			_state[id] = "adding"
			add_child(root)
		var parts: Array = _parts[id]
		var t0 := Time.get_ticks_msec()
		var budget := RUSH_BUDGET_MS if id == _rush else ADD_BUDGET_MS
		while not parts.is_empty():
			var part: Variant = parts.pop_front()
			if part is Callable:
				var tp := Time.get_ticks_usec()
				(part as Callable).call()
				if time_parts:
					part_times.append(["(a castle piece)", (Time.get_ticks_usec() - tp) / 1000.0])
			else:
				if &"streamed" in part:
					part.streamed = true
				_add_part(root, part)
				if part.has_method(&"stream_steps"):   # it goes up in pieces: those next, before the other parts
					var steps: Array = []
					steps.append_array(part.call(&"stream_steps"))
					_total[id] = int(_total.get(id, 0)) + steps.size()
					steps.append_array(parts)
					parts = steps
					_parts[id] = parts
				elif part.has_method(&"scene_key"):
					break  # woods and plants go up at the end of the frame they are added: one kind a frame
			if Time.get_ticks_msec() - t0 >= budget:
				break
		if parts.is_empty():
			_parts.erase(id)
			_total.erase(id)
			_state[id] = "loaded"
			_after_load(id)
		return  # one zone at a time


## Add a part to its zone (under the node its "stream_parent" names, when it has one).
func _add_part(root: Node, part: Node) -> void:
	var t0 := Time.get_ticks_usec()
	(root.get_node(part.get_meta(&"stream_parent")) if part.has_meta(&"stream_parent") else root).add_child(part)
	if time_parts:
		part_times.append([part.name, (Time.get_ticks_usec() - t0) / 1000.0])


## Kept ground (Terrain3D) draws round the camera: only near its zone, and it must be told the camera.
func _show_grounds() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for id: String in _grounds:
		var g: Node3D = _grounds[id]
		var sq := _square(id)
		var p := cam.global_position
		var near := maxf(maxf(sq.position.x - p.x, p.x - sq.end.x), maxf(sq.position.y - p.z, p.z - sq.end.y)) < UNLOAD_DIST
		if g.visible != near:
			g.visible = near
		if near and g.get_meta(&"cam", 0) != cam.get_instance_id():
			g.set_meta(&"cam", cam.get_instance_id())
			g.call(&"set_camera", cam)


## The way down to the Gullet (and the west end of its yard) runs under the hills past the Tithelands' western
## edge: there is floor there although it is outside the zone's square. The box round the tunnel's corners,
## with room for the yard.
func _on_dug_ground(p: Vector3) -> bool:
	var box := Rect2(QuarryDescent.CORNERS[0], Vector2.ZERO)
	for c: Vector2 in QuarryDescent.CORNERS:
		box = box.expand(c)
	return p.y < QuarryDescent.MOUTH_Y + 4.0 and box.grow(12.0).has_point(Vector2(p.x, p.z))


## Your character stands still (no falling) while the ground under it isn't loaded yet.
func _hold_unplaced(_delta: float) -> void:
	var me := get_tree().get_first_node_in_group(&"local_player") as Node3D
	if me == null:
		return
	var inside: bool = _state.get("tithelands", "") == "loaded" and _on_dug_ground(me.global_position)
	for id: String in zones:
		# (Grown a little: right on the border between two loaded zones counts as on the ground.)
		if _state.get(id, "") == "loaded" and _square(id).grow(2.0).has_point(Vector2(me.global_position.x, me.global_position.z)):
			inside = true
			break
	if not inside and me.process_mode != Node.PROCESS_MODE_DISABLED:
		me.process_mode = Node.PROCESS_MODE_DISABLED
		_held = me
	elif inside and _held == me:
		me.process_mode = Node.PROCESS_MODE_INHERIT
		_held = null
