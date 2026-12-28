extends "res://game/world/keep/keep_room.gd"
## K4, the Throne Hall: the throne end (the north wall under the hall's great arch) and the hearth that faces it from the south wall.
## A painted wall of gilt rays, the great gilt cross with its garnets, the empty stone throne between two crouching lions, and on either side two
## ranks of helmed knights in arcades. The figures are carved by tools/keep/pieces/k4t_all.py.

const K4T := "res://assets/castle/keep/k4t/"
const STONE := Color(1.36, 1.31, 1.21)
const CROSS_Y := 9.7   # the middle of the great cross, over the floor; the rays of k4t/wall.tres start there


func build() -> void:
	var z0 := inner.position.y
	var z1 := inner.end.y
	_painted_wall(z0)
	_dais(z0)
	_ranks(z0)
	_hearth(z1)


func _painted_wall(z0: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(6.2, 14.0)
	var m := (load(K4T + "wall.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3.ONE   # the quad's own 0..1
	put(q, Transform3D(Basis(), Vector3(0, fy + 7.0, z0 + 0.05)), m)
	carved(K4T + "cross", Transform3D(Basis(), Vector3(0, fy + CROSS_Y, z0 + 0.42)),
			{"tint": STONE, "paint_a": Color(0.42, 0.012, 0.02), "paint_b": Color(0.02, 0.05, 0.30), "gilt": Color(0.95, 0.68, 0.28), "paint_left": 1.0, "dirt": 0.75})
	# Lit from below by the candles on the dais, and a little from in front, so the gilding answers wherever you stand.
	d._k_lamp(Vector3(0, fy + 6.0, z0 + 2.6), Color(1.0, 0.72, 0.42), 4.2, 9.0, false, 0.12, 1.2)


func _dais(z0: float) -> void:
	var b := MASON._new(7601)
	var pale := MASON.mat(&"pale")
	var dark := MASON.mat(&"dark")
	b.block(pale, Vector3(0, 0.14, 1.0), Vector3(8.0, 0.28, 2.0), Basis.IDENTITY, 0.03)
	b.block(pale, Vector3(0, 0.28, 0.6), Vector3(5.6, 0.56, 1.2), Basis.IDENTITY, 0.03)
	b.block(dark, Vector3(0, 0.13, 1.995), Vector3(7.7, 0.10, 0.02), Basis.IDENTITY, 0.004)
	b.block(dark, Vector3(0, 0.42, 1.195), Vector3(5.3, 0.12, 0.02), Basis.IDENTITY, 0.004)
	MASON.band(b, Vector3(-3.8, 0.09, 2.0), Vector3(3.8, 0.09, 2.0), 0.09, 1, MASON.mat(&"gilt"))
	MASON.band(b, Vector3(-2.6, 0.375, 1.2), Vector3(2.6, 0.375, 1.2), 0.09, 1, MASON.mat(&"gilt"))
	put(b.to_mesh(), Transform3D(Basis(), Vector3(0, fy, z0)))
	solid(Transform3D(Basis(), Vector3(0, fy + 0.14, z0 + 1.0)), Vector3(8.0, 0.28, 2.0))
	solid(Transform3D(Basis(), Vector3(0, fy + 0.28, z0 + 0.6)), Vector3(5.6, 0.56, 1.2))
	d._overlay(d.RUG_RED, Rect2(-0.85, z0 + 1.2, 1.7, 0.8), fy + 0.28, 0.0)
	carved(K4T + "throne", Transform3D(Basis(), Vector3(0, fy + 0.55, z0 + 0.80)),
			{"tint": STONE, "paint_a": Color(0.34, 0.025, 0.03), "paint_b": Color(0.62, 0.57, 0.45), "gilt": Color(0.92, 0.66, 0.28), "paint_left": 0.85, "dirt": 0.8})
	solid(Transform3D(Basis(), Vector3(0, fy + 0.95, z0 + 0.85)), Vector3(1.9, 0.8, 1.2))
	solid(Transform3D(Basis(), Vector3(0, fy + 2.4, z0 + 0.30)), Vector3(2.0, 3.8, 0.3))
	d._k_lamp(Vector3(0, fy + 3.4, z0 + 3.0), Color(1.0, 0.68, 0.38), 1.7, 5.0, false, 0.12, 1.2)
	for sx: float in [-1.0, 1.0]:
		d._k_candelabra(Vector3(sx * 2.05, fy + 0.56, z0 + 0.72), 2.7)
		d._k_brazier(Vector3(sx * 3.45, fy + 0.28, z0 + 1.35), true, 2.8, 8.5)


## Two ranks of helmed knights on either side, each man under his own arch.
func _ranks(z0: float) -> void:
	var men := [[], []]
	for sx: float in [-1.0, 1.0]:
		var b := MASON._new(7610, 0.6)
		var stone := MASON.mat(&"stone")
		var pale := MASON.mat(&"pale")
		b.block(stone, Vector3(0, 0.26, 0.36), Vector3(3.92, 0.52, 0.72), Basis.IDENTITY, 0.03)
		b.block(pale, Vector3(0, 0.07, 0.40), Vector3(4.0, 0.14, 0.84), Basis.IDENTITY, 0.04)
		MASON.zigzag(b, pale, Vector3(-1.9, 0.33, 0.73), Vector3(1.9, 0.33, 0.73), Vector3.UP, 0.2, 19, 0.022)
		for t in 2:
			var y := 0.52 + t * 2.56   # both ranks stay under the hall's ledge at 5.7
			b.block(pale, Vector3(0, y + 0.07, 0.39), Vector3(4.0, 0.14, 0.80), Basis.IDENTITY, 0.03)
			MASON.band(b, Vector3(-1.95, y + 0.07, 0.79), Vector3(1.95, y + 0.07, 0.79), 0.12, t, pale)
			b.block(d.RED, Vector3(0, y + 1.33, 0.03), Vector3(3.86, 2.40, 0.04), Basis.IDENTITY, 0.004)
			for k in 5:
				MASON.column(b, Vector3((k - 2) * 0.965 * 0.985, y + 0.14, 0.62), 0.046, 1.92, 0, 2, pale)
			for k in 4:
				MASON._hoop(b, pale, Transform3D(Basis(), Vector3((k - 1.5) * 0.965, y + 2.06, 0.62)), 0.475, 0.05, 0.0, PI, 20)
				MASON._hoop(b, pale, Transform3D(Basis(), Vector3((k - 1.5) * 0.965, y + 2.06, 0.60)), 0.40, 0.028, 0.0, PI, 20)
			for k in 4:
				var x := (k - 1.5) * 0.965
				men[(k + t) % 2].append(facing(Vector3(sx * 5.42 + x, fy + y + 0.14, z0 + 0.32), Vector2(-sx * 0.10, 1.0), 0.98))
		b.block(pale, Vector3(0, 5.66, 0.39), Vector3(4.0, 0.12, 0.80), Basis.IDENTITY, 0.04)
		put(b.to_mesh(), Transform3D(Basis(), Vector3(sx * 5.42, fy, z0)))
		solid(Transform3D(Basis(), Vector3(sx * 5.42, fy + 2.86, z0 + 0.31)), Vector3(3.95, 5.72, 0.62))
		d._k_lamp(Vector3(sx * 5.3, fy + 2.6, z0 + 2.6), Color(1.0, 0.64, 0.34), 2.8, 5.5, false, 0.16, 1.2)
	var look := {"tint": STONE * 1.12, "paint_a": Color(0.36, 0.03, 0.035), "paint_b": Color(0.60, 0.56, 0.46), "gilt": Color(0.88, 0.62, 0.27), "paint_left": 0.72, "dirt": 0.7}
	carved_many(K4T + "knight_sword", men[0], look)
	carved_many(K4T + "knight_shield", men[1], look)


## The great hearth in the middle of the south wall, seen from the throne down the whole hall, the Order's banner over it.
func _hearth(z1: float) -> void:
	var b := Basis(Vector3.UP, PI)
	put(MASON.fireplace(), Transform3D(b.scaled(Vector3.ONE * 1.8), Vector3(0, fy, z1 + 0.12)))
	for sx: float in [-1.0, 1.0]:
		solid(Transform3D(Basis(), Vector3(sx * 1.95, fy + 1.7, z1 - 0.38)), Vector3(0.64, 3.4, 0.76))
	solid(Transform3D(Basis(), Vector3(0, fy + 1.4, z1 - 0.2)), Vector3(3.4, 2.8, 0.4))
	solid(Transform3D(Basis(), Vector3(0, fy + 0.3, z1 - 0.55)), Vector3(2.5, 0.6, 0.8))   # the logs: nobody walks into the fire
	solid(Transform3D(Basis(), Vector3(0, fy + 4.6, z1 - 0.55)), Vector3(4.9, 3.6, 1.2))
	d._k_log_fire(Vector3(0, fy + 0.2, z1 - 0.55), b, 2.5, 1.5, 0.8, 7.0, 11.0)
	var q := QuadMesh.new()   # the same painted wall inside the hall's southern arch, the banner over its rays
	q.size = Vector2(6.2, 8.4)   # its upper part only: under it the hearth's own stones
	var m := (load(K4T + "wall.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3(1.0, 0.6, 1.0)
	put(q, Transform3D(b, Vector3(0, fy + 9.8, z1 - 0.05)), m)
	d._standard(Vector3(0, fy + 13.0, z1 - 0.12), Vector2(0, -1), 2.9, 5.6)
