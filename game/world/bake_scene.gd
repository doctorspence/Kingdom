class_name BakeScene
## A builder's finished nodes, kept as a scene in user://bake_cache/ and loaded back next time,
## so a zone doesn't spend seconds rebuilding the same castle, ground or woods (the BakeCache
## idea, for whole node trees). Loading a saved tree and adding it in one go takes a fraction
## of what building it did; the open world's streamer (levels/realm/realm.gd) can also start
## reading the files in the background (prefetch) before the zone is added, so loading a zone
## as you walk towards it doesn't stop the game.
##
## A builder: work out its key (everything the result depends on; "" = don't cache), then
##   var held := BakeScene.load_holder(kind, key)  -> its saved tree, or null
##   ... else build everything under one holder node, then BakeScene.save(holder, kind, key).
## Exported games have no script source, so BakeCache gives no key there and nothing is cached.

## In pieces: a big tree (the castle, its furnishings, its yards) is saved as many small scenes in one file
## (save_pieces), so the open world can add it over many frames. A file read once stays read (`_read`): the open
## world reads them while the game loads (read_pieces) and nothing is read from disk as you walk up.

## Nodes in one piece, about: making them takes a few milliseconds.
const PIECE_NODES := 40
## A saved body with more shapes than this is saved as several bodies.
const BODY_SHAPES := 200

## Pieces files already read: path -> Resource.
static var _read := {}
## While true, saved trees that load_holder reads stay in memory too (`_kept`): the open world's grounds.
static var keeping := false
static var _kept := {}
## Files being read in the background: path -> true.
static var _pending := {}


static func path(kind: String, key: String) -> String:
	return "user://bake_cache/scene_%s_%s.scn" % [kind.validate_filename(), key.sha256_text().substr(0, 24)]


## Start reading a saved tree in the background (nothing happens if it isn't there).
static func prefetch(kind: String, key: String) -> void:
	if key == "":
		return
	var p := path(kind, key)
	if _pending.has(p) or not FileAccess.file_exists(p):
		return
	if ResourceLoader.load_threaded_request(p, "PackedScene", false, ResourceLoader.CACHE_MODE_REUSE) == OK:
		_pending[p] = true


## Is every background read started for these done (or not started at all)?
static func all_ready() -> bool:
	for p: String in _pending:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


## Read a saved tree now and keep it in memory (nothing happens if it isn't there).
static func keep(kind: String, key: String) -> void:
	var p := path(kind, key)
	if key != "" and not _kept.has(p) and FileAccess.file_exists(p):
		_kept[p] = ResourceLoader.load(p, "PackedScene", ResourceLoader.CACHE_MODE_REUSE)


