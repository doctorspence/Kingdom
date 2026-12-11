extends "res://levels/tithelands/tithelands_land.gd"
## QA (round 3): the Tithelands land with the round-3 terrain relief switched off, for A/B checks
## (tests/qa_tithe_r3_raid.gd, tests/qa_tithe_r3.gd `norelief`). Never used by the game.


func relief_apply(h: PackedFloat32Array, _rd: PackedFloat32Array, _rw: PackedFloat32Array, _td: PackedFloat32Array,
		_pm: PackedFloat32Array, _fp: PackedFloat32Array, _n: int, _half: float, _cell: float, _places: Array) -> PackedFloat32Array:
	return h


func cache_extra() -> String:
	return "qa-norelief"
