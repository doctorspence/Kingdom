extends "res://game/world/castle_works.gd"
## The castle builder with only the Great Keep in it (tests/keep_studio.gd).

func _bake_key() -> String:
	return ""


func _build() -> void:
	for s: Array in L.STAIRS:
		if _stair_opts(s).get("keep", false):
			_layout_stair(s)
	_keep()
	_commit()
