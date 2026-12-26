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
