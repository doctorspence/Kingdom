extends RefCounted
## Clears old copies out of the disk cache (BakeCache, BakeScene, SculptedTerrain). Every change to the land or a
## builder saves a new copy under a new key, and nothing removed the old ones: they filled the owner's C: drive, and
## with no room for Windows' page file the game ran out of memory while loading (2026-12-31).
## Runs at the end of the loading screen (levels/realm/realm.gd). A copy removed too soon is only built again.
## Not in BakeCache itself: the saved copies' keys are made from that script's text, so changing it rebuilds everything.

## The newest copies kept of each thing: other branches and the checks share the folder.
const KEEP := 5
## Never touch anything this new (seconds): another copy of the game may be using it.
const SAFE_AGE := 3600
## A half-written file (its game closed while saving) goes after this long (seconds).
const TMP_AGE := 86400

const BAKES := "user://bake_cache"
const GROUNDS := "user://"


## Remove the old copies; returns how many files went.
static func sweep(now := int(Time.get_unix_time_from_system())) -> int:
	return sweep_dir(BAKES, "", now) + sweep_dir(GROUNDS, "terrain_cache_", now)


## One folder, only names starting with `prefix`.
static func sweep_dir(dir: String, prefix: String, now: int) -> int:
	var times := {}
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(prefix):
			times[f] = FileAccess.get_modified_time(dir.path_join(f))
	var gone := 0
	for f in old_copies(times, now):
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f))) == OK:
			gone += 1
	return gone


## Which of these files (name -> time saved) can go. Names that aren't a cache copy's are never picked.
static func old_copies(times: Dictionary, now: int) -> Array[String]:
	var copy := RegEx.create_from_string("^(.+)_(?:[0-9a-f]{24}|[0-9a-f]{12})\\.(bin|scn|res)$")
	var half := RegEx.create_from_string("^.+_(?:[0-9a-f]{24}|[0-9a-f]{12})\\.(?:bin|scn|res)\\.\\d+\\.tmp(?:\\.scn|\\.res)?$")
	var out: Array[String] = []
	var kinds := {}
	for f: String in times:
		var m := copy.search(f)
		if m:
			var kind := m.get_string(1) + "." + m.get_string(2)
			if not kinds.has(kind):
				kinds[kind] = []
			kinds[kind].append(f)
		elif half.search(f) and now - int(times[f]) > TMP_AGE:
			out.append(f)
	for kind: String in kinds:
		var names: Array = kinds[kind]
		names.sort_custom(func(a: String, b: String) -> bool: return times[a] > times[b])
		for f: String in names.slice(KEEP):
			if int(times[f]) > 0 and now - int(times[f]) > SAFE_AGE:   # 0: its time can't be read
				out.append(f)
	return out
