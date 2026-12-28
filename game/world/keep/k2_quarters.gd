extends "res://game/world/keep/keep_room.gd"
## For now the room as it was (castle_dressing.gd); its new look is planned in docs/highcrown/great_keep/BRIEF.md.


func build() -> void:
	d._keep_quarters(inner, fy, ceil_y, holes)
