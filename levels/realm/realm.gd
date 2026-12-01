extends Node3D
## The open world: the zones in Net.REALM_ZONES loaded side by side, each at its place in the
## realm (Net.ZONE_ORIGINS), so you walk from the Tithelands' outpost through the village's north
## gate into Highcrown's war camp, and on out of the North Postern down the Postern Stair into
## the Sallow Mire, without any loading (docs/approach/approach_plan.png).
##
## Each zone is still its own scene (and still runs on its own for the checks). Here:
## - the first zone keeps the parts there is only one of in a world: the player and their
##   spawner, the session, the HUD, the sky, sun, day and night, enemy sleep and the shadow
##   budget; the other zones' copies are left out;
## - where two zones meet, their invisible edge walls, the way-out boxes between them, and
##   the Tithelands' stand-in castle on the skyline (the real one is here now) are left out;
##   beyond the shared stretch the edge walls stay, so you can't walk off into the backdrop;
## - each zone's backdrop hills and their trees give way to the zone next door
##   (SculptedTerrain.neighbours), and the later zone's ground blends to the earlier one's along
##   the shared edge (SculptedTerrain.seams), so the two meet without a step.
## Everything is decided before the zones enter the tree, so it is the same on every machine
## and the network paths match (each zone keeps its own Enemies spawner).

## Only one of these per world: kept in the first zone, left out of the others.
const SHARED := ["WorldEnvironment", "Sun", "DayNight", "Players", "PlayerSpawner", "SpawnPoints",
	"GameSession", "Hud", "Vignette", "ShadowBudget", "EnemySleep"]
## Stand-ins and ways out between zones that are walked between here: [zone, node path]. (Their
## arrival points stay: a zone run on its own hands you into the open world at the right spot,
## and Net._net_jump uses them.)
const JOINED_OUT := [
	["tithelands", "Highcrown"],               # the skyline model of the castle
	["tithelands", "Exits/ToHighcrown"],
	["highcrown", "Exits/ToTithelands"],
	["highcrown", "Exits/ToSallowMire"],
	["sallow_mire", "Exits/ToHighcrown"],
]
## Stretches of a shared edge that stay walled: "earlier zone|later zone" -> x ranges in the
## earlier zone's metres. Highcrown's river gorge (x 95 and east) meets the Mire low: open, you
## could walk round the castle into the Mire and up the Postern Stair to the North Postern
## without facing Aubrecht. The ground still meets there (no gap); only the walking is stopped.
const KEEP_CLOSED := {
	"highcrown|sallow_mire": [Vector2(95.0, 1000.0)],
}
## How far the ground blends to the neighbour's along a shared edge (metres).
const SEAM_BAND := 25.0

var zones := {}   # zone id -> its root node


func _ready() -> void:
	var ids: Array[String] = Net.REALM_ZONES
	var built := {}
	for id in ids:
		var root: Node3D = (load(Net.ZONES[id]) as PackedScene).instantiate()
		root.position = Net.ZONE_ORIGINS[id]
		if id != ids[0]:
			for n: String in SHARED:
				_drop(root, n)
		for j: Array in JOINED_OUT:
			if j[0] == id:
				_drop(root, j[1])
		built[id] = root
	# Shared edges, the backdrop and the seams: decided before any zone builds itself.
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			_join(ids[i], built[ids[i]], ids[k], built[ids[k]])
	for id in ids:
		zones[id] = built[id]
		add_child(built[id])


func _drop(root: Node, path: String) -> void:
	var n := root.get_node_or_null(NodePath(path))
	if n:
		n.get_parent().remove_child(n)
		n.free()


func _terrain(root: Node) -> ZoneTerrain:
	return root.get_node_or_null(^"Terrain") as ZoneTerrain


## Two zones loaded together: if they touch along a north/south edge, open that edge.
func _join(a_id: String, a: Node3D, b_id: String, b: Node3D) -> void:
	var ta := _terrain(a)
	var tb := _terrain(b)
	if ta == null or tb == null:
		return
	var off := b.position - a.position          # b's origin in a's metres
	# Each backdrop gives way to the other zone.
	for pair in [[ta, tb, off], [tb, ta, -off]]:
		var t: ZoneTerrain = pair[0]
		var other: ZoneTerrain = pair[1]
		var o: Vector3 = pair[2]
		if "neighbours" in t:
			var list: Array[Rect2] = t.get("neighbours")
			list.append(Rect2(o.x - other.size * 0.5, o.z - other.size * 0.5, other.size, other.size))
			t.set("neighbours", list)
	# Which edge they share: b north of a (a's north edge on b's south edge), or b south of a.
	var ha := ta.size * 0.5
	var hb := tb.size * 0.5
	var north: bool = absf((off.z + hb) - (-ha)) < 1.0
	var south: bool = absf((off.z - hb) - ha) < 1.0
	if not north and not south:
		return
	# The shared stretch along x, in a's metres.
	var x0 := maxf(-ha, off.x - hb)
	var x1 := minf(ha, off.x + hb)
	if x1 <= x0:
		return
	# Edge walls: open them along the shared stretch (less any stretch kept closed), keep the rest.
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
		opens_b.append(o - Vector2(off.x, off.x))
	_open_edge(a, "EdgeN" if north else "EdgeS", opens)
	_open_edge(b, "EdgeS" if north else "EdgeN", opens_b)
	# The later zone's ground meets the earlier one's along the edge.
	if "seams" in tb:
		var edge_z_in_a := -ha if north else ha
		var dy := a.position.y - b.position.y
		var seam := {"side": "south" if north else "north", "x0": x0 - off.x, "x1": x1 - off.x, "band": SEAM_BAND,
			"height": func(xb: float) -> float: return ta.height_at(xb + off.x, edge_z_in_a) + dy}
		var list: Array[Dictionary] = tb.get("seams")
		list.append(seam)
		tb.set("seams", list)


## Replace an edge wall (a box along x) by the parts of it outside the open stretches (zone metres).
func _open_edge(root: Node3D, edge_name: String, opens: Array[Vector2]) -> void:
	var edge := root.get_node_or_null(NodePath(edge_name)) as StaticBody3D
	if edge == null:
		return
	var cs := edge.get_node_or_null(^"Shape") as CollisionShape3D
	var box := cs.shape as BoxShape3D if cs else null
	if box == null:
		_drop(root, edge_name)
		return
	var cx := edge.position.x
	var half := box.size.x * 0.5
	var pieces: Array[Vector2] = [Vector2(cx - half, cx + half)]
	for o in opens:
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
		piece.name = "%sKeep%d" % [edge_name, i]
		for g in edge.get_groups():
			piece.add_to_group(g)
		piece.position = Vector3((pieces[i].x + pieces[i].y) * 0.5, edge.position.y, edge.position.z)
		var pcs := CollisionShape3D.new()
		var pb := BoxShape3D.new()
		pb.size = Vector3(pieces[i].y - pieces[i].x, box.size.y, box.size.z)
		pcs.shape = pb
		piece.add_child(pcs)
		root.add_child(piece)
	_drop(root, edge_name)