## The saved tree for this key, as a fresh holder node (not yet in the tree), or null.
static func load_holder(kind: String, key: String) -> Node:
	if key == "":
		return null
	var p := path(kind, key)
	var ps: PackedScene = null
	if _pending.has(p):
		_pending.erase(p)
		ps = ResourceLoader.load_threaded_get(p) as PackedScene
	elif FileAccess.file_exists(p):
		ps = ResourceLoader.load(p, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if ps == null:
		return null
	if keeping:
		_kept[p] = ps
	var h := ps.instantiate()
	if h == null:
		return null
	if String(h.get_meta(&"bake_key", "")) != key:
		h.free()
		return null
	return h


## Save `holder` and everything built under it (it stays as it is; add it to the tree after).
## Instanced scenes inside keep their own insides (saved as a reference to their scene).
static func save(holder: Node, kind: String, key: String) -> void:
	if key == "":
		return
	holder.set_meta(&"bake_key", key)
	for n in holder.find_children("*", "", true, false):
		if n.owner == null:
			n.owner = holder
	var ps := PackedScene.new()
	if ps.pack(holder) != OK:
		return
	DirAccess.make_dir_recursive_absolute("user://bake_cache")
	var p := path(kind, key)
	var tmp := "%s.%d.tmp.scn" % [p, OS.get_process_id()]  # its own name: two copies of the game may save at once
	if ResourceSaver.save(ps, tmp, ResourceSaver.FLAG_COMPRESS) == OK:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
		DirAccess.rename_absolute(tmp, p)
	# Nodes saved: drop the owners again, so the holder can be moved and freed as usual.
	for n in holder.find_children("*", "", true, false):
		if n.owner == holder:
			n.owner = null


# ---- in pieces --------------------------------------------------------------------------

static func pieces_path(kind: String, key: String) -> String:
	return "user://bake_cache/pieces_%s_%s.res" % [kind.validate_filename(), key.sha256_text().substr(0, 24)]


## The saved pieces for this key: a Resource with the metadata given to save_pieces and "pieces" (PackedScenes, each
## a holder whose children are the nodes: add_piece), or null. What it holds is shared: copy arrays before changing them.
static func read_pieces(kind: String, key: String) -> Resource:
	if key == "":
		return null
	var p := pieces_path(kind, key)
	if not _read.has(p):
		if not FileAccess.file_exists(p):
			return null
		var r := ResourceLoader.load(p)
		if r == null or String(r.get_meta(&"bake_key", "")) != key:
			return null
		_read[p] = r
	return _read[p]


## Make one piece's nodes and add them to `parent`.
static func add_piece(piece: PackedScene, parent: Node) -> void:
	var h := piece.instantiate()
	for c in h.get_children():
		h.remove_child(c)
		_disown(c, h)
		parent.add_child(c)
	h.free()


## A material's own value before anything changed it. The pieces' materials stay in memory and are shared, so a
## script that makes one flicker must not take a value it left there earlier for the real one.
static func own_value(m: Material, prop: StringName) -> Variant:
	var k := StringName("own_" + prop)
	if not m.has_meta(k):
		m.set_meta(k, m.get(prop))
	return m.get_meta(k)


static func _disown(n: Node, was: Node) -> void:
	if n.owner == was:
		n.owner = null
	for c in n.get_children():
		_disown(c, was)


## Save everything under `parent` in pieces, with `extra` as metadata. The nodes are taken off `parent` and freed:
## load them back with read_pieces and add_piece. False when it couldn't be saved (the nodes then stay as they are).
static func save_pieces(parent: Node, kind: String, key: String, extra := {}) -> bool:
	if key == "":
		return false
	var pieces: Array[PackedScene] = []
	var held: Array[Node] = []
	for c in _split_bodies(parent):
		var size := 1 + c.find_children("*", "", true, false).size()
		if held.is_empty() or int(held[-1].get_meta(&"size")) + size > PIECE_NODES:
			var h := Node3D.new()
			h.set_meta(&"size", 0)
			held.append(h)
		held[-1].set_meta(&"size", int(held[-1].get_meta(&"size")) + size)
		c.get_parent().remove_child(c)
		held[-1].add_child(c)
	var ok := true
	for h in held:
		for n in h.find_children("*", "", true, false):
			if n.owner == null:
				n.owner = h
		var ps := PackedScene.new()
		ok = ok and ps.pack(h) == OK
		pieces.append(ps)
	var r := Resource.new()
	for k: StringName in extra:
		r.set_meta(k, extra[k])
	r.set_meta(&"bake_key", key)
	r.set_meta(&"pieces", pieces)
	if ok:
		DirAccess.make_dir_recursive_absolute("user://bake_cache")
		var p := pieces_path(kind, key)
		var tmp := "%s.%d.tmp.res" % [p, OS.get_process_id()]
		ok = ResourceSaver.save(r, tmp, ResourceSaver.FLAG_COMPRESS) == OK
		if ok:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
			DirAccess.rename_absolute(tmp, p)
			ok = FileAccess.file_exists(p)
	for h in held:
		if not ok:
			for c in h.get_children():
				h.remove_child(c)
				_disown(c, h)
				parent.add_child(c)
		h.free()
	return ok


## The children of `parent`, a body with very many shapes given as several (one piece can't hold thousands).
static func _split_bodies(parent: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c in parent.get_children():
		var body := c as StaticBody3D
		if body == null or body.get_child_count() <= BODY_SHAPES or body.get_script() != null:
			out.append(c)
			continue
		var shapes := body.get_children()
		for i in range(0, shapes.size(), PIECE_NODES - 1):
			var part: StaticBody3D = body
			if i > 0:
				part = StaticBody3D.new()
				part.name = "%s_%d" % [body.name, i / (PIECE_NODES - 1)]
				part.transform = body.transform
				part.collision_layer = body.collision_layer
				part.collision_mask = body.collision_mask
				part.physics_material_override = body.physics_material_override
				for g in body.get_groups():
					part.add_to_group(g, true)
				parent.add_child(part)
				for s: Node in shapes.slice(i, i + PIECE_NODES - 1):
					body.remove_child(s)
					part.add_child(s)
			out.append(part)
	return out
