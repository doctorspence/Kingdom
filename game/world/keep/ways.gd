extends "res://game/world/keep/keep_room.gd"
## The keep's ways: the low walls round the stair wells (castle_works.gd draws and collides a plain one; this is its carving). Still to come:
## the flights' own parapets, the doorways and the spiral (docs/highcrown/great_keep/BRIEF.md).


func build() -> void:
	for hd: Dictionary in d.works._keep_holes():
		_well(hd)


## Blind arcades on every face of the wall, a moulded coping, and a newel with a ball at each corner.
func _well(hd: Dictionary) -> void:
	var b := MASON._new(7700 + int(hd.y), 0.6)
	var pale := MASON.mat(&"pale")
	var along := Vector3(hd.dir.x, 0, hd.dir.y)
	var side := Vector3(along.z, 0, -along.x)
	var w: float = hd.w
	var l: float = float(hd.len) + 0.3
	var mid2: Vector2 = (hd.lo + hd.end) * 0.5
	var mid := Vector3(mid2.x, 0, mid2.y)
	var walls: Array = []   # [middle, along, length]
	for sg: float in [-1.0, 1.0]:
		walls.append([mid + side * sg * (w * 0.5 + 0.15), along, l])
	walls.append([Vector3(hd.lo.x, 0, hd.lo.y) - along * 0.15, side, w + 0.6])
	for wl: Array in walls:
		var c: Vector3 = wl[0]
		var a: Vector3 = wl[1]
		var n: float = wl[2]
		var out := Vector3(a.z, 0, -a.x)
		var turn := Basis(a, Vector3.UP, a.cross(Vector3.UP))
		b.block(pale, c + Vector3(0, 1.13, 0), Vector3(n + 0.06, 0.13, 0.46), turn, 0.045)
		b.block(pale, c + Vector3(0, 1.035, 0), Vector3(n, 0.06, 0.38), turn, 0.02)
		b.block(pale, c + Vector3(0, 0.06, 0), Vector3(n, 0.12, 0.38), turn, 0.03)
		for sg: float in [-1.0, 1.0]:
			var face := out * sg
			MASON.arcade(b, c + face * 0.15 + Vector3(0, 0.12, 0), Basis(Vector3.UP.cross(face), Vector3.UP, face), n - 0.1, 0.89, maxi(3, roundi(n / 0.40)), false, 1, pale)
	for sg: float in [-1.0, 1.0]:
		for at: Vector3 in [Vector3(hd.lo.x, 0, hd.lo.y) - along * 0.15, mid + along * (l * 0.5 - 0.02)]:
			var p := at + side * sg * (w * 0.5 + 0.15)
			b.block(pale, p + Vector3(0, 0.68, 0), Vector3(0.40, 1.36, 0.40), Basis(side, Vector3.UP, side.cross(Vector3.UP)), 0.03)
			b.turned(pale, MASON._at(p + Vector3(0, 1.36, 0)), [Vector2(0.17, 0), Vector2(0.19, 0.03), Vector2(0.10, 0.07), Vector2(0.09, 0.10), Vector2(0.15, 0.17), Vector2(0.17, 0.25), Vector2(0.14, 0.34), Vector2(0.06, 0.40), Vector2(0.001, 0.42)])
	put(b.to_mesh(), Transform3D(Basis(), Vector3(0, float(hd.y), 0)), null, 70.0)
