extends Node
## The cache clean-up (game/world/cache_sweep.gd): keeps the newest copies, leaves everything else alone.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- cache_sweep_check
## Add "list" to print what it would remove from the real cache (removes nothing).

const Sweep := preload("res://game/world/cache_sweep.gd")
const DIR := "user://cache_sweep_check"

var _bad := 0


func _ready() -> void:
	var now := int(Time.get_unix_time_from_system())
	if OS.get_cmdline_user_args().has("list"):
		_list(now)
		get_tree().quit()
		return
	var times := {}
	for i in 8:
		times["scene_a_Yards_%024x.scn" % i] = now - 100000 + i
		times["terrain_a_%012x.bin" % i] = now - 60 - i
	times["scene_a_Woods_%024x.scn" % 1] = now - 9000000
	times["scene_a_Yards_%024x.scn.123.tmp.scn" % 1] = now - 90000
	times["plants_a_%012x.bin.123.tmp" % 2] = now - 60
	times["settings.cfg"] = 1
	times["terrain_cache_Terrain.bin"] = 1
	times["wizard_abcdef.png"] = 1
	var out := Sweep.old_copies(times, now)
	_ok(out.size() == 4, "three old copies and one half-written file go (%d)" % out.size())
	for i in 3:
		_ok(out.has("scene_a_Yards_%024x.scn" % i), "old copy %d goes" % i)
	_ok(out.has("scene_a_Yards_%024x.scn.123.tmp.scn" % 1), "the old half-written file goes")

	DirAccess.make_dir_recursive_absolute(DIR)
	for i in 7:
		_touch("pieces_b_%024x.res" % i)
	_touch("notes.txt")
	_ok(Sweep.sweep_dir(DIR, "", now) == 0, "files just saved stay")
	_ok(Sweep.sweep_dir(DIR, "other_", now + 7200) == 0, "files without the prefix stay")
	_ok(Sweep.sweep_dir(DIR, "", now + 7200) == 2, "later, two of seven are removed")
	var left := DirAccess.get_files_at(DIR)
	_ok(left.size() == 6 and left.has("notes.txt"), "five copies and the other file are left")
	for f in left:
		DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(DIR)
	print("CACHE SWEEP CHECK: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	get_tree().quit(0 if _bad == 0 else 1)


func _touch(f: String) -> void:
	FileAccess.open(DIR.path_join(f), FileAccess.WRITE).store_string("x")


func _ok(good: bool, what: String) -> void:
	print("  %s   %s" % ["ok" if good else "BAD", what])
	if not good:
		_bad += 1


func _list(now: int) -> void:
	for d: Array in [[Sweep.BAKES, ""], [Sweep.GROUNDS, "terrain_cache_"]]:
		var times := {}
		for f in DirAccess.get_files_at(d[0]):
			if f.begins_with(d[1]):
				times[f] = FileAccess.get_modified_time(String(d[0]).path_join(f))
		var t := Time.get_ticks_msec()
		var old := Sweep.old_copies(times, now)
		var size := 0
		for f in old:
			size += FileAccess.open(String(d[0]).path_join(f), FileAccess.READ).get_length()
			print("OLD ", f)
		print("LIST %s: %d of %d files, %d MB, sorted in %d ms" % [d[0], old.size(), times.size(), size / 1048576, Time.get_ticks_msec() - t])
