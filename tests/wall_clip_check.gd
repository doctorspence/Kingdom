extends Node
## Finds things that cut through walls: every prop, tent, rock and tree trunk of a zone against every dry-stone wall,
## and every loose prop against the upright faces of the buildings. Compares the real triangles, not boxes.
## Bushes, grass, ivy and leafy branches may touch a wall and are left out.
## Headless (hand-placed things, a few seconds):
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- wall_clip_check [scene]
## Windowed, the scattered rocks and trees are tested too (they are not built in headless); there the walk-around props are
## merged into one mesh, so read those from the headless run.
## Prints CLIP lines: what, where it stands, the wall, how wide the cut is. PASS when there are none deeper than GRAZE.

const GRAZE := 0.06  ## cuts smaller than this (metres) are things leaning on or touching a wall
const SOFT := ["Grass", "Turf", "Shrubs", "Ferns", "Weeds", "Bracken", "Brambles", "Holly", "Bluebells", "Foxgloves", "WildGarlic",
	"Sorrel", "Ivy", "Mist", "OverhaulWalls", "OverhaulBushes", "OverhaulVerges", "OverhaulFields", "OverhaulCrows", "OverhaulPerchCrows",
	"OverhaulLife", "OverhaulSounds", "Terrain", "Gullet", "Players", "Hud", "Enemies", "Highcrown", "Vignette", "FellingAtmosphere", "Fungi", "StoryProps"]
const SOFT_WORDS := ["grass", "fern", "bush", "bramble", "ivy", "weed", "flower", "smoke", "flame", "fire_glow", "puddle", "cobweb", "moss", "debris_plant", "ground"]
## Fixed to a wall on purpose: gate lanterns, the mill ladder, the ivy StoryProps grows on the chapel and the watchtower.
const MOUNTED := ["CP17_iron_lantern", "TailraceLadder"]
const BUILDINGS := ["cottage", "barn", "mill", "chapel", "weir", "house", "forge", "inn", "stable", "watchtower", "palisade", "wall", "tower", "gate", "church", "keep"]  ## "stable_gate" is a fence panel

var _faces := {}
var _tm := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[1] if args.size() > 1 else "res://levels/tithelands/tithelands.tscn"
	var t0 := Time.get_ticks_msec()
	var scene: Node = load(path).instantiate()
	get_tree().root.add_child(scene)
	for i in 30:
		await get_tree().process_frame
	# Windowed: wait for the woods, rocks and plants, which are built over many frames.
	var last := -1
	var still := 0
	while DisplayServer.get_name() != "headless" and (still < 5 or _trees_missing(scene)):
		await get_tree().create_timer(0.4).timeout
		var n := scene.find_children("*", "MultiMeshInstance3D", true, false).size()
		still = still + 1 if n == last else 0
		last = n
		if Time.get_ticks_msec() - t0 > 200000:
			print("WALLCLIP FAIL: the woods never finished building")
			get_tree().quit(1)
			return
	# parts: {unit, top, mesh, xf, box}
	var walls: Array = []
	var houses: Array = []
	var props: Array = []
	for top in scene.get_children():
		if String(top.name) in SOFT:
			continue
		for p in _parts(scene, top):
			if String(top.name) == "OverhaulCottages":
				p.house = true
				houses.append(p)
				continue
			if String(top.name) == "StoneWalls":
				walls.append(p)
				continue
			props.append(p)
			var file := String(p.file).get_file().to_lower()
			for b: String in BUILDINGS:
				if file.contains(b) and not file.contains("stable_gate"):
					p.house = true
					houses.append(p)
					break
	print("WALLCLIP loaded in %d ms: %d wall pieces, %d building pieces, %d parts" % [Time.get_ticks_msec() - t0, walls.size(), houses.size(), props.size()])
	var found := {}
	for p in props:
		for w in walls:
			_pair(p, w, false, found)
		if not p.house and not p.tree:
			for h in houses:
				_pair(p, h, true, found)
	var bad := 0
	var keys := found.keys()
	keys.sort()
	for k: String in keys:
		var f: Dictionary = found[k]
		var s: Vector3 = (f.box as AABB).size
		var c: Vector3 = (f.box as AABB).get_center()
		if s.length() < GRAZE:
			continue
		bad += 1
		print("CLIP %s | cut at (%.1f, %.1f) %.2f x %.2f x %.2f m, %d crossings" % [k, c.x, c.z, s.x, s.y, s.z, f.n])
	print("WALLCLIP %s: %d cuts, %d ms" % ["PASS" if bad == 0 else "FAIL", bad, Time.get_ticks_msec() - t0])
	get_tree().quit(0 if bad == 0 else 1)


func _trees_missing(scene: Node) -> bool:
	for id: String in ["Woods", "Oaks"]:
		var n := scene.get_node_or_null(id)
		if n != null and n.find_children("*", "MultiMeshInstance3D", true, false).is_empty():
			return true
	return false


