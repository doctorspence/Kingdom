extends Node
## Automated check of character/world saving: backup copy, recovery from a
## crash between steps, and names that clean to the same file name.
##   ... --headless --script res://tests/run.gd -- save_check

var _bad := 0


func _ready() -> void:
	_run.call_deferred()


func _ck(label: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + label)
	if not ok:
		_bad += 1


func _run() -> void:
	var stem := "z%08x" % randi()
	var a := stem + "!"
	var b := stem + "?"
	_ck("a save succeeds", SaveSystem.save_character({"name": a, "level": 3}))
	_ck("it loads back", SaveSystem.load_character(a).get("level") == 3)
	SaveSystem.save_character({"name": a, "level": 4})
	_ck("second save replaces it", SaveSystem.load_character(a).get("level") == 4)
	_ck("the previous save is kept as .bak", FileAccess.file_exists(SaveSystem.file_for(a) + ".bak"))
	# A crash after the old file was moved away but before the new one moved in.
	var path := SaveSystem.file_for(a)
	DirAccess.rename_absolute(path, path + ".tmp")
	_ck("a lone .tmp still loads", SaveSystem.load_character(a).get("level") == 4)
	DirAccess.remove_absolute(path + ".tmp")
	_ck("a lone .bak still loads", SaveSystem.load_character(a).get("level") == 3)
	SaveSystem.save_character({"name": a, "level": 5})
	# A name that cleans to the same file must not overwrite.
	SaveSystem.save_character({"name": b, "level": 9})
	_ck("similar names keep separate saves", SaveSystem.load_character(a).get("level") == 5 and SaveSystem.load_character(b).get("level") == 9)
	DirAccess.rename_absolute(SaveSystem.file_for(a), SaveSystem.file_for(a) + ".tmp")
	_ck("a character with only a .tmp is still listed", SaveSystem.list_characters().filter(func(d): return d.get("name") == a).size() == 1)
	DirAccess.rename_absolute(SaveSystem.file_for(a) + ".tmp", SaveSystem.file_for(a))
	_ck("both are listed", SaveSystem.list_characters().filter(func(d): return d.get("name") in [a, b]).size() == 2)
	var hashed := SaveSystem.file_for(b)
	_cleanup([a])
	_ck("removing the first character keeps the second playable", SaveSystem.exists(b) and SaveSystem.load_character(b).get("level") == 9)
	DirAccess.rename_absolute(hashed, hashed + ".bak")
	_ck("a hashed backup alone still loads", SaveSystem.load_character(b).get("level") == 9)
	SaveSystem.save_character({"name": b, "level": 10})
	_ck("saving again uses the original slot", SaveSystem.file_for(b) == hashed and SaveSystem.load_character(b).get("level") == 10)
	_cleanup([b])
	_ck("cleanup leaves no duplicate roster entries", not FileAccess.file_exists(hashed + ".bak") and not SaveSystem.exists(b))

	# The literal name of the old hash slot is itself a valid character name.
	var literal := hashed.get_file().get_basename()
	SaveSystem.save_character({"name": a, "level": 1})
	SaveSystem.save_character({"name": literal, "level": 4})
	_ck("a filename lookalike is not the second character", not SaveSystem.exists(b))
	SaveSystem.save_character({"name": b, "level": 8})
	_ck("the lookalike's save is untouched", SaveSystem.load_character(literal).get("level") == 4)
	_cleanup([a, literal])
	_ck("the second character remains findable on its own", SaveSystem.load_character(b).get("level") == 8)
	_cleanup([b])

	SaveSystem.save_world({"name": a, "day": 1})
	SaveSystem.save_world({"name": b, "day": 7})
	SaveSystem.delete_world(a)
	_ck("deleting a similarly named world preserves progress", SaveSystem.load_world(b).get("day") == 7)
	SaveSystem.delete_world(b)
	print("%s: %d problem(s)" % ["FAIL" if _bad else "PASS", _bad])
	get_tree().quit(1 if _bad else 0)


func _cleanup(names: Array) -> void:
	for n in names:
		var p := SaveSystem.file_for(n)
		for s in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(p + s):
				DirAccess.remove_absolute(p + s)
