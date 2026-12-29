@tool
extends Ladder
## The quarry's long ladder: split poles with the rungs let in and lashed, propped off the rock and tied back at the head.
## Only the look differs from Ladder: rails, rungs, climb points and the step off at the top are where they were.

const Build := preload("res://game/world/mouth/works_build.gd")


func _build() -> void:
	if not is_inside_tree():
		return
	if _visual:
		_visual.queue_free()
	_visual = Node3D.new()
	add_child(_visual)
	var b := Build.new()
	b.rng.seed = 77
	var surface := maxf(top_exit.y, height)
	var rail_top_y := surface + ABOVE
	var dir := -1.0 if top_exit.z == 0.0 else signf(top_exit.z)
	for side: float in [-RAIL_X, RAIL_X]:
		var y := -SINK
		var k := 0
		while y < rail_top_y - 0.05:   # two poles scarfed end to end, lashed where they lap
			var end := minf(y + 5.4, rail_top_y)
			var x := side + signf(side) * 0.035 * (k % 2)
			b.turned(&"wood", Vector3(x, y, -0.02 * (k % 2)), Vector3.UP, [Vector2(0.06, 0.0), Vector2(0.056, (end - y) * 0.5), Vector2(0.046, end - y)], 7, b.tone(0.6, 0.85))
			if k > 0:
				b.lash(Vector3(side, y + 0.18, 0), Vector3.UP, 0.09, 5)
			if end >= rail_top_y:
				break
			y = end - 0.5
			k += 1
	for i in range(1, int((height - 0.05) / RUNG_GAP) + 1):
		var h := i * RUNG_GAP
		b.board(Vector3(-RAIL_X - 0.08, h, 0), Vector3(RAIL_X + 0.08, h, 0), 0.052, 0.046, Vector3.BACK, 0.003, 0.01)
		if i % 3 == 1:
			for side: float in [-RAIL_X, RAIL_X]:
				b.lash(Vector3(side, h, 0), Vector3.UP, 0.066, 2)
	b.board(Vector3(-0.5, 0.0, 0.1), Vector3(0.5, 0.0, 0.1), 0.22, 0.08, Vector3.UP, 0.004, 0.04)
	for side: float in [-RAIL_X, RAIL_X]:
		b.stake(Vector3(side, 0.34, 0.2), Vector3(side, -0.2, 0.22), 0.045, 0.14, 6, &"wood")
		# struts into the rock face behind, a third and two thirds of the way up
		for s: Array in [[6.0, 1.2], [9.8, 2.3]]:
			var h: float = s[0] * height / 12.9
			b.board(Vector3(side, h, 0.05), Vector3(side * 2.2, h - 0.15, dir * s[1]), 0.1, 0.09, Vector3.UP, 0.01, 0.06)
			b.lash(Vector3(side, h, 0), Vector3.UP, 0.085, 4)
		# head beams over the lip, and guys to pegs in the rock
		b.board(Vector3(side * 1.25, surface - 0.1, 0.12), Vector3(side * 1.25, surface - 0.1, dir * 2.9), 0.11, 0.17, Vector3.UP, 0.008, 0.06)
		b.lash(Vector3(side * 1.25, surface - 0.1, 0.0), Vector3.BACK, 0.13, 5)
		b.slack(Vector3(side, rail_top_y - 0.12, 0), Vector3(side * 3.6, surface - 0.1, dir * 2.7), 0.12)
		b.stake(Vector3(side * 3.6, surface + 0.15, dir * 2.65), Vector3(side * 3.75, surface - 0.4, dir * 3.0), 0.05, 0.2, 6, &"wood")
	b.board(Vector3(-0.55, surface - 0.02, dir * 0.75), Vector3(0.55, surface - 0.02, dir * 0.75), 0.16, 0.07, Vector3.UP, 0.004, 0.03)
	b.for_oak()
	var made := b.meshes()
	for name: StringName in made:
		var mi := MeshInstance3D.new()
		mi.mesh = made[name]
		mi.material_override = Build.mat(name)
		mi.visibility_range_end = 90.0 if name != &"rope" else 40.0
		if name != &"wood":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(mi)