func _parts(scene: Node, top: Node) -> Array:
	var out: Array = []
	for n in [top] + top.find_children("*", "GeometryInstance3D", true, false):
		var unit: Node = n
		var file := ""
		var a: Node = n
		while a != scene and a != top:
			unit = a
			if a.scene_file_path != "":
				file = a.scene_file_path
				# the outermost instanced scene is the thing that was placed
			a = a.get_parent()
		if top.scene_file_path != "" and file == "":
			file = top.scene_file_path
		if unit is Node3D and not (unit as Node3D).is_visible_in_tree():
			continue
		var a2: Node = n
		while a2 != top and a2 != scene:
			if a2.scene_file_path == file:
				unit = a2
			a2 = a2.get_parent()
		var low := (String(unit.name) + file + String(n.name)).to_lower()
		var soft := false
		for s: String in SOFT_WORDS:
			soft = soft or low.contains(s)
		for s: String in MOUNTED:
			soft = soft or low.contains(s.to_lower())
		if soft:
			continue
		var tree := String(top.name) in ["Woods", "Oaks"]
		var at: Vector3 = (unit as Node3D).global_position if unit is Node3D else Vector3.ZERO
		var label := "%s/%s [%s] at (%.1f, %.1f)" % [top.name, unit.name, file.get_file(), at.x, at.z]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and n.is_visible_in_tree():
			var xf: Transform3D = n.global_transform
			out.append({"unit": unit, "label": label, "file": file if file != "" else String(unit.name), "mesh": n.mesh, "xf": xf, "box": xf * (n.mesh as Mesh).get_aabb(), "house": false, "tree": tree})
		elif DisplayServer.get_name() != "headless" and n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			var mm: MultiMesh = n.multimesh
			for i in mm.instance_count:
				var xf: Transform3D = n.global_transform * mm.get_instance_transform(i)
				out.append({"unit": n, "label": "%s/%s #%d at (%.1f, %.1f)" % [top.name, n.name, i, xf.origin.x, xf.origin.z], "file": String(n.name), "mesh": mm.mesh, "xf": xf, "box": xf * mm.mesh.get_aabb(), "house": false, "tree": tree})
	return out


func _pair(p: Dictionary, w: Dictionary, upright: bool, found: Dictionary) -> void:
	if p.unit == w.unit or not (p.box as AABB).intersects(w.box):
		return
	var zone := (p.box as AABB).intersection(w.box).grow(0.02)
	var hits: Array = []
	_edges(p, w, zone, upright, hits)
	_edges(w, p, zone, false, hits, upright)
	if p.tree:  # the trunk and its roots; a low leafy branch may hang over a wall, like a bush
		var stem: Vector3 = (p.xf as Transform3D).origin
		hits = hits.filter(func(h: Vector3) -> bool: return Vector2(h.x - stem.x, h.z - stem.z).length() < 1.6)
	if hits.is_empty():
		return
	var key := "%s THROUGH %s" % [p.label, w.label]
	if String(p.label).contains("Merged_"):
		key += " near (%d, %d)" % [roundi(hits[0].x / 2.0) * 2, roundi(hits[0].z / 2.0) * 2]
	if not found.has(key):
		found[key] = {"box": AABB(hits[0], Vector3.ZERO), "n": 0}
	for h: Vector3 in hits:
		found[key].box = (found[key].box as AABB).expand(h)
	found[key].n += hits.size()


## Every triangle edge of a that lies in the shared box, against the triangles of b.
func _edges(a: Dictionary, b: Dictionary, zone: AABB, b_upright: bool, hits: Array, a_upright := false) -> void:
	var f := _faces_of(a.mesh)
	var tm := _tm_of(b.mesh)
	if tm == null:
		return
	var xa: Transform3D = a.xf
	var inv := (b.xf as Transform3D).affine_inverse()
	var nb := ((b.xf as Transform3D).basis.inverse()).transposed()
	var lz := (xa.affine_inverse() * zone).grow(0.001)
	for i in range(0, f.size(), 3):
		var v0 := f[i]
		var v1 := f[i + 1]
		var v2 := f[i + 2]
		if not lz.intersects(AABB(v0, Vector3.ZERO).expand(v1).expand(v2)):
			continue
		var g0 := xa * v0
		var g1 := xa * v1
		var g2 := xa * v2
		if a_upright and absf((g1 - g0).cross(g2 - g0).normalized().y) > 0.5:
			continue
		for e in [[g0, g1], [g1, g2], [g2, g0]]:
			var r := tm.intersect_segment(inv * (e[0] as Vector3), inv * (e[1] as Vector3))
			if r.is_empty():
				continue
			if b_upright and absf((nb * (r.normal as Vector3)).normalized().y) > 0.5:
				continue
			hits.append((b.xf as Transform3D) * (r.position as Vector3))


func _faces_of(m: Mesh) -> PackedVector3Array:
	if not _faces.has(m):
		_faces[m] = m.get_faces()
	return _faces[m]


func _tm_of(m: Mesh) -> TriangleMesh:
	if not _tm.has(m):
		_tm[m] = m.generate_triangle_mesh()
	return _tm[m]
