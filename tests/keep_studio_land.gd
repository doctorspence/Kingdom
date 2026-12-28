extends "res://game/world/zone_terrain.gd"
## Flat ground at the Great Keep's foot (tests/keep_studio.gd).

func _ready() -> void:
	pass


func height_at(_x: float, _z: float) -> float:
	return 24.0


func _process(_dt: float) -> void:
	pass
